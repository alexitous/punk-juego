extends "res://pruebas/base_prueba.gd"
## Geoda entera en un combate de verdad: enemigos despiertos y toques al azar en los cinco botones, andando y girando la camara.
## Al final nada puede quedarse a medias. Tambien apunta lo que cuesta dibujar cada habilidad.

const MIAS := ["GeodaGuantes", "GeodaCoraza", "GeodaGrieta", "GeodaPuas", "GeodaRaja", "GeodaTrozos", "GeodaRamillete", "GeodaPrisma", "GeodaMenhir", "Apunte"]

var _antes := {}


## Llamadas de dibujo y triangulos de todo lo que ha puesto la habilidad sobre lo que ya habia
func _gasto() -> Vector2i:
	var g := Vector2i.ZERO
	for n in juego.find_children("*", "GeometryInstance3D", true, false):
		if _antes.has(n) or not (n as Node3D).is_visible_in_tree():
			continue
		var malla: Mesh = null
		var veces := 1
		if n is MeshInstance3D:
			malla = n.mesh
		elif n is MultiMeshInstance3D:
			malla = n.multimesh.mesh
			veces = n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		elif n is CPUParticles3D:
			malla = n.mesh
			veces = n.amount
		if malla == null or veces == 0:
			continue
		for i in malla.get_surface_count():
			var q: Material = n.material_override if n.material_override else (n.get_surface_override_material(i) if n is MeshInstance3D else null)
			var pasadas := 1
			while q != null and q.next_pass != null:
				pasadas += 1
				q = q.next_pass
			var a := malla.surface_get_arrays(i)
			var t: int = (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
			g += Vector2i(pasadas, pasadas * t * veces)
	return g


func _mide(i: int, manten: int, cuadros: int) -> void:
	_antes.clear()
	for n in juego.find_children("*", "GeometryInstance3D", true, false):
		_antes[n] = true
	var pico := Vector2i.ZERO
	_toca(1, juego.botonera.centro(i), true)
	for k in cuadros:
		if k == manten:
			_toca(1, juego.botonera.centro(i), false)
		await _espera(1)
		if k % 4 == 0:
			var g := _gasto()
			pico = Vector2i(maxi(pico.x, g.x), maxi(pico.y, g.y))
	_comprueba("%s dibuja como mucho %d llamadas y %d triangulos" % [juego.jugador.repertorio.actuales()[i].nombre, pico.x, pico.y], pico.x <= 14 and pico.y <= 8000)


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	await _come("geoda")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	juego.camara.guinada = 0.0
	var p0 := j.global_position
	for x: float in [-1.6, 0.0, 1.6]:
		_enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(x, 0, -4.0 - absf(x)), false).tempo = 0.0
	await _espera(10)
	for par: Array in [[0, 2, 40], [1, 2, 90], [2, 2, 40], [2, 2, 40], [3, 60, 80], [4, 30, 90], [4, 2, 60]]:
		await _mide(par[0], par[1], par[2])
		await _espera(100)
	# combate revuelto
	for e: Enemigo in juego.enemigos:
		e.tempo = 1.0
		e.global_position = p0 + Vector3(randf_range(-6, 6), 0, randf_range(-9, -5))
	var joy := Vector2(210.0, b.size.y - 200.0)
	var golpes := [0]
	for e: Enemigo in juego.enemigos:
		e.golpeado.connect(func(_c: float, _d: Vector3) -> void: golpes[0] += 1)
	var usadas := {}
	var dedo := -1
	var suelta := 0
	var andando := false
	for k in 2400:
		if k % 45 == 0:
			if andando:
				_toca(0, joy, false)
			else:
				_toca(0, joy, true)
				await _mueve(0, joy, joy + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 130.0), 2)
			andando = not andando
		if dedo < 0 and randf() < 0.12:
			dedo = randi() % 5
			suelta = k + [2, 3, 3, 90, 25][dedo] + randi() % 30
			_toca(1, b.centro(dedo), true)
		elif dedo >= 0 and k >= suelta:
			_toca(1, b.centro(dedo), false)
			dedo = -1
		if k % 200 == 0:
			for t in j.repertorio.fruta:      # sin esperas: se cruzan unas con otras
				t.recarga = minf(t.recarga, 0.4)
			juego.camara.guinada = randf() * TAU
		await _espera(1)
		if j.repertorio.en_marcha() != null:
			usadas[j.repertorio.en_marcha().id] = true
		if k in [600, 1300, 2000]:
			await _foto("combate_%d" % k)
	if dedo >= 0:
		_toca(1, b.centro(dedo), false)
	if andando:
		_toca(0, joy, false)
	_comprueba("se han usado las cinco (%s) y han dado %d golpes" % [", ".join(usadas.keys()), golpes[0]], usadas.size() == 5 and golpes[0] > 15)
	for e: Enemigo in juego.enemigos:
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 80)
	await _espera(560)
	var quedan := []
	for c: String in MIAS:
		if not juego.find_children("*", c, true, false).is_empty():
			quedan.append(c)
	_comprueba("al acabar no queda nada (%s)" % ", ".join(quedan), quedan.is_empty() and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
	_comprueba("ni ningun estado puesto", is_equal_approx(j.encaja, 1.0) and is_equal_approx(j.aplomo, 1.0) and is_nan(j.apunta) and not j.intocable and j.repertorio.en_marcha() == null and is_zero_approx(juego.camara.aleja) and is_equal_approx(j.freno(), 1.0))
	var esq := j.transforma.get_skeleton()
	_comprueba("el cuerpo esta entero", j.transforma._partes.is_empty() and is_equal_approx(esq.get_bone_pose_scale(esq.find_bone("hand_r")).x, 1.0))
