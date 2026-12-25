// El sonido de la pagina: un mezclador en WebAudio, fuera del motor. Godot sin hilos mezclaria en el mismo hilo que el juego; el navegador lo hace en el suyo.
// Que suena, a cuanto y de que lado lo decide Sonido (guiones/sonido/sonido.gd), que manda como mucho un mensaje por cuadro; aqui se baja, se descodifica y se
// mezcla. El navegador no deja sonar nada hasta el primer toque: el mezclador se crea entonces. Con la pagina escondida se para, y al volver sigue.
// Lo que falle (un navegador sin sonido, un archivo que no llega) se calla: el juego sigue igual. Con ?sonido=0, nada de esto existe. Ver docs/SONIDO.md
(() => {
	const AC = window.AudioContext || window.webkitAudioContext, OC = window.OfflineAudioContext || window.webkitOfflineAudioContext
	const pide = new URLSearchParams(location.search)
	const VOCES = 20, VIAS = 26                 // las que suenan a la vez, y los cauces: algunos de mas para las que se estan apagando
	const FR = 32000                            // a cuanto se guarda lo descodificado: como los archivos. A los 48000 del movil ocuparia la mitad mas
	const FUNDE = 2.4                           // segundos que tarda una musica en dejar sitio a otra
	const TARDE = 0.14                          // lo que aun merece sonar algo que no estaba descodificado
	const S = window.sonido = {
		hay: !!(AC && OC && window.fetch) && pide.get('sonido') !== '0',
		cuenta: { mensajes: 0, tocadas: 0, tarde: 0, robadas: 0, faltan: 0, vibra: 0 }, oidas: {}, errores: [], listas: 0, bajado: 0
	}
	let ctx = null, M = null, version = '', indice = null, datos = null, escondida = document.hidden
	let tomas = [], cola = [], enfaena = 0, puesta = '', pendiente = null
	const quiere = { musica: '', bucles: {}, efectos: 1, volumen: 1 }      // lo ultimo que ha pedido el juego: se cumple en cuanto se pueda
	const musicas = {}                          // nombre -> { b: lo descodificado, va: por donde iba, pide }
	const falla = (donde, e) => { if (S.errores.length < 20) S.errores.push(donde + ': ' + (e && e.message || e)) }

	// ---------------------------------------------------------------- el mezclador. Vale igual para el de verdad y para uno que graba mas deprisa que el reloj (pruebas)
	function mezclador(ctx) {
		const g = v => { const n = ctx.createGain(); n.gain.value = v; return n }
		const golpes = g(1), resto = g(1), musica = g(1), efectos = g(1), todo = g(1)
		// al final, lo que impide que diez explosiones juntas saturen: un compresor que sujeta los picos y, detras, una curva que nunca pasa de -1 dB
		const sujeta = ctx.createDynamicsCompressor()
		sujeta.threshold.value = -9; sujeta.knee.value = 6; sujeta.ratio.value = 14; sujeta.attack.value = .003; sujeta.release.value = .14
		const baja = g(.62)                     // el compresor sube solo todo lo que no aprieta: se le quita
		const tope = ctx.createWaveShaper(), curva = new Float32Array(2049)
		for (let i = 0; i < 2049; i++) { const x = (i - 1024) / 1024 * 1.6, a = Math.abs(x); curva[i] = Math.sign(x) * (a < .7 ? a : .7 + .19 * Math.tanh((a - .7) / .19)) }
		tope.curve = curva
		const entra = g(1 / 1.6)
		golpes.connect(efectos); resto.connect(efectos); efectos.connect(todo); musica.connect(todo)
		todo.connect(sujeta); sujeta.connect(baja); baja.connect(entra); entra.connect(tope); tope.connect(ctx.destination)
		const vias = []
		for (let i = 0; i < VIAS; i++) {
			const v = { g: g(0), p: ctx.createStereoPanner ? ctx.createStereoPanner() : null, src: null, fin: 0, voz: -1, a: null }
			if (v.p) v.g.connect(v.p)
			vias.push(v)
		}
		const bucles = {}
		const m = {
			ctx, golpes, resto, musica, efectos, todo, sale: tope, vias, suena: null, bucles,
			// una toma por esa voz. Lo que llevara la voz se apaga en un suspiro
			toca(b, desde, voz, vol, lado, tono, fuerte, t = ctx.currentTime) {
				for (const v of vias) if (v.voz === voz) {
					v.voz = -1
					if (v.fin > t + .03) { v.g.gain.setTargetAtTime(0, t, .006); try { v.src.stop(t + .04) } catch (e) {} v.fin = t + .04; S.cuenta.robadas++ }
				}
				const v = vias.find(q => q.fin <= t); if (!v) return false
				const s = ctx.createBufferSource(); s.buffer = b; s.playbackRate.value = tono
				const a = fuerte ? golpes : resto
				if (v.a !== a) { const n = v.p || v.g; if (v.a) n.disconnect(); n.connect(a); v.a = a }
				v.g.gain.cancelScheduledValues(t); v.g.gain.setValueAtTime(vol, t); if (v.p) v.p.pan.setValueAtTime(lado, t)
				s.connect(v.g); s.start(t, desde); s.onended = () => s.disconnect()
				v.src = s; v.voz = voz; v.fin = t + (b.duration - desde) / tono + .01
				return true
			},
			calla(voz, t = ctx.currentTime) {
				for (const v of vias) if (v.voz === voz && v.fin > t) { v.voz = -1; v.g.gain.setTargetAtTime(0, t, .035); try { v.src.stop(t + .2) } catch (e) {} v.fin = t + .2 }
			},
			// un golpe fuerte: lo demas se aparta un instante
			aparta(cuanto, dura, t = ctx.currentTime) {
				for (const [n, k] of [[resto, cuanto], [musica, .5 + .5 * cuanto]]) {
					const v = n === musica ? m.sube : 1
					n.gain.cancelScheduledValues(t); n.gain.setTargetAtTime(v * k, t, .008); n.gain.setTargetAtTime(v, t + dura, .09)
				}
			},
			sube: 1,
			bucle(n, b, de, a, vol, tono, t = ctx.currentTime) {
				let q = bucles[n]
				if (vol <= 0) { if (q) { q.g.gain.setTargetAtTime(0, t, .5); q.s.stop(t + 3); delete bucles[n] } return }
				if (!q) {
					q = bucles[n] = { g: g(0), s: ctx.createBufferSource() }
					q.s.buffer = b; q.s.loop = true; q.s.loopStart = de; q.s.loopEnd = a; q.s.connect(q.g); q.g.connect(resto); q.s.start(t, de + (a - de) * ((n.length * .37) % 1))
					const x = q; q.s.onended = () => { x.s.disconnect(); x.g.disconnect() }
				}
				q.g.gain.setTargetAtTime(vol, t, .35); q.s.playbackRate.setTargetAtTime(tono, t, .3)
			},
			// cambia de musica fundiendo una con otra. `va`: por donde iba la ultima vez
			pon(nombre, b, de, a, va, t = ctx.currentTime) {
				const antes = m.suena
				if (antes) { antes.g.gain.cancelScheduledValues(t); antes.g.gain.setTargetAtTime(0, t, FUNDE / 3); antes.s.stop(t + FUNDE * 2); antes.va = de0(antes, t) }
				m.suena = null
				if (!b) return antes
				const s = ctx.createBufferSource(), v = g(0)
				s.buffer = b; s.loop = true; s.loopStart = de; s.loopEnd = a; s.connect(v); v.connect(musica); s.start(t, de + (va || 0) % (a - de))
				v.gain.setTargetAtTime(1, t + .15, FUNDE / 3); s.onended = () => { s.disconnect(); v.disconnect() }
				m.suena = { nombre, s, g: v, t, desde: va || 0, largo: a - de }
				return antes
			}
		}
		const de0 = (q, t) => (q.desde + t - q.t) % q.largo
		return m
	}
	S.mezclador = mezclador

	// ---------------------------------------------------------------- bajar y descodificar
	const trae = (f, prioridad) => fetch('sonidos/' + f + '?v=' + version, prioridad ? { priority: prioridad } : undefined).then(r => { if (!r.ok) throw new Error(f + ' ' + r.status); return r.arrayBuffer() })
	const quien = {}                            // quien descodifica: uno por cada ritmo, siempre el mismo
	const abre = (b, canales, fr = FR) => new Promise((si, no) => {      // con las dos maneras: Safari solo tuvo mucho tiempo la de llamadas
		let c = quien[fr]; if (!c) { try { c = new OC(canales, 1, fr) } catch (e) { c = ctx || new OC(canales, 1, 44100) } quien[fr] = c }
		const p = c.decodeAudioData(b, si, no); if (p && p.catch) p.catch(no)
	})
	// Segun el navegador, el codificador deja o no unos milisegundos en blanco delante: se busca donde empieza de verdad
	const empieza = b => {
		const d = b.getChannelData(0), n = Math.min(d.length, FR * .13 | 0); let m = 0
		for (let i = 0; i < d.length; i += 3) { const a = Math.abs(d[i]); if (a > m) m = a }
		m *= .03; for (let i = 0; i < n; i++) if (d[i] > m || d[i] < -m) return Math.max(0, i - 32) / b.sampleRate
		return 0
	}
	S.empieza = empieza
	let veces = 0
	async function baja() {
		try {
			const i = await fetch('sonidos/efectos.json?v=' + version).then(r => { if (!r.ok) throw new Error('indice ' + r.status); return r.json() })
			datos = await trae('efectos.bin', 'low'); S.bajado = datos.byteLength
			tomas = i.tomas.map(q => ({ de: q[0], n: q[1], nombre: q[2], fuerte: q[3], b: null, desde: 0, pide: null }))
			indice = i                              // lo ultimo: con el puesto ya se puede tocar
			cola = tomas.map((q, i) => i); ratos()
			if (M) { pon_musica(); for (const n in quiere.bucles) pon_bucle(n) }
		} catch (e) { falla('bajar', e); if (++veces < 5) setTimeout(baja, 20000) }      // un corte de la red: otra vez, sin prisa
	}
	function saca(i) {
		const q = tomas[i]
		if (q.b) return Promise.resolve(q)
		return q.pide || (q.pide = abre(datos.slice(q.de, q.de + q.n), 1).then(b => { q.b = b; q.desde = empieza(b); S.listas++; return q }).catch(e => { falla(q.nombre, e); q.mala = true; return null }))
	}
	// En los ratos libres, de dos en dos: para cuando algo suene por primera vez ya esta hecho
	function ratos() {
		if (enfaena || !cola.length || !datos || escondida) return
		const hace = () => {
			enfaena = 0; const l = []
			while (l.length < 2 && cola.length) { const i = cola.shift(); if (!tomas[i].b && !tomas[i].mala) l.push(saca(i)) }
			Promise.all(l).then(() => { if (cola.length) ratos(); else datos = tomas.every(q => q.b || q.mala) ? null : datos })
		}
		enfaena = window.requestIdleCallback ? requestIdleCallback(hace, { timeout: 1500 }) : setTimeout(hace, 60)
	}
	async function musica(nombre) {
		const f = indice && indice.musica[nombre]
		if (!f) return null
		const q = musicas[nombre] || (musicas[nombre] = { b: null, va: 0, pide: null, cuando: 0 })
		if (!q.b && !q.pide) q.pide = trae('musica/' + nombre + '.mp3').then(b => abre(b, 2, 24000)).then(b => { q.b = b }).catch(e => { falla('musica', e); q.cuando = Date.now() + 30000 }).finally(() => { q.pide = null })
		if (q.pide) await q.pide
		return q.b ? q : null
	}
	// Dos como mucho, la que suena y la de antes: abierta, una musica ocupa entre doce y diecisiete megas, y entre pelea y pelea se vuelve siempre a la misma
	const olvida = () => { const l = Object.keys(musicas).filter(k => musicas[k].b && k !== quiere.musica && k !== puesta).sort((a, b) => musicas[a].usada - musicas[b].usada); while (l.length > 1) musicas[l.shift()].b = null }

	async function pon_musica() {
		const n = quiere.musica
		if (!M || !indice || n === puesta || pendiente === n) return
		pendiente = n
		let q = null
		if (n) { const m = musicas[n]; if (m && m.cuando > Date.now()) { pendiente = null; return } q = await musica(n) }
		pendiente = null
		if (quiere.musica !== n) return pon_musica()
		if (n && !q) return
		const f = n ? indice.musica[n] : [0, 0]
		const antes = M.pon(n, q && q.b, f[0], f[1], q ? q.va : 0)
		if (antes && musicas[antes.nombre]) musicas[antes.nombre].va = antes.va
		if (musicas[puesta]) musicas[puesta].usada = Date.now()
		puesta = n; if (n) S.oidas['musica ' + n] = (S.oidas['musica ' + n] || 0) + 1
		setTimeout(olvida, FUNDE * 3000)
	}
	function pon_bucle(n) {
		const q = quiere.bucles[n], f = indice && indice.bucles[n]
		if (!M || !f || !q) return
		if (q[0] <= 0) return M.bucle(n, null, 0, 0, 0, 1)
		saca(f[0]).then(t => {
			const v = quiere.bucles[n]; if (!t || !v || v[0] <= 0) return
			if (!M.bucles[n]) S.oidas[n] = (S.oidas[n] || 0) + 1
			M.bucle(n, t.b, f[1], f[2], v[0], v[1])
		})
	}

	// ---------------------------------------------------------------- lo que manda el juego
	// Ha terminado de cargar: ahora se puede bajar lo del sonido sin quitarle sitio a nada
	S.arranca = v => { if (!S.hay || version) return; version = v || '0'; setTimeout(baja, 400) }

	// Un cuadro entero: ordenes separadas por ;  t: una toma  x: callar una voz  a: un ambiente  m: la musica  c: apartar lo demas  v: vibrar  o: volumenes
	S.cuadro = texto => {
		S.cuenta.mensajes++
		const viva = M && ctx.state === 'running' && !escondida
		for (const o of texto.split(';')) {
			const q = o.slice(1).split(',')
			switch (o[0]) {
				case 't': if (viva && indice) toca(+q[0], +q[1], q[2] / 1000, q[3] / 100, q[4] / 1000); break
				case 'a': quiere.bucles[q[0]] = [q[1] / 1000, q[2] / 1000]; if (M && indice) pon_bucle(q[0]); break
				case 'm': quiere.musica = q[0]; pon_musica(); break
				case 'c': if (viva) M.aparta(q[0] / 100, q[1] / 1000); break
				case 'x': if (viva) M.calla(+q[0]); break
				case 'v': if (M) { S.cuenta.vibra++; try { navigator.vibrate && navigator.vibrate(+q[0]) } catch (e) {} } break      // antes del primer toque el navegador lo niega y lo dice en la consola
				case 'o': quiere.efectos = q[0] / 100; quiere.volumen = q[1] / 100; volumenes(); break
			}
		}
	}
	function toca(i, voz, vol, lado, tono) {
		const q = tomas[i]
		if (!q) { S.cuenta.faltan++; return }
		if (!q.b) {
			const t = ctx.currentTime
			saca(i).then(q => { if (q && ctx.currentTime - t < TARDE) toca(i, voz, vol, lado, tono); else S.cuenta.tarde++ })
			return
		}
		if (M.toca(q.b, q.desde, voz, vol, lado, tono, q.fuerte)) { S.cuenta.tocadas++; S.oidas[q.nombre] = (S.oidas[q.nombre] || 0) + 1 }
	}
	function volumenes() {
		if (!M) return
		M.sube = quiere.volumen
		M.efectos.gain.setTargetAtTime(quiere.efectos, ctx.currentTime, .02); M.musica.gain.setTargetAtTime(quiere.volumen, ctx.currentTime, .1)
	}

	// ---------------------------------------------------------------- despertar con el primer toque y callar cuando no se mira
	// Se levanta el dedo: con posarlo no basta, el navegador no lo cuenta
	const TOQUES = ['pointerup', 'touchend', 'mousedown', 'keydown', 'click']
	function despierta() {
		if (!S.hay || escondida) return
		if (navigator.userActivation && !navigator.userActivation.hasBeenActive) return
		try {
			if (!ctx) {
				try { if (navigator.audioSession) navigator.audioSession.type = 'ambient' } catch (e) {}      // en un iPhone: se mezcla con lo que ya suene y obedece al boton de silencio
				ctx = new AC({ latencyHint: 'interactive' }); M = mezclador(ctx); S.ctx = ctx; S.M = M
				volumenes(); pon_musica(); for (const n in quiere.bucles) pon_bucle(n)
				ctx.onstatechange = () => { S.estado = ctx.state }
			}
			if (ctx.state !== 'running') { const p = ctx.resume(); if (p && p.catch) p.catch(() => {}) }
		} catch (e) { falla('despertar', e); S.hay = false }
	}
	if (S.hay) {
		for (const t of TOQUES) addEventListener(t, despierta, { capture: true, passive: true })
		const mira = () => {
			escondida = document.hidden
			if (!escondida) ratos()
			if (!ctx) return
			const p = escondida ? ctx.suspend() : ctx.resume(); if (p && p.catch) p.catch(() => {})
		}
		document.addEventListener('visibilitychange', mira); addEventListener('pagehide', mira); addEventListener('pageshow', mira)
	}
	// Lo que leen las pruebas: lo que se ha oido y a que nivel va ahora mismo
	let oreja = null
	S.nivel = () => {
		if (!M) return 0
		if (!oreja) { oreja = ctx.createAnalyser(); oreja.fftSize = 2048; M.sale.connect(oreja) }
		const d = new Float32Array(2048); oreja.getFloatTimeDomainData(d); let e = 0, p = 0
		for (const x of d) { e += x * x; p = Math.max(p, Math.abs(x)) }
		return [Math.sqrt(e / 2048), p]
	}
	S.como = () => ({ hay: S.hay, estado: ctx ? ctx.state : 'sin despertar', indice: !!indice, listas: S.listas, tomas: tomas.length, puesta, bucles: M ? Object.keys(M.bucles) : [], cuenta: S.cuenta, oidas: S.oidas, errores: S.errores })
})()
