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
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
const w = 234, h = 506, c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), errores = new Set()
p.on('console', m => { if (m.text().includes('CAZA')) console.log(m.text().slice(0, 3500)); if (m.type() === 'error') errores.add(m.text().slice(0, 160)) }); p.on('pageerror', e => errores.add('PAGINA ' + String(e).slice(0, 160)))
await p.addInitScript(() => {
  // --- lo que recibe la tarjeta en cada dibujo de varias copias, y remedios que se encienden con window.modo
  {
    const P = WebGL2RenderingContext.prototype, o = {}; for (const k of ['bufferData', 'bufferSubData', 'vertexAttribPointer', 'vertexAttribIPointer', 'drawElementsInstanced', 'drawArraysInstanced', 'createBuffer', 'deleteBuffer', 'bindBuffer', 'enableVertexAttribArray', 'disableVertexAttribArray']) o[k] = P[k]
    const num = new WeakMap(); let n = 0; window.modo = 0; window.radio = 0; const datos = new WeakMap(); const unido = {}; window.subidas = {}
    P.createBuffer = function () { const b = o.createBuffer.call(this); num.set(b, ++n); return b }
    P.bindBuffer = function (t, b) { unido[t] = b; return o.bindBuffer.call(this, t, b) }
    P.bufferData = function (t, d, u, ...r) {
      const b = unido[t], tam = typeof d === 'number' ? d : (r.length > 1 && r[1] ? r[1] * d.BYTES_PER_ELEMENT : d ? d.byteLength : 0), antes = b && datos.get(b)
      if (b) datos.set(b, { tam, veces: (antes ? antes.veces : 0) + 1, usa: u, antes: antes ? antes.tam : -1 })
      if (window.modo === 2 && t === 34962 && typeof d !== 'number' && d) { o.bufferData.call(this, t, tam, u); return o.bufferSubData.call(this, t, 0, d, ...r) }
      if (window.modo === 3 && t === 34962 && typeof d !== 'number' && d && antes && antes.tam === tam) return o.bufferSubData.call(this, t, 0, d, ...r)
      return o.bufferData.call(this, t, d, u, ...r)
    }
    P.vertexAttribPointer = function (i, n, t, nz, s, f) { if (window.modo === 5 && i >= 12) o.vertexAttribPointer.call(this, i, n, t, nz, s, f + 4); return o.vertexAttribPointer.call(this, i, n, t, nz, s, f) }
    P.vertexAttribIPointer = function (i, n, t, s, f) { if (window.modo === 5 && i >= 12) o.vertexAttribIPointer.call(this, i, n, t, s, f - 4); return o.vertexAttribIPointer.call(this, i, n, t, s, f) }
    P.bufferSubData = function (t, f, d, ...r) {
      const b = unido[t], x = b && datos.get(b); if (x) x.trozos = (x.trozos || 0) + 1
      if (window.modo === 6 && t === 34962 && f === 0 && x) { const v = r.length ? d.subarray(r[0], r[1] ? r[0] + r[1] : undefined) : d; if (v.byteLength === x.tam) return o.bufferData.call(this, t, v, x.usa) }
      return o.bufferSubData.call(this, t, f, d, ...r)
    }
    const repasa = g => { for (let i = 12; i < 16; i++) { if (!g.getVertexAttrib(i, g.VERTEX_ATTRIB_ARRAY_ENABLED)) continue
      const b = g.getVertexAttrib(i, g.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING), s = g.getVertexAttrib(i, g.VERTEX_ATTRIB_ARRAY_STRIDE), f = g.getVertexAttribOffset(i, g.VERTEX_ATTRIB_ARRAY_POINTER), ya = unido[34962]; o.bindBuffer.call(g, 34962, b)
      if (window.modo === 1) { if (i === 15) { o.vertexAttribIPointer.call(g, i, 4, g.UNSIGNED_INT, s, f - 16); o.vertexAttribIPointer.call(g, i, 4, g.UNSIGNED_INT, s, f) } else { o.vertexAttribPointer.call(g, i, 4, g.FLOAT, false, s, f + 4); o.vertexAttribPointer.call(g, i, 4, g.FLOAT, false, s, f) } }
      if (window.modo === 4) { o.disableVertexAttribArray.call(g, i); o.enableVertexAttribArray.call(g, i) }
      o.bindBuffer.call(g, 34962, ya || null) } }
    const mira = (g, que, cuantas, copias) => { if (window.modo === 1 || window.modo === 4) repasa(g); if (window.modo === 7) { const b = g.getVertexAttrib(12, g.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING); if (b) { const ya = g.getParameter(g.COPY_READ_BUFFER_BINDING); o.bindBuffer.call(g, g.COPY_READ_BUFFER, b); g.getBufferSubData(g.COPY_READ_BUFFER, 0, new Uint8Array(4)); o.bindBuffer.call(g, g.COPY_READ_BUFFER, ya) } } if (window.modo === 8) { const v = g.getParameter(g.VERTEX_ARRAY_BINDING); g.bindVertexArray(null); g.bindVertexArray(v) } if (window.radio && copias === window.radio) {
      const L = []; for (let i = 0; i < 16; i++) { if (!g.getVertexAttrib(i, g.VERTEX_ATTRIB_ARRAY_ENABLED)) { L.push(`${i}:-`); continue } const b = g.getVertexAttrib(i, g.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING), d = b && datos.get(b); L.push(`${i}: buf ${num.get(b)} tam ${d && d.tam} veces ${d && d.veces} trozos ${d && d.trozos} paso ${g.getVertexAttrib(i, g.VERTEX_ATTRIB_ARRAY_STRIDE)} desde ${g.getVertexAttribOffset(i, g.VERTEX_ATTRIB_ARRAY_POINTER)} n ${g.getVertexAttrib(i, g.VERTEX_ATTRIB_ARRAY_SIZE)} tipo ${g.getVertexAttrib(i, g.VERTEX_ATTRIB_ARRAY_TYPE)} div ${g.getVertexAttrib(i, g.VERTEX_ATTRIB_ARRAY_DIVISOR)}`) }
      let c = ''; const b = g.getVertexAttrib(12, g.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING); if (b) { const s = g.getVertexAttrib(12, g.VERTEX_ATTRIB_ARRAY_STRIDE), f = new Float32Array(s / 4 * copias), ya = g.getParameter(g.COPY_READ_BUFFER_BINDING); o.bindBuffer.call(g, g.COPY_READ_BUFFER, b); g.getBufferSubData(g.COPY_READ_BUFFER, 0, f); o.bindBuffer.call(g, g.COPY_READ_BUFFER, ya); c = Array.from(f).map(v => +v.toFixed(3)).join(' ') }
      console.log(`CAZA RADIO ${que} vertices ${cuantas} copias ${copias} error ${g.getError()} | ${L.join(' | ')} || ${c}`) } }
    P.drawElementsInstanced = function (m, c, t, f, i) { mira(this, 'indices', c, i); return o.drawElementsInstanced.call(this, m, c, t, f, i) }
    P.drawArraysInstanced = function (m, f, c, i) { mira(this, 'sueltos', c, i); return o.drawArraysInstanced.call(this, m, f, c, i) }
    const raf0 = window.requestAnimationFrame; window.requestAnimationFrame = f => raf0.call(window, t => { const r = window.radio; f(t); if (r && r === window.radio) { window.radioVeces = (window.radioVeces || 0) + 1; if (window.radioVeces >= 2) { window.radio = 0; window.radioVeces = 0 } } })
  }
  const raf = window.requestAnimationFrame, v = window.vigia = { cuadros: 0, malas: [], peor: 0, mira: false }
  window.requestAnimationFrame = f => raf.call(window, t => {
    f(t); if (!v.mira) return
    const l = document.querySelector('canvas'), g = l.getContext('webgl2'), W = l.width, H = l.height, d = new Uint8Array(W * 4); v.cuadros++
    const antes = g.getParameter(g.READ_FRAMEBUFFER_BINDING), pbo = g.getParameter(g.PIXEL_PACK_BUFFER_BINDING); g.bindFramebuffer(g.READ_FRAMEBUFFER, null); if (pbo) g.bindBuffer(g.PIXEL_PACK_BUFFER, null)
    let si = 0, n = 0; for (let k = 0; k < 14; k++) { g.readPixels(0, Math.floor(H * (0.40 + 0.042 * k)), W, 1, g.RGBA, g.UNSIGNED_BYTE, d); for (let x = 0; x < W; x += 3) { n++; if (d[x * 4] < 4 && d[x * 4 + 1] < 4 && d[x * 4 + 2] < 4) si++ } }
    g.bindFramebuffer(g.READ_FRAMEBUFFER, antes); if (pbo) g.bindBuffer(g.PIXEL_PACK_BUFFER, pbo)
    const parte = si / n; v.peor = Math.max(v.peor, parte)
    if (parte > 0.04) { window.caza = (window.caza || 0) + 1 }
    if (parte > 0.04) v.malas.push({ cuadro: v.cuadros, parte: +parte.toFixed(3), foto: v.malas.length < 25 ? l.toDataURL('image/png') : '', punk: JSON.stringify(window.punk || {}).slice(0, 1500) })
  })
})
await p.goto(url + `?escala=0.5&fruta=panal&bots=3${extra}`, { waitUntil: 'commit', timeout: 90000 }); await p.waitForFunction('window.punk && window.punk.bots && window.punk.bots.length === 3', null, { timeout: 600000 })
globalThis.ya = 1; const s = await c.newCDPSession(p), espera = ms => new Promise(o => setTimeout(o, ms)), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
await espera(1500); await p.evaluate('window.vigia.mira = true'); const fin = Date.now() + minutos * 60000; let guardadas = 0
// los cinco botones, en partes de la pantalla (los da el propio juego)
const botones = await p.evaluate(() => (window.punk.botones || []).map(b => Array.isArray(b) ? b : [b.x, b.y])); const B = botones.length >= 5 ? botones : [[0.868, 0.878], [0.590, 0.878], [0.626, 0.814], [0.728, 0.766], [0.867, 0.750]]
while (Date.now() < fin) {
  const [x, y] = B[Math.floor(azar() * 5)], bx = x <= 1 ? x * w : x, by = y <= 1 ? y * h : y
  await T('touchStart', [2, bx, by]); await espera(250 + azar() * 900); await T('touchEnd')
  if (azar() < 0.5) { const a = azar() * 6.283; await T('touchStart', [1, w * 0.28, h * 0.84]); await T('touchMove', [1, w * 0.28 + 30 * Math.cos(a), h * 0.84 + 30 * Math.sin(a)]); await espera(500 + azar() * 1200); await T('touchEnd') }
  const nf = await p.evaluate('window.foto || 0'); if (nf > (globalThis.nf || 0)) { globalThis.nf = nf; await p.screenshot({ path: `${sal}/caza_${nf}.png` }) }
  const m = await p.evaluate(n => window.vigia.malas.slice(n), guardadas)
  for (const q of m) { guardadas++; if (q.foto) fs.writeFileSync(`${sal}/negro_${String(guardadas).padStart(2, '0')}.png`, Buffer.from(q.foto.split(',')[1], 'base64')); console.log(`NEGRO cuadro ${q.cuadro}: ${(q.parte * 100).toFixed(0)} % | ${q.punk.slice(0, 700)}`) }
}
await p.screenshot({ path: `${sal}/ultima.png` }); const v = await p.evaluate('({ c: window.vigia.cuadros, p: window.vigia.peor })')
console.log(`FIN ${v.c} cuadros en ${minutos} min, ${guardadas} con mancha negra (peor ${(v.p * 100).toFixed(1)} %); errores de consola: ${errores.size} ${[...errores].slice(0, 3).join(' | ')}`)
await nav.close(); srv?.close(); process.exit(guardadas ? 1 : 0)
