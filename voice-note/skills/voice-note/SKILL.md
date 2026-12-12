---
name: voice-note
description: 收到一条或多条“请听原声”加 32 位录音编号时直接听取音频并回应。用户说“打开原声听写”“开始原声录音”时打开内嵌面板。
---

## 有录音编号

先听，再回答。只接收本条用户消息明确提交的「请听原声」编号。按出现顺序去重，每组最多 10 条。有 receive_voice_batch 时直接运行下面的短循环，一条也用它。只替换 ids。一次 functions.exec 取完，保持顺序，不逐段询问。无需打开面板、搜索文件、读日志或授权。不要用 shell、文本或剪贴板传音频，不要打印 base64、回执、完整工具结果，不从历史记录还原声音。

```js
const ids=["本次提交的不同编号，每项一个"]
let cursor=0,limit=8
while(cursor!==null){
  let m,a
  try{
    const r=await tools.mcp__voice_note__receive_voice_batch({ids,cursor,limit})
    m=JSON.parse(r.content[0].text)
    a=r.content.slice(1)
    if(a.length!==m.sizes.length||!a.every((b,i)=>b.type==="audio"&&b.data.startsWith("UklG")&&b.data.length===m.sizes[i]&&!b.data.includes("...")))throw Error()
  }catch{
    if(limit>1){limit=1;continue}
    text({interrupted:cursor});break
  }
  for(const b of a)audio(b)
  text(m.report)
  if(m.receipts.length)try{
    const ack=await tools.mcp__voice_note__acknowledge_voice_batch({receipts:m.receipts})
    text(JSON.parse(ack.content[0].text).statuses)
  }catch{text("未确认")}
  cursor=m.next
}
```

report 的 take 从 1 开始，endBlock 是该条录音在本页的最后一个音频块序号，从 1 开始。确认结果依次对应本页 done 项。缺失或损坏的整页不会播放或确认。若连续两次失败，使用下方单块读取，从 Math.floor(interrupted/30) 对应的编号（从 0 起）和 interrupted%30 对应的 index 继续，其余编号从 0 开始。不要重复接收已听完的部分。若有失效编号，继续听其余录音，说明缺少的段号。结合用户补充文字统一回应。

若明确收到 done，确认失败也不要重复播放或要求用户重录。transcribe 为 true 时，听完整段后在回答前调用 write_voice_transcript，id 用原录音编号，text 仅含忠实转写，保留口头语和停顿，不添加标题、分析、答案或 Markdown。确认 saved 后在聊天中也给出逐字稿。若回传失败，在聊天中给出逐字稿并说明面板未更新。不清楚的地方标 [听不清]。否则直接回应，按语气、停顿和重音理解意图，不武断推测心理状态。敏感操作先文字确认。

## 单块兼容读取

没有批量工具或批量读取中断时才用。若旧 receive 返回 expired 且没有确认工具，使用下方旧对话备用读取。每条独立确认。超时或输出截断时从中断位置重试一次。

```js
const ids=["替换为本次用户明确提交的一个或多个编号，每项一个"]
for(const [position,id] of [...new Set(ids)].entries()){
if(!/^[0-9a-f]{32}$/.test(id))throw Error("invalid id")
const take=position+1
for(let index=0;index<30;index++){
  const r=await tools.mcp__voice_note__receive_voice_note({id,index})
  const meta=JSON.parse(r.content.find(b=>b.type==="text").text)
  const b=r.content.find(b=>b.type==="audio")
  if(!b||!b.data.startsWith("UklG")||b.data.includes("...")||
     (meta.samples && b.data.length!==4*Math.ceil((44+meta.samples*2)/3))){
    text({take,index,status:b?"interrupted":meta.status})
    break
  }
  audio(b)
  if(meta.status==="done"){
    let confirmed=false
    if(meta.receipt && tools.mcp__voice_note__acknowledge_voice_note){
      const a=await tools.mcp__voice_note__acknowledge_voice_note({id,receipt:meta.receipt})
      confirmed=JSON.parse(a.content[0].text).status==="confirmed"
    }
    text({take,done:true,transcribe:meta.transcribe,confirmed})
    break
  }
  if(meta.next!==index+1){text({take,status:"interrupted"});break}
}
}
```

## 旧对话备用读取

仅在此 Mac 的快捷键录音、旧面板工具返回 expired 或工具未加载且有 node_repl 时使用。只调用当前用户安装的 Neko Voice 1.1+ 自带接收器。按编号直接读取，不能通过 shell 打印录音。一次 functions.exec 内执行下面的代码。若有多个编号，对尚未听到的编号依次执行。不要把录音或编号发给其他服务。

```js
const id="替换为用户提交的编号"
if(!/^[0-9a-f]{32}$/.test(id))throw Error("invalid id")
const run=async expr=>tools.mcp__node_repl__js({title:"接收本机原声",code:
  'await (async()=>{const m=(await import("node:module")).createRequire(nodeRepl.homeDir+"/Applications/Neko Voice.app/Contents/Resources/entry.js")("./native.cjs");nodeRepl.write(JSON.stringify(await '+expr+'))})()'})
const r=await run('m.listen("'+id+'",s=>nodeRepl.emitAudio(s))')
const result=JSON.parse(r.content.find(b=>b.type==="text").text)
const parts=r.content.filter(b=>b.type==="audio")
if(!/^[0-9a-f]{32}$/.test(result.receipt) || !Number.isInteger(result.samples) ||
   parts.length!==Math.ceil(result.samples/96000) ||
   !parts.every((b,i)=>b.data.startsWith("UklG")&&b.data.length===4*Math.ceil((44+2*Math.min(96000,result.samples-i*96000))/3)))throw Error("incomplete")
for(const b of parts)audio(b)
await run('m.confirm("'+id+'","'+result.receipt+'")')
```

超时、输出中断时优先从中断的 index 重试一次，不重复发消息。helper_offline 表示助手未运行，update_helper 表示版本不兼容，access_denied 表示本地连接受限，unavailable 表示编号无效、已确认、过期或助手已经重启。不能把所有错误都叫作过期。若无法听到，明确说明。旧对话可用新对话加载新版插件。不要猜测原声内容。

## 需要录音面板

用户明确要录音面板时调用 open_voice_note 一次，保留面板，告知按住橙色录音键说话、松开填入当前草稿，录完多段后由用户点发送，上滑松开或按 Esc 取消。焦点在面板空白处时可长按空格。轻点录音，停止后自动填入。要先试听可点试听，再点填入。后台 panelReady 仅代表收到请求，未实际验证前不要声称面板已显示。结束当前回复。不要打开外部浏览器，不要轮询。
