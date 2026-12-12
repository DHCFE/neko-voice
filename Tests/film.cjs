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
  page.setDefaultTimeout(30000)
  page.on('pageerror', error => errors.push(error.message))
  page.on('response', response => {
    if (response.status() >= 400) errors.push(response.url() + ' ' + response.status())
    responses.push(response.url())
  })
  const movie = page.locator('#movie')
  const checkLanguage = async expected => {
    const stem = 'neko-voice-' + expected
    const file = 'media/' + stem + '.mp4'
    assert.equal(await movie.getAttribute('src'), file)
    assert.equal(await movie.getAttribute('poster'), 'media/' + stem + '.webp')
    assert.equal(await page.getAttribute('#film-download','download'), stem + '.mp4')
    assert.equal(await page.getAttribute('#film-download','href'), file)
    assert.equal(await page.getAttribute('track[kind=captions]','srclang'), expected)
    assert.equal(await page.textContent('.runtime'), '0:30')
  }
  await page.goto(base + '?lang=' + lang + '#film', {waitUntil:'networkidle'})
  await checkLanguage(lang)
  assert(!responses.some(r => r.endsWith('.mp4')), 'Unexpected film download before play')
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
  assert(await movie.evaluate(v => v.videoWidth === 1920 && v.videoHeight === 1080 && Math.abs(v.duration - 30) < 0.1))
  await movie.evaluate(v => {
    for (const track of v.textTracks) track.mode = 'hidden'
    v.playbackRate = 4
  })
  await page.waitForFunction(() => {
    const tracks = Array.from(document.querySelector('#movie').textTracks)
    return tracks.length === 2 && tracks.every(t => t.cues?.length === 13)
  })
  await page.waitForSelector('#start-film:visible')
  assert(await movie.evaluate(v => v.ended))
  await page.click('#start-film')
  await playing()
  await page.click('#film-switch')
  await checkLanguage(other)
  await page.waitForFunction(() => {
    const film = document.querySelector('#movie')
    return film.paused && film.currentTime === 0 && !film.controls
  })
  await page.click('#start-film')
  await playing()
  assert((await movie.evaluate(v => v.currentSrc)).endsWith('neko-voice-' + other + '.mp4'))
  await page.keyboard.press('Escape')
  assert(await movie.evaluate(v => v.paused))
  await page.click('[data-lang=' + lang + ']')
  await checkLanguage(lang)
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
