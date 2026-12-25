extends "res://pruebas/base_prueba.gd"
## La cabeza del protagonista en cada trance: quieto, corriendo, pegando, rodando, al recibir y en el suelo; con el brazo de Forja, la coraza de Geoda, el doble de
## Tinta, de bronce (Temple), en la noche de la Totalidad y herido. Comprueba que en todas las tomas el pelo no se mete en los hombros, y que la malla sencilla, la de
## la sombra y el doble, lleva la misma cabeza. Con pantalla deja fotos de espaldas, de frente y de cerca. QUE=quieto,corre,pega,rueda,recibe,cae,forja,geoda,tinta,bronce,noche,lejos
## lejos: como se le ve casi siempre, de espaldas y en pocos pixeles, con la camara del juego en el muelle de Albada: pruebas/corre.sh cabeza <carpeta> 296x640.
## Con ANTES=<carpeta con otro punk.glb y cuerpo.png>, ademas la misma pose con esa cabeza

const ALTO := 1.60            ## por encima de esto, en reposo, todo es cabeza

var j: Jugador
var _ojo: Camera3D


func _mira(giro: float, lejos: float, alto := 1.62, campo := 30.0, sube := 0.10) -> void:
	var c := j.global_position + Vector3.UP * alto
	var a := j.rumbo + giro
	_ojo.global_position = c + Vector3(sin(a), sube, cos(a)).normalized() * lejos
	_ojo.look_at(c)
	_ojo.fov = campo
	_ojo.current = true


func _dos(nombre: String, lejos := 2.6, alto := 1.40, campo := 34.0) -> void:
	_mira(PI - 0.25, lejos, alto, campo, 0.22)
	await _foto(nombre + "_espalda")
	_mira(0.45, lejos, alto, campo, 0.10)
	await _foto(nombre + "_frente")


func _malla(nombre: String) -> MeshInstance3D:
	return j._modelo.find_children(nombre, "MeshInstance3D", true, false)[0]


## Los puntos de una malla que en reposo pasan de una altura, con sus huesos y pesos
func _puntos(m: MeshInstance3D, desde: float, hasta := 9.0) -> Array:
	var a := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var h: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var por := h.size() / v.size()
	var o := []
	for i in v.size():
		if v[i].y >= desde and v[i].y < hasta:
			o.append([v[i], h.slice(i * por, i * por + por), w.slice(i * por, i * por + por)])
	return o


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	for c: Node in juego.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	_ojo = Camera3D.new()
	_ojo.near = 0.05
	_ojo.far = j.camara.lente.far
	juego.add_child(_ojo)
	await _espera(20)
	_la_misma_cabeza()
	_sin_rozar()
	var que := OS.get_environment("QUE").split(",", false)
	for par: Array in [["quieto", _quieto], ["corre", _corriendo], ["pega", _pega], ["rueda", _rueda], ["recibe", _recibe], ["forja", _forja], ["geoda", _geoda], ["tinta", _tinta], ["bronce", _bronce], ["noche", _noche], ["lejos", _lejos], ["cae", _cae]]:
		if que.is_empty() or par[0] in que:
			await par[1].call()


## La malla de la sombra es tambien la del doble de tinta: si se queda con una cabeza vieja, se nota en la silueta
func _la_misma_cabeza() -> void:
	var cajas := []
	for n: String in ["Cuerpo", "Sombra"]:
		var c := AABB()
		var hay := false
		for q: Array in _puntos(_malla(n), ALTO):
			c = c.expand(q[0]) if hay else AABB(q[0], Vector3.ZERO)
			hay = true
		cajas.append(c)
	var a: AABB = cajas[0]
	var b: AABB = cajas[1]
	_comprueba("la malla de la sombra lleva la misma cabeza (de %s a %s)" % [a.size.snappedf(0.001), b.size.snappedf(0.001)], (a.size - b.size).abs().length() < 0.05 and a.get_center().distance_to(b.get_center()) < 0.03)
	var esq: Skeleton3D = j._modelo.find_children("*", "Skeleton3D", true, false)[0]
	var piel := _malla("Cuerpo").skin
	var ajena := 0
	for q: Array in _puntos(_malla("Cuerpo"), ALTO):
		for k in (q[1] as PackedInt32Array).size():
			if q[2][k] > 0.01 and piel.get_bind_name(q[1][k]) != &"Head" and esq.get_bone_name(maxi(0, piel.get_bind_bone(q[1][k]))) != "Head":
				ajena += 1
	_comprueba("la cabeza y el pelo solo se mueven con el hueso de la cabeza", ajena == 0)


## En todas las tomas, el pelo a mas de un centimetro de los hombros, la chaqueta y el panuelo. Los brazos no cuentan: en el gancho, el antebrazo le pasa por la frente
func _sin_rozar() -> void:
	var m: Node3D = load("res://personaje/punk.glb").instantiate()
	juego.add_child(m)
	var esq: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var toca: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	var malla: MeshInstance3D = m.find_children("Cuerpo", "MeshInstance3D", true, false)[0]
	var piel := malla.skin
	var huesos := []
	for k in piel.get_bind_count():
		huesos.append(esq.find_bone(piel.get_bind_name(k)) if piel.get_bind_name(k) != &"" else piel.get_bind_bone(k))
	var cabeza := esq.find_bone("Head")
	var brazos := ["upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"].map(func(q: String) -> int: return esq.find_bone(q))
	var pelo: Array[Vector3] = []
	for q: Array in _puntos(malla, 1.55):
		if q[0].y > 1.62 or q[0].z < -0.07:      # la cresta y la cola que baja por la nuca
			pelo.append(q[0])
	var cuerpo := []
	for q: Array in _puntos(malla, 1.20, 1.52):
		var de_brazo := 0.0
		for k in q[1].size():
			de_brazo += q[2][k] if huesos[q[1][k]] in brazos else 0.0
		if de_brazo < 0.35:
			cuerpo.append(q)
	var peor := [9.0, "", 0.0]
	for toma: String in toca.get_animation_list():
		toca.play(toma)
		for u: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
			toca.seek(toca.current_animation_length * u, true)
			var de: Array[Transform3D] = []
			for k in huesos.size():
				de.append(esq.get_bone_global_pose(huesos[k]) * piel.get_bind_pose(k))
			var con := de[huesos.find(cabeza)]
			var puestos: Array[Vector3] = []
			for i in range(0, pelo.size(), 5):
				puestos.append(con * pelo[i])
			for i in range(0, cuerpo.size(), 4):
				var q: Array = cuerpo[i]
				var x := Vector3.ZERO
				for k in q[1].size():
					x += de[q[1][k]] * q[0] * q[2][k]
				for y in puestos:
					if x.distance_squared_to(y) < peor[0] * peor[0]:
						peor = [x.distance_to(y), toma, u]
	m.queue_free()
	_comprueba("en las %d tomas el pelo no toca hombros, chaqueta ni panuelo (lo mas cerca, %.0f mm, en %s)" % [toca.get_animation_list().size(), peor[0] * 1000.0, peor[1]], peor[0] > 0.01)


func _quieto() -> void:
	await _dos("quieto")
	_mira(0.5, 1.5, 1.68, 22.0)
	await _foto("quieto_cerca")


func _corriendo() -> void:
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -150), 4)
	for k in 3:
		await _espera(26 + k * 7)
		await _dos("corre_%d" % k, 2.8)
	_comprueba("corre (%.1f m/s)" % j.rapidez, j.rapidez > Jugador.TROTA)
	_toca(0, joy + Vector2(0, -150), false)
	await _espera(50)


func _pega() -> void:
	for g: Array in [["golpe1", 9], ["golpe2", 12], ["gancho", 20], ["tajo2", 14], ["mazazo", 22]]:
		j.gesto(g[0])
		await _espera(g[1])
		await _dos("pega_" + g[0])
		await _espera(45)


func _rueda() -> void:
	j.gesto("rueda")
	for k in 3:
		await _espera(9)
		await _dos("rueda_%d" % k, 2.8, 0.9)
	await _espera(50)


func _recibe() -> void:
	j.recibe(12.0, Vector3.BACK, 7.0)
	await _espera(4)
	await _dos("recibe")
	await _espera(60)


func _forja() -> void:
	await _come("forja")
	await _espera(10)
	for i in 3:
		_toca(1, juego.botonera.centro(i), true)
		await _espera(4)
		_toca(1, juego.botonera.centro(i), false)
		await _espera(16)
		await _dos("forja_%d" % i, 3.0)
		await _espera(110)


func _geoda() -> void:
	await _come("geoda")
	await _espera(10)
	_toca(1, juego.botonera.centro(2), true)
	await _espera(3)
	_toca(1, juego.botonera.centro(2), false)
	await _espera(45)
	await _dos("geoda")
	j.recibe(12.0, Vector3.BACK, 7.0)
	await _espera(8)
	await _dos("geoda_golpe")
	await _espera(400)


func _tinta() -> void:
	await _come("tinta")
	await _espera(10)
	var d := TintaDoble.deja(j)
	await _espera(30)
	var antes := j.global_position
	j._modelo.visible = false
	await _dos("tinta_doble")
	j._modelo.visible = true
	j.global_position = antes
	_comprueba("el doble sigue en pie", is_instance_valid(d) and d.en_pie())
	d.queue_free()
	for p in j._pinturas:
		p.set_shader_parameter("tinte", Color(0.30, 0.28, 0.46))
	await _dos("tinta_mojado")
	for p in j._pinturas:
		p.set_shader_parameter("tinte", Color.WHITE)


func _bronce() -> void:
	for u: float in [0.5, 1.0]:
		for p in j._pinturas:
			p.set_shader_parameter("bronce", u)
		await _dos("bronce_%d" % roundi(u * 100))
	for p in j._pinturas:
		p.set_shader_parameter("bronce", 0.0)


func _noche() -> void:
	j.set_meta(EclipseComun.EN_TOTALIDAD, true)
	EclipseNoche.de(juego).pide(j)
	await _espera(90)
	await _dos("noche")
	_comprueba("se hace de noche", EclipseNoche.hay(juego) != null)
	j.remove_meta(EclipseComun.EN_TOTALIDAD)
	await _espera(180)
	_comprueba("y amanece", EclipseNoche.hay(juego) == null)


## Lo que mas se ve: la cabeza de espaldas, en catorce pixeles (el navegador justo, con el 3D a la mitad) y en cincuenta (un movil normal: lo mismo, con el campo mas cerrado)
func _lejos() -> void:
	juego.viaje.donde = "albada"
	juego.pon_isla("albada")
	await _espera(6)
	var f := Islas.ficha("albada")
	j.desembarca(f["muelle"], f["mira"])
	await _espera(70)
	await _retrata_de_lejos({"espalda": 0.0, "esquina": 0.42, "lado": PI * 0.5})
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -150), 4)
	await _espera(40)
	await _retrata_de_lejos({"corre": 0.0})
	_toca(0, joy + Vector2(0, -150), false)
	await _espera(40)


func _retrata_de_lejos(casos: Dictionary) -> void:
	var vista := get_viewport()
	var era := [vista.scaling_3d_scale, vista.msaa_3d]
	Engine.time_scale = 0.0001      # todas, en la misma pose
	vista.msaa_3d = Viewport.MSAA_DISABLED
	for cual: String in ["antes", "ahora"]:
		if cual == "antes" and OS.get_environment("ANTES") == "":
			continue
		var suya := _otra_cabeza(OS.get_environment("ANTES")) if cual == "antes" else []
		for caso: String in casos:
			var lente: Camera3D = j.camara.lente
			var giro := Basis(Vector3.UP, casos[caso])
			var eje := j.global_position
			_ojo.global_transform = Transform3D(giro * lente.global_basis, eje + giro * (lente.global_position - eje))
			_ojo.current = true
			for px: int in [14, 50]:
				vista.scaling_3d_scale = 0.5 if px == 14 else 1.0
				_ojo.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(lente.fov * 0.5)) * 14.0 / px))
				await _espera(2)
				await _foto("lejos_%s_%s_%d" % [cual, caso, px])
		if not suya.is_empty():
			_malla("Cuerpo").mesh = suya[0]
			_malla("Cuerpo").set_surface_override_material(0, suya[1])
	Engine.time_scale = 1.0
	vista.scaling_3d_scale = era[0]
	vista.msaa_3d = era[1]


## Le pone el cuerpo de otro punk.glb, con su textura. Devuelve lo que llevaba
func _otra_cabeza(carpeta: String) -> Array:
	var m := _malla("Cuerpo")
	var tenia := [m.mesh, m.get_surface_override_material(0)]
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	if doc.append_from_file(carpeta + "/punk.glb", estado) != OK:
		_comprueba("se lee " + carpeta, false)
		return []
	var otro := doc.generate_scene(estado)
	var im := Image.load_from_file(carpeta + "/cuerpo.png")
	im.generate_mipmaps()
	var pinta: ShaderMaterial = tenia[1].duplicate()
	pinta.set_shader_parameter("textura", ImageTexture.create_from_image(im))
	m.mesh = (otro.find_children("Cuerpo", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	m.set_surface_override_material(0, pinta)
	otro.free()
	return tenia


func _cae() -> void:
	j.mortal = true
	j.recibe(9999.0, Vector3.BACK, 7.0)
	for k in 3:
		await _espera(14 + k * 14)
		await _dos("cae_%d" % k, 3.0, 0.7)
	_comprueba("ha caido", not j.en_pie())
