// Los barcos que andan por el mar, en un navegador de verdad, en vertical y con el dedo: se zarpa hacia Luna Nacar con uno delante del muelle, no hace nada hasta que quien juega va a por el
// con el joystick y pulsa «Abordar»; se pelea en su cubierta con el dedo en Auto hasta limpiarla, se anda hasta la plancha y se vuelve al mar mientras el otro se hunde. Su cubierta va en
// su paquete (islas/<cual>.pck), que se pide despues del de la isla a la que se va. Desde el muelle hasta la vuelta no se puede compilar nada ni quedar errores en la consola.
// uso: [CUAL=pirata] [PRISA=3] [NIVEL=30] node pruebas/abordaje.mjs [url] [carpeta de capturas]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import zlib from 'node:zlib'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const dir = process.argv[3] || '/tmp/punk-abordaje'; fs.mkdirSync(dir, { recursive: true })
if (!url) {
  srv = http.createServer((q, r) => {
    const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html'))
    if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() }
    const zip = /gzip/.test(q.headers['accept-encoding'] || ''), datos = fs.readFileSync(f)      // como GitHub Pages
    r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream', ...(zip ? { 'content-encoding': 'gzip', vary: 'accept-encoding' } : {}) }); r.end(zip ? zlib.gzipSync(datos, { level: 1 }) : datos)
  }).listen(0, '127.0.0.1')
  await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
let fallos = 0; const t0 = Date.now(), van = () => ((Date.now() - t0) / 1000).toFixed(0), espera = ms => new Promise(o => setTimeout(o, ms))
const mira = (que, ok) => { console.log(`${ok ? 'OK    ' : 'FALLO '}${que}   (${van()} s)`); if (!ok) fallos++ }
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean)] })
const [w, h] = [296, 640], prisa = +(process.env.PRISA || 3), destino = 'luna_nacar', cual = process.env.CUAL || 'patrullera'
const c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), errores = []
p.on('pageerror', e => errores.push(String(e))); p.on('console', m => { if (m.type() === 'error' || /SCRIPT ERROR|USER ERROR/.test(m.text())) errores.push(m.text()) })
const bajadas = []; p.on('request', r => { const m = r.url().match(/islas\/(\w+)\.pck/); if (m && m[1] !== 'gente') bajadas.push(m[1]) })
const sueltas = !srv || fs.existsSync(path.join(raiz, `islas/${cual}.pck`))
await p.addInitScript(() => {
  const que = window.que = [], fuente = new WeakMap(), G = WebGL2RenderingContext.prototype, pone = G.shaderSource, compila = G.compileShader
  G.shaderSource = function (s, t) { fuente.set(s, t); return pone.call(this, s, t) }
  G.compileShader = function (s) {
    const t = fuente.get(s) || ''
    que.push([...new Set(t.match(/\bm_[a-z_0-9]+/g) || ['(sin variables)'])].slice(0, 7).join(' ') + (/#define USE_INSTANCING/.test(t) ? ' +instancias' : '') + (/#define MODE_RENDER_DEPTH/.test(t) ? ' +sombra' : ''))
    return compila.call(this, s)
  }
})
const s = await c.newCDPSession(p), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x: x * w, y: y * h })) })
const est = () => p.evaluate('window.punk'), foto = n => p.screenshot({ path: `${dir}/${n}.png` })
const toca = async ([x, y]) => { await T('touchStart', [1, x, y]); await espera(160); await T('touchEnd'); await espera(500) }
async function hasta(que, ms) { const fin = Date.now() + ms; while (Date.now() < fin) { const v = await est(); if (v && que(v)) return v; await espera(300) } return null }
async function fin() { mira(`sin errores en consola ${[...new Set(errores)].slice(0, 3).join(' | ').slice(0, 500)}`, !errores.length); console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0) }

await p.goto(`${url}?escala=0.5&isla=albada&nivel=${process.env.NIVEL || 30}&abordaje=${cual}&barco=${prisa}&inmortal=1`, { waitUntil: 'commit', timeout: 90000 })
let v = await hasta(v => v.viaje?.boton.length, 300000); mira('en el muelle de Albada hay boton de embarcar', !!v); if (!v) await fin()
await espera(6000); await p.evaluate('window.que.length = 0')      // que acabe de pedir la gente
await toca((await est()).viaje.boton); v = await hasta(v => v.viaje.carta, 60000); mira('se sale al mar y se abre la carta', !!v); if (!v) await fin()
await toca(v.viaje.carta[destino]); v = await hasta(v => v.viaje.carta?.elegida === destino, 8000); mira(`se elige ${destino}`, !!v); if (!v) await fin()
const sin_rumbo = [...bajadas]; await toca(v.viaje.carta.pon); v = await hasta(v => !v.viaje.carta && v.viaje.mar.destino === destino, 8000); mira('y se pone rumbo', !!v); if (!v) await fin()
const suyo = v => v?.viaje.mar?.barcos?.[0]
v = await est(); mira(`hay un barco a ${suyo(v)?.metros} m: ${suyo(v)?.cual}, y nadie aborda a nadie`, suyo(v)?.cual === cual && suyo(v).fase === 'VA' && !v.viaje.mar.se_aborda); await foto('1_vela')
// la cubierta no le quita sitio a la isla: o se baja detras, o antes de tener rumbo, mientras se mira la carta
if (sueltas) { for (const t = Date.now(); Date.now() - t < 240000 && !(bajadas.includes(cual) && bajadas.includes(destino));) await espera(500); mira(`se bajan la isla a la que se va y su cubierta, que no se le adelanta con el rumbo ya puesto (${bajadas}; sin rumbo, ${sin_rumbo.length ? sin_rumbo : 'nada'})`, bajadas.includes(cual) && bajadas.includes(destino) && (bajadas.indexOf(destino) < bajadas.indexOf(cual) || sin_rumbo.includes(cual))) }
// a por el, corrigiendo como un pulgar: empujar hacia arriba es ir hacia donde mira la camara
const timon = [0.24, 0.80]; await T('touchStart', [1, ...timon])
for (const t = Date.now(); Date.now() - t < 400000;) {
  v = await est(); if (v.viaje.mar?.se_aborda) break
  const b = suyo(v); if (b) await T('touchMove', [1, timon[0] + Math.sin(b.angulo) * 0.17, timon[1] - Math.cos(b.angulo) * 0.17 * w / h]); await espera(200)
}
await T('touchEnd'); v = await est(); mira(`a ${suyo(v)?.casco} m de su costado sale «Abordar»`, v.viaje.mar?.se_aborda); await foto('2_abordar'); if (!v.viaje.mar?.se_aborda) await fin()
await toca(v.viaje.mar.boton_atraca); v = await hasta(v => v.viaje.abordaje?.fase === 'PELEA', 300000)
mira(`se pelea en su cubierta: ${v?.bots.length} de tripulacion`, v?.bots.length === 6 && v.viaje.abordaje.cual === cual); if (!v) { await foto('no_llega'); await fin() }
await foto('3_cubierta')
await T('touchStart', [1, v.auto[0], v.auto[1]]); let k = 0
for (const t = Date.now(); Date.now() - t < 900000;) { v = await est(); if (v.viaje.abordaje?.fase !== 'PELEA') break; if (++k % 25 === 0) await foto(`4_pelea_${String(k / 25).padStart(2, '0')}`); await espera(500) }
await T('touchEnd'); mira(`con el dedo en Auto se limpia la cubierta (quedan ${v.viaje.abordaje?.quedan})`, v.viaje.abordaje?.fase === 'GANADA'); await espera(1500); await foto('5_ganada'); if (v.viaje.abordaje?.fase !== 'GANADA') await fin()
v = await hasta(v => v.viaje.abordaje?.cofre, 60000); mira('y se abre el cofre', !!v)
// hasta la plancha, corrigiendo como un pulgar. El joystick: empujar hacia arriba es andar hacia donde mira la camara
const plancha = [-3.9, 9.0], base = [0.24, 0.80]; await T('touchStart', [1, ...base])
for (const t = Date.now(); Date.now() - t < 240000;) {
  v = await est(); if (v.viaje.abordaje?.boton.length) break
  const dx = plancha[0] - v.x, dz = plancha[1] - v.z, a = Math.atan2(dx, dz) - v.guinada, f = Math.hypot(dx, dz) < 3 ? 0.07 : 0.15
  await T('touchMove', [1, base[0] + Math.sin(a) * f, base[1] + Math.cos(a) * f * w / h]); await espera(250)
}
await T('touchEnd'); await espera(600); v = await est(); mira('andando hasta la plancha sale el boton', !!v.viaje.abordaje?.boton.length); await foto('6_plancha'); if (!v.viaje.abordaje?.boton.length) await fin()
await toca(v.viaje.abordaje.boton); v = await hasta(v => v.viaje.mar.desde && !v.viaje.ocupado, 120000); mira(`se vuelve al mar, rumbo a ${v?.viaje.mar.destino}, y el otro ${suyo(v)?.fase}`, v?.viaje.mar.destino === destino && suyo(v)?.fase === 'SE_HUNDE')
await espera(2500); await foto('7_de_vuelta')
const que = await p.evaluate('window.que'); mira(`desde el muelle hasta la vuelta no se compila nada (${que.length})`, que.length === 0); for (const x of new Set(que)) console.log('    compila:', x)
await fin()
