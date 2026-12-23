extends "res://pruebas/prueba_pendulo.gd"
## Remanso: se apunta y se suelta; dentro todo va lento, fuera recupera su tiempo y al acabar no queda nadie frenado.


func _burbuja() -> PenduloRemanso:
	for n in juego.get_children():
		if n is PenduloRemanso:
			return n
	return null


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("pendulo")
	await _limpia()
	await _espera(15)
	var t: Tecnica = j.repertorio.actuales()[1]
	_comprueba("el remanso esta abierto", t.lista and t.id == "remanso")
	# soltar nada mas pulsar, sin nadie
	_toca(1, juego.botonera.centro(1), true)
	await _espera(1)
	_toca(1, juego.botonera.centro(1), false)
	await _espera(3)
	_comprueba("un toque rapido no rompe nada", j.repertorio.en_marcha() == null and _burbuja() != null and _hay(Apunte) == 0)
	_burbuja().queue_free()
	t.recarga = 0.0
	await _espera(25)
	# apuntar a un enemigo que anda; mientras, no se lanza otra
	var e := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(1.6, 0, -11))
	var fuera := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(-7.5, 0, -9), false)
	_camara(0.0, 0.30, 3.6)
	_toca(1, juego.botonera.centro(1), true)
	await _espera(26)
	await _foto("01_apunta")
	var a: Apunte = null
	for n in juego.get_children():
		if n is Apunte:
			a = n
	_comprueba("el aro va al enemigo (%.2f m)" % (a.punto().distance_to(e.global_position) if a else -1.0), a != null and a.punto().distance_to(e.global_position) < 0.7)
	_toca(2, juego.botonera.centro(0), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("apuntando no se lanza otra", _hay(PenduloAgujas) == 0 and j.repertorio.en_marcha() == t)
	_toca(1, juego.botonera.centro(1), false)
	await _espera(6)
	await _foto("02_nace")
	await _espera(24)
	var b := _burbuja()
	_comprueba("la burbuja cae sobre el enemigo", b != null and b.global_position.distance_to(e.global_position) < 1.2)
	_comprueba("dentro va a 0,22", is_equal_approx(e.tempo, PenduloRemanso.LENTO) and fuera.tempo == 1.0 and j.tempo == 1.0)
	await _foto("03_dentro")
	var z := e.global_position.z
	await _espera(30)
	_comprueba("anda a camara lenta (%.2f m en medio segundo)" % (e.global_position.z - z), e.global_position.z - z > 0.1 and e.global_position.z - z < 0.55)
	# un proyectil la cruza: despacio dentro y normal al salir
	var p := Proyectil.new()
	p.de = fuera
	p.position = b.global_position + Vector3(0.6, 1.3, -4.6)
	p.velocidad = Vector3(0.0, 1.3, 13.0)
	juego.add_child(p)
	await _espera(20)
	_comprueba("el proyectil va a 0,15", is_instance_valid(p) and is_equal_approx(p.tempo, PenduloRemanso.LENTO_BOLAS))
	await _foto("04_proyectil")
	if is_instance_valid(p):
		p.global_position = b.global_position + Vector3(0.6, 2.2, 3.6)
		await _espera(2)
		_comprueba("y al salir, normal", is_instance_valid(p) and p.tempo == 1.0)
		if is_instance_valid(p):
			p.queue_free()
	# el jugador entra y no le afecta; un enemigo que sale recupera el suyo
	e.global_position = b.global_position + Vector3(0.0, 0.0, 4.2)
	await _espera(2)
	_comprueba("al salir recupera el suyo", e.tempo == 1.0 and not e.has_meta(PenduloTempo.META))
	e.global_position = b.global_position + Vector3(0.3, 0.0, -0.5)
	e.despierto = false
	j.global_position = b.global_position + Vector3(-0.8, 0.0, 1.4)
	j.reset_physics_interpolation()
	juego.camara.coloca()
	await _espera(6)
	_comprueba("al jugador no le afecta", j.tempo == 1.0)
	await _foto("05_desde_dentro")
	_comprueba("no se puede repetir en la recarga", t.recarga > 5.0)
	# el enemigo cae dentro y otro desaparece dentro
	fuera.global_position = b.global_position + Vector3(1.5, 0.0, 0.0)
	await _espera(2)
	juego.enemigos.erase(fuera)
	fuera.queue_free()
	e.recibe(200.0, Vector3.BACK)
	await _espera(10)
	var falta := int((PenduloRemanso.DURA - b._t) * 60.0)
	await _espera(falta - 3)
	_comprueba("dura cinco segundos", b.activo() and e.tempo < 1.0)
	await _espera(12)
	await _foto("06_se_rompe")
	_comprueba("al acabar suelta a todos aunque hayan caido", e.tempo == 1.0 and not e.has_meta(PenduloTempo.META))
	var malla: MeshInstance3D = e.find_children("*", "MeshInstance3D", true, false)[0]
	_comprueba("y les devuelve el color", (malla.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("tinte") == Enemigo.COLOR[e.tipo][0] or (malla.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("tinte") == Enemigo.COLOR[e.tipo][1])
	await _espera(40)
	_comprueba("no queda ningun nodo", _hay(PenduloRemanso) == 0 and _hay(Apunte) == 0 and is_nan(j.apunta))
	# dentro de una barrera ajena no llega
	e.vida = 80.0
	e.global_position = j.global_position + Vector3(0, 0, -9)
	var m := _muro(j.global_position.z - 8.0, e)
	t.recarga = 0.0
	j.get_parent()
	var r := PenduloRemanso.new()
	r.quien = j
	r.position = j.global_position + Vector3(0, 0, -7)
	juego.add_child(r)
	await _espera(4)
	_comprueba("una barrera ajena deja fuera el remanso", e.tempo == 1.0)
	m.queue_free()
	await _espera(3)
	_comprueba("sin ella, lo alcanza", e.tempo < 1.0)
	r.queue_free()
	await _espera(2)
	_comprueba("si la burbuja desaparece antes, tambien suelta", e.tempo == 1.0)
