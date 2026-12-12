'use strict'
;(() => {
  // Amplitude envelopes from the two original Gemini voice takes.
  const levels = {"bright": [5, 10, 12, 21, 19, 19, 18, 21, 22, 15, 6, 5, 3, 3, 3], "hesitant": [20, 21, 20, 19, 15, 13, 9, 7, 5, 3, 3, 4, 5, 7, 14, 18, 22, 20, 13, 6, 3]}
  const samples = [...document.querySelectorAll('.sample')]
  const movie = $('#movie'), cover = $('#start-film'), notice = $('#media-notice')
  const clip = new Audio()
  let active = null, raf = 0

  function alignCaptions() {
    for (const track of movie.textTracks) {
      track.mode = en && track.language === 'en' ? 'showing' : 'disabled'
    }
  }
  alignCaptions()
  new MutationObserver(alignCaptions).observe(document.documentElement, {attributes:true,attributeFilter:['lang']})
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
    for (const height of levels[button.dataset.clip]) {
      const bar = document.createElement('i')
      bar.style.height = height + 'px'
      button.querySelector('.soundprint').append(bar)
    }
    button.onclick = () => {
      notice.textContent = ''
      if (active === button) return silence()
      if (recording()) return
      silence()
      movie.pause()
      if (deck.dataset.state === 'play') stop(false)
      active = button
      button.setAttribute('aria-pressed','true')
      clip.src = 'media/' + button.dataset.clip + '.mp3'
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
    movie.play().catch(error => {
      if (error.name !== 'AbortError') $('#film-error').textContent =
        tr('如果播放失败，请下载短片。','If playback fails, download the film below.')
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
  cover.hidden = false
  movie.controls = false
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
