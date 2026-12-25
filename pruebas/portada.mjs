// La pantalla de carga (web/portada.js) en un navegador de verdad, con la red de un movil: sale el dibujo, avanza, da consejos, se va al arrancar y no deja nada encima
// del juego. La pantalla completa se elige mientras carga y la proxima vez entra sola con el primer toque. Y la ficha para instalarlo.
// uso: node pruebas/portada.mjs [url] [carpeta de capturas]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import zlib from 'node:zlib'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.webp': 'image/webp', '.webmanifest': 'application/manifest+json' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const dir = process.argv[3] || '/tmp/punk-portada'; fs.mkdirSync(dir, { recursive: true })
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
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
const errores = []
const lee = p => p.evaluate(() => {
  const x = document.getElementById('portada'), i = x?.querySelector('img')
  return { esta: !!x, cargando: !!document.getElementById('status'), dibujo: i?.naturalWidth || 0, cual: i?.currentSrc?.split('/').pop() || '', dice: x?.querySelector('.consejo').textContent || '', version: x?.querySelector('.ver')?.textContent || '', va: x?.querySelector('.va').textContent || '',
    u: +(x?.querySelector('.barra i').style.transform.match(/[\d.]+/)?.[0] || 0), listo: !!window.punk, completa: !!document.fullscreenElement }
})
async function abre(w, h, guardado, red = 30) {
  const c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true, ...(guardado ? { storageState: guardado } : {}) }), p = await c.newPage()
  p.on('pageerror', e => errores.push(String(e))); p.on('console', m => { if (m.type() === 'error') errores.push(m.text()) })
  const s = await c.newCDPSession(p); await s.send('Network.emulateNetworkConditions', { offline: false, latency: 40, downloadThroughput: red * 125000, uploadThroughput: 1e6 })
  await p.goto(`${url}?escala=0.5&nivel=2`, { waitUntil: 'commit', timeout: 90000 })
  return { c, p }
}

const { c, p } = await abre(390, 844)
await p.waitForFunction(() => document.querySelector('#portada img')?.naturalWidth > 0, null, { timeout: 20000 }).catch(() => {})
let v = await lee(p); await p.screenshot({ path: `${dir}/1_empieza.png` })
mira(`de pie, el dibujo sale antes que el juego (${v.cual}, ${v.dibujo} px, a los ${van()} s) con un consejo: ${v.dice}; ${v.version || 'sin version'}`, v.cual === 'portada_v.webp' && v.dibujo === 900 && v.dice.length > 10 && v.cargando)
const pasos = [], consejos = new Set([v.dice])
for (let i = 0; i < 400; i++) {
  v = await lee(p).catch(() => v); if (!v.cargando) break
  if (v.u !== pasos.at(-1)) pasos.push(v.u); consejos.add(v.dice)
  if (pasos.length === 6) await p.screenshot({ path: `${dir}/2_a_medias.png` })
  if (v.va === 'Abriendo' && !fs.existsSync(`${dir}/3_abriendo.png`)) await p.screenshot({ path: `${dir}/3_abriendo.png`, timeout: 60000 }).catch(() => {})
  await espera(250)
}
mira(`la barra avanza (${pasos.length} pasos, hasta ${pasos.at(-1)}) sin volver atras y el consejo cambia (${consejos.size})`, pasos.length > 5 && pasos.every((u, i) => i === 0 || u >= pasos[i - 1]) && pasos.at(-1) > 0.8 && consejos.size > 1)
await p.waitForFunction(() => window.punk && !document.getElementById('portada'), null, { timeout: 180000 }).catch(() => {})
v = await lee(p); await p.screenshot({ path: `${dir}/4_jugando.png`, timeout: 60000 })
const encima = await p.evaluate(() => [[370, 16], [340, 50], [20, 20], [195, 820]].map(q => document.elementFromPoint(...q)?.id || '?'))
mira(`al arrancar se va y encima del juego no queda nada (${encima})`, v.listo && !v.esta && encima.every(q => q === 'canvas'))
const f = await p.evaluate(async () => { const m = await (await fetch(document.querySelector('link[rel=manifest]').href)).json(); return { m, iconos: await Promise.all(m.icons.map(async i => { const b = await createImageBitmap(await (await fetch(i.src)).blob()); return `${b.width}x${b.height}` === i.sizes })) } })
mira(`se puede instalar: ${f.m.name}, ${f.m.display}, ${f.iconos.length} iconos de la talla que dicen`, f.m.display === 'fullscreen' && f.iconos.length > 1 && f.iconos.every(Boolean))
await c.close()

// tumbado, y la pantalla completa
let a = await abre(844, 390, null, 12)
await a.p.waitForFunction(() => document.querySelector('#portada img')?.naturalWidth > 0, null, { timeout: 30000 }).catch(() => {})
v = await lee(a.p); await espera(500); await a.p.screenshot({ path: `${dir}/5_tumbado.png` })
mira(`tumbado, el otro dibujo (${v.cual})`, v.cual === 'portada_h.webp' && v.dibujo === 1600)
await a.p.tap('#portada button').catch(() => {}); await espera(1200); v = await lee(a.p)
const puesto = await a.p.evaluate(() => localStorage.getItem('punk_pc'))
mira(`el boton la pone a pantalla completa y se recuerda (${v.completa}, ${puesto})`, v.completa && puesto === '1')
const guardado = await a.c.storageState(); await a.c.close()
a = await abre(390, 844, guardado, 12); await a.p.waitForSelector('#portada .barra', { timeout: 30000 }).catch(() => {})
const antes = (await lee(a.p)).completa; await a.p.touchscreen.tap(195, 300); await espera(1200); v = await lee(a.p)
mira('la proxima vez entra sola con el primer toque', !antes && v.completa); await a.c.close()

mira(`sin errores en consola ${errores.slice(0, 3).join(' | ').slice(0, 300)}`, errores.length === 0)
await nav.close(); srv?.close(); console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); process.exit(fallos ? 1 : 0)
