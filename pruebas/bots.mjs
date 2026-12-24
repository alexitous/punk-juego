// El juego de verdad en un navegador: tres marines con sable o fusil y un rival con fruta, que pelean entre ellos y con el jugador, mueren y vuelven.
// uso: node pruebas/bots.mjs [url] [segundos] [carpeta de capturas]     Sin url (o con -) sirve salida/web
// Comprueba que pelean, que el rival cambia de fruta al morir y los marines nunca tienen, que no se compila nada en plena pelea y que no hay errores en la consola
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const segundos = +(process.argv[3] || 200), dir = process.argv[4] || '/tmp/punk-bots'; fs.mkdirSync(dir, { recursive: true })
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
const vertical = process.env.SOLO === 'vertical', [w, h] = vertical ? [296, 640] : [640, 296]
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
const t0 = Date.now(), van = () => ((Date.now() - t0) / 1000).toFixed(1)
await p.goto(url + (url.includes('?') ? '&' : '?') + 'escala=0.5', { waitUntil: 'commit', timeout: 90000 })
await p.waitForFunction('window.punk', null, { timeout: 200000 }); const base = await p.evaluate('window.que.length'); console.log(`-- el jugador ya se ve a los ${van()} s (${base} compilaciones)`)
await p.waitForFunction('window.punk.bots.length >= 4', null, { timeout: 200000 }); await espera(2500)
const todo = await p.evaluate('window.que.length'); console.log(`-- los bots salen a los ${van()} s (${todo} compilaciones)`)
const est = () => p.evaluate('window.punk'), s = await c.newCDPSession(p)
const T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
let e = await est(); const lleva = b => b.arma || b.fruta, primeras = e.bots.map(lleva), marines = e.bots.filter(b => b.arma).length; let conFruta = 0
mira(`tres marines y un rival con fruta: ${primeras.join(', ')}`, marines === 3 && e.bots.length === 4 && e.bots.every(b => !b.arma !== !b.fruta))
await p.evaluate('window.que.length = 0'); await p.screenshot({ path: `${dir}/1_salen.png` })
await T('touchStart', [1, w * .2, h * .75]); await T('touchMove', [1, w * .2, h * .75 - 25]); await espera(600); await T('touchEnd')
const frutas = primeras.map(f => [f]), fps = [], tri = [], dib = []; let entre = 0, muestras = 0, minima = 100, n = 1
const fin = Date.now() + segundos * 1000
while (Date.now() < fin) {
  await espera(500); e = await est(); muestras++; fps.push(e.fps); tri.push(e.triangulos); dib.push(e.dibujos); minima = Math.min(minima, e.vida)
  e.bots.forEach((b, i) => { if (lleva(b) !== frutas[i].at(-1)) frutas[i].push(lleva(b)); if (b.arma && b.fruta) conFruta++; if (b.va_a_por >= 0) entre++ })
  if (muestras % 60 === 0) await p.screenshot({ path: `${dir}/${++n}_pelea.png` })
  if (e.bots.reduce((a, b) => a + b.muertes, 0) >= 4 && muestras > 120) break
}
const muertes = e.bots.map(b => b.muertes), lanza = e.bots.map(b => b.lanza), max = a => Math.max(...a), media = a => Math.round(a.reduce((x, y) => x + y, 0) / a.length)
mira(`usan habilidades: ${lanza.join(', ')}`, lanza.every(x => x >= 2))
mira(`mueren (${muertes.join(', ')}) y vuelven: ${frutas.map(f => f.join('>')).join(' | ')}; el rival, con otra fruta, y los marines, sin ella (${conFruta})`, muertes.reduce((a, b) => a + b) >= 1 && !conFruta && frutas.every((f, i) => e.bots[i].arma || f.length - 1 >= muertes[i] - 1))
mira(`pelean entre ellos el ${Math.round(entre / muestras / e.bots.length * 100)} % del tiempo; el jugador baja hasta ${minima} de vida`, entre > 0)
const que = await p.evaluate('window.que'); mira(`en plena pelea no se compila nada (${que.length})`, que.length === 0); for (const x of new Set(que)) console.log('    compila:', x)
mira(`sin errores en consola ${[...new Set(errores)].slice(0, 3).join(' | ').slice(0, 400)}`, !errores.length)
console.log(`-- triangulos: media ${media(tri)}, maximo ${max(tri)}; dibujos: media ${media(dib)}, maximo ${max(dib)}; fps aqui (sin tarjeta grafica) ${media(fps)}`)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
