// Las copias de un MultiMesh (lunas, nubes, cristales, plantas...) se dibujaban a veces con los datos de otra cosa: planos negros enormes que
// tapaban la pantalla. La memoria y sus punteros estaban bien, leidos de vuelta en ese mismo momento; es el navegador el que, cuando el motor cambia
// los datos de unas copias sin cambiar nada mas, se queda con lo que tenia enlazado de antes. Pasaba en nueve de cada diez partidas con la fruta Orbita
// en Chrome sin tarjeta grafica (ANGLE sobre Vulkan). Volver a enlazar la malla justo antes de dibujar le obliga a mirar. Con ?sinrefresco=1, como venia
if (window.WebGL2RenderingContext && !/[?&]sinrefresco=1/.test(location.search)) {
	const P = WebGL2RenderingContext.prototype, une = P.bindVertexArray, borra = P.deleteVertexArray, conIndices = P.drawElementsInstanced, sueltos = P.drawArraysInstanced
	let malla = null
	P.bindVertexArray = function (m) { malla = m; une.call(this, m) }
	P.deleteVertexArray = function (m) { if (m === malla) malla = null; borra.call(this, m) }
	P.drawElementsInstanced = function (modo, n, tipo, desde, copias) { une.call(this, null); une.call(this, malla); conIndices.call(this, modo, n, tipo, desde, copias) }
	P.drawArraysInstanced = function (modo, desde, n, copias) { une.call(this, null); une.call(this, malla); sueltos.call(this, modo, desde, n, copias) }
}
