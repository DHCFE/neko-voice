const assert=require('node:assert/strict')
const {performance}=require('node:perf_hooks')
const batch=require('../voice-note/batch.cjs')
module.exports=async function({c,fixture,fixtureLines,doc,checkWav,zero,wav}){
  // Run both documented loops over the same stdio bridge and synthetic fixture.
  const AsyncFunction=Object.getPrototypeOf(async()=>{}).constructor
  const [fast,legacy]=doc.split('```js').slice(1,3).map(src=>new AsyncFunction('provided','tools','audio','text',
    src.split('```')[0].replace(/const ids=\[.*\]/,'const ids=provided')))
  async function fresh(kind){
    fixture.stdin.write(kind+'\n')
    return (await fixtureLines.next()).value.split(' ')
  }
  async function run(reader,ids,clip=false){
    const reports=[],audio=[],calls=[]
    const tools={}
    for(const name of ['receive_voice_batch','acknowledge_voice_batch','receive_voice_note','acknowledge_voice_note']){
      tools['mcp__voice_note__'+name]=async args=>{
        const r=await c.raw(name,args)
        calls.push(name)
        if(clip && name==='receive_voice_batch' && args.limit>1 && args.cursor===37){
          r.content.at(-1).data=r.content.at(-1).data.slice(0,8)
        }
        return r
      }
    }
    const start=performance.now()
    await reader(ids,tools,block=>audio.push(block),m=>reports.push(m))
    const time=performance.now()-start
    return {calls,audio,reports,time}
  }
  function verify(result,counts){
    let i=0
    for(const count of counts){
      for(let start=0; start<count; start+=96000){
        const block=result.audio[i++]
        checkWav(Buffer.from(block.data,'base64'),start,Math.min(count-start,96000))
      }
    }
    assert.equal(result.audio.length,i)
  }
  const times=[[],[]]
  for(let i=0;i<15;i++){
    for(const which of i%2 ? [1,0]:[0,1]){
      const ids=await fresh('short')
      const result=await run([legacy,fast][which],ids)
      verify(result,[66960,95760,100320,172560])
      assert.equal(result.calls.length,which?2:10)
      if(which) {
        assert.deepEqual(result.reports[0].map(item=>item.endBlock),[1,2,4,6])
        assert.deepEqual(result.reports[1],Array(4).fill('confirmed'))
      } else assert(result.reports.every(m=>m.done && m.confirmed))
      if(i>=2)times[which].push(result.time)
    }
  }
  console.log('PASS · 4 takes, 18.15 s, 6 identical WAV chunks · MCP calls 10 -> 2 · warmed local stdio medians (13 pairs)',
    times.map(values=>values.sort((a,b)=>a-b)[6].toFixed(2)+'ms').join(' -> '))
  const ids=await fresh('long')
  const result=await run(fast,ids,true)
  verify(result,[6000,2880000,96001])
  assert.equal(result.reports.flat().filter(item=>item==='confirmed').length,3)
  assert.equal(result.calls.filter(v=>v==='acknowledge_voice_batch').length,3)
  assert.equal(result.calls.filter(v=>v==='receive_voice_batch').length,27)
  console.log('PASS · clipped second page retried at first missing chunk, 120 s, no premature ACK or duplicate audio')
  const unknown=await run(fast,[zero])
  assert.equal(unknown.reports[0][0].status,'unavailable')
  assert.equal(unknown.calls.length,1)
  const [a,b]=['b'.repeat(32),'c'.repeat(32)]
  for(const id of [a,b])await c.call('submit_voice_note',{id,offset:0,data:wav.toString('base64'),transcribe:id===b,last:true})
  const page=await c.raw('receive_voice_batch',{ids:[a,zero,b],cursor:0,limit:8})
  const m=JSON.parse(page.content[0].text)
  assert.deepEqual(m.report.map(r=>r.status),['done','unavailable','done'])
  assert.equal(m.report[2].transcribe,true)
  const ack=await c.call('acknowledge_voice_batch',{receipts:[m.receipts[0],{id:b,receipt:zero}]})
  assert.deepEqual(ack.meta.statuses,['confirmed','unavailable'])
  assert.equal((await c.call('receive_voice_note',{id:b,index:0})).meta.receipt,m.receipts[1].receipt)
  const retry=await run(fast,[b])
  assert.deepEqual(retry.reports[1],['confirmed'])
  assert.equal((await c.call('write_voice_transcript',{id:b,text:'ok'})).meta.status,'saved')
  for(const params of [{ids:[]},{ids:[a,a]},{ids:[null]},{ids:['x']},{ids:Array(11).fill(a)},{limit:9},{limit:0},{cursor:-1},{cursor:30}]){
    await assert.rejects(batch.receive({ids:[a],cursor:0,limit:8,...params}),/Invalid batch/)
  }
  for(const receipts of [[],[null],[m.receipts[0],m.receipts[0]],[{id:a,receipt:'bad'}]]){
    await assert.rejects(batch.acknowledge({receipts}),/Invalid receipts/)
  }
  console.log('PASS · invalid batches, unavailable take, independent receipts, transcription and retry')
}
