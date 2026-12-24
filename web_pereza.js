// Godot compila de entrada las cuatro variantes de cada sombreador (normal, copias, profundidad, profundidad de copias) con todas las luces, y luego aparte las
// que de verdad usa. De 332 programas solo llegaban a dibujar 95: dos tercios de la carga, y del paron al estrenar una fruta, se iban en programas que no
// se usan nunca. Aqui cada uno se apunta y no se compila hasta que se va a dibujar con el. Mientras tanto se contesta al motor lo que espera oir: que ha
// compilado bien, que uniformes tiene (leidos de su propio codigo) y donde estan. Lo que les ponga se guarda y se les da al compilarlos.
// El orden de preguntas es el de ShaderGLES3::_compile_specialization (drivers/gles3/shader_gles3.cpp): al cambiar de version de Godot, revisarlo.
// Con ?sinpereza=1, como venia, para comparar. Con ?revisa=1 comprueba al compilar cada uno que no se haya escapado ningun uniforme.
if (window.WebGL2RenderingContext && !/[?&]sinpereza=1/.test(location.search)) {
	const P = WebGL2RenderingContext.prototype, G = {}, REVISA = /[?&]revisa=1/.test(location.search), COMPILADO = 0x8B81, ENLAZADO = 0x8B82, UNIFORMES = 0x8B86, NO_HAY = 0xFFFFFFFF
	for (const f of Object.getOwnPropertyNames(P)) if (typeof Object.getOwnPropertyDescriptor(P, f).value === 'function') G[f] = P[f]
	const cuenta = window.pereza = { apuntados: 0, compilados: 0 }
	let actual = null               // el programa que el motor cree tener puesto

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

	const compila = (gl, p) => {
		const e = p.pereza, dice = REVISA && new Set(uniformes(p).map(u => u.name)); p.pereza = null; cuenta.compilados++
		for (const s of p.sombras) if (s.codigo !== undefined) { G.shaderSource.call(gl, s, s.codigo); s.codigo = undefined; G.compileShader.call(gl, s) }
		G.linkProgram.call(gl, p)
		if (!G.getProgramParameter.call(gl, p, ENLAZADO)) console.error('ERROR: un sombreador no compila: ' + G.getProgramInfoLog.call(gl, p) + p.sombras.map(s => G.getShaderInfoLog.call(gl, s)).join(' '))
		G.useProgram.call(gl, p)
		for (const s of e.sitios.values()) { s.real = G.getUniformLocation.call(gl, p, s.nombre); if (s.puesto && s.real) s.puesto[0].call(gl, s.real, ...s.puesto[1]) }
		for (const [n, b] of e.enlaces) { const i = G.getUniformBlockIndex.call(gl, p, n); if (i !== NO_HAY) G.uniformBlockBinding.call(gl, p, i, b) }
		if (REVISA) for (let i = G.getProgramParameter.call(gl, p, UNIFORMES) - 1; i >= 0; i--) { const u = G.getActiveUniform.call(gl, p, i), n = u.name.replace(/\[0\]$/, ''); if (!dice.has(n) && G.getUniformLocation.call(gl, p, u.name)) console.error('ERROR: a web_pereza.js se le escapa el uniforme ' + u.name) }
	}

	P.shaderSource = function (s, codigo) { s.codigo = codigo }
	P.compileShader = function (s) { if (s.codigo === undefined) G.compileShader.call(this, s) }
	P.getShaderParameter = function (s, que) { return s.codigo !== undefined && que === COMPILADO ? true : G.getShaderParameter.call(this, s, que) }
	P.getShaderInfoLog = function (s) { return s.codigo !== undefined ? '' : G.getShaderInfoLog.call(this, s) }
	P.getShaderSource = function (s) { return s.codigo !== undefined ? s.codigo : G.getShaderSource.call(this, s) }
	P.attachShader = function (p, s) { (p.sombras ||= []).push(s); G.attachShader.call(this, p, s) }
	P.linkProgram = function (p) {
		if (!p.sombras || p.sombras.some(s => s.codigo === undefined)) return G.linkProgram.call(this, p)
		p.pereza = { sitios: new Map(), bloques: [], enlaces: [], uniformes: null, visto: false }; cuenta.apuntados++
	}
	P.deleteProgram = function (p) { if (p) p.pereza = null; G.deleteProgram.call(this, p) }
	P.getProgramParameter = function (p, que) {
		if (p && p.pereza) { if (que === ENLAZADO) return true; if (que === UNIFORMES) return uniformes(p).length; compila(this, p); G.useProgram.call(this, actual) }
		return G.getProgramParameter.call(this, p, que)
	}
	P.getActiveUniform = function (p, i) { return p.pereza ? uniformes(p)[i] : G.getActiveUniform.call(this, p, i) }
	P.getUniformLocation = function (p, nombre) {
		const e = p.pereza; if (!e) return G.getUniformLocation.call(this, p, nombre)
		let s = e.sitios.get(nombre); if (!s) e.sitios.set(nombre, s = new Sitio(p, nombre)); return s
	}
	P.getUniformBlockIndex = function (p, nombre) { const e = p.pereza; return e ? e.bloques.push(nombre) - 1 : G.getUniformBlockIndex.call(this, p, nombre) }
	P.uniformBlockBinding = function (p, i, donde) { const e = p.pereza; if (e) e.enlaces.push([e.bloques[i], donde]); else G.uniformBlockBinding.call(this, p, i, donde) }
	// el motor lo pone una vez nada mas enlazarlo, solo para preguntar por sus uniformes; a la segunda ya es para dibujar
	P.useProgram = function (p) {
		actual = p; const e = p && p.pereza
		if (e) { if (!e.visto) { e.visto = true; return } compila(this, p) }
		G.useProgram.call(this, p)
	}
	for (const f in G) if (/^uniform(\d|Matrix)/.test(f)) {
		const pon = G[f]; P[f] = function (l, ...a) { if (l instanceof Sitio) { if (l.programa.pereza) { l.puesto = [pon, copia(a)]; return } l = l.real } pon.call(this, l, ...a) }
	}
	// por si se dibuja sin haberlo puesto dos veces, y todo lo demas que se le puede preguntar a un programa: compilarlo y que conteste el
	for (const f of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'drawRangeElements', 'beginTransformFeedback']) {
		const o = P[f]; P[f] = function (...a) { if (actual && actual.pereza) { compila(this, actual); G.useProgram.call(this, actual) } o.apply(this, a) }
	}
	for (const f of ['getAttribLocation', 'getActiveAttrib', 'getProgramInfoLog', 'getActiveUniforms', 'getActiveUniformBlockName', 'getActiveUniformBlockParameter', 'getUniformIndices', 'getFragDataLocation', 'getTransformFeedbackVarying', 'getAttachedShaders', 'validateProgram', 'detachShader', 'getUniform']) {
		const o = P[f]; P[f] = function (p, ...a) { if (p && p.pereza) { compila(this, p); G.useProgram.call(this, actual && !actual.pereza ? actual : null) } return o.apply(this, [p, ...a.map(x => x instanceof Sitio ? x.real : x)]) }
	}
}
