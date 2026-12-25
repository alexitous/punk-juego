// Que en un navegador de verdad se le pueda tumbar: se le deja quieto en la plaza de Albada, los marines lo tumban, cae el telon y despierta en el muelle con toda la
// vida y sin nadie alrededor. No se puede compilar nada ni quedar errores. Y con ?inmortal=1, no cae.
// uso: node pruebas/derrota.mjs [url] [carpeta de capturas]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const dir = process.argv[3] || '/tmp/punk-derrota'; fs.mkdirSync(dir, { recursive: true })
if (!url) {
  srv = http.createServer((q, r) => {
    const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html'))
    if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r)
  }).listen(0, '127.0.0.1')
  await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
let fallos = 0; const t0 = Date.now(), van = () => ((Date.now() - t0) / 1000).toFixed(0), espera = ms => new Promise(o => setTimeout(o, ms))
const mira = (que, ok) => { console.log(`${ok ? 'OK    ' : 'FALLO '}${que}   (${van()} s)`); if (!ok) fallos++ }
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean)] })
const [w, h] = [296, 640], prisa = +(process.env.PRISA || 6)
const c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), errores = []
p.on('pageerror', e => errores.push(String(e))); p.on('console', m => { if (m.type() === 'error' || /SCRIPT ERROR|USER ERROR/.test(m.text())) errores.push(m.text()) })
const bajadas = []; p.on('request', r => { const m = r.url().match(/islas\/(\w+)\.pck/); if (m && m[1] !== 'gente') bajadas.push(m[1]) })
const sueltas = fs.existsSync(path.join(raiz, 'islas/socaire.pck'))
await p.addInitScript(() => {
  const que = window.que = [], fuente = new WeakMap(), G = WebGL2RenderingContext.prototype, pone = G.shaderSource, compila = G.compileShader
  G.shaderSource = function (s, t) { fuente.set(s, t); return pone.call(this, s, t) }
  G.compileShader = function (s) {
    const t = fuente.get(s) || ''
    que.push([...new Set(t.match(/\bm_[a-z_0-9]+/g) || ['(sin variables)'])].slice(0, 7).join(' ') + (/#define USE_INSTANCING/.test(t) ? ' +instancias' : '') + (/#define MODE_RENDER_DEPTH/.test(t) ? ' +sombra' : ''))
    return compila.call(this, s)
  }
})
const s = await c.newCDPSession(p), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
const est = () => p.evaluate('window.punk && window.punk.viaje'), foto = n => p.screenshot({ path: `${dir}/${n}.png` })
const toca = async ([x, y]) => { await T('touchStart', [1, x * w, y * h]); await espera(160); await T('touchEnd'); await espera(500) }
const jug = () => p.evaluate('window.punk')
await p.goto(`${url}?escala=0.5&borra=1`, { waitUntil: 'commit', timeout: 90000 })
await p.waitForFunction('window.punk && window.punk.bots && window.punk.bots.length >= 3', null, { timeout: 400000 })
let e = await jug(); mira(`empieza en pie, con ${e.vida} de vida`, e.vida > 50)
// un toque en el joystick, para que los marines se den por enterados, y ya no toca nada
await T('touchStart', [1, w * .2, h * .84]); await espera(400); await T('touchMove', [1, w * .2, h * .80]); await espera(900); await T('touchEnd')
await p.evaluate('window.que.length = 0'); let peor = 1e9, cayo = null; const t = Date.now()
while (Date.now() - t < 420000) {
  e = await jug(); peor = Math.min(peor, e.vida)
  if (e.vida <= 0 || e.derrotas > 0) { cayo = e; break }
  await espera(250)
}
mira(`lo tumban a los ${((Date.now() - t) / 1000).toFixed(0)} s de reloj (vida ${peor})`, !!cayo); await foto('1_tumbado')
if (cayo) {
  await espera(1200); await foto('2_cae')
  let telon = null; for (let k = 0; k < 200 && !telon; k++) { e = await jug(); if (e.viaje.telon >= 1) telon = e; else await espera(100) }
  mira('cae el telon', !!telon); await foto('3_telon')
  let ya = null; for (let k = 0; k < 300 && !ya; k++) { e = await jug(); if (!e.viaje.ocupado && e.vida > 50) ya = e; else await espera(200) }
  await espera(900); await foto('4_despierta')
  mira(`despierta con ${ya?.vida} de vida, en el muelle y sin enemigos (${ya?.bots.length})`, !!ya && ya.viaje.boton.length === 2 && ya.bots.length === 0)
}
const que = await p.evaluate('window.que'); mira(`en todo eso no se compila nada (${que.length})`, que.length === 0); for (const x of new Set(que)) console.log('    compila:', x)
mira(`sin errores en consola ${[...new Set(errores)].slice(0, 3).join(' | ').slice(0, 400)}`, !errores.length)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
