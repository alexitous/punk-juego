extends "res://pruebas/base_prueba.gd"
## Lo que comparten las pruebas de la fruta Tinta: la escena preparada, toques en los huecos y recuento de lo que queda puesto.

var j: Jugador
var b: Botonera


## Fruta puesta, los dos enemigos de siempre lejos y congelados, y el personaje de espaldas a la camara
func _empieza() -> void:
	j = juego.jugador
	b = juego.botonera
	await _come("tinta")
	for i in 2:
		var e: Enemigo = juego.enemigos[i]
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(20.0 * i, 0.0, 200.0)
	_coloca()
	await _espera(30)


func _coloca(donde := Vector3.ZERO) -> void:
	j.global_position = donde
	j.rumbo = PI
	j.rapidez = 0.0
	j.reset_physics_interpolation()
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.22
	juego.camara.coloca()


func _baja(i: int, dedo := 1) -> void:
	_toca(dedo, b.centro(i), true)


func _sube(i: int, dedo := 1) -> void:
	_toca(dedo, b.centro(i), false)


func _tap(i: int, cuadros := 3) -> void:
	_baja(i)
	await _espera(cuadros)
	_sube(i)
	await _espera(1)


## Enemigo quieto delante, a esos metros
func _blanco(x: float, z: float, despierto := false) -> Enemigo:
	return _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(x, 0.0, -z), despierto)


func _retira(e: Enemigo) -> void:
	juego.enemigos.erase(e)
	e.queue_free()


func _domo(e: Luchador) -> Domo:
	var d := Domo.new()
	d.duenno = e
	juego.add_child(d)
	return d


## Nodos de la fruta que siguen en la escena
func _restos() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).resource_path.contains("/tinta/") and not n.is_queued_for_deletion())


## El personaje no conserva ningun estado de una habilidad
func _limpio() -> bool:
	return not j.oculto and not j.intocable and is_nan(j.apunta) and j._modelo.visible and absf(j._modelo.position.y) < 0.001 and j.repertorio.en_marcha() == null and j._postura_meta == 0.0 and j._aire_meta == 0.0 and juego.camara.aleja == 0.0
