extends "res://pruebas/base_prueba.gd"
## Lo comun a las pruebas de Eclipse: rivales quietos, toques y nodos que quedan.

var j: Jugador
var b: Botonera


## Aparta y congela a los dos de siempre y pone la fruta
func _prepara() -> void:
	j = juego.jugador
	b = juego.botonera
	await _come("eclipse")
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		_lejos(e)
	juego.camara.guinada = 0.0


func _lejos(e: Luchador) -> void:
	_pon(e, Vector3(0, 0, 90))


func _pon(e: Luchador, donde: Vector3) -> void:
	e.global_position = donde
	e.velocity = Vector3.ZERO
	e.empuje = Vector3.ZERO
	e.reset_physics_interpolation()


func _quietos(donde: Array) -> Array[Enemigo]:
	var l: Array[Enemigo] = []
	for p: Vector3 in donde:
		l.append(_enemigo(Enemigo.Tipo.PEGADOR, p, false))
	return l


func _toque(i := 0, pasos := 2) -> void:
	_toca(1, b.centro(i), true)
	await _espera(pasos)
	_toca(1, b.centro(i), false)


func _vidas(l: Array[Enemigo]) -> Array:
	return l.map(func(e: Enemigo) -> float: return e.vida)


func _perdido(l: Array[Enemigo]) -> Array:
	return l.map(func(e: Enemigo) -> float: return snappedf(e.vida_maxima - e.vida, 0.1))


func _sana(l: Array[Enemigo]) -> void:
	for e in l:
		e.vida = e.vida_maxima


## Nodos de Eclipse que siguen en la escena, por su guion
func _restos() -> Array:
	return juego.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
		var g: Script = n.get_script()
		return g != null and g.resource_path.contains("/eclipse/")).map(func(n: Node) -> String: return (n.get_script() as Script).resource_path.get_file())


func _libre() -> bool:
	return is_nan(j.apunta) and j._postura_meta == 0.0 and j._aire_meta == 0.0 and juego.camara.aleja == 0.0 and not j.intocable and not j.oculto and j.repertorio.en_marcha() == null
