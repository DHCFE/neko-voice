// Optional UI regression test. Requires Playwright and Chrome.
// node Tests/panel.cjs [path to an installed voice-note directory]
// All media is synthetic. The MCP server runs locally, with an isolated UI host.
// No real microphone, clipboard, native note, or Codex session participates.
const assert = require('node:assert/strict')
const path = require('node:path')
const fs = require('node:fs')
const {spawn} = require('node:child_process')
const {createInterface} = require('node:readline')
const {chromium} = require('playwright')
const dir = path.resolve(process.argv[2] || path.join(__dirname,'../voice-note'))
const version = require(path.join(dir,'.codex-plugin/plugin.json')).version
const snapshots = process.env.NEKO_SCREENSHOTS
const sizes = [[425,831],[687,831],[320,750],[230,820],[255,520],[350,390],
  [680,540],[690,540],[820,452],[375,603],[1024,930],[1240,780],[425,831]]
const line = v => JSON.parse(v.content[0].text)

async function test(browser, server) {
  const output = createInterface({input:server.stdout})[Symbol.asyncIterator]()
  let serial=0
  async function rpc(method,params={}) {
    const id=++serial
    server.stdin.write(JSON.stringify({jsonrpc:'2.0',id,method,params})+'\n')
    const {value,done}=await output.next()
    assert(!done,'Plugin exited')
    const reply=JSON.parse(value)
    assert.equal(reply.id,id)
    assert(!reply.error,reply.error?.message)
    return reply.result
  }
  const call=(name,args)=>rpc('tools/call',{name,arguments:args})
  const hello=await rpc('initialize',{protocolVersion:'2025-11-25',capabilities:{}})
  assert.equal(hello.serverInfo.version,version)
  const open=await call('open_voice_note',{})
  const uri=open._meta.ui.resourceUri
  assert(uri.includes(version),'The recorder cache key should change on upgrade')
  const {contents:[resource]}=await rpc('resources/read',{uri})
  assert.equal(resource.mimeType,'text/html;profile=mcp-app')
  assert.equal(resource.text,fs.readFileSync(path.join(dir,'index.html'),'utf8'))
  assert.equal(resource.text,fs.readFileSync(path.join(__dirname,'../voice-note/index.html'),'utf8'))
  const page=await browser.newPage({viewport:{width:425,height:831}, reducedMotion:'reduce'})
  page.setDefaultTimeout(6500)
  const errors=[], messages=[], uploads=new Set()
  let failedUpload=false, failedMessage=false
  page.on('pageerror',e=>errors.push(e.message))
  await page.route('**/*',route=>route.request().url()==='https://panel.invalid/'?
    route.fulfill({contentType:'text/html',body:'<style>*{border:none;margin:0}iframe{display:block;width:100vw;height:100vh}</style><iframe allow="microphone"></iframe>'}):
    route.abort())
  // Serialize MCP requests and restrict them to this test session's own uploads.
  let tail=Promise.resolve()
  await page.exposeFunction('dispatchPanel',({method,params})=>{
    tail=tail.then(async()=>{
      assert.equal(method,'tools/call','A recording must never initiate a chat message')
      const {name,arguments:a}=params
      if(name==='prepare_voice_draft')return {content:[{type:'text',text:JSON.stringify({id:require('node:crypto').randomBytes(16).toString('hex')})}]}
      if(name==='cancel_voice_draft')return call(name,a)
      if(name==='append_voice_draft'){
        assert(uploads.has(a.id))
        if(failedMessage)return null
        assert(!messages.includes(a.id))
        messages.push(a.id)
        return {content:[{type:'text',text:JSON.stringify({status:'inserted'})}]}
      }
      if(name==='submit_voice_note'){
        if(failedUpload)return null
        if(a.offset===0) uploads.add(a.id)
      }else assert.equal(name,'read_voice_transcript')
      assert(uploads.has(a.id))
      return call(name,a)
    })
    return tail
  })
  await page.goto('https://panel.invalid/')
  await page.evaluate(({html,version})=>{
    window.heights=[]
    window.onmessage=async e=>{
      const m=e.data
      if(m.method==='ui/notifications/size-changed')heights.push(m.params.height)
      if(!m.method||!m.id)return
      let result
      if(m.method==='ui/initialize'){
        if(m.params.appInfo.version!==version)throw Error('Client version mismatch')
        result={hostContext:{containerDimensions:{width:425,height:831}}}
      }else result=await window.dispatchPanel(m)
      e.source.postMessage(result?{jsonrpc:'2.0',id:m.id,result}:{jsonrpc:'2.0',id:m.id,error:{code:-32603,message:'simulated'}},'*')
    }
    document.querySelector('iframe').srcdoc=html
  },{html:resource.text,version})
  const f=page.frameLocator('iframe')
  const el=s=>f.locator(s), click=s=>el('#'+s).click()
  const state=name=>el('main[data-state="'+name+'"]').waitFor()
  await state('idle')
  const frame=page.frames()[1]
  await frame.evaluate(()=>{
    Object.defineProperty(navigator,'clipboard',{value:{writeText:async s=>window.copied=s}})
    const get=navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices)
    navigator.mediaDevices.getUserMedia=async options=>{
      if(window.denied)throw new DOMException('test','NotAllowedError')
      if(!window.tone)return get(options) // Chrome's fake media device
      const ctx=new AudioContext({sampleRate:24000})
      const dst=ctx.createMediaStreamDestination(), osc=ctx.createOscillator(), gain=ctx.createGain()
      osc.connect(gain).connect(dst)
      osc.frequency.value=300
      for(let i=0;i<260;i++){
        const value=.04+.42*(.5+.5*Math.sin(i*.4))*(.5+.5*Math.sin(i*2.25))
        gain.gain.setValueAtTime(i%43<6?0:value,i*.04)
      }
      osc.start()
      const track=dst.stream.getAudioTracks()[0], stop=track.stop.bind(track)
      track.stop=()=>{stop();osc.stop();ctx.close()}
      return dst.stream
    }
  })
  async function snapshot(name) {
    if(!snapshots)return
    fs.mkdirSync(snapshots,{recursive:true})
    await page.mouse.move(0,0)
    await page.screenshot({path:path.join(snapshots,name+'.png')})
  }
  async function layout([width,height]) {
    await page.setViewportSize({width,height})
    const result=await frame.evaluate(async()=>{
      await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))
      const box=s=>document.querySelector(s).getBoundingClientRect()
      const art=document.querySelector('#sky')
      const pixels=art.getContext('2d').getImageData(0,0,art.width,art.height).data
      const colors=new Set(new Uint32Array(pixels.buffer))
      return {width:document.documentElement.scrollWidth,height:document.documentElement.scrollHeight,
        desk:box('#desk').height,painted:colors.size>48,art:box('#sky').height,
        keys:[...document.querySelectorAll('.key')].every(k=>{
          const b=k.getBoundingClientRect()
          return b.left>=0&&b.right<=innerWidth&&b.height>=44&&b.bottom<=innerHeight&&k.scrollWidth<=k.clientWidth
        })}
    })
    assert.equal(result.width,width)
    assert.equal(result.height,height)
    assert.equal(result.desk,height)
    assert(result.painted&&result.art>=68&&result.keys,JSON.stringify(result))
  }
  for(const size of sizes)await layout(size)
  await snapshot('idle-425')
  assert.deepEqual(await page.evaluate(()=>heights),[])
  await click('mute')
  assert.equal(await frame.evaluate(()=>document.querySelector('audio').volume),0)
  await click('mute')
  await click('trans')
  assert.match(await el('#hint').innerText(),/松开填入/)
  await frame.evaluate(()=>window.denied=true)
  await click('start');await state('error')
  await snapshot('permission')
  await frame.evaluate(()=>window.denied=false)
  await click('retry');await state('record')
  await page.waitForTimeout(460)
  await click('pause');await state('paused')
  await click('cancel');await state('remove');await click('back');await state('paused')
  await click('resume');await state('record');await click('cancel');await click('discard');await state('idle')
  assert.equal(messages.length,0)
  console.log('PASS · responsive layout, mute, denied microphone, retry, pause, keep, resume and discard')
  await frame.evaluate(()=>window.tone=true)
  await click('start');await state('record')
  for(const size of sizes)await layout(size)
  await state('record')
  await frame.waitForFunction(()=>document.querySelector('output').value==='00:02')
  await snapshot('record-425')
  await frame.waitForFunction(()=>document.querySelector('output').value==='00:07',{},{timeout:8500})
  await click('preview');await state('review')
  for(const size of [[687,831],[425,831],[320,750],[820,452],[425,831]]){
    await layout(size)
    await snapshot('review-'+size[0])
  }
  const audio=()=>frame.evaluate(()=>document.querySelector('audio').src)
  const original=await audio()
  assert.match(original,/^blob:/)
  await click('play')
  await frame.waitForFunction(()=>!document.querySelector('audio').paused)
  await click('play')
  await el('#seek').click()
  assert(await frame.evaluate(()=>document.querySelector('audio').currentTime>2))
  await click('again');await state('replace');await click('back')
  assert.equal(await audio(),original)
  await frame.evaluate(()=>window.denied=true)
  await click('again');await click('replace');await state('review')
  assert.equal(await audio(),original)
  await frame.evaluate(()=>window.denied=false)
  failedUpload=true
  await click('send');await state('review')
  assert.equal(await audio(),original)
  assert.equal(messages.length,0)
  failedUpload=false
  await click('send');await state('idle')
  await tail
  assert.equal(messages.length,1)
  const id=messages[0]
  let samples=0
  for(let index=0;index<2;index++){
    const chunk=await call('receive_voice_note',{id,index})
    assert.equal(chunk.content[1].mimeType,'audio/wav')
    const meta=line(chunk)
    assert(meta.transcribe)
    samples+=meta.samples
    assert.equal(meta.status,index?'done':'more')
    if(index)assert.equal(line(await call('acknowledge_voice_note',{id,receipt:meta.receipt})).status,'confirmed')
  }
  assert(samples>=7*24000)
  const text='海边的晚霞。\n听，海浪的声音。'
  assert.equal(line(await call('write_voice_transcript',{id,text})).status,'saved')
  await el('#copy').waitFor()
  await page.waitForTimeout(100)
  assert(await frame.evaluate(()=>document.querySelector('#copy').getBoundingClientRect().bottom<=innerHeight))
  await snapshot('transcript')
  await click('copy')
  assert.equal(await frame.evaluate(()=>window.copied),text)
  console.log('PASS · resize while recording, review, play, seek, preserve take, retry, WAV delivery and transcript')
  await click('trans')
  const hold=async cancel=>{
    const b=await el('#start').boundingBox()
    const x=b.x+b.width/2,y=b.y+b.height/2
    await page.mouse.move(x,y)
    await page.mouse.down()
    await state('record')
    await page.waitForTimeout(630)
    if(cancel)await page.mouse.move(x,y-110,{steps:4})
    await page.mouse.up()
    await state('idle')
  }
  await hold(true)
  assert.equal(messages.length,1)
  await hold(false)
  assert.equal(messages.length,2)
  await el('#desk').focus()
  await page.keyboard.down('Space');await state('record')
  await page.waitForTimeout(670)
  await page.keyboard.up('Space');await state('idle')
  assert.equal(messages.length,3)
  await click('start');await state('record');await page.waitForTimeout(360);await click('stop');await state('idle')
  assert.equal(messages.length,4)
  failedMessage=true
  await click('start');await state('record');await page.waitForTimeout(360);await click('stop')
  await el('#copyId').waitFor()
  await click('copyId')
  assert.match(await frame.evaluate(()=>window.copied),/^请听原声 [0-9a-f]{32}$/)
  assert.equal(messages.length,4)
  await snapshot('manual')
  await page.evaluate(()=>document.querySelector('iframe').contentWindow.postMessage({
    jsonrpc:'2.0',method:'ui/notifications/host-context-changed',params:{containerDimensions:{maxHeight:620}}
  },'*'))
  await page.waitForFunction(()=>heights.length>0)
  await page.waitForTimeout(250)
  assert.deepEqual(await page.evaluate(()=>heights),[620])
  assert.deepEqual(errors,[])
  console.log('PASS · hold and cancel, hold to append, tap to append, Space, fallback copy, bounded height negotiation, no script errors')
}
;(async()=>{
  const browser=await chromium.launch({channel:'chrome',args:['--use-fake-device-for-media-stream','--use-fake-ui-for-media-stream','--mute-audio']})
  const server=spawn('/bin/sh',['./launch.sh'],{cwd:dir,stdio:['pipe','pipe','inherit'],env:{...process.env,NEKO_TEST:'1'}})
  try{await test(browser,server)}
  finally{server.stdin.end();await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
