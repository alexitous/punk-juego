// Mira todos los cuadros de una pelea en el navegador y avisa si una mancha negra tapa la pantalla. Sirve para comparar dos versiones.
// uso: node pruebas/negro.mjs <carpeta web | url> <minutos> <carpeta de capturas> [parametros extra] [semilla]
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
const donde = process.argv[2], minutos = +(process.argv[3] || 5), sal = process.argv[4], extra = process.argv[5] || ''; let z = +(process.argv[6] || 1); fs.mkdirSync(sal, { recursive: true })
const azar = () => (z = (z * 48271) % 2147483647) / 2147483647
let url = donde, srv
if (!/^http/.test(donde)) {
  srv = http.createServer((q, r) => { const f = path.join(donde, q.url.split('?')[0].replace(/\/$/, '/index.html')); if (!f.startsWith(donde) || !fs.existsSync(f)) { r.writeHead(404); return r.end() } r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r) })
  await new Promise(o => srv.listen(0, '127.0.0.1', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean)] })
const w = 234, h = 506, c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), errores = new Set()
p.on('console', m => { if (m.type() === 'error') errores.add(m.text().slice(0, 160)) }); p.on('pageerror', e => errores.add('PAGINA ' + String(e).slice(0, 160)))
await p.addInitScript(() => {
  const raf = window.requestAnimationFrame, v = window.vigia = { cuadros: 0, malas: [], peor: 0, mira: false, vacios: 0 }
  // solo se mira tras los turnos que dibujan o borran algo: web_pereza.js pide el suyo en cada cuadro, antes que el motor, y ahi el lienzo aun esta vacio
  let pinta = false; const P = WebGL2RenderingContext.prototype
  for (const n of ['clear', 'clearBufferfv', 'blitFramebuffer', 'drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'drawRangeElements']) { const o = P[n]; P[n] = function (...a) { pinta = true; return o.apply(this, a) } }
  window.requestAnimationFrame = f => raf.call(window, t => {
    pinta = false; f(t); if (!v.mira) return; if (!pinta) { v.vacios++; return }
    const l = document.querySelector('canvas'), g = l.getContext('webgl2'), W = l.width, H = l.height, d = new Uint8Array(W * 4); v.cuadros++
    const antes = g.getParameter(g.READ_FRAMEBUFFER_BINDING), pbo = g.getParameter(g.PIXEL_PACK_BUFFER_BINDING); g.bindFramebuffer(g.READ_FRAMEBUFFER, null); if (pbo) g.bindBuffer(g.PIXEL_PACK_BUFFER, null)
    let si = 0, n = 0; for (let k = 0; k < 14; k++) { g.readPixels(0, Math.floor(H * (0.40 + 0.042 * k)), W, 1, g.RGBA, g.UNSIGNED_BYTE, d); for (let x = 0; x < W; x += 3) { n++; if (d[x * 4] < 4 && d[x * 4 + 1] < 4 && d[x * 4 + 2] < 4) si++ } }
    g.bindFramebuffer(g.READ_FRAMEBUFFER, antes); if (pbo) g.bindBuffer(g.PIXEL_PACK_BUFFER, pbo)
    const parte = si / n; v.peor = Math.max(v.peor, parte)
    if (parte > 0.04) v.malas.push({ cuadro: v.cuadros, parte: +parte.toFixed(3), foto: v.malas.length < 25 ? l.toDataURL('image/png') : '', punk: JSON.stringify(window.punk || {}).slice(0, 1500) })
  })
})
await p.goto(url + `?escala=0.5&inmortal=1&fruta=panal&bots=3${extra}`, { waitUntil: 'commit', timeout: 90000 }); await p.waitForFunction('window.punk && window.punk.bots && window.punk.bots.length === 3', null, { timeout: 600000 })
const s = await c.newCDPSession(p), espera = ms => new Promise(o => setTimeout(o, ms)), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
await espera(4000); await p.evaluate('window.vigia.mira = true'); const fin = Date.now() + minutos * 60000; let guardadas = 0
// los cinco botones, en partes de la pantalla (los da el propio juego)
const botones = await p.evaluate(() => (window.punk.botones || []).map(b => Array.isArray(b) ? b : [b.x, b.y])); const B = botones.length >= 5 ? botones : [[0.868, 0.878], [0.590, 0.878], [0.626, 0.814], [0.728, 0.766], [0.867, 0.750]]
while (Date.now() < fin) {
  const [x, y] = B[Math.floor(azar() * 5)], bx = x <= 1 ? x * w : x, by = y <= 1 ? y * h : y
  await T('touchStart', [2, bx, by]); await espera(250 + azar() * 900); await T('touchEnd')
  if (azar() < 0.5) { const a = azar() * 6.283; await T('touchStart', [1, w * 0.28, h * 0.84]); await T('touchMove', [1, w * 0.28 + 30 * Math.cos(a), h * 0.84 + 30 * Math.sin(a)]); await espera(500 + azar() * 1200); await T('touchEnd') }
  const m = await p.evaluate(n => window.vigia.malas.slice(n), guardadas)
  for (const q of m) { guardadas++; if (q.foto) fs.writeFileSync(`${sal}/negro_${String(guardadas).padStart(2, '0')}.png`, Buffer.from(q.foto.split(',')[1], 'base64')); console.log(`NEGRO cuadro ${q.cuadro}: ${(q.parte * 100).toFixed(0)} % | ${q.punk.slice(0, 700)}`) }
}
await p.screenshot({ path: `${sal}/ultima.png` }); const v = await p.evaluate('({ c: window.vigia.cuadros, p: window.vigia.peor, v: window.vigia.vacios })')
console.log(`${v.c} cuadros en ${minutos} min, ${guardadas} con mancha negra (peor ${(v.p * 100).toFixed(1)} %); errores de consola: ${errores.size} ${[...errores].slice(0, 3).join(' | ')}; ${v.v} turnos sin dibujar`)
await nav.close(); srv?.close(); process.exit(guardadas ? 1 : 0)
