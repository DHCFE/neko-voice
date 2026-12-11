'use strict'
// A Web Audio toy. No Codex connection, uploads, persistent storage or analytics.
const deck = $('#desk'), play = $('#play'), rec = $('#rec'), next = $('#next')
const slider = $('#seek'), chip = $('#trans'), hint = $('#hint'), keys = [play,rec,next]
const labels = [...document.querySelectorAll('[data-en]')].map(node => [node, node.innerHTML])
let en = false, ctx, take, mic, recorder, source, timer, started = 0, pos = 0, cat = 0, generation = 0
const tr = (cn, eng) => en ? eng : cn
const cats = [['猫咪示范','Demo cat'], ['小橘','Ginger'], ['大福','Mochi']]
keys.forEach((key,i) => {
  const x = (i - 1) * 2.88, shade = new Image()
  shade.src = 'pressed.webp'
  shade.alt = ''
  shade.className = 'shade'
  const points = [[-1.43,1.05],[1.43,1.05],[1.43,-1.2],[-1.43,-1.2]].map(([a,b]) => project(x+a,-5.24+b,2.2))
  shade.style.clipPath = 'polygon(' + points.map(([a,b]) => a+'% '+b/1.4+'%').join(',') + ')'
  $('#shades').append(shade)
  key.onpointerdown = () => { if (!key.disabled) shade.classList.add('down') }
  for(const type of ['pointercancel','pointerup','blur']) window.addEventListener(type, () => shade.classList.toggle('down', key.classList.contains('down')))
  key.shade = shade
})
function draw() {
  const busy = ['request','record','decode'].includes(state)
  deck.dataset.state = state
  deck.classList.toggle('playing',state === 'play')
  play.disabled = next.disabled = chip.disabled = busy
  rec.disabled = state === 'decode'
  play.textContent = state === 'play' ? tr('Ⅱ 暂停','Ⅱ Pause') : tr('▶ 试听','▶ Play')
  rec.textContent = busy ? tr('■ 停止','■ Stop') : tr('● 录音','● Rec')
  next.textContent = take ? tr('猫咪','Cats') : tr('换一只','Next')
  $('#cancel').disabled = !take && state === 'idle' && !pos
  slider.disabled = busy
  keys.forEach(k => {
    const down = (k === rec && busy) || (k === play && state === 'play')
    k.classList.toggle('down',down)
    k.shade.classList.toggle('down',down)
  })
  const text = {record:tr('正在录音','Recording'),play:tr('正在播放','Playing'),request:tr('等待授权','Allow mic'),decode:tr('处理中','Loading'),paused:tr('暂停','Paused')}
  $('#status').textContent = text[state] || (take ? tr('你的录音','Your take') : tr(...cats[cat]))
  $('#try').textContent = take ? tr('听听你的声音','Play your take') : tr('按下试听，喵！','Press play. Meow!')
  update()
}
function update() {
  const p = state === 'record' ? (performance.now()-started)/1000 : state === 'play' ? pos + (ctx.currentTime-started)*source.playbackRate.value : pos
  const s = Math.max(0, Math.min(10, p))
  $('output').textContent = '00:'+String(Math.floor(s)).padStart(2,'0')
  slider.value = s * 1000 / (state === 'record' ? 10 : take?.duration || 2.6)
}
function setState(value) {state = value; clearInterval(timer); draw(); if (['play','record'].includes(state)) timer = setInterval(update,60)}
function resetHint() { hint.textContent = tr('网页可试录 10 秒，声音只留在当前页面','Try a 10s recording. It stays in this tab.') }
function stop(reset=true) {
  generation++
  if(source) {
    if(!reset) pos += (ctx.currentTime - started)*source.playbackRate.value
    source.onended = null
    source.stop()
    source = null
  }
  if(reset) pos=0
  if(recorder && recorder.state !== 'inactive') recorder.stop()
  mic?.getTracks().forEach(t => t.stop())
  mic = recorder = null
  setState(reset ? 'idle':'paused')
  resetHint()
}
function audio() {
  ctx ||= new AudioContext()
  return ctx.resume()
}
function meow() {
  const sr = ctx.sampleRate, buf = ctx.createBuffer(1, sr*2.6, sr), samples = buf.getChannelData(0)
  for(const [at, dur, pitch] of [[0,.85,1],[1.15,1.12,.76]]) {
    let phase=0
    for(let i=0;i<sr*dur;i++) {
      const t = i / sr, u = t / dur
      const freq = [520,700,350][cat]*pitch*(.75+.41*Math.sin(3.7*u)+.024*Math.sin(t*43))
      phase += freq*2*Math.PI/sr
      samples[Math.round(at*sr)+i] = .21*Math.pow(Math.sin(Math.PI*u),.68) *
        (Math.sin(phase)+.42*Math.sin(2*phase)+.15*Math.sin(3*phase)+.07*Math.sin(5*phase))
    }
  }
  return buf
}
async function listen() {
  if(play.disabled) return
  if(source) return stop(false)
  const id = ++generation
  try {
    await audio()
    if(id!==generation) return
    source=ctx.createBufferSource()
    source.buffer=take || meow()
    if(pos>=source.buffer.duration-.01) pos=0
    source.playbackRate.value=chip.checked ? 1.53 : 1
    source.connect(ctx.destination)
    source.onended=() => {if(id===generation) {source=null;pos=0;setState('idle');success=performance.now()+1000}}
    started = ctx.currentTime
    source.start(0,pos)
    setState('play')
  } catch {stop();hint.textContent=tr('无法播放，请检查浏览器声音设置','Playback unavailable. Check your browser.')}
}
async function record() {
  if(state==='request') return stop()
  if(state==='record') {if(recorder.state==='recording') recorder.stop();return}
  if(state==='decode') return
  stop()
  const id = generation
  setState('request')
  function fail() {
    if(id!==generation) return
    stop()
    hint.textContent = tr('无法试录，请检查麦克风权限。仍可试听猫叫。','Check microphone access. You can still play the cat.')
  }
  try {
    await audio()
    if(id!==generation) return
    const stream = await navigator.mediaDevices.getUserMedia({audio:true})
    if(id!==generation){stream.getTracks().forEach(t=>t.stop());return}
    mic = stream
    const chunks=[], r = recorder = new MediaRecorder(stream)
    r.ondataavailable = e => chunks.push(e.data)
    r.onerror = fail
    r.onstop = async () => {
      stream.getTracks().forEach(t => t.stop())
      if(id !== generation) return
      mic = recorder = null
      setState('decode')
      try {
        const result = await ctx.decodeAudioData(await new Blob(chunks).arrayBuffer())
        if(id!==generation) return
        take = result
        setState('idle')
        hint.textContent=tr('录好了。点试听，或打开变声再听一次。','Press play, or switch on CHIP and play again.')
      } catch {fail()}
    }
    r.start()
    started=performance.now()
    setState('record')
    hint.textContent=tr('仅在此页录音，点停止结束，清除可丢弃','Local only. Stop to finish or CLR to discard.')
    setTimeout(()=>{if(id===generation && r.state==='recording') r.stop()},10000)
  } catch {fail()}
}
play.onclick = $('#try').onclick = listen
rec.onclick = record
$('#cancel').onclick = () => {take=null;stop()}
next.onclick = () => {stop();cat=take?0:(cat+1)%cats.length;take=null;draw();listen()}
chip.onchange = () => {if(source){stop(false);listen()}}
slider.oninput = () => {
  const fraction = slider.value / 1000, resume = !!source
  if(resume) stop()
  pos = fraction*(take?.duration || 2.6)
  setState('paused')
  if(resume) listen()
}
document.addEventListener('visibilitychange',()=>{if(document.hidden && state !== 'idle')stop()})
window.addEventListener('pagehide',()=>{take=null;stop()})
document.addEventListener('keydown', e=>{if(e.key==='Escape')stop()})
$('#lang').onclick = () => {
  en = !en
  document.documentElement.lang=en?'en':'zh-CN'
  $('#lang').textContent=en?'中文':'EN'
  labels.forEach(([node,original])=>{if(en) node.textContent=node.dataset.en;else node.innerHTML=original})
  draw()
}
$('#copy').onclick=async function(){
  const str=$('#prompt').textContent
  try{await navigator.clipboard.writeText(str);this.textContent=tr('已复制','Copied')}
  catch{getSelection().selectAllChildren($('#prompt'));this.textContent=tr('请手动复制','Select and copy')}
  setTimeout(()=>this.textContent=tr('复制安装指令','Copy instructions'),2000)
}
draw()
