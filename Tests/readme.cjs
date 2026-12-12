// Run with node Tests/readme.cjs. Both public entry points must offer the same guides.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

function readGuides(name, defaultLanguage) {
  const text = fs.readFileSync(path.resolve(__dirname, '..', name), 'utf8')
  const [header,...blocks] = text.trim().split(/^<details name="neko-language" lang="/m)
  assert.match(header, /Neko Voice/)
  assert.equal(blocks.length, 2)
  const guides = {}
  for (const block of blocks) {
    const [tag, ...lines] = block.split('\n')
    const language = tag.split('"')[0]
    assert.equal(tag.endsWith(' open>'), language === defaultLanguage)
    const guide = lines.join('\n').trim()
    assert(guide.endsWith('</details>'))
    assert.equal(guide.match(/^https:\/\/github.com\/user-attachments\/assets\//gm)?.length, 1)
    assert.equal(guide.match(/^```text$/gm)?.length, 1)
    assert(!/\]\(README(\.en)?\.md\)/.test(guide), 'Switch in place')
    guides[language] = guide
  }
  assert.deepEqual(Object.keys(guides).sort(), ['en', 'zh-CN'])
  return guides
}

const main = readGuides('README.md','zh-CN')
assert.deepEqual(main, readGuides('README.en.md','en'))
const sections = text => text.match(/^##?# /gm)
assert.deepEqual(sections(main.en), sections(main['zh-CN']))
assert(sections(main.en).length >= 13)
console.log('PASS · Complete matching guides, prompts and videos in both READMEs')
