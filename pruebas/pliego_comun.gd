extends "res://pruebas/base_prueba.gd"
## Lo que comparten las pruebas de la fruta Pliego: la escena preparada, toques en los huecos y recuento de lo que queda puesto.

## Muro de prueba: un plano que corta todo lo que lo cruza
class Tapia extends Barrera:
	var z := 0.0

	func corta(de: Vector3, a: Vector3, _radio: float) -> Dictionary:
		if (de.z - z) * (a.z - z) > 0.0 or is_equal_approx(de.z, a.z):
			return {}
		return {"punto": de.lerp(a, (z - de.z) / (a.z - de.z)), "normal": Vector3.BACK}


var j: Jugador
var b: Botonera
var _joy := Vector2.ZERO
var _aparte := Camera3D.new()


## Fruta puesta, los dos enemigos de siempre lejos y congelados, y el personaje de espaldas a la camara
func _empieza() -> void:
	j = juego.jugador
	b = juego.botonera
	juego.add_child(_aparte)
	await _come("pliego")
	for i in 2:
		var e: Enemigo = juego.enemigos[i]
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(20.0 * i, 0.0, 200.0)
	_coloca()
	await _espera(30)


func _coloca(donde := Vector3.ZERO, cabeceo := 0.22) -> void:
	j.global_position = donde
	j.rumbo = PI
	j.rapidez = 0.0
	j.empuje = Vector3.ZERO
	j.reset_physics_interpolation()
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = cabeceo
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


## Pulgar izquierdo: empuja el joystick hacia ese lado (y negativa: adelante). Con cero, lo suelta
func _joystick(hacia: Vector2) -> void:
	var c := Vector2(210.0, b.size.y - 200.0)
	if hacia == Vector2.ZERO:
		_toca(0, c + _joy, false)
	else:
		_toca(0, c, true)
		await _mueve(0, c, c + hacia, 3)
	_joy = hacia


func _tapia(e: Luchador, z: float) -> Tapia:
	var t := Tapia.new()
	t.duenno = e
	t.z = z
	juego.add_child(t)
	return t


## Pared de casa atravesada a esa z, en la capa 1 como las de la villa
func _pared(z: float) -> StaticBody3D:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(14.0, 5.0, 0.4)
	f.shape = caja
	c.add_child(f)
	c.position = Vector3(0.0, 2.5, z)
	juego.add_child(c)
	return c


## Enemigo delante, a esos metros
func _blanco(x: float, z: float, despierto := false) -> Enemigo:
	return _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(x, 0.0, -z), despierto)


func _retira(e: Enemigo) -> void:
	juego.enemigos.erase(e)
	e.queue_free()


func _lejos(e: Node3D) -> float:
	return PliegoPapel.en_plano(e.global_position, j.global_position)


## Un disparo suelto del enemigo hacia el jugador
func _bola(de: Luchador, donde: Vector3, va: Vector3) -> Proyectil:
	var p := Proyectil.new()
	p.de = de
	p.position = donde
	p.velocidad = va
	juego.add_child(p)
	return p


func _hay(clase: Variant) -> Node:
	for n in juego.get_children():
		if is_instance_of(n, clase) and not n.is_queued_for_deletion():
			return n
	return null


## Nodos de la fruta que siguen en la escena
func _restos() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n.get_script() != null and ((n.get_script() as Script).resource_path.contains("/pliego/") or n is PliegoTigre.Onda) and not n.is_queued_for_deletion())


## El personaje no conserva ningun estado de una habilidad
func _limpio() -> bool:
	return not j.oculto and not j.intocable and j.encaja == 1.0 and is_nan(j.apunta) and j._modelo.visible and j.repertorio.en_marcha() == null and j._postura_meta == 0.0 and j._aire_meta == 0.0 and juego.camara.aleja == 0.0 and juego.camara.lado == 0.0


func _listo(t: Tecnica) -> void:
	for k in 600:
		if not t.activa and j.repertorio.en_marcha() == null:
			break
		await _espera(1)
	t.recarga = 0.0


## La captura de este mismo fotograma, no la del siguiente
func _instante(nombre: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, nombre])
	RenderingServer.render_loop_enabled = false
	print("FOTO ", nombre, " dibujos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
