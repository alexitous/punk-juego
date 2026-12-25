extends "res://pruebas/base_prueba.gd"
## La lista de elegir fruta: se arrastra con el dedo, se come la que se toca, no tapa los mandos y no se repinta mientras corre. De pie y tumbada, con las que
## hay y con treinta y siete (repitiendo las que hay hasta que esten todas).

const TOTAL := 37

var b: Botonera
var j: Jugador
var _pintadas := 0


func _corre() -> void:
	j = juego.jugador
	b = juego.botonera
	b._rollo.draw.connect(func() -> void: _pintadas += 1)
	var son := Frutas.TODAS.duplicate()
	for de_pie: bool in [false, true]:
		get_window().size = Vector2i(720, 1560) if de_pie else Vector2i(1600, 720)
		await _espera(20)
		_comprueba("la pantalla esta %s (%s)" % ["de pie" if de_pie else "tumbada", b.size], (b.size.y > b.size.x) == de_pie)
		await _prueba("de pie" if de_pie else "tumbada", son.size())
		while Frutas.TODAS.size() < TOTAL:
			Frutas.TODAS.append(son[Frutas.TODAS.size() % son.size()])
		await _prueba("de pie" if de_pie else "tumbada", TOTAL)
		await _arrastrada("de pie" if de_pie else "tumbada")
		Frutas.TODAS.assign(son)
		await _espera(4)
	get_window().size = Vector2i(1600, 720)
	await _espera(10)
	_comprueba("y todo queda como estaba", Frutas.TODAS == son and not b._abierta)


func _abre() -> void:
	if b._abierta:
		_toca(1, b.caja_fruta().get_center(), true)
		await _espera(2)
		_toca(1, b.caja_fruta().get_center(), false)
		await _espera(2)
	_toca(1, b.caja_fruta().get_center(), true)
	await _espera(2)
	_toca(1, b.caja_fruta().get_center(), false)
	await _espera(3)


func _toque(p: Vector2) -> void:
	_toca(1, p, true)
	await _espera(2)
	_toca(1, p, false)
	await _espera(3)


## Cabe, no pisa los mandos, y tocando cada una se come esa
func _prueba(como: String, cuantas: int) -> void:
	await _abre()
	await _foto("lista_%s_%d" % [como.replace(" ", "_"), cuantas])
	var q := b.caja_lista()
	var mandos := b.caja_selector() if b.size.y > b.size.x else Rect2(0.0, b.size.y, b.size.x, 1.0)
	_comprueba("%s, %d: la ventana cabe y no pisa los mandos (%s)" % [como, cuantas, q], b._abierta and b._ventana.visible and Rect2(Vector2.ZERO, b.size).encloses(q.grow(12.0)) and not q.grow(12.0).intersects(mandos))
	var suya := Frutas.TODAS.find(j.repertorio.id_fruta)
	_comprueba("%s, %d: al abrirla se ve la que lleva puesta" % [como, cuantas], q.has_point(b.caja_opcion(suya).get_center()))
	var niveles := Frutas.TODAS.slice(0, cuantas if cuantas < TOTAL else 1).map(func(id: String) -> int: return Frutas.PODER[id])
	_comprueba("%s, %d: de mas a menos nivel" % [como, cuantas], range(niveles.size() - 1).all(func(i: int) -> bool: return niveles[i] >= niveles[i + 1]))
	var mal := []
	for i in range(0, cuantas, 3 if cuantas < TOTAL else 5):
		await _abre()
		b.asoma(i)
		await _espera(1)
		var id: String = Frutas.TODAS[i]
		await _toque(b.caja_opcion(i).get_center())
		if j.repertorio.id_fruta != id or b._abierta:
			mal.append([i, id, j.repertorio.id_fruta])
	_comprueba("%s, %d: se come la que se toca y se cierra %s" % [como, cuantas, mal], mal.is_empty())


## Arrastrar no come ni cierra; se para en los dos extremos; al soltar sigue un poco; y despues se come la que ha quedado debajo del dedo
func _arrastrada(como: String) -> void:
	var antes: String = j.repertorio.id_fruta
	await _abre()
	b.asoma(0)
	await _espera(2)
	var c := b.caja_lista().get_center()
	var pintada := _pintadas
	_toca(1, c, true)
	await _espera(1)
	await _mueve(1, c, c + Vector2(0, -8), 2)
	await _espera(2)
	_comprueba("%s: un dedo que tiembla no la mueve (%.0f)" % [como, b._corre], b._corre == 0.0)
	for k in 8:
		await _mueve(1, c + Vector2(0, -20.0 * k), c + Vector2(0, -20.0 * (k + 1)), 1)
		await _espera(1)
	var va := b._corre
	_comprueba("%s: la lista sigue al dedo (%.0f de 160)" % [como, va], va > 130.0 and va <= 161.0 and b._abierta)
	_toca(1, c + Vector2(0, -160), false)
	await _espera(3)
	_comprueba("%s: soltarla despues de arrastrar no come ni cierra" % como, j.repertorio.id_fruta == antes and b._abierta)
	await _espera(90)
	var parada := b._corre
	await _espera(10)
	_comprueba("%s: corre un poco mas y se para (%.0f, %.0f)" % [como, va, parada], parada > va and b._corre == parada)
	_comprueba("%s: mientras tanto no se ha vuelto a pintar (%d)" % [como, _pintadas - pintada], _pintadas == pintada)
	# hasta el fondo, y de vuelta
	for vez in 2:
		var hacia := -1.0 if vez == 0 else 1.0
		for k in 8:
			_toca(1, c, true)
			await _espera(1)
			await _mueve(1, c, c + Vector2(0, 230.0 * hacia), 4)
			await _espera(1)
			_toca(1, c + Vector2(0, 230.0 * hacia), false)
			await _espera(4)
		await _espera(60)
		var q := b.caja_lista()
		var tope := b.caja_opcion(Frutas.TODAS.size() - 1).end.y if vez == 0 else b.caja_opcion(0).position.y
		_comprueba("%s: %s se para justo en el borde (%.0f, ventana de %.0f a %.0f)" % [como, "abajo" if vez == 0 else "arriba", tope, q.position.y, q.end.y], absf(tope - (q.end.y if vez == 0 else q.position.y)) < 1.5)
	# a medio camino, tocar come la que hay debajo
	b.asoma(TOTAL / 2)
	b._corre = minf(b._corre + 21.0, b._resto())
	await _espera(2)
	var i := b._opcion_en(c + Vector2(-60, 0))
	var id: String = Frutas.TODAS[i] if i >= 0 else ""
	if id == j.repertorio.id_fruta:
		i += 1
		id = Frutas.TODAS[i]
	await _toque(b.caja_opcion(i).get_center())
	_comprueba("%s: a medio arrastrar, se come la que esta debajo del dedo (%s, %s)" % [como, id, j.repertorio.id_fruta], id != "" and j.repertorio.id_fruta == id)
	# lo que queda fuera de la ventana no se puede tocar, y tocar fuera la cierra sin comer
	await _abre()
	b.asoma(0)
	await _espera(1)
	var ultima := b.caja_opcion(TOTAL - 1).get_center()
	antes = j.repertorio.id_fruta
	_comprueba("%s: lo que no se ve no se toca" % como, b._opcion_en(ultima) == -1)
	await _toque(Vector2(b.size.x * 0.5, b.size.y - 20.0))
	_comprueba("%s: tocar fuera la cierra y no come" % como, not b._abierta and j.repertorio.id_fruta == antes)
	# perder la pantalla con el dedo puesto no la deja enganchada
	await _abre()
	_toca(1, c, true)
	await _espera(1)
	b._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(2)
	_comprueba("%s: al perder la pantalla suelta el dedo" % como, b._dedos.is_empty())
	_toca(1, c, false)
	await _espera(1)
	await _toque(Vector2(b.size.x * 0.5, b.size.y - 20.0))
