// Makes index.programs.gz beside a finished browser build: the list of every drawing program (shader) that the game
// uses, so that the page (web/page.html) can make them ready while the game is still on its way. Without the list
// the first start takes a minute longer, and new places stutter the first time.
//
// Run it after every --export-release "Web", before publishing (Node 22 or newer, and Edge or Chrome; Windows):
//   node web/programs.mjs build/web            plays through all the places below in a browser nobody sees
//   node web/programs.mjs build/web --only=2   only the first two of them (to try something quickly)
//   node web/programs.mjs build/web --keep     adds to the list that is there instead of making a new one
import http from 'node:http'
import fs from 'node:fs'
import path from 'node:path'
import os from 'node:os'
import zlib from 'node:zlib'
import { spawn } from 'node:child_process'

// What to play: the words for scripts/dev.gd, then how many seconds to look. The first one is what everybody sees first,
// and its programs are made ready first, as many at a time as the computer can.
const PLACES = [
  ['--title', 6],
  ['', 6], // (the village, where a new game begins)
  ['--inside', 6],
  ['--at=pond --give=rod --fish', 8],
  ['--at=campfire', 6],
  ['--title=make --steps=wait:20', 5], // (where the hero is made)
  ...['kiosk', 'goods', 'clothes'].map(n => [`--shop=${n}`, 4]),
  ['--at=playground:0,8 --look=-34.5,-3', 5],
  ['--at=park:0,6 --look=27,-38', 5],
  ['--at=spruces:0,5 --look=-3,-60', 5],
  ['--at=birches:-4,3 --look=60,-30', 5],
  ['--at=magic:3,3 --look=-52,-50', 5],
  ['--at=meadow:0,-4 --look=-6,46', 5],
  ['--at=farm:5,-5 --look=-46,56', 5],
  ['--at=16.4,35.6 --look=24,42', 5], // (the beach)
  ['--at=camp:0,3 --look=51,38', 5],
  ['--at=-45,-2.2 --look=-52,-4', 5], // (the captain's ship)
  ['--at=nighttown', 6],
  ['--at=nightstation', 5],
  ...[2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13].map(n => [`--planet=${n}`, 5]),
  ['--planet=12 --stage=naapurit:meteors', 6],
  ['--planet=12 --stage=naapurit:fly,4', 6], // (in space with the jetpack)
  ['--planet=2 --near --stage=piilo:s2.1/3.3,0.4,-1.9/-3,0,1', 6], // (the shop Piilo, a garment in her hand)
]

const folder = path.resolve(process.argv[2] || 'build/web')
const only = Number((process.argv.find(a => a.startsWith('--only=')) || '--only=99').slice(7))
const keep = process.argv.includes('--keep')
const target = path.join(folder, 'index.programs.gz')
const BROWSERS = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe']
const sleep = ms => new Promise(r => setTimeout(r, ms))

// Runs inside the page before anything else: remembers every program with its two texts.
const LISTEN = `(() => {
  const P = WebGL2RenderingContext.prototype, words = new WeakMap(), kind = new WeakMap(), halves = new WeakMap(), back = new WeakMap()
  window.__programs = []
  const wrap = (name, f) => { const real = P[name]; P[name] = function (...a) { return f.call(this, real, a) } }
  wrap('createShader', function (real, a) { const s = real.apply(this, a); kind.set(s, a[0]); return s })
  wrap('shaderSource', function (real, a) { words.set(a[0], a[1]); return real.apply(this, a) })
  wrap('attachShader', function (real, a) { halves.set(a[0], [...(halves.get(a[0]) || []), a[1]]); return real.apply(this, a) })
  wrap('transformFeedbackVaryings', function (real, a) { back.set(a[0], [a[1], a[2]]); return real.apply(this, a) })
  wrap('linkProgram', function (real, a) {
    const of = k => words.get((halves.get(a[0]) || []).find(s => kind.get(s) === k))
    window.__programs.push([of(this.VERTEX_SHADER), of(this.FRAGMENT_SHADER), back.get(a[0])])
    return real.apply(this, a)
  })
  const get = HTMLCanvasElement.prototype.getContext
  HTMLCanvasElement.prototype.getContext = function (k, a) {
    const c = get.call(this, k, a)
    if (k === 'webgl2' && this.id === 'canvas' && a && c) window.__context = [a, c.getParameter(c.MAX_UNIFORM_BLOCK_SIZE)]
    return c
  }
})()`

const AT_ONCE = Math.max(1, Math.min(6, Math.floor(os.cpus().length / 2) - 1)) // so many browsers side by side
const kinds = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
const server = http.createServer((ask, answer) => {
  const url = new URL(ask.url, 'http://x'), name = decodeURIComponent(url.pathname)
  const words = ['--', '--nosave', ...(url.searchParams.get('place') || '').split(' ').filter(Boolean)] // (what the game is told)
  const file = path.join(folder, name === '/' ? 'index.html' : path.normalize(name))
  // The page must ask for everything itself this time: it gets no list.
  if (!file.startsWith(folder) || file === target || !fs.existsSync(file)) { answer.writeHead(404); return answer.end() }
  let data = fs.readFileSync(file)
  if (file.endsWith('index.html')) data = Buffer.from(data.toString('utf8').replace(/"args":\s*\[[^\]]*\]/, '"args":' + JSON.stringify(words)))
  answer.writeHead(200, { 'Content-Type': kinds[path.extname(file)] || 'application/octet-stream', 'Content-Length': data.length })
  answer.end(data)
})
await new Promise(r => server.listen(0, '127.0.0.1', r))
const home = `http://127.0.0.1:${server.address().port}/`

async function play(place, seconds) {
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'programs-'))
  const browser = spawn(BROWSERS.find(b => fs.existsSync(b)), ['--headless=new', '--use-angle=d3d11', '--remote-debugging-port=0',
    `--user-data-dir=${profile}`, '--window-size=1280,720', '--no-first-run', '--mute-audio', '--disable-extensions', '--ignore-gpu-blocklist', 'about:blank'], { stdio: 'ignore' })
  let port = 0
  while (!port) { await sleep(150); try { port = Number(fs.readFileSync(path.join(profile, 'DevToolsActivePort'), 'utf8').split('\n')[0]) } catch {} }
  const page = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find(t => t.type === 'page')
  const line = new WebSocket(page.webSocketDebuggerUrl)
  await new Promise(r => { line.onopen = r })
  const waiting = new Map()
  line.onmessage = e => { const m = JSON.parse(e.data); if (waiting.has(m.id)) { waiting.get(m.id)(m.result); waiting.delete(m.id) } }
  let id = 0
  const send = (method, params = {}) => new Promise(r => { waiting.set(++id, r); line.send(JSON.stringify({ id, method, params })) })
  const ask = async expression => (await send('Runtime.evaluate', { expression, returnByValue: true }))?.result?.value
  await send('Page.enable')
  await send('Page.addScriptToEvaluateOnNewDocument', { source: LISTEN })
  await send('Emulation.setFocusEmulationEnabled', { enabled: true })
  await send('Page.navigate', { url: home + '?place=' + encodeURIComponent(place) })
  for (let i = 0; i < 400 && !await ask(`!!document.getElementById('play') && !document.getElementById('play').disabled`); i++) await sleep(150)
  await ask(`document.getElementById('play').click()`)
  for (let i = 0; i < 2400 && !await ask(`document.getElementById('cover').hidden`); i++) await sleep(250)
  await sleep(seconds * 1000)
  const found = JSON.parse(await ask('JSON.stringify([window.__context, window.__programs])') || '[null,[]]')
  await send('Browser.close').catch(() => {})
  await sleep(500)
  try { browser.kill() } catch {}
  try { fs.rmSync(profile, { recursive: true, force: true }) } catch {}
  return found
}

// The same short name for a long text as in page.html (cyrb53).
function sign(text) {
  let a = 0xdeadbeef, b = 0x41c6ce57
  for (let i = 0; i < text.length; i++) {
    const c = text.charCodeAt(i)
    a = Math.imul(a ^ c, 2654435761)
    b = Math.imul(b ^ c, 1597334677)
  }
  a = Math.imul(a ^ (a >>> 16), 2246822507) ^ Math.imul(b ^ (b >>> 13), 3266489909)
  b = Math.imul(b ^ (b >>> 16), 2246822507) ^ Math.imul(a ^ (a >>> 13), 3266489909)
  return (4294967296 * (2097151 & b) + (a >>> 0)).toString(36)
}

// The texts are almost the same: every line is written once, and a text is runs of lines: [name, from, how many, from, ...].
const lines = new Map(), texts = new Map(), programs = new Map()
const all = { context: null, block: 0, first: 0, lines: [], texts: [], programs: [] }
function put(text) {
  if (!texts.has(text)) {
    const runs = [sign(text)]
    for (const l of text.split('\n')) {
      if (!lines.has(l)) { lines.set(l, all.lines.length); all.lines.push(l) }
      const n = lines.get(l), end = runs.length
      if (end > 1 && runs[end - 2] + runs[end - 1] === n) runs[end - 1]++
      else runs.push(n, 1)
    }
    texts.set(text, all.texts.length)
    all.texts.push(runs)
  }
  return texts.get(text)
}
function add(v, f, back) {
  if (!v || !f || !v.startsWith('#version 300')) return // (two tiny programs of the browser's side)
  const key = v + '\u0000' + f
  if (programs.has(key)) return
  programs.set(key, true)
  all.programs.push(back ? [put(v), put(f), back] : [put(v), put(f)])
}

if (keep && fs.existsSync(target)) {
  const old = JSON.parse(zlib.gunzipSync(fs.readFileSync(target)))
  const text = runs => { const out = []; for (let i = 1; i < runs.length; i += 2) for (let k = 0; k < runs[i + 1]; k++) out.push(old.lines[runs[i] + k]); return out.join('\n') }
  for (const [v, f, back] of old.programs) add(text(old.texts[v]), text(old.texts[f]), back)
  Object.assign(all, { context: old.context, block: old.block, first: old.first })
}
const jobs = PLACES.slice(0, only), results = []
let next = 0
// (A browser that has crashed never answers: then the place is tried once more.)
const limited = job => Promise.race([play(...job).catch(() => null), sleep(420000).then(() => null)])
const worker = async () => { while (next < jobs.length) { const n = next++; results[n] = await limited(jobs[n]) || await limited(jobs[n]) || [null, []]; console.log(`(${jobs[n][0] || 'village'} played)`) } }
await Promise.all(Array.from({ length: AT_ONCE }, worker))
for (const [n, [place]] of jobs.entries()) {
  const [context, found] = results[n]
  if (!context) { console.log(`${place || 'village'}: the game did not start`); process.exitCode = 1; continue }
  const before = all.programs.length
  for (const it of found) add(...it)
  if (!all.context) {
    const { alpha, depth, stencil, antialias, premultipliedAlpha, preserveDrawingBuffer, powerPreference, failIfMajorPerformanceCaveat } = context[0]
    all.context = { alpha, depth, stencil, antialias, premultipliedAlpha, preserveDrawingBuffer, powerPreference, failIfMajorPerformanceCaveat }
    all.block = context[1]
  }
  if (place === PLACES[0][0] || place === PLACES[1][0]) all.first = all.programs.length
  console.log(`${place || 'village'}: ${found.length} programs, ${all.programs.length - before} of them new`)
}
fs.writeFileSync(target, zlib.gzipSync(Buffer.from(JSON.stringify(all)), { level: 9 }))
console.log(`${path.relative('.', target)}: ${all.programs.length} programs, ${Math.round(fs.statSync(target).size / 1024)} KB`)
server.close()
setTimeout(() => process.exit(), 200)
