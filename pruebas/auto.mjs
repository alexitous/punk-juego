// El boton Auto en un navegador de verdad, en vertical y a la velocidad que se pida: con el dedo puesto pelea solo. Tiene que tumbar piratas, que no vuelven, correr mas que nadie,
// no compilar nada en plena pelea, pararse al soltarlo y no dejar errores en la consola.
// uso: [NIVEL=100] [VELOCIDAD=10] node pruebas/auto.mjs [url] [segundos] [carpeta de capturas]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const segundos = +(process.argv[3] || 90), dir = process.argv[4] || '/tmp/punk-auto'; fs.mkdirSync(dir, { recursive: true })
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
const [w, h] = [296, 640], nivel = +(process.env.NIVEL || 100), veces = +(process.env.VELOCIDAD || 10)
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
await p.goto(`${url}?escala=0.5&inmortal=1&nivel=${nivel}&velocidad=${veces}`, { waitUntil: 'commit', timeout: 90000 })
await p.waitForFunction('window.punk && window.punk.bots.length >= 3', null, { timeout: 300000 }); await espera(2500)
const est = () => p.evaluate('window.punk'), s = await c.newCDPSession(p)
const T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
let e = await est(); mira(`hay boton Auto: ${JSON.stringify(e.auto)}`, !!e.auto && !e.auto[2])
const cae = e => e.bots.reduce((a, b) => a + b.muertes, 0), antes = cae(e), [ax, ay] = e.auto || [.5, .93]
await p.evaluate('window.que.length = 0'); await T('touchStart', [1, ax * w, ay * h])
let rapido = 0, puesto = 0, n = 0, fps = [], sitios = new Set(), usa = new Set(); const fin = Date.now() + segundos * 1000, r0 = e.reloj || 0
// con la maquina cargada va a 2 fps y el juego avanza la cuarta parte: se sigue hasta que haya jugado un rato de verdad
while (Date.now() < fin || (Date.now() < fin + segundos * 3000 && e.reloj - r0 < segundos * .5)) {
  await espera(700); e = await est(); n++; rapido = Math.max(rapido, e.corrio || e.rapidez || 0); puesto += e.auto[2] ? 1 : 0; fps.push(e.fps); if (e.tecnica) usa.add(e.tecnica)
  sitios.add(`${Math.round(e.x / 2)},${Math.round(e.z / 2)}`); if (n % 40 === 5) await p.screenshot({ path: `${dir}/${n}_auto.png` })
}
mira(`con el dedo puesto tumba a ${cae(e) - antes} en ${((Date.now() - fin) / 1000 + segundos).toFixed(0)} s de reloj y ${(e.reloj - r0).toFixed(0)} de juego (aqui va a ${Math.round(fps.reduce((a, b) => a + b, 0) / fps.length)} fps)`, cae(e) - antes >= 2 && puesto > n * .8)
mira(`corre hasta a ${rapido.toFixed(1)} m/s, pasa por ${sitios.size} sitios y usa ${[...usa].join(', ')}`, (veces < 3 || rapido > 12) && sitios.size > 5 && usa.size > 1)
const que = await p.evaluate('window.que'); mira(`en plena pelea no se compila nada (${que.length})`, que.length === 0); for (const x of new Set(que)) console.log('    compila:', x)
// a 1 fps, tres segundos y medio de reloj son tres cuadros: se espera a que pasen de juego
await T('touchEnd'); const r1 = e.reloj, tope = Date.now() + 60000
do { await espera(700); e = await est() } while ((e.auto[2] || e.rapidez >= .3) && e.reloj - r1 < 2 && Date.now() < tope)
mira(`al soltarlo se para en ${(e.reloj - r1).toFixed(1)} s de juego (${e.rapidez} m/s) y se apaga`, !e.auto[2] && e.rapidez < .3)
mira(`sin errores en consola ${[...new Set(errores)].slice(0, 3).join(' | ').slice(0, 400)}`, !errores.length)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
