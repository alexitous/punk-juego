// La isla tal como sale, en un navegador de verdad y en vertical: hay gente y piratas, nadie ataca a quien juega aunque se les ponga al lado, si se pelea caen y no
// vuelve ninguno, y la gente se aparta. No se compila nada en plena pelea ni quedan errores en la consola.
// uso: [NIVEL=30] [ISLA=albada] [CAEN=4] node pruebas/gente.mjs [url] [carpeta de capturas]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const dir = process.argv[3] || '/tmp/punk-gente', isla = process.env.ISLA || 'albada'; fs.mkdirSync(dir, { recursive: true })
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
const [w, h] = [296, 640], nivel = +(process.env.NIVEL || 30), pide = +(process.env.CAEN || (isla === 'albada' ? 4 : 2))      // en las demas estan mas repartidos, y aqui se anda despacio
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
await p.goto(`${url}?escala=0.5&inmortal=1&isla=${isla}&nivel=${nivel}`, { waitUntil: 'commit', timeout: 90000 })
await p.waitForFunction('window.punk && window.punk.poblacion && window.punk.poblacion.piratas > 0', null, { timeout: 400000 }); await espera(2500)
const est = () => p.evaluate('window.punk'), s = await c.newCDPSession(p), foto = n => p.screenshot({ path: `${dir}/${n}.png` })
const T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
let e = await est(); const hay = e.poblacion.piratas, caen = Math.min(pide, hay - 1), vecinos = e.gente.hay.length; await foto('1_llega')
mira(`en ${isla} hay ${hay} piratas en ${e.poblacion.cuadrillas} cuadrillas ${e.poblacion.paisanos} paisanos y ${vecinos} vecinos con nombre, y ningun jefe`, hay > 2 && e.poblacion.paisanos + vecinos > 1 && !e.duelo && e.viaje.isla === isla)
await p.evaluate('window.que.length = 0')
// dando una vuelta, sin tocar a nadie. Medido en segundos de juego: aqui va a pocos cuadros
const vida = e.vida, r0 = e.reloj, tope = Date.now() + 240000; let peor = vida, enfada = 0, n = 0, van = new Set()
while (e.reloj - r0 < 30 && Date.now() < tope) {
  const a = n++ * 0.7; await T('touchStart', [1, w * .2, h * .80]); await T('touchMove', [1, w * .2 + 30 * Math.sin(a), h * .80 - 30 * Math.cos(a)]); await espera(1500); await T('touchEnd')
  e = await est(); peor = Math.min(peor, e.vida); enfada = Math.max(enfada, e.poblacion.enfadados); van.add(`${Math.round(e.x)},${Math.round(e.z)}`)
  if (n % 6 === 0) await foto(`2_paseo_${n}`)
}
mira(`${(e.reloj - r0).toFixed(0)} s de paseo por ${van.size} sitios y nadie le hace nada (vida ${peor} de ${vida}, ${enfada} cuadrillas enfadadas)`, peor === vida && enfada === 0 && van.size > 3 && e.poblacion.piratas === hay)
// y ahora a por ellos, con Auto
const [ax, ay] = e.auto; await T('touchStart', [1, ax * w, ay * h]); await espera(300)
let quedan = hay, sube = 0, defiende = 0; const r1 = e.reloj, fin = Date.now() + 420000
while (Date.now() < fin && quedan > hay - caen) {
  await espera(700); e = await est(); if (e.poblacion.piratas > quedan) sube++; quedan = e.poblacion.piratas; defiende = Math.max(defiende, e.poblacion.enfadados)
  if (++n % 25 === 0) await foto(`3_pelea_${n}`)
}
mira(`a por ellos con Auto: caen ${hay - quedan} en ${(e.reloj - r1).toFixed(0)} s de juego y se defienden (${defiende})`, hay - quedan >= caen && defiende > 0)
await T('touchEnd'); await foto('4_acaba')
const r2 = e.reloj, fin2 = Date.now() + 120000; while (e.reloj - r2 < 15 && Date.now() < fin2) { await espera(900); e = await est(); if (e.poblacion.piratas > quedan) sube++; quedan = Math.min(quedan, e.poblacion.piratas) }
mira(`quince segundos despues siguen siendo ${e.poblacion.piratas}: el que cae no vuelve (${sube})`, sube === 0 && e.poblacion.de === hay)
const que = await p.evaluate('window.que'); mira(`ni paseando ni peleando se compila nada (${que.length})`, que.length === 0); for (const x of new Set(que)) console.log('    compila:', x)
mira(`sin errores en consola ${[...new Set(errores)].slice(0, 3).join(' | ').slice(0, 400)}`, !errores.length)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
