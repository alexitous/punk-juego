// Busca tirones: cuenta lo que el navegador compila o reserva en cada lanzamiento de cada habilidad. Debe salir 0 en todos.
// uso: node pruebas/tirones.mjs [url] [fruta] [veces]     Sin url sirve salida/web. SOLO=1,2 prueba solo esos botones (desde 0)
// JUGANDO=1: empieza con otra y elige esa en la lista, ya jugando: se prepara sin parar el juego, por otro camino que en la carga. En la mesa solo hay otra
// fruta mas: con las siete, las que aun se esten preparando saldrian aqui como tirones de esta
// Si algo se compila escribe sus variables, para saber que sombreador falta en muestra()
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv; const fruta = process.argv[3] || 'panal', veces = +(process.argv[4] || 3)
if (!url) { srv = http.createServer((q, r) => { const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html')); if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() } r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r) }).listen(0, '127.0.0.1'); await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/` }
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean)] })
const c = await nav.newContext({ viewport: { width: 640, height: 296 }, isMobile: true, hasTouch: true }), p = await c.newPage()
const errores = []; p.on('pageerror', e => errores.push(String(e))); p.on('console', m => { if (m.type() === 'error' || /SCRIPT ERROR|USER ERROR/.test(m.text())) errores.push(m.text()) })
await p.addInitScript(() => {
  const n = window.cuenta = { compila: 0, enlaza: 0, texturas: 0, lienzos: 0, mallas: 0, kb: 0, borra: 0 }, G = WebGL2RenderingContext.prototype
  const mira = (f, k, extra) => { const o = G[f]; G[f] = function (...a) { n[k]++; extra?.(a); return o.apply(this, a) } }
  const que = window.que = [], fuente = new WeakMap(), pone = G.shaderSource; G.shaderSource = function (s, t) { fuente.set(s, t); return pone.call(this, s, t) }
  mira('compileShader', 'compila', a => { const t = fuente.get(a[0]) || ''; que.push([...new Set(t.match(/\bm_[a-z_0-9]+/g) || ['(sin variables)'])].slice(0, 7).join(' ') + (/#define USE_INSTANCING/.test(t) ? ' +instancias' : '') + (/#define MODE_RENDER_DEPTH/.test(t) ? ' +sombra' : '')) }); mira('linkProgram', 'enlaza'); mira('texImage2D', 'texturas'); mira('texStorage2D', 'texturas'); mira('renderbufferStorage', 'lienzos'); mira('deleteProgram', 'borra')
  mira('bufferData', 'mallas', a => { const t = typeof a[1] === 'number' ? a[1] : (a[4] || a[1]?.byteLength || 0); n.kb += t / 1024 })
})
await p.goto(url + (url.includes('?') ? '&' : '?') + `inmortal=1&fruta=${process.env.JUGANDO ? (fruta === 'panal' ? 'geoda' : 'panal') : fruta}&escala=0.5&${process.env.JUGANDO ? 'bots=0&plano=1&frutas=' + (fruta === 'siesta' ? 'pliego' : 'siesta') : 'entrena=1'}`, { waitUntil: 'commit', timeout: 90000 }); await p.waitForFunction('window.punk', null, { timeout: 200000 })
const s = await c.newCDPSession(p), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) }), espera = ms => new Promise(o => setTimeout(o, ms)), est = () => p.evaluate('window.punk'), cu = () => p.evaluate('({...window.cuenta})')
const hasta = async (f, ms) => { const t = Date.now(); let e = await est(); while (!f(e) && Date.now() - t < ms) { await espera(200); e = await est() } return e }
if (process.env.JUGANDO) {   // la lista, en horizontal: Botonera.caja_fruta() y caja_opcion() en tres columnas, con la pantalla a 1557 x 720
  // en el orden de Frutas._las_que_salen(): por nivel y, a igual nivel, por nombre. Se lee de sus archivos: escrita a mano, las frutas nuevas no salian
  const de = path.resolve(import.meta.dirname, '../guiones/frutas'), todo = fs.readFileSync(`${de}/frutas.gd`, 'utf8'), nivel = Object.fromEntries([...todo.match(/const _PODER := \{(.*?)\}/s)[1].matchAll(/"(\w+)": (\d+)/g)].map(m => [m[1], +m[2]]))
  for (const [, id] of todo.matchAll(/^\t"(\w+)": \[Fruta\w+\.LISTA/gm)) { const t = fs.readFileSync(`${de}/${id}/fruta_${id}.gd`, 'utf8'); if (/^const LISTA := true/m.test(t)) nivel[id] = +t.match(/^const PODER := (\d+)/m)[1] }
  const TODAS = Object.keys(nivel).sort((a, b) => nivel[b] - nivel[a] || (a < b ? -1 : 1)), i = TODAS.indexOf(fruta), k = 296 / 720, toca = async (x, y) => { await T('touchStart', [1, x * k, y * k]); await espera(120); await T('touchEnd') }
  if (i < 0) { console.log(`RESULTADO ${fruta} no esta en la lista`); process.exit(1) }
  await p.waitForFunction('!window.pereza || !window.pereza.faltan', null, { timeout: 60000 }); await espera(5000); if ((await est()).fruta === fruta) { console.log('RESULTADO ya la llevaba'); process.exit(1) }; await toca(147, 111); await espera(1500); await toca(147 + (i % 3) * 258, 169 + Math.floor(i / 3) * 56); const d = await hasta(e => e.fruta === fruta, 90000); if (d.fruta !== fruta) { console.log(`RESULTADO la fruta ${fruta} no llega: sigue con ${d.fruta}`); process.exit(1) }
}
await espera(4000); const dif = (a, b) => Object.fromEntries(Object.entries(b).map(([k, v]) => [k, Math.round(v - a[k])])); console.log('en la carga', JSON.stringify(await cu())); let q = await cu(); await espera(3000); console.log('3 s en reposo', JSON.stringify(dif(q, await cu())))
const solo = process.env.SOLO?.split(',').map(Number); let mal = 0; let e = await est(); const w = 640, h = 296
for (let v = 1; v <= veces; v++) for (let i = 0; i < e.botones.length; i++) {
  if (solo && !solo.includes(i)) continue
  await hasta(e => e.tecnica === '' && e.recargas[i] === 0, 45000); q = await cu(); await p.evaluate('window.que.length = 0'); const n0 = (await est()).lanzadas; await T('touchStart', [1, e.botones[i][0] * w, e.botones[i][1] * h]); let d = await hasta(e => e.lanzadas > n0, 15000); const id = `${i} ${d.lanzadas > n0 ? d.tecnica || 'al instante' : 'NO SALE'}`; if (d.lanzadas === n0) mal++; await espera(2200); await T('touchEnd'); await hasta(e => e.tecnica === '', 20000); await espera(2500)
  const r = dif(q, await cu()); if (r.compila + r.enlaza) mal++; console.log(`vuelta ${v} ${id}`, JSON.stringify(r)); if (r.compila) for (const x of new Set(await p.evaluate('window.que'))) console.log('    compila:', x)
}
for (const x of new Set(errores)) { mal++; console.log('error de consola:', x.slice(0, 240)) }
console.log(mal ? `RESULTADO ${mal} lanzamientos compilan, no salen o dan error` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(mal ? 1 : 0)
