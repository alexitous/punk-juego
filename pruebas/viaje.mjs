// Navegar de una isla a otra en un navegador de verdad, en vertical y con el dedo: del muelle de Albada al mar, se elige Socaire en la carta, el barco va solo y se
// desembarca; se recarga la pagina y la partida sigue en Socaire; y de vuelta. En el mar y al llegar no se puede compilar nada ni quedar errores en la consola.
// Cada isla va en su paquete (islas/<id>.pck): se baja al ponerle rumbo y no antes; y si no hay conexion, el barco vuelve al muelle del que salio.
// IDA=1: solo hasta Socaire. LLANO=1: sin comprimir lo que se manda. CRUZA=1: solo de Fuerte Cerrojo a Candil, por La Bisagra y con las tres llaves
// uso: [PRISA=6] node pruebas/viaje.mjs [url] [carpeta de capturas]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import zlib from 'node:zlib'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const dir = process.argv[3] || '/tmp/punk-viaje'; fs.mkdirSync(dir, { recursive: true })
if (!url) {
  srv = http.createServer((q, r) => {
    const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html'))
    if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() }
    // comprimido, como lo manda GitHub Pages: sin esto los paquetes de las islas llegaban bien aqui y mal en la pagina de verdad
    const zip = /gzip/.test(q.headers['accept-encoding'] || '') && !process.env.LLANO, datos = fs.readFileSync(f)
    r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream', ...(zip ? { 'content-encoding': 'gzip', vary: 'accept-encoding' } : {}) }); r.end(zip ? zlib.gzipSync(datos, { level: 1 }) : datos)
  }).listen(0, '127.0.0.1')
  await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
let fallos = 0; const t0 = Date.now(), van = () => ((Date.now() - t0) / 1000).toFixed(0), espera = ms => new Promise(o => setTimeout(o, ms))
const mira = (que, ok) => { console.log(`${ok ? 'OK    ' : 'FALLO '}${que}   (${van()} s)`); if (!ok) fallos++ }
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean)] })
const [w, h] = [296, 640], prisa = +(process.env.PRISA || 6)
const c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), errores = []
p.on('pageerror', e => errores.push(String(e))); p.on('console', m => { if (m.type() === 'error' || /SCRIPT ERROR|USER ERROR/.test(m.text())) errores.push(m.text()) })
// el de la gente que no sale en Albada (gente.pck) se pide solo al rato de empezar: ese no cuenta
// ni las cubiertas de los barcos que andan por el mar, que se piden mientras aun no hay rumbo: eso lo mira abordaje.mjs
const CUBIERTAS = ['pirata', 'patrullera']
const bajadas = []; let gente = 0; p.on('request', r => { const m = r.url().match(/islas\/(\w+)\.pck/); if (m?.[1] === 'gente') gente++; else if (m && !CUBIERTAS.includes(m[1])) bajadas.push(m[1]) })
const sueltas = fs.existsSync(path.join(raiz, 'islas/socaire.pck'))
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
const est = () => p.evaluate('window.punk && window.punk.viaje'), foto = n => p.screenshot({ path: `${dir}/${n}.png` })
const toca = async ([x, y]) => { await T('touchStart', [1, x * w, y * h]); await espera(160); await T('touchEnd'); await espera(500) }
async function hasta(que, ms) { const fin = Date.now() + ms; while (Date.now() < fin) { const v = await est(); if (v && que(v)) return v; await espera(300) } return null }
async function abre(mas) {
  await p.goto(`${url}?escala=0.5${mas}`, { waitUntil: 'commit', timeout: 90000 })
  return hasta(v => v.boton.length, 300000)      // el boton de embarcar sale cuando ya esta todo listo
}
// Si la isla no cabe en la carta tal como se abre, se arrastra la hoja hasta que se vea
async function trae(a) {
  for (let k = 0; k < 14; k++) {
    const [x, y] = (await est()).carta[a], corta = (v, o) => Math.max(-0.3, Math.min(0.3, o - v))
    if (x > 0.08 && x < 0.92 && y > 0.2 && y < 0.6) return true
    const dx = x > 0.08 && x < 0.92 ? 0 : corta(x, 0.5), dy = y > 0.2 && y < 0.6 ? 0 : corta(y, 0.4)
    await T('touchStart', [1, 0.5 * w, 0.42 * h]); for (let i = 1; i <= 5; i++) { await espera(120); await T('touchMove', [1, (0.5 + dx * i / 5) * w, (0.42 + dy * i / 5) * h]) }
    await espera(250); await T('touchEnd'); await espera(700)
  }
  return false
}
async function navega(de, a, n, llega = a) {
  bajadas.length = 0
  let v = await est(); await foto(`${n}_1_muelle`); await p.evaluate('window.que.length = 0')
  await toca(v.boton); v = await hasta(v => v.mar.desde === de && !v.ocupado, 60000); mira(`${de}: se sale al mar`, !!v); if (!v) return
  v = await hasta(v => v.carta, 20000); mira('la carta se abre sola', !!v); if (!v) return
  if (process.env.CRUZA) { mira(`${a} se puede traer con el dedo a donde se vea`, await trae(a)); v = await est() }
  await foto(`${n}_2_carta`); await toca(v.carta[a]); v = await hasta(v => v.carta?.elegida === a, 8000); mira(`se elige ${a} con el dedo`, !!v); if (!v) return
  await toca(v.carta.pon); v = await hasta(v => !v.carta && v.mar.destino === a, 8000); mira('y se pone rumbo', !!v); if (!v) return
  const t = Date.now(); let lejos = 0, foto2 = false, vueltas = 0
  if (sueltas && a !== 'albada') { for (let k = 0; k < 40 && !bajadas.length; k++) await espera(300); mira(`y entonces se pide su paquete (${bajadas})`, bajadas[0] === a) }
  while (Date.now() - t < 420000) {
    v = await est(); lejos = Math.max(lejos, v.mar.rapidez || 0)
    if (!foto2 && Date.now() - t > 9000) { foto2 = true; await foto(`${n}_3_mar`) }
    if (process.env.CRUZA && ++vueltas % 12 === 0) await foto(`${n}_3_mar_${String(vueltas / 12).padStart(2, '0')}`)
    if (!v.ocupado && !v.mar.desde) break
    await espera(500)
  }
  if (sueltas && llega !== 'albada') mira(`y con ella, o antes, la gente (${gente})`, gente === 1)
  mira(`el barco va solo (a ${lejos.toFixed(1)} m/s) y se desembarca en ${v.isla} a los ${((Date.now() - t) / 1000).toFixed(0)} s de reloj`, v.isla === llega && !v.ocupado && lejos > 10)
  await espera(2500); await foto(`${n}_4_${a}`)
  const que = await p.evaluate('window.que'); mira(`desde el muelle hasta ${a} no se compila nada (${que.length})`, que.length === 0); for (const x of new Set(que)) console.log('    compila:', x)
}
let v
if (process.env.CRUZA) {
  v = await abre(`&isla=fuerte_cerrojo&nivel=25&llaves=bisagra&barco=${prisa}`); mira('en el muelle de Fuerte Cerrojo hay boton de embarcar', !!v && v.isla === 'fuerte_cerrojo')
  if (v) await navega('fuerte_cerrojo', 'candil', 'cruza')
  mira(`sin errores en consola ${[...new Set(errores)].slice(0, 3).join(' | ').slice(0, 500)}`, !errores.length)
  console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
}
v = await abre(`&isla=albada&barco=${prisa}`); mira(`en el muelle de Albada hay boton de embarcar, y no se ha bajado ninguna otra isla (${bajadas})`, !!v && v.isla === 'albada' && !bajadas.length)
if (v) await navega('albada', 'socaire', 'ida')
if (process.env.IDA) { console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0) }
await espera(1500); v = await abre(`&barco=${prisa}`); mira(`al recargar la partida sigue en Socaire (${v?.isla})`, v?.isla === 'socaire')
if (v) await navega('socaire', 'albada', 'vuelta')
const antes = errores.length
if (sueltas && !process.env.CORTA) {      // sin conexion a mitad de camino
  await p.goto('about:blank'); await p.evaluate(() => 0); await p.route(/islas\/\w+\.pck/, r => r.abort())
  v = await abre(`&isla=albada&barco=${prisa}`)
  if (v) { console.log('-- sin conexion:'); await navega('albada', 'socaire', 'corte', 'albada') }
  errores.length = antes      // los cortes si dejan errores en la consola
}
mira(`sin errores en consola ${[...new Set(errores)].slice(0, 3).join(' | ').slice(0, 500)}`, !errores.length)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
