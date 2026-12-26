extends "res://pruebas/base_prueba.gd"
## Base de la fruta Forja: el antebrazo se cambia por una pieza de metal bien orientada, y el boton cambia de fruta.


func _hoja() -> Node3D:
	return Forjado.new() \
		.torno("laton", PackedVector2Array([Vector2(0, -0.02), Vector2(0.05, -0.02), Vector2(0.062, 0.0), Vector2(0.062, 0.05), Vector2(0.05, 0.07), Vector2(0, 0.07)])) \
		.placa("acero", PackedVector2Array([Vector2(-0.045, 0.05), Vector2(0.055, 0.05), Vector2(0.085, 0.30), Vector2(0.075, 0.60), Vector2(0.0, 0.86), Vector2(-0.04, 0.62), Vector2(-0.03, 0.30)]), 0.026, Transform3D(), 0.026, 0.001, "filo") \
		.caja("acero_osc", Vector3(0.05, 0.16, 0.05), Forjado.en(Vector3(0.0, 0.13, 0.0))) \
		.pieza()


func _canon() -> Node3D:
	var f := Forjado.new().torno("acero_osc", PackedVector2Array([Vector2(0, -0.02), Vector2(0.055, -0.02), Vector2(0.075, 0.02), Vector2(0.075, 0.14), Vector2(0.05, 0.16), Vector2(0, 0.16)]))
	for i in 6:
		var a := TAU * i / 6.0
		f.torno("acero", PackedVector2Array([Vector2(0.017, 0.14), Vector2(0.017, 0.42), Vector2(0.009, 0.42), Vector2(0.009, 0.34), Vector2(0, 0.34)]), Forjado.en(Vector3(cos(a) * 0.042, 0.0, sin(a) * 0.042)), 8)
	f.torno("laton", PackedVector2Array([Vector2(0.03, 0.33), Vector2(0.066, 0.33), Vector2(0.066, 0.36), Vector2(0.03, 0.36)]))
	return f.pieza()


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	await _espera(30)
	_toca(1, b.caja_fruta().get_center(), true)
	await _espera(3)
	_toca(1, b.caja_fruta().get_center(), false)
	await _espera(2)
	b.asoma(Frutas.TODAS.find("forja"))
	_toca(1, b.caja_opcion(Frutas.TODAS.find("forja")).get_center(), true)
	await _espera(3)
	_toca(1, b.caja_opcion(Frutas.TODAS.find("forja")).get_center(), false)
	await _espera(2)
	_comprueba("el boton cambia a la fruta Forja", j.repertorio.id_fruta == "forja" and j.repertorio.actuales().size() == 5)
	juego.camara.guinada = PI + 0.5
	juego.camara.distancia = 2.4
	var esq: Skeleton3D = j.transforma.get_skeleton()
	var i := esq.find_bone("hand_r")
	print("mano en ejes del antebrazo ", esq.get_bone_rest(i).origin, "  hombro ", esq.get_bone_rest(esq.find_bone("lowerarm_r")).origin)
	j.transforma.pon("lowerarm_r", _hoja())
	j.transforma.pon("hand_l", _canon())
	await _espera(5)
	await _foto("1_nace")
	await _espera(14)
	await _foto("2_rojo")
	await _espera(70)
	await _foto("3_frio")
	_comprueba("las dos partes quedan transformadas", j.transforma.lista("lowerarm_r") and j.transforma.lista("hand_l"))
	for p in [["agacha", true], ["cruz", true]]:
		j.en_aire(true, p[0])
		await _espera(30)
		await _foto("4_" + p[0])
		for h in ["lowerarm_r", "lowerarm_l", "hand_r", "hand_l", "clavicle_r", "spine_03", "calf_r"]:
			var g := esq.get_bone_global_pose(esq.find_bone(h))
			print("EJES %s %s: X %s  Y %s  Z %s  en %s" % [p[0], h, g.basis.x.normalized().snappedf(0.1), g.basis.y.normalized().snappedf(0.1), g.basis.z.normalized().snappedf(0.1), g.origin.snappedf(0.01)])
	j.en_aire(false)
	j.postura(true, 0.0, "apunta")
	await _espera(30)
	await _foto("5_apunta")
	j.postura(false)
	for n in ["tajo1", "tajo2", "tajo3", "dispara"]:
		await _espera(25)
		j.gesto(n)
		await _espera(11)
		await _foto("6_" + n)
	j.transforma.quita("lowerarm_r")
	j.transforma.quita("hand_l")
	await _espera(30)
	_comprueba("y vuelven a ser brazo y mano", j.transforma.arma("lowerarm_r") == null and is_equal_approx(esq.get_bone_pose_scale(i).x, 1.0))
	# apuntar a un lado y andar hacia otro
	j.apunta = 0.0
	var joy := Vector2(210.0, b.size.y - 200.0)
	juego.camara.guinada = 0.0
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(90, 0), 5)
	var x0 := j.global_position.x
	await _espera(60)
	_comprueba("anda de lado mirando al frente (%.1f m, rumbo %.2f)" % [j.global_position.x - x0, j.rumbo], j.global_position.x - x0 > 1.0 and absf(j.rumbo) < 0.1)
	_toca(0, joy + Vector2(90, 0), false)
	j.apunta = NAN
