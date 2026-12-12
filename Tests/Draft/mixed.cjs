const {spawn}=require('node:child_process'),assert=require('node:assert/strict'),path=require('node:path')
// Exercise the real MCP server and a private Swift inbox. The only editor is
// an offscreen NSTextView in the child process. No real recording is needed.
const cwd=path.resolve(__dirname, '../../voice-note')
const version=require(path.join(cwd,'.codex-plugin/plugin.json')).version
process.env.NEKO_TEST='1'
const native=require(path.join(cwd,'native.cjs'))
const fixture=spawn(process.argv[2],[],{stdio:['pipe','pipe','inherit']})
const server=spawn('/bin/sh',['./launch.sh'],{cwd,stdio:['pipe','pipe','inherit']})
const lines=s=>require('node:readline').createInterface({input:s.stdout})[Symbol.asyncIterator]()
const output=lines(server), fixtureOut=lines(fixture)
let n=0
async function send(method,params){
  server.stdin.write(JSON.stringify({jsonrpc:'2.0',id:++n,method,params})+'\n')
  const r=JSON.parse((await output.next()).value)
  assert.equal(r.id,n);assert(!r.error)
  return r.result
}
async function call(name,args={}){
  const {content:[m,...audio]}=await send('tools/call',{name,arguments:args})
  return {...JSON.parse(m.text),audio}
}
async function fixtureCmd(c){
  fixture.stdin.write(c+'\n')
  return (await fixtureOut.next()).value
}
function tone(t){
  const size=9600+t*50
  const b=Buffer.alloc(44+size*2)
  b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8)
  b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22)
  b.writeUInt32LE(24000,24);b.writeUInt32LE(48000,28);b.writeUInt16LE(2,32)
  b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(size*2,40)
  for(let i=0;i<size;i++)b.writeInt16LE(Math.round(800*Math.sin(2*Math.PI*(220+40*t)*i/24000)),44+2*i)
  assert(native.valid(b));return b
}
async function test(){
  assert.equal((await fixtureOut.next()).value,'ready')
  assert.equal((await send('initialize',{protocolVersion:'2025-11-25',capabilities:{}})).serverInfo.version,version)
  const ids=[],clips=[]
  let expected='Draft · 已有文字🐱'
  for(let i=0;i<10;i++){
    const desktop=i%3!==1
    const b=tone(i)
    let id
    if(desktop){
      id=await fixtureCmd('native-'+i)
      for(let j=0;j<9600+50*i;j++)b.writeInt16LE((j+13*i)%801-400,44+2*j)
    }else{
      id=(await call('prepare_voice_draft')).id
      const data=b.toString('base64')
      assert.equal((await call('submit_voice_note',{id,offset:0,data,last:true,transcribe:false})).received,b.length)
      if(i===4){
        assert.equal(await fixtureCmd('edit'),'edited')
        expected+=' 中间补充✍️'
      }
      assert.equal((await call('append_voice_draft',{id})).status,'inserted')
    }
    assert(/^[0-9a-f]{32}$/.test(id))
    assert(!ids.includes(id))
    ids.push(id)
    clips.push(b)
    expected+=' 请听原声 '+id
    if(i===1)assert.equal((await call('append_voice_draft',{id})).status,'unavailable')
    assert.equal(Buffer.from(await fixtureCmd('snapshot'),'base64').toString(),expected)
  }
  assert((await native.probe()).pending)

  console.log('PASS · mixed desktop + panel → shared FIFO → NSTextView, 10/10 in order, existing text, selection and mid-take edits, no duplicate')
  let cursor=0, receipts=[], pos=0
  while(cursor!==null){
    const r=await call('receive_voice_batch',{ids,cursor,limit:8})
    assert(r.audio.length>0)
    for(const block of r.audio)assert(Buffer.from(block.data,'base64').equals(clips[pos++]))
    receipts.push(...r.receipts);cursor=r.next
  }
  assert.equal(pos,10);assert.equal(receipts.length,10)
  assert.deepEqual((await call('acknowledge_voice_batch',{receipts})).statuses,ids.map(()=>'confirmed'))
  for(let i=0;i<20&&(await native.probe()).pending;i++)await new Promise(r=>setTimeout(r,30))
  assert(!(await native.probe()).pending)
  assert.equal(await fixtureCmd('clear'),'clean')
  console.log('PASS · 10 synthetic WAVs match byte-for-byte in batch playback order, 10 receipts, isolated empty editor & no pending takes')
}
test().catch(e=>{console.error(e.name,e.code,e.stack.split('\n').filter(l=>l.includes('mixed.cjs')));process.exitCode=1}).finally(()=>{fixture.stdin.end();server.stdin.end()})
