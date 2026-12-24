extends "res://pruebas/base_prueba.gd"
## Cuantas veces por segundo se repinta cada pieza de la interfaz durante una pelea. Lo que mas procesador gastaba del juego era repintarla entera en cada cuadro

var _veces := {}


func _mira(n: CanvasItem, nombre: String) -> void:
	n.draw.connect(func() -> void: _veces[nombre] = _veces.get(nombre, 0) + 1)
	for h in n.get_children():
		if h is CanvasItem:
			_mira(h, nombre)
	n.child_entered_tree.connect(func(h: Node) -> void:
		if h is CanvasItem:
			_mira(h, nombre))


func _corre() -> void:
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	_mira(juego.botonera, "botones")
	_mira(juego.marcador, "marcador")
	for i in 3:
		juego._bot("", Vector3(3.0 * (i - 1), 0, -7)).pelea = true
	await _come("nimbo")
	juego.jugador.repertorio.cambia(Repertorio.Modo.FRUTA)
	await _espera(60)
	_veces.clear()
	var i := 0
	for k in 60 * 40:
		juego.jugador.vida = 100.0
		if k % 50 == 0:       # el jugador lanza una habilidad casi cada segundo
			juego.botonera._pulsa(i % 5)
		elif k % 50 == 25:
			juego.botonera._suelta(i % 5)
			i += 1
		await _espera(1)
	var b: float = _veces.get("botones", 0) / 40.0
	var m: float = _veces.get("marcador", 0) / 40.0
	print("-- repintados por segundo en plena pelea: botones %.0f, marcador %.0f" % [b, m])
	_comprueba("los botones se repintan solo cuando cambian (%.0f por segundo)" % b, b < 60.0)
	_comprueba("y las barras de vida y los textos, tambien (%.0f por segundo)" % m, m < 60.0)
