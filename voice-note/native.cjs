// Local only. Never put a voice payload on stdout, in the clipboard or in a file.
const net = require('node:net')
const fs = require('node:fs')
const key = /^[a-f0-9]{32}$/
const chunkSize = 4 * 48000
const fail = status => Object.assign(new Error(status), {status})
const dir = '/tmp/neko-voice-' + process.getuid() + (process.env.NEKO_TEST === '1' ? '-test' : '')
const socket = dir + '/voice.sock'

async function exchange(request, limit, timeout=2000) {
  let folder, file
  try {
    folder = fs.lstatSync(dir)
    file = fs.lstatSync(socket)
  } catch (e) {
    throw fail(e.code === 'ENOENT' ? 'helper_offline' : 'access_denied')
  }
  if (!folder.isDirectory() || !file.isSocket() ||
      [folder, file].some(f => f.uid !== process.getuid() || (f.mode & 0o077))) throw fail('access_denied')
  return new Promise((resolve, reject) => {
    const client = net.createConnection(socket)
    const buffers = []
    let size = 0
    client.setTimeout(timeout, () => client.destroy(fail('timeout')))
    client.once('connect', () => client.write(request))
    client.on('data', data => {
      size += data.length
      if (size > limit) return client.destroy(fail('invalid_audio'))
      buffers.push(data)
    })
    client.on('error', e => reject(e.status ? e : fail(
      ['ECONNREFUSED','ENOENT'].includes(e.code) ? 'helper_offline' :
      ['EPERM','EACCES'].includes(e.code) ? 'access_denied' : 'interrupted')))
    client.on('end', () => resolve(Buffer.concat(buffers)))
    client.on('close', () => reject(fail('interrupted')))
  })
}

function valid(b) {
  return b.length >= 46 && b.length % 2 === 0 && b.toString('ascii',0,4) === 'RIFF' &&
    b.readUInt32LE(4) === b.length-8 && b.toString('ascii',8,16) === 'WAVEfmt ' &&
    b.readUInt16LE(20) === 1 && b.readUInt16LE(22) === 1 && b.readUInt32LE(24) === 24000 &&
    b.readUInt16LE(34) === 16 && b.toString('ascii',36,40) === 'data' && b.readUInt32LE(40) === b.length-44
}
async function probe() {
  const buf = await exchange('P',1024)
  try {
    const info = JSON.parse(buf)
    if (info.protocol === 2) return info
  } catch {}
  throw fail('update_helper')
}
async function read(id,index) {
  if (!key.test(id) || !Number.isInteger(index) || index < 0 || index >= 30) throw fail('invalid_request')
  const request = Buffer.concat([Buffer.from('R'+id), Buffer.from([index])])
  for (let attempt = 0; attempt < 2; attempt++) {
    try {
      const buf = await exchange(request,chunkSize+44+33)
      if (!buf.length) throw fail('update_helper')
      const code = buf.toString('ascii',0,1)
      if (code === 'E') throw fail('unavailable')
      if (code === 'I') throw fail('invalid_index')
      const done = code === 'D'
      const receipt = done ? buf.toString('ascii',1,33) : undefined
      const wav = buf.subarray(done ? 33 : 1)
      if (!valid(wav) || (done ? !key.test(receipt) : (code !== 'M' || wav.length !== chunkSize+44)))
        throw fail('invalid_audio')
      return {wav,receipt,done}
    } catch(e) {
      if (attempt || !['invalid_audio','interrupted','timeout'].includes(e.status)) throw e
    }
  }
}
async function confirm(id,receipt) {
  if (!key.test(id) || !key.test(receipt)) throw fail('invalid_request')
  return (await exchange('A'+id+receipt,1)).toString() === 'K'
}

// For conversations that still have the old panel-only tools loaded.
// The host passes an audio emitter. No shell or text output is involved.
async function listen(id,emit) {
  if (typeof emit !== 'function') throw fail('no_audio_output')
  let samples=0
  for (let i=0;i<30;i++) {
    const {wav,receipt,done}=await read(id,i)
    await emit('data:audio/wav;base64,'+wav.toString('base64'))
    samples+=(wav.length-44)/2
    if (done) return {samples,receipt}
  }
  throw fail('invalid_audio')
}
async function panel(op,id='') {
  if (op==='B' ? id!=='' : !['J','Z'].includes(op)||!key.test(id)) throw fail('invalid_request')
  const result=(await exchange(op+id,32,10000)).toString('ascii')
  if (op==='B' ? !key.test(result) : result!=='K') throw fail('draft_unavailable')
  return result
}
module.exports={read,confirm,listen,probe,valid,panel}
