extends "res://pruebas/base_prueba.gd"
## Los marines: la malla encaja en el esqueleto del personaje, cambia de color con la fruta y las habilidades la encuentran por su nombre.
## Con pantalla deja fotos: los tres juntos, uno por los cuatro lados, de cerca y con sus posturas.

const TOPE := 6500            ## triangulos de cada uno

var _cam: Camera3D


func _mira(c: Vector3, azimut: float, alto: float, sube := 0.05) -> void:
	_cam.fov = 24.0
	var r := alto * 0.5 / tan(deg_to_rad(12.0))
	var a := deg_to_rad(azimut)
	_cam.global_position = c + Vector3(sin(a) * r, r * sube, cos(a) * r)
	_cam.look_at(c)
	_cam.current = true


func _corre() -> void:
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	await _espera(5)
	juego.jugador.global_position = Vector3(0, 0, 60)
	var frutas := ["idolo", "panal", "nimbo"]
	var grupo: Array[Bot] = []
	for i in 3:
		var b := Bot.new()
		b.humano = juego.jugador
		b.primera = frutas[i]
		b.pelea = false
		juego.add_child(b)
		b.global_position = Vector3((i - 1) * 1.1, 0, 0)
		grupo.append(b)
	await _espera(60)
	var tri := 0
	for b in grupo:
		var esq: Skeleton3D = b._modelo.find_children("*", "Skeleton3D", true, false)[0]
		var m := esq.get_node_or_null("Sombra") as MeshInstance3D
		_comprueba("%s: las habilidades encuentran su malla" % b.repertorio.id_fruta, m != null and m.skin != null)
		var faltan := range(m.skin.get_bind_count()).filter(func(i: int) -> bool: return esq.find_bone(m.skin.get_bind_name(i)) < 0)
		_comprueba("%s: sus %d huesos estan en el esqueleto" % [b.repertorio.id_fruta, m.skin.get_bind_count()], faltan.is_empty())
		tri = 0
		for i in m.mesh.get_surface_count():
			tri += m.mesh.surface_get_array_index_len(i) / 3
		_comprueba("%s: lleva el color de su fruta" % b.repertorio.id_fruta, (b._piel.get_shader_parameter("color_zona") as Color).is_equal_approx(b.color()))
	_comprueba("%d triangulos cada uno" % tri, tri > 1000 and tri <= TOPE)
	var antes := grupo[0].color()
	grupo[0]._estrena("abismo")
	_comprueba("al volver con otra fruta cambia de color", not antes.is_equal_approx(grupo[0]._piel.get_shader_parameter("color_zona")))
	Tintero.tizna(grupo[0], 0.0)
	_comprueba("y no lo pierde si se mete en la tinta", (grupo[0]._piel.get_shader_parameter("color_zona") as Color).is_equal_approx(grupo[0].color()))
	if DisplayServer.get_name() == "headless":
		return
	_cam = Camera3D.new()
	juego.add_child(_cam)
	juego.camara.set_process(false)
	juego.entrada.get_parent().visible = false
	await _espera(60)
	for b in grupo:
		b.set_physics_process(false)
		b.rotation.y = 0.0
	_mira(Vector3(0, 0.95, 0), 12, 2.3)
	await _foto("tres")
	for v in [["frente", 0.0], ["lado", 90.0], ["espalda", 180.0], ["tres_cuartos", 40.0]]:
		_mira(Vector3(0, 0.95, 0), v[1], 2.1)
		grupo[0].visible = false
		grupo[2].visible = false
		await _foto(v[0])
	_mira(Vector3(0, 1.62, 0), 14, 0.62)
	await _foto("cara")
	_mira(Vector3(0, 1.45, 0), 155, 0.85, 0.35)
	await _foto("nuca")
	for v in [["corre", 6.6, 55.0], ["anda", 1.6, 40.0]]:
		grupo[1].rapidez = v[1]
		for k in 70:
			grupo[1]._anima(1.0 / 60.0)
			await get_tree().process_frame
		_mira(Vector3(0, 0.95, 0), v[2], 2.1)
		await _foto(v[0])
	grupo[1].rapidez = 0.0
	for g: String in ["golpe2", "tajo3", "lanza", "mazazo"]:
		for k in 50:
			grupo[1]._anima(1.0 / 60.0)
			await get_tree().process_frame
		grupo[1].gesto(g)
		for k in 14:
			grupo[1]._anima(1.0 / 60.0)
			await get_tree().process_frame
		_mira(Vector3(0, 0.95, 0), 30, 2.3)
		await _foto("gesto_" + g)
