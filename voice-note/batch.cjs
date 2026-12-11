// Batch the MCP transport only. Retain the existing four-second WAVs,
// per-note receipts, timeouts, local-only storage and single-read fallback.
const PER_NOTE = 30
const MAX_NOTES = 10
const MAX_BLOCKS = 8
const validKey = value => typeof value === 'string' && /^[a-f0-9]{32}$/.test(value)
const collection = values => Array.isArray(values) && values.length > 0 && values.length <= MAX_NOTES
const unique = ids => ids.every(validKey) && new Set(ids).size === ids.length

// Cursor is the position of the next block in the caller's original list.
// Never cache audio between requests. A clipped reply can safely be retried
// in single-block mode from the same cursor, even after a server restart.
async function receive({ids,cursor,limit}, read, reply) {
  if (!collection(ids) || !unique(ids) || !Number.isInteger(cursor) ||
      cursor < 0 || cursor >= ids.length * PER_NOTE ||
      !Number.isInteger(limit) || limit < 1 || limit > MAX_BLOCKS) throw Error('Invalid batch')
  let take = Math.floor(cursor / PER_NOTE), index = cursor % PER_NOTE
  const blocks = [], sizes = [], receipts = [], report = []
  // Fetch the first chunks of short notes concurrently. Keep the cursor
  // sequential so a slow earlier recording can never change output order.
  // No read consumes a note. Single-block retries do not speculate.
  const start=take
  const first = await Promise.all(ids.slice(start,start+Math.min(limit,4))
    .map((id,i)=>read({id,index:i===0?index:0})))
  while (take < ids.length && blocks.length < limit) {
    const id = ids[take]
    const {content} = first[take-start] ?? await read({id,index})
    first[take-start]=undefined
    const m = JSON.parse(content[0].text)
    const b = content[1]
    if (!b) {
      report.push({take:take+1,index,status:m.status})
      take++
      index=0
      continue
    }
    if (b.type!=='audio' || b.mimeType!=='audio/wav' || !Number.isInteger(m.samples) ||
        m.samples < 1 || m.samples > 96000 || b.data.length !== 4*Math.ceil((44+2*m.samples)/3))
      throw Error('Invalid chunk')
    blocks.push(b)
    sizes.push(b.data.length)
    if (m.status==='more' && m.next===index+1 && m.next<PER_NOTE) {
      index++
      continue
    }
    if (m.status!=='done' || !validKey(m.receipt)) throw Error('Invalid final chunk')
    report.push({take:take+1,status:'done',endBlock:blocks.length,transcribe:m.transcribe})
    receipts.push({id,receipt:m.receipt})
    take++
    index=0
  }
  const next = take < ids.length ? take*PER_NOTE+index : null
  return reply({sizes,next,report,receipts},...blocks)
}

async function acknowledge({receipts}, confirm, reply) {
  // Check the entire request before consuming any notes. A wrong receipt
  // cannot clear another note, even when other entries in the batch succeed.
  if (!collection(receipts) || !receipts.every(pair=>validKey(pair?.receipt)) ||
      !unique(receipts.map(pair=>pair.id))) throw Error('Invalid receipts')
  const statuses=[]
  for (let i=0; i<receipts.length; i+=4) {
    const results=await Promise.all(receipts.slice(i,i+4).map(confirm))
    for (const {content} of results) statuses.push(JSON.parse(content[0].text).status)
  }
  return reply({statuses})
}
module.exports={receive,acknowledge}
