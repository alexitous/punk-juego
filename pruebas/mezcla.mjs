// Mezcla lo que ha grabado prueba_graba (<carpeta>/cinta.json) con el mezclador de la pagina, web_sonido.js, y los sonidos de verdad, a toda prisa y sin perder un cuadro:
// es como sonaria en un movil. Lo deja en <carpeta>/<nombre>.wav, y aparte los golpes solos y la musica sola para medirlos. Luego, sonidos/taller/mezcla.py lo mide.
// `aprieta` en vez de la cinta: diez explosiones y diez remates de una vez, tres veces, con la musica puesta: no puede saturar.
// uso: [SOLO='^paso_'] node pruebas/mezcla.mjs <carpeta> [nombre]     con SOLO, unicamente los sonidos que se llamen asi, para ver quien ocupa el sitio
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'
const pw = createRequire((process.env.PW || '/root/malagar-juego') + '/package.json')('playwright-core'), raiz = path.resolve(import.meta.dirname, '..')
const dir = process.argv[2], nombre = process.argv[3] || 'mezcla', aprieta = nombre === 'aprieta', tomas = JSON.parse(fs.readFileSync(raiz + '/sonidos/efectos.json')).tomas, nombres = tomas.map(t => t[2])
const junto = [...Array(20)].map((_, i) => `t${nombres.indexOf(i % 2 ? 'explosion' : 'remate') + i % 3 % 2},${i},1000,${(i - 10) * 7},${960 + i * 4}`).join(';')
const cinta = aprieta ? { segundos: 7, cinta: [[.01, 'mdueno'], [1, junto], [2.5, junto], [2.6, 'c22,150'], [4, junto]] } : JSON.parse(fs.readFileSync(`${dir}/cinta.json`))
if (process.env.SOLO) for (const c of cinta.cinta) c[1] = c[1].split(';').filter(o => o[0] === 't' ? new RegExp(process.env.SOLO).test(nombres[+o.slice(1).split(',')[0]]) : o[0] === 'a' && new RegExp(process.env.SOLO).test(o.slice(1).split(',')[0])).join(';')
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0]; if (u === '/') { r.writeHead(200, { 'content-type': 'text/html' }); return r.end('<!doctype html><title>mezcla</title>') }
  const f = path.join(raiz, u); if (!f.startsWith(raiz) || !fs.existsSync(f)) { r.writeHead(404); return r.end() }
  r.writeHead(200, { 'content-type': 'application/octet-stream' }); fs.createReadStream(f).pipe(r)
}).listen(0, '127.0.0.1'); await new Promise(o => srv.once('listening', o))
const nav = await pw.chromium.launch({ executablePath: process.env.CHROME || '/root/.hermes/tools/chromium-1248/chrome-linux64/chrome', args: ['--no-sandbox'] }), p = await nav.newPage()
p.on('pageerror', e => console.log('ERROR', String(e))); p.on('console', m => { if (m.type() === 'error' && !/404/.test(m.text())) console.log('ERROR', m.text()) })
await p.goto(`http://127.0.0.1:${srv.address().port}/`); await p.addScriptTag({ path: raiz + '/web_sonido.js' })
await p.evaluate(async () => {
  const FR = 32000, abre = (b, c) => new OfflineAudioContext(c, 1, FR).decodeAudioData(b)
  const indice = await (await fetch('/sonidos/efectos.json')).json(), datos = await (await fetch('/sonidos/efectos.bin')).arrayBuffer(), l = {}
  const toma = async i => l[i] || (l[i] = await abre(datos.slice(indice.tomas[i][0], indice.tomas[i][0] + indice.tomas[i][1]), 1).then(b => ({ b, desde: sonido.empieza(b), fuerte: indice.tomas[i][3], nombre: indice.tomas[i][2] })))
  window.hace = async (cinta, segundos, solo) => {
    const c = new OfflineAudioContext(2, segundos * 44100, 44100), M = sonido.mezclador(c), mus = {}; let peor = 0
    if (solo === 'musica') M.efectos.gain.value = 0; if (solo === 'efectos') M.musica.gain.value = M.sube = 0      // `sube`, que si no vuelve sola al primer golpe fuerte
    // antes de empezar, todo lo que vaya a hacer falta
    for (const [, t] of cinta) for (const o of t.split(';')) { if (!o) continue; const q = o.slice(1).split(','); if (o[0] === 't') await toma(+q[0]); if (o[0] === 'a') await toma(indice.bucles[q[0]][0]); if (o[0] === 'm' && q[0] && !mus[q[0]]) mus[q[0]] = await abre(await (await fetch(`/sonidos/musica/${q[0]}.mp3`)).arrayBuffer(), 2) }
    let antes = -1
    for (const [t, texto] of cinta) {
      const k = Math.max(antes + 1, Math.round(t * 44100 / 128)); if (k * 128 / 44100 >= segundos) break; antes = k
      c.suspend(k * 128 / 44100).then(() => {
        for (const o of texto.split(';')) {
          if (!o) continue; const q = o.slice(1).split(',')
          if (o[0] === 't') { const x = l[+q[0]]; M.toca(x.b, x.desde, +q[1], q[2] / 1000, q[3] / 100, q[4] / 1000, x.fuerte) }
          else if (o[0] === 'x') M.calla(+q[0]); else if (o[0] === 'c') M.aparta(q[0] / 100, q[1] / 1000)
          else if (o[0] === 'a') { const f = indice.bucles[q[0]]; M.bucle(q[0], l[f[0]].b, f[1], f[2], q[1] / 1000, q[2] / 1000) }
          else if (o[0] === 'm') { const f = q[0] ? indice.musica[q[0]] : [0, 0]; M.pon(q[0], q[0] && mus[q[0]], f[0], f[1], 0) }
        }
        peor = Math.max(peor, M.vias.filter(v => v.fin > c.currentTime).length); c.resume()
      })
    }
    const b = await c.startRendering(), a = [b.getChannelData(0), b.getChannelData(1)], s = new Int16Array(a[0].length * 2)
    for (let i = 0; i < a[0].length; i++) { s[2 * i] = Math.max(-1, Math.min(1, a[0][i])) * 32767; s[2 * i + 1] = Math.max(-1, Math.min(1, a[1][i])) * 32767 }
    const u = new Uint8Array(s.buffer); let t = ''; for (let i = 0; i < u.length; i += 32768) t += String.fromCharCode(...u.subarray(i, i + 32768)); return [btoa(t), peor]
  }
})
for (const solo of process.env.SOLO ? ['efectos'] : ['', 'efectos', 'musica']) {
  const [t, peor] = await p.evaluate(([a, b, c]) => window.hace(a, b, c), [cinta.cinta, cinta.segundos, solo]), d = Buffer.from(t, 'base64'), h = Buffer.alloc(44)
  h.write('RIFF', 0); h.writeUInt32LE(36 + d.length, 4); h.write('WAVEfmt ', 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(2, 22); h.writeUInt32LE(44100, 24); h.writeUInt32LE(176400, 28); h.writeUInt16LE(4, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(d.length, 40)
  const f = `${dir}/${nombre}${solo && '_' + solo}.wav`; fs.writeFileSync(f, Buffer.concat([h, d])); console.log(`${f}  ${(d.length / 176400).toFixed(0)} s, ${peor} cauces a la vez como mucho`)
}
await nav.close(); srv.close()
