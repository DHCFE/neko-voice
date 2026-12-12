'use strict'
// A Web Audio toy. No Codex connection, uploads, audio storage or analytics. Only an explicit language choice is saved.
const deck = $('#desk'), play = $('#play'), rec = $('#rec'), next = $('#next')
const slider = $('#seek'), chip = $('#trans'), hint = $('#hint'), keys = [play,rec,next]
const labels = [...document.querySelectorAll('[data-en]')].map(node => [node, node.innerHTML])
let en = false, ctx, take, mic, recorder, source, timer, started = 0, pos = 0, cat = 0, generation = 0
const tr = (cn, eng) => en ? eng : cn
let hintText = ['网页可试录 10 秒，声音只留在当前页面','Try a 10s recording. It stays in this tab.']
const defaultHint = hintText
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
  $('#try').textContent = take ? tr('听听你的声音','Play your take') : tr('按下试听，喵！','Press play!')
  update()
}
function update() {
  const p = state === 'record' ? (performance.now()-started)/1000 : state === 'play' ? pos + (ctx.currentTime-started)*source.playbackRate.value : pos
  const s = Math.max(0, Math.min(10, p))
  $('output').textContent = '00:'+String(Math.floor(s)).padStart(2,'0')
  slider.value = s * 1000 / (state === 'record' ? 10 : take?.duration || 2.6)
}
function setState(value) {state = value; clearInterval(timer); draw(); if (['play','record'].includes(state)) timer = setInterval(update,60)}
function showHint(...pair) {
  hintText = pair
  hint.textContent = tr(...pair)
}
function resetHint() {showHint(...defaultHint)}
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
  } catch {stop();showHint('无法播放，请检查浏览器声音设置','Playback unavailable. Check your browser.')}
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
    showHint('无法试录，请检查麦克风权限。仍可试听猫叫。','Check microphone access. You can still play the cat.')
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
        showHint('录好了。点试听，或打开变声再听一次。','Press play, or switch on Pitch and play again.')
      } catch {fail()}
    }
    r.start()
    started=performance.now()
    setState('record')
    showHint('仅在此页录音，点停止结束，清除可丢弃','Local only. Stop to finish or Clear to discard.')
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
// The clipboard receives the exact text shown in the prompt preview, in the selected language.
const languageKey = 'neko-voice.language'
const copyButton = $('#copy')
let resetTimer, copyVersion = 0
const fields = [...document.querySelectorAll('[data-aria-en],[data-alt-en],[data-href-en]')].map(node => {
  const attribute = node.dataset.ariaEn ? 'aria-label' : node.dataset.altEn ? 'alt' : 'href'
  return [node,attribute,node.getAttribute(attribute),node.dataset.ariaEn || node.dataset.altEn || node.dataset.hrefEn]
})
const pageMeta = [
  ['meta[name="description"]','Let Codex hear your tone and the feeling behind it. Send original audio to your Codex chat on Mac. Copy one prompt to get started.'],
  ['meta[property="og:image"]','https://dhcfe.github.io/neko-voice/cover-en.png?v=6'],
  ['meta[property="og:title"]','Neko Voice · Let Codex hear your tone and the feeling behind it.'],
  ['meta[property="og:description"]','Hold to speak. Release to send your original audio to Codex on Mac.']
].map(([selector,value])=>[$(selector),$(selector).content,value])
const originalTitle = document.title
function initialLanguage() {
  const requested = new URL(location.href).searchParams.get('lang')
  if (['en','zh'].includes(requested)) return requested
  try {
    const saved = localStorage.getItem(languageKey)
    if (['en','zh'].includes(saved)) return saved
  } catch { /* Storage is optional in private browsing. */ }
  return /^zh\b/i.test(navigator.language) ? 'zh' : 'en'
}
function copyState(mode='ready') {
  copyButton.dataset.state = mode
  $('#copy-label').textContent = mode === 'done' ? tr('已复制','Copied') : tr('复制安装提示词','Copy prompt')
  $('#copy-status').textContent = mode === 'done'
    ? tr('粘贴到 Codex 或 ChatGPT 对话中','Paste into Codex or ChatGPT')
    : mode === 'manual' ? tr('请手动复制已选中的提示词','Copy the selected prompt manually') : ''
}
// When the program notes reflow on a narrow screen, keep the image in place.
function setLanguage(language,remember=false,anchor=null) {
  const top = anchor?.getBoundingClientRect().top
  const changed = en !== (language === 'en')
  en = language === 'en'
  document.documentElement.lang = en ? 'en' : 'zh-CN'
  document.title = tr(originalTitle,'Neko Voice · Let Codex hear your tone and the feeling behind it.')
  pageMeta.forEach(([node,cn,english]) => node.content = tr(cn,english))
  labels.forEach(([node,original]) => {
    if (en) node.textContent = node.dataset.en
    else node.innerHTML = original
  })
  fields.forEach(([node,attribute,cn,english])=>node.setAttribute(attribute,tr(cn,english)))
  document.querySelectorAll('[data-lang]').forEach(button=>{
    button.setAttribute('aria-pressed',String(button.dataset.lang===language))
  })
  if (remember) {
    $('#media-notice').textContent = ''
    $('#film-error').textContent = ''
    try {localStorage.setItem(languageKey,language)} catch {}
    const url = new URL(location.href)
    url.searchParams.set('lang',language)
    try {history.replaceState(history.state,'',url)} catch {}
  }
  copyVersion++
  clearTimeout(resetTimer)
  copyState()
  hint.textContent = tr(...hintText)
  draw()
  if (!remember || !changed) return
  if (anchor) {
    const delta = anchor.getBoundingClientRect().top - top
    if (delta) window.scrollBy({top:delta, behavior:'instant'})
  }
  if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
    const sections = anchor ? ['.program','figcaption'] : ['.intro']
    for (const selector of sections) {
      $(selector).animate?.([{opacity:.65},{opacity:1}],{duration:160,easing:'ease-out'})
    }
  }
}
document.querySelectorAll('[data-lang]').forEach(button => {
  button.onclick = () => setLanguage(button.dataset.lang,true)
})
copyButton.onclick = async () => {
  const prompt = $('#prompt')
  const text = prompt.textContent
  const version = ++copyVersion
  clearTimeout(resetTimer)
  try {
    await navigator.clipboard.writeText(text)
    if (version !== copyVersion) return
    copyState('done')
    resetTimer = setTimeout(()=>copyState(),4000)
  } catch {
    if (version !== copyVersion) return
    $('#preview').open = true
    prompt.scrollIntoView({block:"nearest"})
    const selection = window.getSelection()
    if (selection) selection.selectAllChildren(prompt)
    copyState('manual')
  }
}
setLanguage(initialLanguage())
