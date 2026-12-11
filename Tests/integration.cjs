const {spawn}=require('node:child_process')
const assert=require('node:assert/strict')
process.env.NEKO_TEST='1'
const native=require('../voice-note/native.cjs')
const lines=s=>require('node:readline').createInterface({input:s})[Symbol.asyncIterator]()
const fixture=spawn(process.argv[2],[],{stdio:['pipe','pipe','inherit']})
const clients=[]
const fixtureLines=lines(fixture.stdout)
function start(){
 const server=spawn('/bin/sh',['./launch.sh'],{cwd:process.argv[3]||'./voice-note',stdio:['pipe','pipe','inherit']})
 clients.push(server)
 const out=lines(server.stdout)
 let id=0
 async function request(method,params={}){
   server.stdin.write(JSON.stringify({jsonrpc:'2.0',id:++id,method,params})+'\n')
   const r=JSON.parse((await out.next()).value)
   assert.equal(r.id,id);assert(!r.error,JSON.stringify(r.error))
   return r.result
 }
 return {
   async init(){
     await request('initialize',{protocolVersion:'2025-11-25',capabilities:{}})
     const items=await request('tools/list')
     for(const name of ['receive_voice_note','acknowledge_voice_note','open_voice_note','write_voice_transcript'])
       assert(items.tools.some(t=>t.name===name))
   },
   raw:(name,args)=>request('tools/call',{name,arguments:args}),
   async call(name,args){
     const [m,a]=(await request('tools/call',{name,arguments:args})).content
     return {meta:JSON.parse(m.text),audio:a}
   },
   stop(){server.stdin.end()}
 }
}
const get=(client,id,index)=>client.call('receive_voice_note',{id,index})
const ack=(client,id,receipt)=>client.call('acknowledge_voice_note',{id,receipt})
function checkWav(b,start,count){
 assert(native.valid(b));assert.equal(b.length,44+count*2)
 for(let i=0;i<count;i++)assert.equal(b.readInt16LE(44+i*2),((start+i)*13)%30001-15000)
}
async function test(){
 const [first,second,long,interrupted,boundary,compat,take1,take2,take3,standalone]=(await fixtureLines.next()).value.split(' ')
 assert.equal((await native.probe()).protocol,2)
 let c=start();await c.init()
 const zero='0'.repeat(32)
 assert.equal((await get(c,zero,0)).meta.status,'unavailable')
 assert.equal((await get(c,first,4)).meta.status,'invalid_index')
 for(const [ref,frames] of [[first,384000],[second,702776],[long,2880000],[boundary,96001]]){
   const started=Date.now()
   const chunks=Math.ceil(frames/96000)
   for(let i=0;i<chunks;i++){
     const {meta,audio}=await get(c,ref,i)
     const last=i===chunks-1
     assert.equal(meta.status,last?'done':'more')
     assert.equal(meta.next,last?null:i+1)
     assert.equal(audio.mimeType,'audio/wav')
     checkWav(Buffer.from(audio.data,'base64'),i*96000,Math.min(frames-i*96000,96000))
     if(i===0&&ref===second){c.stop();c=start();await c.init()}
     if(last){
       assert.equal((await ack(c,ref,zero)).meta.status,'unavailable')
       assert.equal((await get(c,ref,i)).meta.receipt,meta.receipt)
       assert.equal((await ack(c,ref,meta.receipt)).meta.status,'confirmed')
       assert.equal((await get(c,ref,0)).meta.status,'unavailable')
     }
   }
   console.log('PASS · '+frames+' samples / '+chunks+' chunks · '+(Date.now()-started)+' ms (local test)')
 }
 await assert.rejects(native.listen(interrupted,async()=>{throw Error('interrupted output')}),/interrupted output/)
 let offset=0
 const result=await native.listen(interrupted,async url=>{
   const b=Buffer.from(url.split(',')[1],'base64')
   checkWav(b,offset,offset?24000:96000)
   offset+=(b.length-44)/2
 })
 assert.equal(result.samples,120000);assert(await native.confirm(interrupted,result.receipt))
 assert.equal((await get(c,interrupted,0)).meta.status,'unavailable')
 // Exercise the documented multi-note loop against the real test socket.
 // Never use user data or evaluate model-supplied code in this test.
 const doc=require('node:fs').readFileSync('voice-note/skills/voice-note/SKILL.md','utf8')
 const example=doc.split('```js')[2].split('```')[0].replace(/const ids=\[.*\]/,'const ids=provided')
 const frames=[],reports=[],acks=[]
 const bridge={
   mcp__voice_note__receive_voice_note:async({id,index})=>{
     const {meta,audio}=await get(c,id,index)
     return {content:[{type:'text',text:JSON.stringify(meta)},audio].filter(Boolean)}
   },
   mcp__voice_note__acknowledge_voice_note:async({id,receipt})=>{
     acks.push(id)
     const {meta}=await ack(c,id,receipt)
     return {content:[{type:'text',text:JSON.stringify(meta)}]}
   }
 }
 const AsyncFunction=Object.getPrototypeOf(async()=>{}).constructor
 const receive=new AsyncFunction('provided','tools','audio','text',example)
 await receive([take1,take1,zero,take2,take3],bridge,block=>{
    const b=Buffer.from(block.data,'base64'), n=(b.length-44)/2
    checkWav(b,frames.length===2?96000:0,n);frames.push(n)
 },item=>reports.push(item))
 assert.deepEqual(frames,[7200,96000,2,24123])
 assert.deepEqual(acks,[take1,take2,take3])
 assert.deepEqual(reports.map(item=>item.confirmed||item.status),[true,'unavailable',true,true])
 console.log('PASS · three separate recordings in one message, duplicate ignored, unavailable skipped, ordered audio and independent receipts')
 let received=0
 const raw=await native.listen(standalone,async url=>{
    const b=Buffer.from(url.split(',')[1],'base64')
    checkWav(b,0,12345);received++
 })
 assert.equal(received,1);assert.equal(raw.samples,12345)
 assert(await native.confirm(standalone,raw.receipt))
 console.log('PASS · native.cjs listener without MCP calls, sample-for-sample')
 const old=async()=>{const s=require('node:net').createConnection('/tmp/neko-voice-'+process.getuid()+'-test/voice.sock');s.write(compat);let list=[];for await(const b of s)list.push(b);return Buffer.concat(list)}
 const wav=await old()
 checkWav(wav,0,6000);assert.equal((await old()).length,0)
 await require('./batch.cjs')({c,fixture,fixtureLines,doc,checkWav,zero,wav})
 const id='a'.repeat(32)
 await c.call('submit_voice_note',{id,offset:0,data:wav.toString('base64'),transcribe:true,last:true})
 const panel=await get(c,id,0)
 assert(panel.meta.transcribe);assert.equal(panel.audio.data,wav.toString('base64'))
 assert.equal((await ack(c,id,panel.meta.receipt)).meta.status,'confirmed')
 assert.equal((await c.call('write_voice_transcript',{id,text:'test'})).meta.status,'saved')
 assert.equal((await c.call('read_voice_transcript',{id})).meta.text,'test')
 console.log('PASS · reconnect, failed output, replay protection, 6.0 client, panel transcript')
}
const timeout=setTimeout(()=>{fixture.kill();for(const c of clients)c.kill();process.exit(1)},30000)
test().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>{clearTimeout(timeout);fixture.stdin.end();for(const c of clients)if(!c.stdin.writableEnded)c.stdin.end()})
