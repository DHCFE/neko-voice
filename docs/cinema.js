'use strict'
;(() => {
  // RMS envelopes of the two voice-only takes in each cut.
  const levels = {
    zh: {bright:[21, 21, 20, 22, 22, 14, 13, 12, 9, 13, 14, 16, 13, 18, 16, 7], hesitant:[19, 19, 3, 14, 9, 17, 22, 20, 19, 18, 16, 14, 17, 16, 11, 3, 3, 7, 15, 16, 20, 22, 16]},
    en: {bright:[16, 13, 15, 15, 17, 15, 17, 16, 11, 19, 22, 17, 12, 10, 6, 7], hesitant:[20, 16, 16, 22, 3, 17, 20, 13, 20, 14, 15, 14, 14, 10, 3, 3, 3, 17, 16, 15, 19, 15, 7]}
  }
  const samples = [...document.querySelectorAll('.sample')]
  const movie = $('#movie'), cover = $('#start-film'), notice = $('#media-notice')
  const clip = new Audio()
  let active = null, raf = 0

  // The two cuts share a timeline. Freeze the last frame over the same native
  // player while it seeks. A second toggle can reuse the as-yet unrestored time.
  let language, pending
  const frame = document.createElement('canvas')
  frame.setAttribute('aria-hidden','true')
  function rememberPosition() {
    if (pending) return pending
    if (movie.readyState >= HTMLMediaElement.HAVE_CURRENT_DATA) {
      frame.width = movie.videoWidth
      frame.height = movie.videoHeight
      frame.getContext('2d')?.drawImage(movie,0,0)
      movie.after(frame)
    }
    return {
      time:movie.currentTime, rate:movie.playbackRate,
      captions:[...movie.textTracks].find(track => track.mode === 'showing')?.language
    }
  }
  function releaseFrame() {
    pending = null
    frame.remove()
    frame.width = frame.height = 0
  }
  movie.addEventListener('loadedmetadata', () => {
    if (!pending) return
    movie.currentTime = Math.min(pending.time, movie.duration)
    movie.playbackRate = pending.rate
    for (const track of movie.textTracks) {
      track.mode = track.language === pending.captions ? 'showing' : 'disabled'
    }
  })
  movie.addEventListener('loadeddata', () => {
    if (pending && !movie.seeking) releaseFrame()
  })
  movie.addEventListener('seeked', releaseFrame)
  function filmError() {
    releaseFrame()
    cover.hidden = false
    movie.controls = false
    $('#film-error').textContent = tr('如果播放失败，请下载短片。','If playback fails, download the film below.')
  }
  movie.addEventListener('error',filmError)
  function selectFilm() {
    const next = en ? 'en' : 'zh'
    if (next === language) return
    const started = !!language && cover.hidden && !movie.ended
    const resume = started && !movie.paused
    if (started) pending = rememberPosition()
    language = next
    pauseMedia()
    const stem = 'neko-voice-' + language
    const file = 'media/' + stem
    const src = file + '.mp4?v=6'
    for (const track of movie.querySelectorAll('track')) {
      track.kind = track.srclang === language ? 'captions' : 'subtitles'
    }
    if (movie.getAttribute('src') !== src) {
      movie.preload = started ? 'auto' : 'none'
      movie.poster = file + '.webp?v=6'
      movie.src = src
      // Leave unopened cuts poster-only. A paused player still needs a frame.
      if (resume) startPlayback()
      else if (started) movie.load()
    }
    const download = $('#film-download')
    download.href = src
    download.download = stem + '.mp4'
    cover.hidden = started
    movie.controls = started
    for (const button of samples) {
      const bars = levels[language][button.dataset.clip].map(height => {
        const bar = document.createElement('i')
        bar.style.height = height + 'px'
        return bar
      })
      button.querySelector('.soundprint').replaceChildren(...bars)
    }
  }
  selectFilm()
  new MutationObserver(selectFilm).observe(document.documentElement, {attributes:true,attributeFilter:['lang']})
  $('#film-switch').onclick = () => {
    setLanguage(en ? 'zh' : 'en', true, movie)
  }
  function recording() { return ['request','record','decode'].includes(deck.dataset.state) }

  function silence() {
    cancelAnimationFrame(raf)
    clip.pause()
    active?.setAttribute('aria-pressed','false')
    active = null
  }
  function progress() {
    if (!active) return
    const bars = active.querySelectorAll('i')
    const fraction = clip.currentTime / clip.duration || 0
    bars.forEach((bar, i) => bar.classList.toggle('past', i < fraction * bars.length))
    raf = requestAnimationFrame(progress)
  }
  clip.onended = silence
  function clipError() {
    silence()
    notice.textContent = tr('播放失败，点一下再试。','Couldn’t play the clip. Try again.')
  }
  for (const button of samples) {
    button.onclick = () => {
      notice.textContent = ''
      if (active === button) return silence()
      if (recording()) return
      silence()
      movie.pause()
      if (deck.dataset.state === 'play') stop(false)
      active = button
      button.setAttribute('aria-pressed','true')
      clip.src = 'media/' + language + '-' + button.dataset.clip + '.mp3'
      clip.play().catch(error => { if (error.name !== 'AbortError' && active === button) clipError() })
      progress()
    }
  }

  const warn = () => notice.textContent = tr('请先结束试录。','Finish the demo recording first.')
  function focusFilm() {
    silence()
    if (deck.dataset.state === 'play') stop(false)
    notice.textContent = ''
  }
  function playFilm() {
    if (recording()) return warn()
    focusFilm()
    cover.hidden = true
    movie.controls = true
    movie.focus({preventScroll:true})
    startPlayback()
  }
  function startPlayback() {
    movie.play().catch(error => {
      if (error.name !== 'AbortError') filmError()
    })
  }
  $('#watch').onclick = e => {
    if (e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return
    e.preventDefault()
    if (recording()) return warn()
    if (location.hash !== '#film') history.pushState(null,'','#film')
    $('#film').scrollIntoView({block:'center'})
    playFilm()
  }
  cover.onclick = playFilm
  movie.addEventListener('play', () => {
    if (recording()) return movie.pause()
    focusFilm()
    $('#film-error').textContent = ''
    cover.hidden = true
    movie.controls = true
  })
  movie.addEventListener('ended', () => {
    movie.controls = false
    cover.hidden = false
  })
  function pauseMedia() {
    silence()
    movie.pause()
  }
  new MutationObserver(() => {
    const busy = recording()
    samples.forEach(button => button.disabled = busy)
    cover.disabled = busy
    if (busy || deck.dataset.state === 'play') pauseMedia()
    else notice.textContent = ''
  }).observe(deck,{attributes:true,attributeFilter:['data-state']})
  document.addEventListener('visibilitychange',()=>{if(document.hidden) pauseMedia()})
  document.addEventListener('keydown', e=>{if(e.key==='Escape') pauseMedia()})
  window.addEventListener('pagehide',pauseMedia)
})()
