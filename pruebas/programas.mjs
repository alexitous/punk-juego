// Con web_pereza.js tiene que acabar compilado todo lo que sin el llega a dibujar algo, y cada programa igual que sin el: el mismo codigo, la misma textura en
// cada muestreador y los mismos bloques. Y ninguna llamada puede dar error de GL. Pasarla al cambiar de version de Godot o al tocar web_pereza.js.
// uso: node pruebas/programas.mjs [carpeta web|-] [carpeta de capturas]
// Con CHROME_ARGS="--enable-angle-features=enableParallelCompileAndLink" compila en paralelo, como casi todos los moviles; sin eso, un rato en cada cuadro
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
const donde = process.argv[2] && process.argv[2] !== '-' ? path.resolve(process.argv[2]) : path.resolve(import.meta.dirname, '../salida/web'), cap = process.argv[3] || '/tmp/punk-programas'; fs.mkdirSync(cap, { recursive: true })
const srv = http.createServer((q, r) => { const f = path.join(donde, q.url.split('?')[0].replace(/\/$/, '/index.html')); if (!f.startsWith(donde) || !fs.existsSync(f)) { r.writeHead(404); return r.end() } r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r) })
await new Promise(o => srv.listen(0, '127.0.0.1', o))
const uno = async modo => {
  const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean)] })
  const w = 390, h = 844, c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), mal = []
  p.on('console', m => { if (m.type() === 'error' || /ERROR/.test(m.text())) mal.push(m.text().slice(0, 200)) }); p.on('pageerror', e => mal.push('PAGINA ' + String(e).slice(0, 200)))
  await p.addInitScript(() => {
    const P = WebGL2RenderingContext.prototype, N = {}; for (const f of Object.getOwnPropertyNames(P)) { const d = Object.getOwnPropertyDescriptor(P, f); if (typeof d.value === 'function') N[f] = d.value }
    const tx = new WeakMap(), sh = new WeakMap(), usados = new Map(), enlazados = new Set(); let gl = null, actual = null, errores = {}, k = 0
    P.shaderSource = function (s, t) { gl = this; tx.set(s, t); N.shaderSource.call(this, s, t) }
    P.attachShader = function (p, s) { (sh.get(p) || sh.set(p, []).get(p)).push(s); N.attachShader.call(this, p, s) }
    P.linkProgram = function (p) { enlazados.add(p); N.linkProgram.call(this, p) }
    P.useProgram = function (p) { actual = p; N.useProgram.call(this, p) }
    for (const f of ['drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced']) P[f] = function (...a) { N[f].apply(this, a); if (actual) usados.set(actual, (usados.get(actual) || 0) + 1); if (++k % 41 === 0) { const e = N.getError.call(this); if (e) errores[f + ' ' + e] = (errores[f + ' ' + e] || 0) + 1 } }
    const hash = t => { let a = 7; for (let i = 0; i < t.length; i++) a = (a * 31 + t.charCodeAt(i)) | 0; return a }
    window.foto = () => {
      const r = {}, dibujan = [], S = new Set([0x8B5E, 0x8B5F, 0x8B60, 0x8B62, 0x8DC1, 0x8DC4, 0x8DC5, 0x8DCA, 0x8DCB, 0x8DCC, 0x8DCF, 0x8DD2, 0x8DD3, 0x8DD4, 0x8DD7])
      for (const p of enlazados) {
        const cod = (sh.get(p) || []).map(s => hash(tx.get(s) || '')).sort().join('/'), e = { mue: {}, blo: {} }
        for (let i = N.getProgramParameter.call(gl, p, 0x8B86) - 1; i >= 0; i--) { const u = N.getActiveUniform.call(gl, p, i); if (S.has(u.type)) for (let j = 0; j < u.size; j++) { const n = u.name.replace('[0]', '') + (u.size > 1 ? `[${j}]` : ''); e.mue[n] = N.getUniform.call(gl, p, N.getUniformLocation.call(gl, p, n)) } }
        for (let i = N.getProgramParameter.call(gl, p, 0x8A36) - 1; i >= 0; i--) e.blo[N.getActiveUniformBlockName.call(gl, p, i)] = N.getActiveUniformBlockParameter.call(gl, p, i, 0x8A3F)
        if (usados.has(p)) dibujan.push(cod)
        r[cod] = JSON.stringify(e, (q, v) => v && typeof v === 'object' && !Array.isArray(v) ? Object.fromEntries(Object.entries(v).sort()) : v)
      }
      return { r, dibujan: [...new Set(dibujan)], errores }
    }
  })
  await p.goto(`http://127.0.0.1:${srv.address().port}/?inmortal=1&fruta=panal&bots=0&escala=0.6&frutas=idolo,azar,orbita,nimbo,zarza,geoda${modo}`, { waitUntil: 'commit', timeout: 90000 }); await p.waitForFunction('window.punk', null, { timeout: 200000 }); await new Promise(o => setTimeout(o, 9000))
  const s = await c.newCDPSession(p), espera = ms => new Promise(o => setTimeout(o, ms)), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
  await p.screenshot({ path: `${cap}/quieto${modo ? '_antes' : ''}.png`, timeout: 90000 }); const k = w / 720, toca = async (x, y) => { await T('touchStart', [1, x, y]); await espera(90); await T('touchEnd') }
  for (const i of [6, 12, 7]) { const a = await p.evaluate('window.punk.fruta'); await toca(131 * k, 111 * k); await espera(900); await toca((24 + 123 + (i % 2) * 258) * k, (88 + 58 + 23 + Math.floor(i / 2) * 56) * k); const t = Date.now(); while (await p.evaluate('window.punk.fruta') === a && Date.now() - t < 90000) await espera(200); await espera(1500) }
  await p.waitForFunction('!window.pereza || !window.pereza.faltan', null, { timeout: 60000 }); await espera(2500)
  const f = await p.evaluate('window.foto()'), pz = await p.evaluate('window.pereza || null'); console.log(`${modo || 'con pereza'}: ${Object.keys(f.r).length} programas distintos, ${f.dibujan.length} dibujando, errores de GL ${JSON.stringify(f.errores)}, consola ${mal.length} ${mal[0] || ''} ${pz ? JSON.stringify(pz) : ''}`); await nav.close(); return { r: f.r, dibujan: f.dibujan, mal: mal.length + Object.keys(f.errores).length, pz }
}
const x = await uno('&sinpereza=1'), y = await uno('&revisa=1'), a = x.r, b = y.r; let dif = 0
const soloA = x.dibujan.filter(k => !(k in b)), soloB = y.dibujan.filter(k => !(k in a)), van = Object.keys(b).filter(k => k in a)
for (const k of van) if (a[k] !== b[k]) { if (dif++ < 4) console.log('DISTINTO', k, '\n  antes', a[k].slice(0, 400), '\n  ahora', b[k].slice(0, 400)) }
const bien = van.length > 60 && !dif && !soloA.length && !soloB.length && !x.mal && !y.mal && y.pz && y.pz.compilados < y.pz.apuntados / 2
console.log(`${van.length} programas comparados, ${dif} distintos; dibujan sin web_pereza y con el no estan ${soloA.length}, y al reves ${soloB.length}; compila ${y.pz?.compilados} de ${y.pz?.apuntados}`)
console.log(bien ? 'RESULTADO TODO BIEN' : 'RESULTADO DISTINTO'); srv.close(); process.exit(bien ? 0 : 1)
