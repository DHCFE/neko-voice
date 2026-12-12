// Verify the installed copy using its exact launcher. No real note, no microphone.
const fs = require('node:fs')
const path = require('node:path')
const {execFileSync, spawn} = require('node:child_process')
const {createInterface} = require('node:readline')
const version = require('../voice-note/.codex-plugin/plugin.json').version
const timeout = ms => new Promise(r => setTimeout(r,ms))
const info = code => ({
  helper_offline:'请打开 ~/Applications/Neko Voice.app 后重新检查。',
  update_helper:'请退出旧版原声，再双击 install.command。',
  access_denied:'当前进程无法访问本机录音通道，请用同一个 Mac 账号安装和启动原声。',
  timeout:'原声连接超时，请确认助手版本并重试。'
}[code]||code)

async function check() {
  const list = JSON.parse(execFileSync('codex',['plugin','list','-m','voice-local','--json'],{encoding:'utf8',timeout:15000}))
  const plugin = list.installed.find(p=>p.pluginId==='voice-note@voice-local')
  if (!plugin?.enabled || plugin.version!==version) throw Error('请确认原声插件已启用，版本为 '+version+'。')
  const dir = process.argv[2] || path.join(process.env.CODEX_HOME||path.join(process.env.HOME,'.codex'),'plugins/cache/voice-local/voice-note',version)
  const spec = require(path.join(dir,'.mcp.json')).mcpServers.voice_note
  if(spec.command!=='sh'||spec.args.join(' ')!=='./launch.sh')throw Error('原声启动配置不匹配，请重新安装。')
  const server=spawn('/bin/sh',spec.args,{cwd:dir,stdio:['pipe','pipe','inherit']})
  const output=createInterface({input:server.stdout})[Symbol.asyncIterator]()
  const timer=setTimeout(()=>server.kill(),8000)
  let serial=0
  async function request(method,params={}){
    server.stdin.write(JSON.stringify({jsonrpc:'2.0',id:++serial,method,params})+'\n')
    const {value,done}=await output.next()
    if(done)throw Error('原声插件没有响应，请检查 Node.js 环境。')
    const res=JSON.parse(value)
    if(res.error||res.id!==serial)throw Error('原声插件自检未通过。')
    return res.result
  }
  try{
    const hello=await request('initialize',{protocolVersion:'2025-11-25',capabilities:{}})
    const {tools}=await request('tools/list')
    if(hello.serverInfo.version!==version||!['receive_voice_note','acknowledge_voice_note','open_voice_note','prepare_voice_draft','append_voice_draft','cancel_voice_draft','receive_voice_batch','acknowledge_voice_batch'].every(n=>tools.some(t=>t.name===n)))
      throw Error('插件版本不匹配，请重新安装。')
    const uri=tools.find(t=>t.name==='open_voice_note')?._meta?.ui?.resourceUri
    const panel=(await request('resources/read',{uri})).contents?.[0]
    if(!uri?.includes(version)||panel?.mimeType!=='text/html;profile=mcp-app'||
        panel.text!==fs.readFileSync(path.join(__dirname,'../voice-note/index.html'),'utf8'))
      throw Error('录音面板与项目版本不匹配，请重新安装插件。')
    console.log('✓ 原声插件 '+version+' 已启用，已校验内嵌录音面板')
    if(process.argv.includes('--offline'))return
    const reader=require(path.join(dir,'native.cjs'))
    let health
    for(let i=0;i<12;i++){
      try{health=await reader.probe();break}catch(e){
        if(e.status!=='helper_offline'||i===11)throw e
        await timeout(200)
      }
    }
    const r=await request('tools/call',{name:'receive_voice_note',arguments:{id:'0'.repeat(32),index:0}})
    const {status}=JSON.parse(r.content[0].text)
    if(status!=='unavailable')throw Error('插件与助手通信异常 · '+status)
    console.log('✓ 本机通道已连通，未使用麦克风或读取录音')
    console.log('  麦克风 '+(health.mic?'已允许':'待允许')+'    辅助功能 '+(health.ax?'已允许':'待允许'))
    if(health.floating)console.log((health.style==='cat'?'  小猫录音机':'  绿色麦克风')+(health.style==='cat'&&!health.buttonDraftOnly?' · 旧版，录完自动发送':' · 只填入草稿，手动发送'))
    if(!health.draftOnly)throw Error('正在运行旧版助手，快捷键仍可能自动发送。请先更新并重新打开 Neko Voice。')
    console.log('  '+health.shortcut+' · 松开追加到草稿，最后由你点发送')
    if(!health.mic||!health.ax) {
      console.log('请在原声窗口完成两项授权。双击“原声”或在 Codex 按快捷键也能继续。')
      if(!health.ax)console.log('若辅助功能开关已开但自检仍未通过，请确认是当前版本。升级后可在系统设置中移除旧的 Neko Voice，再用「＋」添加 ~/Applications/Neko Voice.app。')
      process.exitCode=2
    } else if (health.conflict) {
      console.log('快捷键冲突。请在原声窗口右上角菜单更改组合。')
      process.exitCode=2
    } else {
      console.log('  '+(health.registered?'Codex 前台已注册':'切回 Codex 后启用')+' · '+(health.shortcut||'Control + 空格'))
    }
  }finally{clearTimeout(timer);server.stdin.end()}
}
check().catch(e=>{console.error('原声 · '+info(e.status||e.message));process.exitCode=1})
