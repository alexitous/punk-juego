extends "res://pruebas/base_prueba.gd"
## Lo comun de las pruebas de Hilvan: rivales quietos donde haga falta, camara a mano y repaso de que no queda nada puesto.

var j: Jugador
var b: Botonera
var cam: Camera3D


func _prepara() -> void:
	j = juego.jugador
	b = juego.botonera
	await _come("hilvan")
	for e: Enemigo in juego.enemigos:
		e.despierto = true     # si no, el primer toque despertaria tambien a los de la prueba
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 90)
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	juego.add_child(cam)
	juego.camara.lente.current = true
	await _espera(20)


func _tec(i: int) -> Tecnica:
	return j.repertorio.fruta[i]


## Todo a cero: el personaje en el centro mirando a -Z, con la camara detras
func _coloca(guinada := 0.0, cabeceo := 0.20) -> void:
	for k in 600:
		if j.repertorio.en_marcha() == null:
			break
		await _espera(1)
	for t in j.repertorio.fruta:
		t.recarga = 0.0
	j.global_position = Vector3.ZERO
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.rumbo = PI
	j.rotation.y = PI
	j.vida = j.vida_maxima
	j.reset_physics_interpolation()
	juego.camara.guinada = guinada
	juego.camara.cabeceo = cabeceo
	await _espera(4)


## Un rival nuevo, quieto pero vivo: encaja golpes y empujones, y no ataca
func _rival(donde: Vector3) -> Enemigo:
	return _enemigo(Enemigo.Tipo.PEGADOR, donde, false)


func _pon(e: Luchador, donde: Vector3) -> void:
	e.vida = e.vida_maxima
	e.empuje = Vector3.ZERO
	e.global_position = donde
	e.reset_physics_interpolation()


func _quita(e: Enemigo) -> void:
	juego.enemigos.erase(e)
	e.queue_free()


func _boton(i: int, cuadros := 3) -> void:
	_toca(1, b.centro(i), true)
	await _espera(cuadros)
	_toca(1, b.centro(i), false)


func _hasta(que: Callable, tope := 400) -> bool:
	for k in tope:
		if que.call():
			return true
		await _espera(1)
	return false


func _lejos(e: Luchador, p := Vector3.INF) -> float:
	var o := j.global_position if p == Vector3.INF else p
	return Vector2(e.global_position.x - o.x, e.global_position.z - o.z).length()


## Desde otro sitio
func _foto_de(nombre: String, centro: Vector3, desde: Vector3, fov := 45.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	cam.fov = fov if b.size.x > b.size.y else fov * 1.5
	cam.global_position = centro + desde
	cam.look_at(centro)
	cam.current = true
	await _foto(nombre)
	juego.camara.lente.current = true


## Nodos de la fruta que siguen en la escena
func _restos() -> Array:
	var l := []
	for n in juego.find_children("*", "", true, false):
		var g: Script = n.get_script()
		if g != null and g.resource_path.contains("/hilvan/") and not n.is_queued_for_deletion():
			l.append(g.get_global_name())
	return l


func _suelto(que: String) -> void:
	await _espera(220)
	_comprueba("%s: no queda nada puesto ni en escena %s" % [que, _restos()], _restos().is_empty() and is_nan(j.apunta) and j._postura_meta == 0.0 and j._aire_meta == 0.0 and j.camara.aleja == 0.0 and j.encaja == 1.0 and j.aplomo == 1.0 and j.repertorio.en_marcha() == null and j.transforma._partes.is_empty())
