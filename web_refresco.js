// Un MultiMesh (lunas, nubes, cristales, plantas...) se dibujaba a veces con los datos de otra cosa: planos negros enormes que tapaban la pantalla.
// Leidos de vuelta en ese mismo momento, la memoria, sus punteros y los datos eran los correctos: es el navegador el que se queda con lo que tenia
// enlazado de antes cuando el motor cambia los datos de las copias y nada mas. Con la fruta Orbita pasaba en casi todas las partidas en Chrome sin
// tarjeta grafica (ANGLE sobre Vulkan). Volver a enlazar la malla justo antes de dibujar le obliga a mirar; reenviar los datos no sirve.
// Con ?sinrefresco=1, como venia, para comparar: node pruebas/negro.mjs salida/web 2 <carpeta> "&frutas=orbita&sinrefresco=1"
if (window.WebGL2RenderingContext && !/[?&]sinrefresco=1/.test(location.search)) {
	const P = WebGL2RenderingContext.prototype, une = P.bindVertexArray, borra = P.deleteVertexArray, conIndices = P.drawElementsInstanced, sueltos = P.drawArraysInstanced
	let malla = null
	P.bindVertexArray = function (m) { malla = m; une.call(this, m) }
	P.deleteVertexArray = function (m) { if (m === malla) malla = null; borra.call(this, m) }
	P.drawElementsInstanced = function (modo, n, tipo, desde, copias) { une.call(this, null); une.call(this, malla); conIndices.call(this, modo, n, tipo, desde, copias) }
	P.drawArraysInstanced = function (modo, desde, n, copias) { une.call(this, null); une.call(this, malla); sueltos.call(this, modo, desde, n, copias) }
}
