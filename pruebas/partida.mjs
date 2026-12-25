// La partida guardada en un navegador de verdad: se gana experiencia peleando, se recarga la pagina y sigue ahi; se aprende un talento con el dedo, se recarga
// y sigue ahi; si la pagina se cierra en plena pelea no se pierde nada; un archivo roto empieza de cero sin error; y ?nivel, ?talentos=libre y ?borra hacen lo
// que dicen sin estropear la partida.
// uso: node pruebas/partida.mjs [url] [carpeta de capturas]     Sin url (o con -) sirve salida/web
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '../salida/web')
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
let url = process.argv[2] && process.argv[2] !== '-' ? process.argv[2] : null, srv
const dir = process.argv[3] || '/tmp/punk-partida'; fs.mkdirSync(dir, { recursive: true })
if (!url) {
  srv = http.createServer((q, r) => {
    const f = path.join(raiz, q.url.split('?')[0].replace(/\/$/, '/index.html'))
    if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r)
  }).listen(0, '127.0.0.1')
  await new Promise(o => srv.once('listening', o)); url = `http://127.0.0.1:${srv.address().port}/`
}
let fallos = 0; const t0 = Date.now(), van = () => ((Date.now() - t0) / 1000).toFixed(0)
const mira = (que, ok) => { console.log(`${ok ? 'OK    ' : 'FALLO '}${que}   (${van()} s)`); if (!ok) fallos++ }, espera = ms => new Promise(o => setTimeout(o, ms))
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
const [w, h] = [296, 640], c = await nav.newContext({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true }), p = await c.newPage(), errores = []
p.on('pageerror', e => errores.push(String(e))); p.on('console', m => { if (m.location().url.endsWith('/favicon.ico')) return      // lo pide el navegador al ver suelta la imagen de `fuera`, no el juego
  if (m.type() === 'error' || /SCRIPT ERROR|USER ERROR/.test(m.text())) errores.push(m.text()) })
const s = await c.newCDPSession(p), T = (type, ...q) => s.send('Input.dispatchTouchEvent', { type, touchPoints: q.map(([id, x, y]) => ({ id, x, y })) })
const est = () => p.evaluate('window.punk.carrera')
async function abre(mas = '', plano = true) {      // en el plano carga antes; la partida es la misma, que va por sitio y no por direccion
  await p.goto(`${url}?escala=0.5&inmortal=1${plano ? '&plano=1' : ''}${mas}`, { waitUntil: 'commit', timeout: 90000 })
  await p.waitForFunction('window.punk && window.punk.carrera', null, { timeout: 240000 }); return est()
}
const toca = async ([x, y], ms = 160) => { await T('touchStart', [1, x * w, y * h]); await espera(ms); await T('touchEnd'); await espera(700) }
// Los archivos de user:// en IndexedDB: Godot los copia alli al cerrarlos. cambia: funcion que recibe el texto guardado y devuelve el nuevo
const disco = cambia => p.evaluate(async codigo => {
  for (const { name } of await indexedDB.databases()) {
    const bd = await new Promise((o, x) => { const r = indexedDB.open(name); r.onsuccess = () => o(r.result); r.onerror = () => x(r.error) })
    if (![...bd.objectStoreNames].includes('FILE_DATA')) { bd.close(); continue }
    const pide = r => new Promise((o, x) => { r.onsuccess = () => o(r.result); r.onerror = () => x(r.error) })
    const almacen = m => bd.transaction('FILE_DATA', m).objectStore('FILE_DATA')
    const clave = (await pide(almacen('readonly').getAllKeys())).find(k => String(k).endsWith('/partida.json'))
    if (clave === undefined) { bd.close(); continue }
    const v = await pide(almacen('readonly').get(clave)), texto = new TextDecoder().decode(v.contents)
    if (codigo) { v.contents = new TextEncoder().encode(eval(codigo)(texto)); v.timestamp = new Date(); await pide(almacen('readwrite').put(v, clave)) }
    bd.close(); return { clave: String(clave), texto }
  }
  return null
}, cambia ? cambia.toString() : null)
// Se va del juego a otra pagina del mismo sitio, como quien cierra. Desde ahi se toca lo guardado sin que el juego escriba encima
const fuera = () => p.goto(`${url}index.icon.png`, { waitUntil: 'load', timeout: 60000 })
const apunte = texto => p.evaluate(t => t === null ? localStorage.removeItem('punk-partida') : localStorage.setItem('punk-partida', t), texto)
const edita = async cambia => { await fuera(); await apunte(null); return disco(cambia) }
// Pone ese archivo en IndexedDB, como si lo ultimo que hizo el juego no hubiera llegado
const mete = texto => p.evaluate(async t => {
  for (const { name } of await indexedDB.databases()) {
    const bd = await new Promise((o, x) => { const r = indexedDB.open(name); r.onsuccess = () => o(r.result); r.onerror = () => x(r.error) })
    if (![...bd.objectStoreNames].includes('FILE_DATA')) { bd.close(); continue }
    await new Promise((o, x) => { const r = bd.transaction('FILE_DATA', 'readwrite').objectStore('FILE_DATA').put({ timestamp: new Date(), mode: 33206, contents: new TextEncoder().encode(t) }, '/userfs/godot/app_userdata/Punk/partida.json'); r.onsuccess = o; r.onerror = () => x(r.error) })
    bd.close(); return true
  }
  return false
}, texto)

let e = await abre('&marines=3', false); await p.screenshot({ path: `${dir}/1_nueva.png` })
mira(`partida nueva, en el pueblo: nivel ${e.nivel}, ${e.xp} de experiencia y ${e.puntos} puntos`, e.nivel === 1 && e.total === 0 && e.puntos === 0 && e.guarda)
mira('y aun no hay nada guardado', await disco() === null)
// peleando de verdad: con ?marines=3 vienen solos
await p.waitForFunction('window.punk.bots.length >= 3', null, { timeout: 240000 })
await T('touchStart', [1, w * .2, h * .75]); await T('touchMove', [1, w * .2, h * .75 - 25]); await espera(600); await T('touchEnd')
const fin = Date.now() + 1000 * (process.env.PELEA || 240); let n = 0
while (Date.now() < fin && (await est()).total < 12) {
  const b = (await p.evaluate('window.punk.botones')); const [bx, by] = b[n++ % b.length]; await T('touchStart', [2, bx * w, by * h]); await espera(250); await T('touchEnd'); await espera(350)
}
e = await est(); mira(`peleando se gana experiencia: ${e.total}`, e.total > 0)
let g = null; for (let k = 0; k < 40 && !(g && JSON.parse(g.texto).total > 0); k++) { await espera(1000); g = await disco() }
mira(`y se guarda sola en el navegador: ${g?.clave} ${g?.texto}`, !!g && JSON.parse(g.texto).total > 0)
await p.screenshot({ path: `${dir}/2_pelea.png` })
// se cierra en plena pelea, con experiencia que aun no ha ido al archivo (va cada 12 s)
let habia = 0, escrito = 0
for (const hasta = Date.now() + 180000; Date.now() < hasta && !(habia > escrito + 0.05);) {
  const b = (await p.evaluate('window.punk.botones')); const [bx, by] = b[n++ % b.length]; await T('touchStart', [2, bx * w, by * h]); await espera(250); await T('touchEnd'); await espera(250)
  escrito = JSON.parse((await disco()).texto).total; habia = (await est()).total
}
await fuera(); e = await abre()
mira(`si se cierra en plena pelea no se pierde nada: tenia ${habia}, en el archivo solo ${escrito}, y al volver ${e.total}`, habia > escrito + 0.05 && e.total >= habia - 0.02)
const guardada = { total: e.total }
await fuera(); e = await abre(); mira(`al recargar la pagina sigue: ${e.total} de experiencia`, e.total >= guardada.total && e.total > 0)
// una carrera mas larga, para tener puntos que gastar
await edita(t => JSON.stringify({ ...JSON.parse(t), nivel: 12 })); e = await abre()
mira(`con nivel 12 guardado hay ${e.puntos} puntos`, e.nivel === 12 && e.puntos === 11)
await toca(e.abre); await p.screenshot({ path: `${dir}/3_pantalla.png` }); await toca(e.aprende); await toca(e.aprende); await p.screenshot({ path: `${dir}/4_aprendido.png` })
g = await disco(); mira(`aprender con el dedo se guarda al momento, con la pantalla abierta: ${JSON.stringify(JSON.parse(g.texto).talentos)}`, Object.keys(JSON.parse(g.texto).talentos).length === 1)
await p.reload({ waitUntil: 'commit' }); await p.waitForFunction('window.punk && window.punk.carrera', null, { timeout: 240000 }); e = await est()
mira(`y al recargar sin haberla cerrado sigue aprendido: ${JSON.stringify(e.talentos)}, ${e.puntos} puntos y ${e.poder} de poder`, Object.keys(e.talentos).length === 1 && e.puntos === 10)
const antes = JSON.stringify(e.talentos)
// el archivo tarda un momento en llegar al disco: si se cierra antes, lo salva el apunte
const viejo = JSON.stringify({ ...JSON.parse(g.texto), talentos: {}, vez: 1 }); await fuera(); mira('se pone un archivo de antes de aprenderlo', await mete(viejo)); e = await abre()
mira(`y si se cierra antes de que el archivo llegue al disco, tampoco se pierde: ${JSON.stringify(e.talentos)}`, JSON.stringify(e.talentos) === antes)
// los parametros de la direccion
e = await abre('&nivel=40'); mira(`?nivel=40: nivel ${e.nivel}, ${e.puntos} puntos y no se guarda`, e.nivel === 40 && e.puntos === 39 && !e.guarda)
e = await abre('&talentos=libre'); mira(`?talentos=libre no toca la partida (${e.nivel})`, !e.guarda && Object.keys(e.talentos).length === 0)
e = await abre(); mira(`y al volver esta la de antes: nivel ${e.nivel}, ${JSON.stringify(e.talentos)}`, e.nivel === 12 && JSON.stringify(e.talentos) === antes)
await edita(() => '{"nivel": 12, "talen'); e = await abre(); mira(`un archivo roto empieza de cero: nivel ${e.nivel}`, e.nivel === 1 && e.total === 0)
await edita(() => '{"version": 1, "nivel": 9, "xp": 3, "total": 900, "talentos": {"pulso": 1, "inventado": 4}}'); e = await abre()
mira(`un talento que ya no existe devuelve sus puntos: ${JSON.stringify(e.talentos)} y ${e.puntos} puntos`, e.nivel === 9 && e.puntos === 7 && Object.keys(e.talentos).length === 1)
await fuera(); await apunte('{"version": 1, "vez": 100000, "nivel": 7, "xp": 1, "total": 700, "talentos": {}}'); e = await abre()
mira(`lo apuntado al cerrar manda sobre un archivo anterior: nivel ${e.nivel}`, e.nivel === 7)
e = await abre('&borra=1'); mira(`?borra=1 empieza de cero: nivel ${e.nivel}`, e.nivel === 1 && e.total === 0)
e = await abre(); mira(`y sigue de cero al volver: nivel ${e.nivel}`, e.nivel === 1 && e.total === 0)
await fuera(); await mete('{"version": 1, "vez": 90000, "nivel": 9, "xp": 3, "total": 900, "talentos": {}}'); e = await abre()
mira(`tambien si se cerro antes de que el archivo se borrara del todo: nivel ${e.nivel}`, e.nivel === 1 && e.total === 0)
mira(`sin errores en consola ${[...new Set(errores)].slice(0, 3).join(' | ').slice(0, 400)}`, !errores.length)
console.log(fallos ? `RESULTADO ${fallos} FALLOS` : 'RESULTADO TODO BIEN'); await nav.close(); srv?.close(); process.exit(fallos ? 1 : 0)
