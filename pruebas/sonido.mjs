// El sonido, en un navegador de verdad y con la pagina de verdad: arranca callado, se baja cuando ya se juega, suena desde el primer toque, no falta ninguno, el nivel se
// mueve en una pelea, callado no se mueve, escondida la pagina se para y al volver sigue. Y con ?sonido=0, nada. Con GRABA=<segundos> guarda la mezcla en <carpeta>/pelea.webm
// uso: [GRABA=60] [PIDE='nivel=9&fruta=forja'] node pruebas/sonido.mjs [url] [carpeta]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import zlib from 'node:zlib'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.mp3': 'audio/mpeg', '.json': 'application/json' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const dir = process.argv[3] || '/tmp/punk-sonido', pedidos = []; fs.mkdirSync(dir, { recursive: true })
if (!url) {
  srv = http.createServer((q, r) => {
    const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html')); pedidos.push([Date.now(), q.url])
    if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() }
    const zip = /gzip/.test(q.headers['accept-encoding'] || '') && !/\.(mp3|bin)$/.test(f), datos = fs.readFileSync(f)      // como GitHub Pages
    r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream', ...(zip ? { 'content-encoding': 'gzip', vary: 'accept-encoding' } : {}) }); r.end(zip ? zlib.gzipSync(datos, { level: 1 }) : datos)
  }).listen(0, '127.0.0.1')
  await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
let fallos = 0; const t0 = Date.now(), van = () => ((Date.now() - t0) / 1000).toFixed(0), espera = ms => new Promise(o => setTimeout(o, ms))
const mira = (que, ok) => { console.log(`${ok ? 'OK    ' : 'FALLO '}${que}   (${van()} s)`); if (!ok) fallos++ }
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
const [w, h] = [296, 640], pide = process.env.PIDE || 'nivel=9'
async function abre(mas, antes) {
  const c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), errores = []
  p.on('pageerror', e => errores.push(String(e))); p.on('console', m => { if (m.type() === 'error' || /SCRIPT ERROR|USER ERROR/.test(m.text())) errores.push(m.text()) })
  const s = await c.newCDPSession(p), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
  const toque = async (x, y, ms = 90) => { await T('touchStart', [1, x, y]); await espera(ms); await T('touchEnd') }
  // con el juego ya en marcha se deja de pintar (window.anula): aqui, sin tarjeta grafica, el dibujo se come la maquina y la pelea va a trompicones. DIBUJA=1, pintando
  await p.addInitScript(() => { const G = WebGL2RenderingContext.prototype; for (const k of ['drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced', 'clear', 'clearBufferfv', 'blitFramebuffer']) { const o = G[k]; G[k] = function (...x) { if (!window.anula) return o.apply(this, x) } } })
  if (antes) await antes(p)
  await p.goto(`${url}?escala=0.5&inmortal=1&${mas}`, { waitUntil: 'commit', timeout: 90000 })
  return { c, p, errores, T, toque, juego: () => p.evaluate('window.punk || null'), son: () => p.evaluate('window.sonido ? window.sonido.como() : null'), nivel: () => p.evaluate('window.sonido.nivel()') }
}
async function hasta(mira_, ms, cada = 300) { const fin = Date.now() + ms; while (Date.now() < fin) { const v = await mira_(); if (v) return v; await espera(cada) } return null }
// el mayor de unas cuantas lecturas: un instante suelto puede caer en un hueco
async function mide(q, ms) { let m = 0, pico = 0, n = 0, alto = 0; const fin = Date.now() + ms; while (Date.now() < fin) { const v = await q.nivel(); if (v) { m = Math.max(m, v[0]); pico = Math.max(pico, v[1]); n++; if (v[0] > .02) alto++ } await espera(40) } return { m, pico, parte: alto / Math.max(1, n) } }

const q = await abre(pide)
let j = await hasta(async () => { const v = await q.juego(); return v && v.sonido && v.auto ? v : null }, 400000)
mira('el juego arranca con su sonido', !!j && j.sonido.salida === 1)
const pinta = si => process.env.DIBUJA ? 0 : q.p.evaluate(`window.anula = ${!si}`), foto = async f => { await pinta(true); await espera(1500); await q.p.screenshot({ path: `${dir}/${f}.png` }); await pinta(false) }
await pinta(false)
const arranca = Date.now(), baja = await hasta(async () => (await q.son()).indice, 240000)
const primero = pedidos.find(x => /sonidos\//.test(x[1])), ultimo = pedidos.filter(x => /index\.(wasm|pck)/.test(x[1])).pop()
mira(`los sonidos se piden despues que el juego${srv ? ` (${primero && ultimo ? ((primero[0] - ultimo[0]) / 1000).toFixed(1) : '?'} s despues)` : ''}`, !!baja && (!srv || primero[0] > ultimo[0]))
await espera(2500); let v = await q.son()
mira(`sin tocar la pantalla, callado: ${v.estado}, ${v.cuenta.tocadas} tocados`, v.estado === 'sin despertar' && v.cuenta.tocadas === 0)
await q.toque(w * .5, h * .4); v = await hasta(async () => { const v = await q.son(); return v.estado === 'running' ? v : null }, 8000)
mira('despierta con el primer toque', !!v)
const listas = await hasta(async () => { const v = await q.son(); return v.tomas > 300 && v.listas === v.tomas ? v : null }, 120000); v = await q.son()
mira(`se descodifican en los ratos libres: ${v.listas} de ${v.tomas} en ${((Date.now() - arranca) / 1000).toFixed(0)} s`, !!listas)
await q.p.evaluate(() => { const f = sonido.cuadro, c = window.cuesta = { n: 0, ms: 0, peor: 0, juntos: 0, cuadro: -1, van: 0 }; let k = 0; const raf = () => { k++; c.van = k; requestAnimationFrame(raf) }; raf(); sonido.cuadro = t => { const a = performance.now(); f(t); const d = performance.now() - a; c.n++; c.ms += d; c.peor = Math.max(c.peor, d); if (c.cuadro === k) c.juntos++; c.cuadro = k } })
if (process.env.GRABA) await q.p.evaluate(() => {
  const S = window.sonido, d = S.ctx.createMediaStreamDestination(); S.M.sale.connect(d); const m = new MediaRecorder(d.stream, { mimeType: 'audio/webm;codecs=opus', audioBitsPerSecond: 160000 }), l = []
  m.ondataavailable = e => l.push(e.data); window.graba = () => new Promise(o => { m.onstop = async () => { const b = new Uint8Array(await new Blob(l).arrayBuffer()); let t = ''; for (let i = 0; i < b.length; i += 32768) t += String.fromCharCode(...b.subarray(i, i + 32768)); o(btoa(t)) }; m.stop() }); m.start(1000)
})
// una pelea: con el dedo puesto en Auto, que juega solo
j = await q.juego(); await q.T('touchStart', [1, j.auto[0] * w, j.auto[1] * h])
const da = await hasta(async () => { const o = (await q.son()).oidas; return Object.keys(o).some(k => /^golpe_(flojo|medio|fuerte|bronce|cristal)/.test(k)) }, 150000, 1000); mira('peleando se oyen los golpes', !!da)
const m1 = await mide(q, (process.env.GRABA || 25) * 1000)
mira(`peleando el nivel se mueve (hasta ${m1.m.toFixed(3)}) y no satura (pico ${m1.pico.toFixed(3)}); suena el ${(m1.parte * 100).toFixed(0)} % del rato`, m1.m > .02 && m1.pico < .9)
await foto('pelea')
if (process.env.GRABA) { fs.writeFileSync(`${dir}/pelea.webm`, Buffer.from(await q.p.evaluate('window.graba()'), 'base64')); console.log(`    grabado ${dir}/pelea.webm`) }
await q.T('touchEnd')
v = await q.son(); j = await q.juego()
console.log('    oidos:', Object.entries(v.oidas).sort((a, b) => b[1] - a[1]).map(x => x.join(' ')).join(', ')); console.log('    cuenta:', JSON.stringify(v.cuenta), JSON.stringify(j.sonido))
const cu = await q.p.evaluate('window.cuesta'); mira(`cada mensaje cuesta ${(cu.ms / cu.n).toFixed(3)} ms (el peor, ${cu.peor.toFixed(2)}); en ${cu.van} cuadros van ${cu.n}, ${(cu.ms / cu.van).toFixed(3)} ms por cuadro, y nunca dos en el mismo (${cu.juntos})`, cu.ms / cu.van < .2 && cu.juntos === 0)
mira(`ninguno falta ${j.sonido.faltan.join(' ')} ${v.errores.join(' | ')}`, !j.sonido.faltan.length && !v.cuenta.faltan && !v.errores.length)
// callado: dos toques, el altavoz y el primer mando
const b = (await q.juego()).sonido.altavoz
if (b && b.boton) {
  await q.toque(b.boton[0] * w, b.boton[1] * h); await hasta(async () => (await q.juego()).sonido.altavoz.abierto, 15000)
  await foto('mandos'); const m = (await q.juego()).sonido.altavoz.mandos[0]; await q.toque(m[0] * w, m[1] * h)
  await hasta(async () => !(await q.juego()).sonido.efectos, 15000); await espera(9000)
  const a = (await q.son()).cuenta.mensajes, m2 = await mide(q, 5000), z = (await q.son()).cuenta.mensajes
  mira(`callado en dos toques: nivel ${m2.m.toFixed(5)}, ${z - a} mensajes`, !(await q.juego()).sonido.efectos && m2.m < .0005 && z - a === 0)
  if (!(await q.juego()).sonido.altavoz.abierto) { await q.toque(b.boton[0] * w, b.boton[1] * h); await hasta(async () => (await q.juego()).sonido.altavoz.abierto, 15000) }      // los mandos se cierran solos
  await q.toque(m[0] * w, m[1] * h); const otra = await hasta(async () => (await q.juego()).sonido.efectos, 15000); mira('y vuelve', !!otra)
} else mira('hay boton de altavoz', false)
// escondida
await q.p.evaluate(() => { Object.defineProperty(document, 'hidden', { get: () => window.tapada, configurable: true }); window.tapada = true; document.dispatchEvent(new Event('visibilitychange')) })
const para = await hasta(async () => (await q.p.evaluate('window.sonido.ctx.state')) === 'suspended', 5000); mira('escondida la pagina, se para', !!para)
await q.p.evaluate(() => { window.tapada = false; document.dispatchEvent(new Event('visibilitychange')) })
const sigue = await hasta(async () => (await q.p.evaluate('window.sonido.ctx.state')) === 'running', 5000); mira('al volver, sigue', !!sigue)
mira(`sin errores en consola ${[...new Set(q.errores)].slice(0, 3).join(' | ').slice(0, 500)}`, !q.errores.length); await q.c.close()

if (!process.env.CORTA) {
  // con ?sonido=0 no existe nada, y si los archivos no llegan el juego sigue
  pedidos.length = 0; const n = await abre(pide + '&sonido=0'); j = await hasta(async () => { const v = await n.juego(); return v && v.sonido && v.auto ? v : null }, 400000)
  await n.toque(w * .5, h * .4); await espera(5000); v = await n.son()
  mira(`con ?sonido=0, nada: ${v.estado}, ${pedidos.filter(x => /sonidos\//.test(x[1])).length} archivos pedidos`, !v.hay && v.estado === 'sin despertar' && !v.indice && !pedidos.some(x => /sonidos\//.test(x[1])) && (await n.juego()).sonido.salida === 0)
  mira(`y sin errores ${[...new Set(n.errores)].slice(0, 3).join(' | ').slice(0, 400)}`, !n.errores.length); await n.c.close()
  // si los archivos no llegan, el juego sigue: lo unico que sale en la consola es que el navegador no los ha encontrado
  const r = await abre(pide, p => p.route('**/sonidos/**', x => x.abort())); j = await hasta(async () => { const v = await r.juego(); return v && v.sonido && v.auto ? v : null }, 400000)
  await r.toque(w * .5, h * .4); v = await hasta(async () => { const v = await r.son(); return v.errores.length ? v : null }, 240000); const r0 = (await r.juego()).reloj; await r.toque(w * .5, h * .4)
  const anda = await hasta(async () => (await r.juego()).reloj > r0 + .5, 60000), suyos = r.errores.filter(e => !/Failed to load resource|net::ERR/.test(e))
  mira(`si los archivos no llegan se calla y el juego sigue ${suyos.slice(0, 3).join(' | ').slice(0, 400)}`, !!v && !!anda && !suyos.length); await r.c.close()
}
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
