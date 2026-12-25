// Cambiar a las 17 frutas en plena pelea, en el navegador y tocando la lista, con una habilidad recien lanzada. Las que no estan en la mesa se
// preparan al elegirlas. Mide lo que se para el juego y lo que compila, y falla si alguna no llega, si algo da error o si el juego se queda colgado.
// uso: node pruebas/cambia.mjs [url|-] [carpeta] [semilla]     PRONTO=1: empieza a cambiar mientras aun se preparan las de la mesa
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv; const dir = process.argv[3] || '/tmp/punk-cambia'; fs.mkdirSync(dir, { recursive: true })
if (!url) {
  srv = http.createServer((q, r) => {
    const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html')); if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r)
  }).listen(0, '127.0.0.1'); await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
const espera = ms => new Promise(o => setTimeout(o, ms)); let fallos = 0; const mira = (q, ok) => { console.log((ok ? 'OK    ' : 'FALLO ') + q); if (!ok) fallos++ }
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean)] })
const w = 390, h = 844, c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), err = []
p.on('pageerror', e => err.push('PAGINA ' + String(e).slice(0, 300))); p.on('crash', () => err.push('LA PAGINA SE HA CAIDO')); p.on('console', m => { if (m.type() === 'error' || /ERROR/.test(m.text())) err.push(m.text().slice(0, 300)) })
await p.addInitScript(() => {
  const n = window.cuenta = { compila: 0, enlaza: 0, peor: 0, cuadros: 0, perdida: 0 }, G = WebGL2RenderingContext.prototype
  for (const [f, k] of [['compileShader', 'compila'], ['linkProgram', 'enlaza']]) { const o = G[f]; G[f] = function (...a) { n[k]++; return o.apply(this, a) } }
  let t = performance.now(); const paso = () => { const a = performance.now(); n.peor = Math.max(n.peor, a - t); t = a; n.cuadros++; requestAnimationFrame(paso) }; requestAnimationFrame(paso)
  addEventListener('webglcontextlost', () => n.perdida++, true)
})
await p.goto(url + (url.includes('?') ? '&' : '?') + 'escala=0.3&inmortal=1&marines=3', { waitUntil: 'commit', timeout: 90000 }); await p.waitForFunction('window.punk', null, { timeout: 200000 })
const s = await c.newCDPSession(p), est = () => p.evaluate('window.punk'), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
const toca = async (x, y) => { await T('touchStart', [1, x, y]); await espera(90); await T('touchEnd') }
let z = +(process.argv[4] || 1); const azar = () => (z = (z * 48271) % 2147483647) / 2147483647
if (!process.env.PRONTO) { await p.waitForFunction('window.punk.bots.length >= 3', null, { timeout: 400000 }); await espera(1500) }
await toca(w * .2, h * .8)
// la lista, en vertical: Botonera.caja_fruta() y caja_opcion(), en una pantalla de 720 de ancho
const k = w / 720, FRUTAS = 17, opcion = i => [(24 + 123 + (i % 2) * 258) * k, (88 + 58 + 23 + Math.floor(i / 2) * 56) * k]
const lanza = async () => { const b = (await est()).botones, [x, y] = b[Math.floor(azar() * b.length)]; await T('touchStart', [2, x * w, y * h]); await espera(150 + azar() * 500); await T('touchEnd') }
// abre la lista y toca una. Con una habilidad en marcha no se abre: se insiste, como haria cualquiera
const elige = async i => { await toca(131 * k, 111 * k); await espera(500); await toca(...opcion(i)) }
const cambia = async (i, aviso) => {
  const antes = (await est()).fruta, t = Date.now(); let veces = 0, d
  await p.evaluate('Object.assign(window.cuenta, { compila: 0, enlaza: 0, peor: 0, cuadros: 0 })')
  do { if (veces++ < 12) await elige(i); const hasta = Date.now() + 9000; do { await espera(200); d = await est() } while (d.fruta === antes && Date.now() < hasta) } while (d.fruta === antes && Date.now() - t < 90000)
  const n = await p.evaluate('({ ...window.cuenta })'); console.log(`   ${aviso || ''}${antes} -> ${d.fruta} en ${((Date.now() - t) / 1000).toFixed(1)} s y ${veces} intentos: compila ${n.compila}, cuadro mas largo ${Math.round(n.peor)} ms, ${n.cuadros} cuadros`)
  return d.fruta !== antes ? d.fruta : ''
}
const orden = [...Array(FRUTAS).keys()]; for (let i = FRUTAS - 1; i > 0; i--) { const j = Math.floor(azar() * (i + 1));[orden[i], orden[j]] = [orden[j], orden[i]] }
const de = {}, faltan = []; await espera(600); await p.screenshot({ path: `${dir}/antes.png`, timeout: 60000 })
let suya = (await est()).fruta
for (const i of orden) {
  await lanza(); await espera(azar() * 700); const f = await cambia(i)
  if (f) { de[i] = f; suya = f } else faltan.push(i)
}
// la que ya llevaba al empezar no cambia nada al tocarla: esa no cuenta
mira(`llegan ${new Set(Object.values(de)).size} frutas distintas (sin cambio al tocar la ${faltan.join(', ') || '-'})`, new Set(Object.values(de)).size >= FRUTAS - 1 && faltan.length <= 1)
// otra vez todas, ya preparadas: no se compila nada
await p.evaluate('Object.assign(window.cuenta, { compila: 0 })'); let compila = 0
for (const i of orden.slice(0, 5)) { await cambia(i, 'ya preparada: '); compila += await p.evaluate('window.cuenta.compila') }
mira(`volver a una ya preparada no compila nada (${compila})`, compila === 0)
mira(`no se pierde la tarjeta grafica (${await p.evaluate('window.cuenta.perdida')})`, await p.evaluate('window.cuenta.perdida') === 0)
for (let q = 0; q < 5; q++) { await lanza(); await espera(500) }
const a = await p.evaluate('window.cuenta.cuadros'), v0 = JSON.stringify((await est()).bots); await espera(6000); const b = await p.evaluate('window.cuenta.cuadros'), v1 = JSON.stringify((await est()).bots)
mira(`el juego sigue vivo (${b - a} cuadros en 6 s) y los bots se mueven`, b - a > 3 && v0 !== v1)
await p.screenshot({ path: `${dir}/fin.png`, timeout: 60000 }); mira(`sin errores ${[...new Set(err)].slice(0, 4).join(' | ')}`, !err.length)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
