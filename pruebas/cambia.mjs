// Cambiar de fruta jugando en el navegador: mide lo que se para el juego en cada cambio, lo que compila y si se pierde la tarjeta grafica.
// uso: node pruebas/cambia.mjs [url|-] [carpeta]     PRONTO=1: cambia mientras aun se preparan las frutas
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
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
const w = 390, h = 844, c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), err = []
p.on('pageerror', e => err.push('PAGINA ' + String(e).slice(0, 300))); p.on('crash', () => err.push('LA PAGINA SE HA CAIDO')); p.on('console', m => { if (m.type() === 'error' || /ERROR/.test(m.text())) err.push(m.text().slice(0, 300)) })
await p.addInitScript(() => {
  const n = window.cuenta = { compila: 0, enlaza: 0, peor: 0, cuadros: 0, perdida: 0 }, G = WebGL2RenderingContext.prototype
  for (const [f, k] of [['compileShader', 'compila'], ['linkProgram', 'enlaza']]) { const o = G[f]; G[f] = function (...a) { n[k]++; return o.apply(this, a) } }
  let t = performance.now(); const paso = () => { const a = performance.now(); n.peor = Math.max(n.peor, a - t); t = a; n.cuadros++; requestAnimationFrame(paso) }; requestAnimationFrame(paso)
  addEventListener('webglcontextlost', () => n.perdida++, true)
})
await p.goto(url + (url.includes('?') ? '&' : '?') + 'escala=0.3', { waitUntil: 'commit', timeout: 90000 }); await p.waitForFunction('window.punk', null, { timeout: 200000 })
const s = await c.newCDPSession(p), est = () => p.evaluate('window.punk'), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
const toca = async (x, y) => { await T('touchStart', [1, x, y]); await espera(90); await T('touchEnd') }
if (!process.env.PRONTO) { await p.waitForFunction('window.punk.bots.length >= 3', null, { timeout: 250000 }); await espera(2500) }
await toca(w * .2, h * .8)
// medidas de la interfaz en vertical: 720 x 1280 estirado; el boton de la fruta esta en (24, 88) y mide 214 x 46
const k = w / 720, fx = 131 * k, fy = 111 * k; let abierta = 0
for (const i of [2, 5, 1, 6, 3, 4, 0, 2]) {
  const antes = await est(); await p.evaluate('Object.assign(window.cuenta, { compila: 0, enlaza: 0, peor: 0, cuadros: 0 })')
  await toca(fx, fy); await espera(1500); if (abierta < 2) await p.screenshot({ path: `${dir}/lista_${++abierta}.png`, timeout: 60000 })
  const ox = (24 + 107 + (i % 2) * 226) * k, oy = (88 + 58 + 23 + Math.floor(i / 2) * 56) * k   // Botonera.caja_opcion
  const t = Date.now(); await toca(ox, oy); let d = await est()
  while (d.fruta === antes.fruta && Date.now() - t < 20000) { await espera(150); d = await est() }
  await espera(3000); const n = await p.evaluate('({ ...window.cuenta })')
  console.log(`   ${antes.fruta} -> ${d.fruta} en ${((Date.now() - t - 3000) / 1000).toFixed(1)} s: compila ${n.compila}, enlaza ${n.enlaza}, cuadro mas largo ${Math.round(n.peor)} ms, ${n.cuadros} cuadros`)
  if (!process.env.PRONTO) mira(`cambiar a ${d.fruta} no compila nada`, n.compila + n.enlaza === 0); if (n.perdida) mira('no se pierde la tarjeta grafica', false)
}
await espera(3000); const a = await p.evaluate('window.cuenta.cuadros'); await espera(4000); const b = await p.evaluate('window.cuenta.cuadros'); mira(`el juego sigue vivo (${b - a} cuadros en 4 s)`, b > a)
await p.screenshot({ path: `${dir}/fin.png`, timeout: 60000 }); mira(`sin errores ${[...new Set(err)].slice(0, 4).join(' | ')}`, !err.length)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
