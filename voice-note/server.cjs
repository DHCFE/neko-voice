const page=require('node:fs').readFileSync(__dirname+'/index.html','utf8')
const version=require('./.codex-plugin/plugin.json').version
const uri=`ui://voice-note/recorder-${version}.html`,mimeType='text/html;profile=mcp-app'
const resource={uri,name:'原声录音',mimeType,_meta:{ui:{prefersBorder:false,permissions:{microphone:{}},csp:{connectDomains:[],resourceDomains:['blob:','data:']}},'openai/ui':{availableDisplayModes:['inline','fullscreen']}}}
const schema=properties=>({type:'object',properties,required:Object.keys(properties),additionalProperties:false})
const id={type:'string',pattern:'^[a-f0-9]{32}$'},index={type:'integer',minimum:0,maximum:29}
const native=require('./native.cjs')
const batch=require('./batch.cjs')
const list=items=>({type:'array',minItems:1,maxItems:10,items})
const tools=[
 {name:'receive_voice_batch',description:'Preferred for one or more explicit voice references. Send ordered unique ids, cursor 0, limit 8. Check sizes, emit audio blocks in order, then acknowledge_voice_batch with receipts. Continue at next until null. Retry clipped pages with limit 1.',inputSchema:schema({ids:list(id),cursor:{type:'integer',minimum:0,maximum:299},limit:{type:'integer',minimum:1,maximum:8}}),_meta:{ui:{visibility:['model']}}},
 {name:'acknowledge_voice_batch',description:'Confirm only the completed recordings after emitting every audio block in the page. Statuses follow receipt order.',inputSchema:schema({receipts:list(schema({id,receipt:id}))}),_meta:{ui:{visibility:['model']}}},
 {name:'acknowledge_voice_note',description:'Confirm a complete voice note after emitting every audio block. Use the receipt returned with the last chunk.',inputSchema:schema({id,receipt:id}),_meta:{ui:{visibility:['model']}}},
 {name:'write_voice_transcript',description:'After hearing the final chunk with transcribe true, return the faithful transcript to the local recorder panel before responding.',inputSchema:schema({id,text:{type:'string',minLength:1,maxLength:16000}}),_meta:{ui:{visibility:['model']}}},
 {name:'read_voice_transcript',description:'查看本条录音的逐字稿',inputSchema:schema({id}),_meta:{ui:{visibility:['app']},'openai/widgetAccessible':true}},
 {name:'open_voice_note',description:'打开 Codex 内嵌原声录音面板。等待用户主动发送。',inputSchema:schema({}),_meta:{ui:{resourceUri:uri,visibility:['model','app']},'openai/ui':{entrypoints:[{type:'global'},{type:'thread'}]},'openai/outputTemplate':uri}},
 ...['prepare_voice_draft','append_voice_draft','cancel_voice_draft'].map(name=>({name,description:'Panel-only local draft control. Never sends a message.',inputSchema:schema(name==='prepare_voice_draft'?{}:{id}),_meta:{ui:{visibility:['app']},'openai/widgetAccessible':true}})),
 {name:'submit_voice_note',description:'暂存面板中用户录制的 WAV 音频',inputSchema:schema({id,offset:{type:'integer',minimum:0},data:{type:'string',maxLength:131072},last:{type:'boolean'},transcribe:{type:'boolean'}}),_meta:{ui:{visibility:['app']},'openai/widgetAccessible':true}},
 {name:'receive_voice_note',description:'Read 4s chunks from index 0 to done in one loop, calling audio(block) for every chunk. Then acknowledge_voice_note with the final receipt. For multiple explicit references in one user message, do this for each in order.',inputSchema:schema({id,index}),_meta:{ui:{visibility:['model']}}}
]
const notes=new Map(),drafts=new Map(),sessions=new Set()
const release=id=>{if(sessions.delete(id))native.panel('Z',id).catch(()=>{})}
const reply=(obj,...blocks)=>({content:[{type:'text',text:JSON.stringify(obj)},...blocks]})
async function call(name,a){
 if(name==='receive_voice_batch')return batch.receive(a,x=>call('receive_voice_note',x),reply)
 if(name==='acknowledge_voice_batch')return batch.acknowledge(a,x=>call('acknowledge_voice_note',x),reply)
 if(name==='open_voice_note')return {...reply({panelReady:true}),structuredContent:{panelReady:true},_meta:{ui:{resourceUri:uri}}}
 if(name==='prepare_voice_draft'){
  try{
   const id=await native.panel('B')
   sessions.add(id)
   setTimeout(()=>{if(!notes.has(id))release(id)},240000).unref()
   return reply({id})
  }catch{return reply({status:'helper_unavailable'})}
 }
 if(!new RegExp(id.pattern).test(a.id))throw Error('Invalid id')
 if(name==='cancel_voice_draft'){
  if(!notes.get(a.id)?.wav){notes.delete(a.id);release(a.id)}
  return reply({status:'closed'})
 }
 if(name==='append_voice_draft'){
  if(!sessions.has(a.id)||!notes.get(a.id)?.wav)return reply({status:'unavailable'})
  try{await native.panel('J',a.id);return reply({status:'inserted'})}
  catch{return reply({status:'unavailable'})}
 }
 if(name==='write_voice_transcript'){
  const draft=drafts.get(a.id)
  if(!draft||typeof a.text!=='string'||!a.text.trim()||a.text.length>16000)return reply({status:'expired'})
  draft.text=a.text
  return reply({status:'saved'})
 }
 if(name==='read_voice_transcript'){
  const draft=drafts.get(a.id)
  return reply(draft?.text?{status:'ready',text:draft.text}:{status:draft||notes.has(a.id)?'pending':'expired'})
 }
 let s=notes.get(a.id)
 if(name==='submit_voice_note'){
  if(!drafts.has(a.id)&&!s&&a.offset===0&&notes.size<10){
   s={parts:[],length:0,transcribe:a.transcribe}
   notes.set(a.id,s)
   setTimeout(()=>{if(notes.get(a.id)===s){notes.delete(a.id);release(a.id)}},600000).unref()
  }
  if(!s||s.wav||s.length!==a.offset||!a.data||a.data.length>131072)throw Error('Invalid upload')
  const part=Buffer.from(a.data,'base64')
  if(!part.length||s.length+part.length>5760044)throw Error('Invalid size')
  s.parts.push(part);s.length+=part.length
  if(a.last){
   const b=Buffer.concat(s.parts)
   if(!native.valid(b)){notes.delete(a.id);throw Error('Invalid WAV')}
   s.wav=b;s.parts=[]
  }
  return reply({received:s.length})
 }
 if(name==='acknowledge_voice_note'){
  if(!new RegExp(id.pattern).test(a.receipt))throw Error('Invalid receipt')
  if(s){
   if(s.receipt!==a.receipt)return reply({status:'unavailable'})
   notes.delete(a.id);release(a.id)
   return reply({status:'confirmed'})
  }
  try{return reply({status:await native.confirm(a.id,a.receipt)?'confirmed':'unavailable'})}
  catch(e){return reply({status:e.status||'interrupted'})}
 }
 if(name!=='receive_voice_note')throw Error('Unknown tool')
 if(!Number.isInteger(a.index)||a.index<0||a.index>29)throw Error('Invalid index')
 let wav,receipt,done
 if(!s){
  try{({wav,receipt,done}=await native.read(a.id,a.index))}
  catch(e){return reply({status:e.status||'interrupted',index:a.index})}
 }else{
  if(!s.wav)return reply({status:'upload_pending'})
  const b=s.wav,size=4*48000,start=44+a.index*size
  if(start>=b.length)return reply({status:'invalid_index'})
  wav=Buffer.concat([b.subarray(0,44),b.subarray(start,start+size)])
  wav.writeUInt32LE(wav.length-8,4);wav.writeUInt32LE(wav.length-44,40)
  done=start+size>=b.length
  if(done){
   receipt=s.receipt??=require('node:crypto').randomBytes(16).toString('hex')
   if(s.transcribe&&!drafts.has(a.id)){
    drafts.set(a.id,{})
    setTimeout(()=>drafts.delete(a.id),600000).unref()
   }
  }
 }
 const transcribe=!!s?.transcribe
 return reply({status:done?'done':'more',next:done?null:a.index+1,transcribe,receipt,samples:(wav.length-44)/2,
    ...(done&&transcribe?{instruction:'Call write_voice_transcript with this id and the faithful transcript before replying.'}:{})},
    {type:'audio',mimeType:'audio/wav',data:wav.toString('base64')})
}
require('node:readline').createInterface({input:process.stdin}).on('line',async line=>{
 let id
 try{
 const q=JSON.parse(line);id=q.id;if(id===undefined)return
 let r
 if(q.method==='initialize')r={protocolVersion:q.params.protocolVersion,capabilities:{tools:{},resources:{}},serverInfo:{name:'voice-note',version}}
 else if(q.method==='tools/list')r={tools}
 else if(q.method==='resources/list')r={resources:[resource]}
 else if(q.method==='resources/templates/list')r={resourceTemplates:[]}
 else if(q.method==='resources/read'&&q.params.uri===uri)r={contents:[{...resource,text:page}]}
 else if(q.method==='ping')r={}
 else if(q.method==='tools/call')r=await call(q.params.name,q.params.arguments||{})
 else throw Error('Unknown method')
 console.log(JSON.stringify({jsonrpc:'2.0',id,result:r}))
 }catch(e){console.log(JSON.stringify({jsonrpc:'2.0',id,error:{code:-32603,message:e.message}}))}
})
