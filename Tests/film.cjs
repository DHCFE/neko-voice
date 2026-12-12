// Optional Pages smoke test. Run against a local docs/ server or the deployed site.
// Requires Playwright and Chrome. Never opens a microphone or sends a message.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const base = process.argv[2] || 'http://127.0.0.1:8200/'

async function checkCut(browser, lang) {
  const other = lang === 'zh' ? 'en' : 'zh'
  const page = await browser.newPage({
    locale: lang === 'zh' ? 'en-US' : 'zh-CN',
    reducedMotion: 'reduce',
    viewport: {width: lang === 'en' ? 390 : 1320, height: 820}
  })
  const errors = [], responses = []
  let navigations = 0
  page.on('request', req => { if (req.isNavigationRequest()) navigations++ })
  page.setDefaultTimeout(30000)
  page.on('pageerror', error => errors.push(error.message))
  page.on('response', response => {
    if (response.status() >= 400) errors.push(response.url() + ' ' + response.status())
    responses.push(response.url())
  })
  const movie = page.locator('#movie')
  const checkLanguage = async expected => {
    const stem = 'neko-voice-' + expected
    const file = 'media/' + stem + '.mp4?v=6'
    assert.equal(await movie.getAttribute('src'), file)
    assert.equal(await movie.getAttribute('poster'), 'media/' + stem + '.webp?v=6')
    assert.equal(await page.getAttribute('#film-download','download'), stem + '.mp4')
    assert.equal(await page.getAttribute('#film-download','href'), file)
    assert.equal(await page.getAttribute('track[kind=captions]','srclang'), expected)
    assert.equal(await page.textContent('.runtime'), '0:46')
  }
  await page.goto(base + '?lang=' + lang + '#film', {waitUntil:'networkidle'})
  await checkLanguage(lang)
  const firstHistory = await page.evaluate(() => history.length)
  for (const code of [other, lang]) {
    await page.click('#film-switch')
    await checkLanguage(code)
    assert.equal(new URL(page.url()).hash,'#film')
    assert.equal(new URL(page.url()).searchParams.get('lang'),code)
  }
  assert(!responses.some(r => new URL(r).pathname.endsWith('.mp4')), 'Unexpected film download before play')
  for (const clip of ['bright','hesitant']) {
    await page.click('[data-clip=' + clip + ']')
    await page.waitForSelector('.sample[aria-pressed=true] i.past')
    assert(responses.some(r => r.endsWith(lang + '-' + clip + '.mp3')))
    await page.waitForSelector('.sample[aria-pressed=true]', {state:'hidden'})
    assert.equal(await page.textContent('#media-notice'), '')
  }
  const playing = () => page.waitForFunction(() => {
    const film = document.querySelector('#movie')
    return film.currentTime > 0.15 && !film.paused
  })
  await page.click('#watch')
  await playing()
  assert(await movie.evaluate(v => v.videoWidth === 1920 && v.videoHeight === 1080 && Math.abs(v.duration - 45.7) < 0.1))
  await movie.evaluate(v => {
    for (const track of v.textTracks) track.mode = 'hidden'
    v.playbackRate = 4
  })
  await page.waitForFunction(() => {
    const tracks = Array.from(document.querySelector('#movie').textTracks)
    return tracks.length === 2 && tracks.every(t => t.cues?.length === 16)
  })
  await page.waitForSelector('#start-film:visible')
  assert(await movie.evaluate(v => v.ended))
  await page.click('#start-film')
  await playing()
  await movie.evaluate((v, lang) => {
    v.playbackRate = 1.25
    v.volume = 0.42
    v.muted = true
    ;[...v.textTracks].find(t => t.language === lang).mode = 'showing'
    v.currentTime = 7
  }, lang)
  const settled = () => page.waitForFunction(() => {
    const v = document.querySelector('#movie')
    return v.readyState >= 2 && !v.seeking && !document.querySelector('.projector canvas')
  })
  await settled()
  await page.locator('#film-switch').evaluate(el => el.scrollIntoView({block:'center'}))
  const top = (await movie.boundingBox()).y
  await page.click('#film-switch')
  await checkLanguage(other)
  await settled()
  await playing()
  assert(Math.abs((await movie.boundingBox()).y-top) < 2,'Language change moved player')
  assert(await movie.evaluate((v,lang) => v.currentTime >= 7 && v.currentTime < 15 &&
    v.muted && v.volume === 0.42 && v.playbackRate === 1.25 &&
    [...v.textTracks].some(t => t.language === lang && t.mode === 'showing'), lang))
  assert((await movie.evaluate(v => v.currentSrc)).endsWith('neko-voice-' + other + '.mp4?v=6'))
  await page.keyboard.press('Escape')
  const pausedAt = await movie.evaluate(v => v.currentTime)
  assert(await movie.evaluate(v => v.paused))
  // Several switches before metadata arrives must retain the original seek.
  await page.evaluate(() => {
    for (let i=0; i<3; i++) document.querySelector('#film-switch').click()
  })
  await settled()
  await checkLanguage(lang)
  assert(await movie.evaluate((v, time) => v.paused && v.controls &&
    Math.abs(v.currentTime - time) < .08, pausedAt))
  await page.click('[data-lang=' + other + ']')
  await checkLanguage(other)
  await settled()
  assert(await movie.evaluate((v, time) => v.paused &&
    Math.abs(v.currentTime - time) < .08, pausedAt))
  assert.equal(navigations, 1)
  assert.equal(await page.evaluate(() => history.length),firstHistory)
  // End of the film resets the play button, even after a switch.
  await movie.evaluate(v => {v.currentTime = v.duration - 0.35; return v.play()})
  await page.waitForSelector('#start-film:visible')
  await page.click('#film-switch')
  await checkLanguage(lang)
  await page.waitForFunction(() => {
    const film = document.querySelector('#movie')
    return film.paused && film.currentTime === 0 && !film.controls
  })
  assert.equal(await page.textContent('#film-error'), '')
  assert.deepEqual(errors, [])
  await page.close()
  console.log('PASS · ' + lang + ' samples, film, captions, replay, language switch and download link')
}

async function run() {
  const browser = await chromium.launch({channel:'chrome', args:['--mute-audio']})
  try {
    await Promise.all(['zh', 'en'].map(lang => checkCut(browser, lang)))
  } finally {
    await browser.close()
  }
}
run().catch(error => {console.error(error); process.exitCode = 1})
