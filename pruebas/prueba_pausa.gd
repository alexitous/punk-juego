extends "res://pruebas/prueba_pendulo.gd"
## Pausa: congela a uno, guarda lo que le peguen y se lo da junto al acabar. Nadie se queda congelado.


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("pendulo")
	await _limpia()
	await _espera(15)
	var t: Tecnica = j.repertorio.actuales()[3]
	_comprueba("la pausa esta abierta", t.lista and t.id == "pausa")
	# sin nadie delante
	await _pulsa(3)
	_comprueba("sin objetivo avisa y no gasta la recarga", t.recarga == 0.0 and j.repertorio.en_marcha() == null and _hay(PenduloPausa) == 0 and juego.marcador._textos.any(func(x: Dictionary) -> bool: return x["que"] == "SIN OBJETIVO"))
	# a uno que viene andando
	var e := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(1.5, 0, -8))
	var otro := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(-3.0, 0, -11), false)
	_camara(0.0, 0.22, 3.6)
	await _espera(20)
	await _pulsa(3)
	await _espera(3)
	await _foto("01_congela")
	_comprueba("se queda en 0 y guarda el dano", e.tempo == 0.0 and e.retiene and otro.tempo == 1.0)
	var p := e.global_position
	await _espera(14)
	_comprueba("ya se puede lanzar otra cosa", j.repertorio.en_marcha() == null)
	await _pulsa(0)
	await _espera(18)
	await _pulsa(0)
	await _espera(17)
	_comprueba("no pierde vida y se acumula (%.0f, vida %.0f)" % [e.retenido, e.vida], is_equal_approx(e.vida, 80.0) and is_equal_approx(e.retenido, 16.0))
	await _foto("02_acumula")
	_comprueba("no se mueve", e.global_position.distance_to(p) < 0.05)
	e.recibe(12.0, Vector3(0, 0, -1), 5.0)
	await _espera(60)
	await _foto("03_se_vacia")
	var va := e.vida
	var guardado := e.retenido
	var frames := 0
	while e.tempo == 0.0 and frames < 120:
		guardado = e.retenido
		await _espera(1)
		frames += 1
	await _espera(2)
	await _foto("04_golpe")
	_comprueba("al acabar le llega todo por 1,25 (%.0f -> %.0f)" % [guardado, va - e.vida], absf((va - e.vida) - guardado * 1.25) < 0.6 and guardado >= 28.0)
	await _espera(25)
	_comprueba("sale empujado (%.1f m)" % e.global_position.distance_to(p), e.global_position.distance_to(p) > 1.5)
	_comprueba("sin restos: tempo, retiene y color", e.tempo == 1.0 and not e.retiene and e.retenido == 0.0 and not e.has_meta(PenduloTempo.META))
	var malla: MeshInstance3D = e.find_children("*", "MeshInstance3D", true, false)[0]
	_comprueba("recupera el color", ((malla.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("tinte") as Color) in Enemigo.COLOR[e.tipo])
	_comprueba("dura 2,6 s y recarga 9", t.recarga > 5.0 and t.recarga < 7.0)
	await _espera(40)
	_comprueba("no queda ningun nodo", _hay(PenduloPausa) == 0 and is_nan(j.apunta))
	# dentro de un remanso: gana el mas lento, y al acabar los dos queda en 1
	e.despierto = false
	e.vida = 80.0
	e.global_position = j.global_position + Vector3(1.0, 0, -8)
	e.reset_physics_interpolation()
	otro.global_position = Vector3(200, 0, 200)
	await _espera(5)
	t.recarga = 0.0
	await _pulsa(1)
	await _espera(25)
	_comprueba("en el remanso, a 0,22", is_equal_approx(e.tempo, PenduloRemanso.LENTO))
	await _pulsa(3)
	await _espera(10)
	_comprueba("pausa dentro del remanso: gana el 0", e.tempo == 0.0)
	await _foto("05_los_dos")
	await _espera(150)
	_comprueba("al acabar la pausa sigue lento", is_equal_approx(e.tempo, PenduloRemanso.LENTO) and not e.retiene)
	await _espera(150)
	_comprueba("y al acabar los dos queda en 1", e.tempo == 1.0 and not e.has_meta(PenduloTempo.META) and _hay(PenduloRemanso) == 0)
	# muere del golpe guardado
	t.recarga = 0.0
	e.vida = 20.0
	await _pulsa(3)
	await _espera(12)
	e.recibe(18.0, Vector3(0, 0, -1), 1.0)
	_comprueba("congelado no muere", e.en_pie())
	await _espera(165)
	_comprueba("muere al acabar", not e.en_pie() and e.tempo == 1.0 and not e.retiene)
	# cambia de fruta con uno congelado: se suelta igual
	await _espera(330)
	t.recarga = 0.0
	e.global_position = j.global_position + Vector3(0.5, 0, -7)
	await _pulsa(3)
	await _espera(25)
	_comprueba("congelado otra vez", e.tempo == 0.0)
	await _come("geoda")
	await _espera(170)
	_comprueba("con otra fruta tambien se suelta", e.tempo == 1.0 and not e.retiene and _hay(PenduloPausa) == 0)
	await _come("pendulo")
	t = j.repertorio.actuales()[3]
	# una barrera lo protege
	var m := _muro(j.global_position.z - 3.5, e)
	await _pulsa(3)
	await _espera(12)
	_comprueba("una barrera la para", e.tempo == 1.0 and m.paradas == 1 and _hay(PenduloPausa) == 0)
	m.queue_free()
	await _espera(20)
	# el nodo desaparece antes de tiempo
	t.recarga = 0.0
	await _pulsa(3)
	await _espera(12)
	e.recibe(9.0, Vector3(0, 0, -1), 1.0)
	for n in juego.get_children():
		if n is PenduloPausa:
			n.queue_free()
	await _espera(2)
	_comprueba("si borran el reloj, lo suelta igual", e.tempo == 1.0 and not e.retiene and e.retenido == 0.0 and not e.has_meta(PenduloTempo.META))
	await _espera(20)
	# el enemigo desaparece congelado
	t.recarga = 0.0
	await _pulsa(3)
	await _espera(12)
	juego.enemigos.erase(e)
	e.queue_free()
	await _espera(40)
	_comprueba("si desaparece, el reloj tambien", _hay(PenduloPausa) == 0 and j.repertorio.en_marcha() == null)
