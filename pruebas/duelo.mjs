// La pelea con la duena de una isla en un navegador de verdad, en vertical y con el dedo puesto en Auto: la isla llega en su paquete, la duena canta y hace sus ataques,
// y desde que se la ve hasta que los ha hecho no se compila nada: preparar la fruta es cosa de la carga y no de la pelea.
// uso: [ISLA=cascabel] [CLASES=4] node pruebas/duelo.mjs [url] [carpeta de capturas]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import zlib from 'node:zlib'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const dir = process.argv[3] || '/tmp/punk-duelo'; fs.mkdirSync(dir, { recursive: true })
if (!url) {
  srv = http.createServer((q, r) => {
    const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html'))
    if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() }
    const zip = /gzip/.test(q.headers['accept-encoding'] || ''), datos = fs.readFileSync(f)      // como GitHub Pages
    r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream', ...(zip ? { 'content-encoding': 'gzip', vary: 'accept-encoding' } : {}) }); r.end(zip ? zlib.gzipSync(datos, { level: 1 }) : datos)
  }).listen(0, '127.0.0.1')
  await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
let fallos = 0; const t0 = Date.now(), van = () => ((Date.now() - t0) / 1000).toFixed(0), espera = ms => new Promise(o => setTimeout(o, ms))
const mira = (que, ok) => { console.log(`${ok ? 'OK    ' : 'FALLO '}${que}   (${van()} s)`); if (!ok) fallos++ }
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
const [w, h] = [296, 640], isla = process.env.ISLA || 'cascabel', clases = +(process.env.CLASES || 4)
const c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), errores = []
p.on('pageerror', e => errores.push(String(e))); p.on('console', m => { if (m.type() === 'error' || /SCRIPT ERROR|USER ERROR/.test(m.text())) errores.push(m.text()) })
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
const est = () => p.evaluate('window.punk && { d: window.punk.duelo, auto: window.punk.auto, isla: window.punk.viaje?.isla, vida: window.punk.vida, reloj: window.punk.reloj }'), foto = n => p.screenshot({ path: `${dir}/${n}.png` })
// ms: de reloj de pared; juego: segundos de los del juego, que con la maquina cargada van hasta ocho veces mas despacio
async function hasta(que, ms, juego = Infinity) {
  const fin = Date.now() + ms; let desde = null
  while (Date.now() < fin) {
    const v = await est(); if (v && que(v)) return v
    desde ??= v?.reloj; if (v && v.reloj - desde > juego) return null
    await espera(300)
  }
  return null
}
await p.goto(`${url}?escala=0.5&isla=${isla}&nivel=${process.env.NIVEL || 14}&sitio=dueno&inmortal=1`, { waitUntil: 'commit', timeout: 90000 })
let v = await hasta(v => v.d?.fase === 'ESPERA' && v.auto, 400000); mira(`en ${v?.isla}, la duena espera en su pista con ${v?.d?.vida} de vida`, v?.isla === isla && v.d.vida > 100)
if (v) {
  await espera(4000); await foto('1_espera'); await p.evaluate('window.que.length = 0')
  await T('touchStart', [1, v.auto[0] * w, v.auto[1] * h]); const antes = (await est())?.reloj; v = await hasta(v => v.d.fase === 'PELEA', 600000, 90); mira(`con el dedo en Auto se va a por ella y empieza, a los ${(((await est())?.reloj ?? 0) - antes).toFixed(0)} s de juego`, !!v)
  let k = 0; const fin = Date.now() + 420000; let u = v
  while (v && Date.now() < fin) {
    u = await est(); if (!u.d || u.d.fase !== 'PELEA') break
    if (k < 8 && Object.keys(u.d.cantados).length > k) { k = Object.keys(u.d.cantados).length; await foto(`2_pelea_${k}`) }
    if (Object.keys(u.d.usadas).length >= clases) break
    await espera(500)
  }
  await foto('3_fin'); await T('touchEnd')
  mira(`canta ${JSON.stringify(u?.d?.cantados)} y hace ${JSON.stringify(u?.d?.usadas)}; le quedan ${u?.d?.vida} de ${u?.d?.de}`, Object.keys(u?.d?.usadas || {}).length >= Math.min(clases, 2) && u.d.vida < u.d.de)
  const que = await p.evaluate('window.que'); mira(`en toda la pelea no se compila nada (${que.length})`, que.length === 0); for (const x of new Set(que)) console.log('    compila:', x)
}
mira(`sin errores en consola ${[...new Set(errores)].slice(0, 3).join(' | ').slice(0, 500)}`, !errores.length)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
