// Albada a golpes, en un navegador de verdad, en vertical y con el dedo: a nivel 60 se anda por la plaza dando a lo que haya delante hasta que hay CUANTOS edificios en el suelo.
// Mientras tanto no se puede compilar nada (seria un tiron) ni quedar errores en la consola. Lo que gasta de mas con cosas caidas, a titulo informativo
// uso: [FRUTA=geoda] [CUANTOS=3] node pruebas/barrio.mjs [url] [carpeta de capturas]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const dir = process.argv[3] || '/tmp/punk-barrio'; fs.mkdirSync(dir, { recursive: true })
if (!url) {
  srv = http.createServer((q, r) => {
    const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html'))
    if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r)
  }).listen(0, '127.0.0.1')
  await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
let fallos = 0; const mira = (que, ok) => { console.log((ok ? 'OK    ' : 'FALLO ') + que); if (!ok) fallos++ }, espera = ms => new Promise(o => setTimeout(o, ms))
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean)] })
const [w, h] = [390, 844], c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), errores = []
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
await p.goto(`${url}?sitio=casa&nivel=60&puntos=900&fruta=${process.env.FRUTA || 'geoda'}&inmortal=1&bots=0&escala=0.5`, { waitUntil: 'commit', timeout: 90000 })
await p.waitForFunction('window.punk && window.punk.casa', null, { timeout: 300000 }); await espera(4000)
// al empezar, el juego prepara de fondo las frutas de los rivales, habilidad por habilidad: hasta que no lleva un rato callado, lo que se compile no es de la casa
{ let van = -1, quieto = Date.now(); const fin = Date.now() + 300000; while (Date.now() < fin && Date.now() - quieto < 25000) { const k = await p.evaluate('window.que.length'); if (k !== van) { van = k; quieto = Date.now() } await espera(1000) } }
const est = () => p.evaluate('window.punk'), s = await c.newCDPSession(p), foto = n => p.screenshot({ path: `${dir}/${n}.png`, timeout: 90000 })
const T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
let e = await est(); mira(`empieza con todo en pie: ${JSON.stringify(e.casa)}`, e.casa[2] === 0); await foto('0_antes')
const CUANTOS = +(process.env.CUANTOS || 3), antes = [e.dibujos, e.triangulos], [x, y] = e.boton, fps = []; let mas = [0, 0], van = 0, n = 1, golpes = 0
// el reloj es el del juego: con la maquina cargada va mas despacio que el de verdad
const pasa = async s => { const r = e.reloj, t = Date.now(); while ((e = await est()).reloj - r < s && Date.now() - t < 90000) { mas = [Math.max(mas[0], e.dibujos), Math.max(mas[1], e.triangulos)]; await espera(120) } }
const anda = async (dx, dy, s) => { await T('touchStart', [1, .22 * w, .82 * h]); for (let i = 1; i <= 8; i++) await T('touchMove', [1, .22 * w + 9 * i * dx, .82 * h + 9 * i * dy]); await pasa(s); await T('touchEnd') }
await p.evaluate('window.que.length = 0')
// a por lo que haya delante, y luego a un lado y a otro: el ataque sale hacia donde se anda
for (const [dx, dy] of [[0, -1], [-1, 0], [0, -1], [1, 0], [0, -1], [-.7, -.7], [.7, -.7], [0, -1], [-1, 0], [0, -1], [1, 0], [0, -1], [-.7, -.7], [.7, -.7]]) {
  await anda(dx, dy, 1.6)
  for (let k = 0; k < 2; k++) { await T('touchStart', [2, x * w, y * h]); await espera(120); await T('touchEnd'); golpes++; await pasa(1.1) }
  fps.push(e.fps); if (e.casa[2] > van) { van = e.casa[2]; await foto(`${n++}_van_${van}`) }
  if (van >= CUANTOS) break
}
await pasa(3.5); await foto('9_ruinas'); const que = await p.evaluate('window.que')
mira(`con ${golpes} golpes hay ${e.casa[2]} edificios en el suelo`, e.casa[2] >= CUANTOS); mira(`sin compilar nada mientras (${que.length}) ${que.slice(0, 4).join(' | ')}`, que.length === 0)
mira(`sin errores en la consola (${errores.length}) ${errores.slice(0, 3).join(' | ').slice(0, 400)}`, errores.length === 0)
console.log(`     en pie, ${antes[0]} dibujos y ${antes[1]} triangulos; lo mas que ha gastado andando y a golpes, ${mas[0]} y ${mas[1]}; ${fps.join(' ')} fps aqui, sin tarjeta grafica`)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); if (srv) srv.close(); process.exit(fallos ? 1 : 0)
