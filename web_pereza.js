// Godot compila de entrada las cuatro variantes de cada sombreador (normal, copias, profundidad, profundidad de copias) con todas las luces, y luego aparte las
// que de verdad usa. De 332 programas solo llegaban a dibujar 95: dos tercios de la carga, y del paron al estrenar una fruta, se iban en programas que no
// se usan nunca. Aqui cada uno se apunta y no se compila hasta que se va a dibujar con el. Mientras tanto se contesta al motor lo que espera oir: que ha
// compilado bien, que uniformes tiene (leidos de su propio codigo) y donde estan. Lo que les ponga se guarda y se les da al compilarlos.
// Durante la carga se compila en el momento. Ya jugando (`pereza.jugando`, lo pone principal.gd), los de los materiales van a una cola y lo que los necesita no
// se dibuja hasta que estan: en paralelo si el navegador sabe, y si no, un rato en cada cuadro. Asi preparar una fruta no para el juego.
// El orden de preguntas es el de ShaderGLES3::_compile_specialization (drivers/gles3/shader_gles3.cpp): al cambiar de version de Godot, revisarlo.
// Con ?sinpereza=1, como venia, para comparar. Con ?revisa=1 comprueba al compilar cada uno que no se haya escapado ningun uniforme.
if (window.WebGL2RenderingContext && !/[?&]sinpereza=1/.test(location.search)) {
	const P = WebGL2RenderingContext.prototype, G = {}, REVISA = /[?&]revisa=1/.test(location.search), COMPILADO = 0x8B81, ENLAZADO = 0x8B82, UNIFORMES = 0x8B86, ACABADO = 0x91B1, NO_HAY = 0xFFFFFFFF
	const RATO = 40                 // milisegundos de cada cuadro que se dedican a la cola
	const PLAZO = 8000              // y los que se espera a uno en paralelo antes de exigirlo
	const TANDA = 2                 // programas que se estrenan como mucho en un cuadro: dibujar por primera vez con uno tambien cuesta
	for (const f of Object.getOwnPropertyNames(P)) if (typeof Object.getOwnPropertyDescriptor(P, f).value === 'function') G[f] = P[f]
	const cuenta = window.pereza = { jugando: false, faltan: 0, paralelo: false, apuntados: 0, compilados: 0 }
	let gl = null, actual = null, cola = []               // `actual`: el programa que el motor cree tener puesto

	// donde esta un uniforme de un programa que aun no se ha compilado, con lo ultimo que le han puesto
	class Sitio { constructor(programa, nombre) { this.programa = programa; this.nombre = nombre; this.real = null; this.puesto = null } }

	// los uniformes sueltos que declara un codigo. Los de los bloques no hacen falta: van por el bloque
	const declara = (codigo, lista) => {
		for (let i = codigo.indexOf('uniform '); i >= 0; i = codigo.indexOf('uniform ', i + 8)) {
			const t = codigo.slice(i + 8, codigo.indexOf(';', i)); if (t.includes('{')) continue
			for (const v of t.replace(/^\s*(?:(?:highp|mediump|lowp)\s+)?\w+\s+/, '').split(',')) { const m = /^\s*(\w+)\s*(?:\[\s*(\w+)\s*\])?/.exec(v); if (m && !lista.has(m[1])) lista.set(m[1], { name: m[1], type: 0, size: m[2] ? +m[2] || 256 : 1 }) }
		}
	}
	const uniformes = p => { const e = p.pereza; if (!e.uniformes) { const l = new Map(); for (const s of p.sombras) declara(s.codigo, l); e.uniformes = [...l.values()] } return e.uniformes }
	// los datos vienen dentro de la memoria del juego, que cambia: se copia el trozo
	const copia = a => { const i = a.findIndex(ArrayBuffer.isView); if (i < 0) return a; const d = a[i + 1] || 0; return [...a.slice(0, i), a[i].slice(d, a[i + 2] ? d + a[i + 2] : undefined)] }

	const encarga = p => {
		uniformes(p); p.pereza.desde = performance.now()
		for (const s of p.sombras) if (s.codigo !== undefined) { G.shaderSource.call(gl, s, s.codigo); s.codigo = undefined; G.compileShader.call(gl, s) }
		G.linkProgram.call(gl, p)
	}
	// a partir de aqui es un programa como otro cualquiera. Lo deja puesto
	const remata = p => {
		const e = p.pereza; p.pereza = null; cuenta.compilados++
		if (!G.getProgramParameter.call(gl, p, ENLAZADO)) console.error('ERROR: un sombreador no compila: ' + G.getProgramInfoLog.call(gl, p) + p.sombras.map(s => G.getShaderInfoLog.call(gl, s)).join(' '))
		G.useProgram.call(gl, p)
		for (const s of e.sitios.values()) { s.real = G.getUniformLocation.call(gl, p, s.nombre); if (s.puesto && s.real) s.puesto[0].call(gl, s.real, ...s.puesto[1]) }
		for (const [n, b] of e.enlaces) { const i = G.getUniformBlockIndex.call(gl, p, n); if (i !== NO_HAY) G.uniformBlockBinding.call(gl, p, i, b) }
		if (REVISA) { const dice = new Set(e.uniformes.map(u => u.name)); for (let i = G.getProgramParameter.call(gl, p, UNIFORMES) - 1; i >= 0; i--) { const u = G.getActiveUniform.call(gl, p, i), n = u.name.replace(/\[0\]$/, ''); if (!dice.has(n) && G.getUniformLocation.call(gl, p, u.name)) console.error('ERROR: a web_pereza.js se le escapa el uniforme ' + u.name) } }
	}
	const compila = p => { if (!p.pereza.desde) encarga(p); remata(p) }
	const como_estaba = () => G.useProgram.call(gl, actual && !actual.pereza ? actual : null)

	// en cada cuadro, antes que el motor: un rato de cola. Siempre avanza al menos uno
	const paso = () => {
		if (cola.length) {
			const t = performance.now(); let estrena = 0; const queda = () => estrena < TANDA && performance.now() - t < RATO
			cola = cola.filter(p => {
				const e = p.pereza; if (!e) return false
				if (!e.desde) { if (queda()) { if (cuenta.paralelo) encarga(p); else { compila(p); estrena++; return false } } return true }
				if (!queda() || !(G.getProgramParameter.call(gl, p, ACABADO) || t - e.desde > PLAZO)) return true
				remata(p); estrena++; return false
			})
			como_estaba()
		}
		cuenta.faltan = cola.length; requestAnimationFrame(paso)
	}
	requestAnimationFrame(paso)
	// true si ya se puede dibujar con el programa puesto
	const listo = () => {
		const e = actual.pereza; if (!cuenta.jugando || !e.material) { compila(actual); return true }
		if (!e.en_cola) { e.en_cola = true; cola.push(actual) } return false
	}

	P.shaderSource = function (s, codigo) { s.codigo = codigo }
	P.compileShader = function (s) { if (s.codigo === undefined) G.compileShader.call(this, s) }
	P.getShaderParameter = function (s, que) { return s.codigo !== undefined && que === COMPILADO ? true : G.getShaderParameter.call(this, s, que) }
	P.getShaderInfoLog = function (s) { return s.codigo !== undefined ? '' : G.getShaderInfoLog.call(this, s) }
	P.getShaderSource = function (s) { return s.codigo !== undefined ? s.codigo : G.getShaderSource.call(this, s) }
	P.attachShader = function (p, s) { (p.sombras ||= []).push(s); G.attachShader.call(this, p, s) }
	P.linkProgram = function (p) {
		if (!gl) { gl = this; cuenta.paralelo = !!gl.getExtension('KHR_parallel_shader_compile') }
		if (!p.sombras || p.sombras.some(s => s.codigo === undefined)) return G.linkProgram.call(this, p)
		// los de los materiales se dibujan en cada cuadro y pueden faltar en alguno; otros, como el cielo, se dibujan una vez y ya no se repiten
		p.pereza = { material: p.sombras[0].codigo.includes('SceneDataBlock'), sitios: new Map(), bloques: [], enlaces: [], uniformes: null, desde: 0, en_cola: false }; cuenta.apuntados++
	}
	P.deleteProgram = function (p) { if (p) p.pereza = null; G.deleteProgram.call(this, p) }
	P.getProgramParameter = function (p, que) {
		if (p && p.pereza) { if (que === ENLAZADO) return true; if (que === UNIFORMES) return uniformes(p).length; compila(p); como_estaba() }
		return G.getProgramParameter.call(this, p, que)
	}
	P.getActiveUniform = function (p, i) { return p.pereza ? uniformes(p)[i] : G.getActiveUniform.call(this, p, i) }
	P.getUniformLocation = function (p, nombre) {
		const e = p.pereza; if (!e) return G.getUniformLocation.call(this, p, nombre)
		let s = e.sitios.get(nombre); if (!s) e.sitios.set(nombre, s = new Sitio(p, nombre)); return s
	}
	P.getUniformBlockIndex = function (p, nombre) { const e = p.pereza; return e ? e.bloques.push(nombre) - 1 : G.getUniformBlockIndex.call(this, p, nombre) }
	P.uniformBlockBinding = function (p, i, donde) { const e = p.pereza; if (e) e.enlaces.push([e.bloques[i], donde]); else G.uniformBlockBinding.call(this, p, i, donde) }
	P.useProgram = function (p) { actual = p; if (!p || !p.pereza) G.useProgram.call(this, p) }
	for (const f in G) if (/^uniform(\d|Matrix)/.test(f)) {
		const pon = G[f]; P[f] = function (l, ...a) { if (l instanceof Sitio) { if (l.programa.pereza) { l.puesto = [pon, copia(a)]; return } l = l.real } pon.call(this, l, ...a) }
	}
	for (const f of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'drawRangeElements', 'beginTransformFeedback']) {
		const o = P[f]; P[f] = function (...a) { if (!actual || !actual.pereza || listo()) o.apply(this, a) }
	}
	// a todo lo demas que se le pregunte a un programa, que conteste el
	for (const f of ['getAttribLocation', 'getActiveAttrib', 'getProgramInfoLog', 'getActiveUniforms', 'getActiveUniformBlockName', 'getActiveUniformBlockParameter', 'getUniformIndices', 'getFragDataLocation', 'getTransformFeedbackVarying', 'getAttachedShaders', 'validateProgram', 'detachShader', 'getUniform']) {
		const o = P[f]; P[f] = function (p, ...a) { if (p && p.pereza) { compila(p); como_estaba() } return o.apply(this, [p, ...a.map(x => x instanceof Sitio ? x.real : x)]) }
	}
}
