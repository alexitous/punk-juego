// Cuanto trabaja el procesador en el navegador durante una pelea en la villa, y cuantas ordenes de dibujo manda. Para comparar dos versiones.
// uso: node pruebas/perfil.mjs <carpeta web | url> [segundos] [parametros extra de la pagina]
// Las ordenes de pintar se anulan desde la pagina y lo demas queda igual: asi se ve lo que cuesta el procesador, que aqui sin tarjeta grafica
// quedaria tapado por el dibujo. Con DIBUJA=1, pintando de verdad. Vale para comparar dos versiones; no son los tiempos de un movil
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
const donde = process.argv[2] || path.resolve(import.meta.dirname, '../salida/web'), segundos = +(process.argv[3] || 30), extra = process.argv[4] || ''
let url = donde, srv
if (!/^http/.test(donde)) {
  srv = http.createServer((q, r) => { const f = path.join(donde, q.url.split('?')[0].replace(/\/$/, '/index.html')); if (!f.startsWith(donde) || !fs.existsSync(f)) { r.writeHead(404); return r.end() } r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r) })
  await new Promise(o => srv.listen(0, '127.0.0.1', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean), '--disable-frame-rate-limit', '--disable-gpu-vsync'] })
const w = 320, h = 148, c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage()
await p.addInitScript(pinta => {
  const n = window.cuenta = { cuadros: 0, dibuja: 0, memoria: 0, crea: 0, uniformes: 0 }, G = WebGL2RenderingContext.prototype, raf = window.requestAnimationFrame
  window.requestAnimationFrame = f => raf.call(window, t => { n.cuadros++; f(t) })
  const mira = (ks, a) => { for (const k of ks) { const o = G[k]; if (o) G[k] = function (...x) { n[a]++; return o.apply(this, x) } } }
  // hasta que `window.anula` se enciende se pinta todo, para que la carga y la preparacion de los efectos sean las de siempre
  for (const k of ['drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced', 'clear', 'clearBufferfv', 'blitFramebuffer']) { const o = G[k]; G[k] = function (...x) { if (/^draw/.test(k)) n.dibuja++; if (pinta || !window.anula) return o.apply(this, x) } }
  mira(['bufferData', 'bufferSubData'], 'memoria')
  mira(['createBuffer', 'deleteBuffer', 'createVertexArray', 'deleteVertexArray'], 'crea'); mira(['uniform1f', 'uniform1i', 'uniform2fv', 'uniform3fv', 'uniform4fv', 'uniformMatrix4fv', 'uniform1ui', 'uniform2f', 'uniform4f'], 'uniformes')
}, !!process.env.DIBUJA)
await p.goto(url + `?escala=0.25&inmortal=1&fruta=nimbo&bots=3${extra}`, { waitUntil: 'commit', timeout: 90000 }); await p.waitForFunction('window.punk && window.punk.bots.length === 3', null, { timeout: 400000 })
const s = await c.newCDPSession(p), espera = ms => new Promise(o => setTimeout(o, ms)), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
await T('touchStart', [1, 60, 110]); await T('touchMove', [1, 60, 90]); await espera(1500); await T('touchEnd'); await p.evaluate('window.anula = true'); await espera(8000)
await s.send('Profiler.enable'); await s.send('Profiler.setSamplingInterval', { interval: 500 })
const a = await p.evaluate('({...window.cuenta})'), t0 = Date.now(); await s.send('Profiler.start'); await espera(segundos * 1000)
const { profile } = await s.send('Profiler.stop'), b = await p.evaluate('({...window.cuenta})'), pared = (Date.now() - t0) / 1000, cuadros = b.cuadros - a.cuadros
const propio = new Map(), nombre = new Map(profile.nodes.map(n => [n.id, n.callFrame.functionName || '(sin nombre)'])); let ocupado = 0, total = 0
profile.samples.forEach((id, i) => { const d = (profile.timeDeltas[i] || 0) / 1000, k = nombre.get(id); total += d; if (k !== '(idle)') { ocupado += d; propio.set(/^wasm-function/.test(k) ? 'motor y guiones (wasm)' : k, (propio.get(/^wasm-function/.test(k) ? 'motor y guiones (wasm)' : k) || 0) + d) } })
const punk = await p.evaluate('window.punk'), por = k => ((b[k] - a[k]) / cuadros).toFixed(0)
console.log(`${cuadros} cuadros en ${pared.toFixed(0)} s (${(cuadros / pared).toFixed(1)} fps); procesador ocupado ${(100 * ocupado / total).toFixed(0)} %: ${(ocupado / cuadros).toFixed(1)} ms por cuadro, ${(ocupado / pared).toFixed(0)} ms por segundo`)
console.log(`por cuadro: ${por('dibuja')} dibujos, ${por('memoria')} subidas de memoria, ${por('crea')} creaciones y borrados, ${por('uniformes')} uniformes; bots ${punk.bots.map(q => q.fruta)}`)
for (const [k, v] of [...propio].sort((x, y) => y[1] - x[1]).slice(0, 9)) console.log(`   ${(v / cuadros).toFixed(2)} ms  ${k}`)
await nav.close(); srv?.close(); process.exit(0)
