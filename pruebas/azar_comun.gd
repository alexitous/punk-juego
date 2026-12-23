extends "res://pruebas/base_prueba.gd"
## Lo que comparten las pruebas de la fruta Azar. La suerte se fija con AzarSuerte.fija(...), para comprobar cada resultado.

var j: Jugador
var b: Botonera


## Come la fruta, aparta a los dos enemigos de siempre y deja la camara mirando hacia -Z
func _prepara() -> void:
	j = juego.jugador
	b = juego.botonera
	await _espera(20)
	await _come("azar")
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	for e: Enemigo in juego.enemigos:   # despiertos pero parados: si el primero duerme, el primer toque despierta a todos
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(300.0, 0.0, 300.0)
		e.reset_physics_interpolation()
	await _al_centro()


## El jugador, en el origen y sin nada puesto; la camara, a su espalda
func _al_centro(cabeceo := 0.24, distancia := 3.6) -> void:
	j.global_position = Vector3.ZERO
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.vida = j.vida_maxima
	j.rumbo = PI
	j.rotation.y = PI
	j.reset_physics_interpolation()
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = cabeceo
	juego.camara.distancia = distancia
	juego.camara._sin_tocar = 0.0
	await _espera(3)
	juego.camara.coloca()


func _t(i: int) -> Tecnica:
	return j.repertorio.fruta[i]


## Enemigo quieto, dormido, en ese sitio
func _planton(donde: Vector3, tipo := Enemigo.Tipo.PEGADOR) -> Enemigo:
	return _enemigo(tipo, donde, false)


## Lo deja como nuevo en ese sitio
func _pon(e: Luchador, donde: Vector3) -> void:
	e.vida = e.vida_maxima
	e.empuje = Vector3.ZERO
	e.global_position = donde
	e.reset_physics_interpolation()


func _quita(e: Enemigo) -> void:
	juego.enemigos.erase(e)
	e.queue_free()


func _pulsa(i: int, cuadros := 3, dedo := 1) -> void:
	_toca(dedo, b.centro(i), true)
	await _espera(cuadros)
	_toca(dedo, b.centro(i), false)
	await _espera(1)


## Nodos de la fruta que siguen en escena
func _restos() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n.get_script() != null and not n.is_queued_for_deletion() and String(n.get_script().get_global_name()).begins_with("Azar"))


func _uno(clase: Variant) -> Node:
	for n in juego.get_children():
		if is_instance_of(n, clase) and not n.is_queued_for_deletion():
			return n
	return null


## Ni anda vuelto, ni con los brazos arriba, ni con la camara cambiada, ni intocable
func _libre() -> bool:
	return j.repertorio.en_marcha() == null and is_nan(j.apunta) and j._postura_meta == 0.0 and j._aire_meta == 0.0 and j.camara.aleja == 0.0 and j.camara.objetivo == j and not j.intocable and not j.oculto


func _espera_libre(tope := 400) -> void:
	for k in tope:
		if _libre() and _restos().is_empty():
			return
		await _espera(1)


## Una pared de las del escenario: capa 1
func _pared(donde: Vector3, tam: Vector3) -> StaticBody3D:
	var p := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	(f.shape as BoxShape3D).size = tam
	p.add_child(f)
	p.position = donde
	juego.add_child(p)
	return p


## Un domo ajeno alrededor de un enemigo
func _domo_de(e: Luchador) -> Domo:
	var d := Domo.new()
	d.duenno = e
	juego.add_child(d)
	return d
