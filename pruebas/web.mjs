// Prueba en un navegador con toques reales (CDP). uso: node pruebas/web.mjs <carpeta de capturas> [url]
// Sin url sirve salida/web. Necesita playwright-core (PW=/ruta/a/un/proyecto/que/lo/tenga)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core')
const dir = process.argv[2] || '/tmp/punk-web', raiz = path.resolve(import.meta.dirname, '../salida/web'); fs.mkdirSync(dir, { recursive: true })
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[3], srv
if (!url) { srv = http.createServer((q, r) => { const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html')); if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() } r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r) }).listen(0, '127.0.0.1'); await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/` }
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...(process.env.CHROME_ARGS || '').split(' ').filter(Boolean)] })
const movil = 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Mobile Safari/537.36'
let fallos = 0; const mira = (que, ok) => { console.log((ok ? 'OK    ' : 'FALLO ') + que); if (!ok) fallos++ }, espera = ms => new Promise(o => setTimeout(o, ms))
async function abre(nombre, op) {
  const c = await nav.newContext(op), p = await c.newPage(), err = []; p.on('console', m => { if (m.type() === 'error') err.push(m.text().slice(0, 200)) }); p.on('pageerror', e => err.push(String(e).slice(0, 200)))
  const t = Date.now(); await p.goto(url + (url.includes('?') ? '&' : '?') + 'entrena=1', { waitUntil: 'commit', timeout: 90000 }); await p.waitForFunction('window.punk', null, { timeout: 200000 }); console.log(`-- ${nombre}: listo en ${((Date.now() - t) / 1000).toFixed(1)} s`)
  return { c, p, err, est: () => p.evaluate('window.punk'), foto: n => p.screenshot({ path: `${dir}/${nombre}_${n}.png`, timeout: 120000 }) }
}
// espera a que el estado cumpla la condicion (con graficos por software van muy pocos cuadros por segundo)
async function hasta(x, f, ms = 60000) { const t = Date.now(); let e = await x.est(); while (!f(e) && Date.now() - t < ms) { await espera(300); e = await x.est() } return e }
async function tactil(nombre, w, h) {
  const x = await abre(nombre, { viewport: { width: w, height: h }, deviceScaleFactor: 1, isMobile: true, hasTouch: true, userAgent: movil }), s = await x.c.newCDPSession(x.p), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, px, py]) => ({ id, x: px, y: py })) })
  await espera(1500); await x.foto('1_quieto'); const k = w > h ? h / 720 : w / 720, jx = w * .2, jy = h * .75, r = 100 * k
  await T('touchStart', [0, jx, jy]); for (let i = 1; i <= 5; i++) await T('touchMove', [0, jx, jy - r * i / 5])
  let e = await hasta(x, e => e.rapidez > 4 && e.z < -1.5); await x.foto('2_trota'); mira(`${nombre}: el joystick mueve al personaje (${e.rapidez} m/s, z=${e.z})`, e.rapidez > 4 && e.z < -1.5)
  const g = e.guinada, cx = w * .72, cy = h * .22; await T('touchStart', [0, jx, jy - r], [1, cx, cy]); for (let i = 1; i <= 12; i++) { await T('touchMove', [0, jx, jy - r], [1, cx - w * .3 * i / 12, cy]); await espera(40) }
  e = await hasta(x, e => Math.abs(e.guinada - g) > .5); await x.foto('3_gira'); mira(`${nombre}: el otro pulgar gira la camara (${g} -> ${e.guinada})`, Math.abs(e.guinada - g) > .5)
  await T('touchEnd'); e = await hasta(x, e => e.rapidez === 0);
  // domo: aparece al pulsar, sigue con el dedo puesto y se va al soltar
  const bx = e.boton[0] * w, by = e.boton[1] * h; await T('touchStart', [2, bx, by]); e = await hasta(x, e => e.domo === 1); mira(`${nombre}: al mantener el boton aparece el domo`, e.domo === 1)
  e = await hasta(x, e => e.paradas >= 2, 45000); await x.foto('5_domo'); const v = e.vida; mira(`${nombre}: el domo para ataques (${e.paradas}) y sigue puesto`, e.paradas >= 2 && e.domo === 1)
  await T('touchEnd'); e = await hasta(x, e => e.domo === 0); mira(`${nombre}: al soltar se va el domo`, e.domo === 0)
  // las otras cuatro: cada boton pone en marcha la suya y al soltar (o al acabar) termina
  const salen = []; for (let i = 1; i < e.botones.length; i++) { const n0 = e.lanzadas; await T('touchStart', [4 + i, e.botones[i][0] * w, e.botones[i][1] * h]); e = await hasta(x, e => e.lanzadas > n0, 30000); salen.push(e.lanzadas > n0 ? e.tecnica || 'al instante' : 'nada'); await espera(900); await x.foto(`6_${e.tecnica || i}`); await T('touchEnd'); e = await hasta(x, e => e.tecnica === '', 60000) }
  mira(`${nombre}: las otras habilidades responden (${salen.join(', ')})`, !salen.includes('nada') && e.tecnica === '')
  const sx = e.selector[0] * w - e.selector[2] * w, sy = e.selector[1] * h; await T('touchStart', [3, sx, sy]); await T('touchEnd'); e = await hasta(x, e => e.modo === 0, 20000); mira(`${nombre}: el selector cambia a fisico`, e.modo === 0); await x.foto('4_para'); mira(`${nombre}: al soltar se para`, e.rapidez === 0); mira(`${nombre}: sin errores en consola ${x.err.slice(0, 3).join(' | ')}`, !x.err.length); await x.c.close()
}
const solo = process.env.SOLO   // horizontal, vertical u ordenador
if (!solo || solo === 'horizontal') await tactil('horizontal', 844, 390)
if (!solo || solo === 'vertical') await tactil('vertical', 390, 844)
if (!solo || solo === 'ordenador') { const x = await abre('ordenador', { viewport: { width: 960, height: 540 } }); await x.p.mouse.click(900, 300); await x.p.keyboard.down('w'); let e = await hasta(x, e => e.rapidez > 4); mira(`ordenador: la tecla W lo mueve (${e.rapidez} m/s)`, e.rapidez > 4); await x.p.keyboard.up('w'); await x.foto('1_tecla'); e = await hasta(x, e => e.rapidez === 0); mira('ordenador: al soltar se para', e.rapidez === 0); await x.c.close() }
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
