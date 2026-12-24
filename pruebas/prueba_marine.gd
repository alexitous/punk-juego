extends "res://pruebas/base_prueba.gd"
## El cuerpo de los marines: la malla encaja en el esqueleto del personaje, las habilidades la encuentran por su nombre, va de rojo y lleva sus armas.
## Con pantalla deja fotos: los tres juntos, uno por los cuatro lados, de cerca y con sus posturas. Las de cada arma, en prueba_poses.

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
	var grupo: Array[Marine] = []
	for i in 3:
		var b: Marine = juego._marine(["fusil", "sable", "fusil"][i], Vector3((i - 1) * 1.1, 0, 0))
		b.pelea = false
		grupo.append(b)
	await _espera(60)
	var tri := 0
	for b in grupo:
		var esq: Skeleton3D = b._modelo.find_children("*", "Skeleton3D", true, false)[0]
		var m := esq.get_node_or_null("Sombra") as MeshInstance3D
		_comprueba("%s: las habilidades encuentran su malla" % b.rotulo(), m != null and m.skin != null)
		var faltan := range(m.skin.get_bind_count()).filter(func(i: int) -> bool: return esq.find_bone(m.skin.get_bind_name(i)) < 0)
		_comprueba("%s: sus %d huesos estan en el esqueleto" % [b.rotulo(), m.skin.get_bind_count()], faltan.is_empty())
		tri = 0
		for i in m.mesh.get_surface_count():
			tri += m.mesh.surface_get_array_index_len(i) / 3
		var suya: Node3D = b._fusil if b.arma == Marine.Arma.FUSIL else b._sable
		var otra: Node3D = b._sable if b.arma == Marine.Arma.FUSIL else b._fusil
		var mano := esq.global_transform * esq.get_bone_global_pose(esq.find_bone("hand_r"))
		var lejos := (suya.global_position - mano * (PosesFusil.PALMA * Vector3(-1, 1, 1))).length()
		_comprueba("%s: lleva solo su arma y la empuna (a %.0f mm de la palma)" % [b.rotulo(), lejos * 1000.0], suya.is_visible_in_tree() and not otra.is_visible_in_tree() and lejos < 0.03)
	_comprueba("%d triangulos cada uno" % tri, tri > 1000 and tri <= TOPE)
	Tintero.tizna(grupo[0], 0.0)
	_comprueba("el rojo no se pierde si se mete en la tinta", (grupo[0]._piel.get_shader_parameter("color_zona") as Color).is_equal_approx(Marine.ROJO))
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
