extends "res://pruebas/prueba_viaje.gd"
## El faro de una isla: el boton sale a su pie, al encenderlo se mira la linterna y no se puede tocar nada, da su premio una sola vez, la partida lo recuerda y la
## carta ensena desde entonces lo que esconde cada isla. ISLA=faro_tuerto, en la de verdad; sin ella, en Albada, con un faro de mentira.

var isla := Islas.PRIMERA
var f: Faro
var dicho := []


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	f = juego.faro
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	if OS.get_environment("ISLA") != "":
		isla = OS.get_environment("ISLA")
	else:
		Islas.prueba[isla] = {"faro": Vector3(0.0, 0.0, 4.0), "linterna": Vector3(0.0, 18.0, -4.0)}
	Partida.archivo = "user://prueba_faro_%d.json" % OS.get_process_id()
	Partida.borra()
	juego._ayuda.visible = false
	v.donde = isla
	juego.pon_isla(isla)
	juego.empieza_carrera()
	var pr := j.progreso
	pr.guarda = true
	pr.talentos.pon_nivel(4)
	pr.premia.connect(func(que: Array) -> void: dicho.append(que))
	juego.derrota.pon(j)
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	await _espera(6)
	var pie: Vector3 = Islas.ficha(isla)["faro"]
	_pon_en(pie + Vector3(0.0, 0.0, 9.0))
	await _espera(4)
	_comprueba("de lejos no hay boton", not f._boton.visible and pr.esconden().is_empty())
	_pon_en(pie)
	await _espera(4)
	_comprueba("a su pie sale el boton, a %.1f m" % j.global_position.distance_to(pie), f._boton.visible and j.global_position.distance_to(pie) < Faro.CERCA)
	_comprueba("el mapa ensena donde se enciende", juego.minimapa._llama.visible)
	await _foto("1_boton")
	var m: Marine = juego._marine("sable", juego.escenario.sitio_libre(pie + Vector3(2.5, 0.0, 2.0), 0.5))
	m.pelea = true
	var antes := [pr.total, j.vida]
	_toca(0, f._boton.centro(), true)
	await _espera(3)
	_toca(0, f._boton.centro(), false)
	await _espera(4)
	_comprueba("al pulsarlo se mira la linterna, sin mandos en la pantalla", f.mirando and v.ocupado and get_viewport().get_camera_3d() == f._plano.ojo and not juego.botonera.visible and not juego.entrada.visible and not juego.marcador.visible)
	var vivo: Node = juego.get_node_or_null("Vivo")
	if vivo != null and vivo.has_method("enciende"):
		_comprueba("y la de la isla se enciende", vivo.get("encendido") == true)
	await _foto("2_empieza")
	await _espera(75)
	await _foto("3_a_medias")
	_toca(1, juego.auto_boton.centro(), true)      # con el plano puesto no hace nada
	await _espera(75)
	_comprueba("mientras dura no se puede tocar nada ni lo hiere nadie (%.0f de %.0f)" % [j.vida, antes[1]], not j.piloto.puesto and j.vida >= antes[1])
	_toca(1, juego.auto_boton.centro(), false)
	await _foto("4_encendida")
	var bien := await _hasta(func() -> bool: return not f.mirando, 400)
	await _espera(3)
	_comprueba("al acabar vuelve todo: la camara, los mandos y el joystick", bien and not v.ocupado and get_viewport().get_camera_3d() == juego.camara.lente and juego.botonera.visible and juego.entrada.visible and juego.marcador.visible and juego.botonera.process_mode == Node.PROCESS_MODE_INHERIT)
	_comprueba("da medio nivel (+%.0f) y lo dice: %s" % [pr.total - antes[0], dicho], pr.total - antes[0] > 50.0 and dicho.size() == 1 and pr.faros == ([isla] as Array[String]))
	_comprueba("ya no hay boton", not f._boton.visible)
	_comprueba("ni marca en el mapa", not juego.minimapa._llama.visible)
	await _espera(40)
	await _foto("5_dicho")
	var otra := pr.total
	f.enciende()
	_comprueba("no se enciende dos veces", not f.mirando and not pr.enciende_faro(isla) and pr.total == otra)
	# la carta
	var sabe := pr.esconden()
	_comprueba("la carta sabe lo que esconde cada isla: %s" % JSON.stringify(sabe), sabe.has("migas") and sabe["migas"]["cofre"] and sabe.has("cascabel") and sabe["cascabel"]["dueno"])
	pr.cofres.append("migas")
	pr.duenos.append("cascabel")
	sabe = pr.esconden()
	_comprueba("y lo que ya se ha hecho", not sabe["migas"]["cofre"] and not sabe["cascabel"]["dueno"])
	pr.cofres.erase("migas")
	pr.duenos.erase("cascabel")
	v.abre_carta()
	await _espera(12)
	for id: String in ["migas", "cascabel"]:
		v.carta._escoge(id)
		await _espera(10)
		await _foto("6_carta_" + id)
	v.carta.cierra()
	await _espera(4)
	# la partida
	pr._sucio = true
	pr.escribe()
	var d: Dictionary = Partida.lee()
	pr.faros.clear()
	pr.de_datos(d)
	_comprueba("la partida lo recuerda: %s" % [pr.faros], pr.faros == ([isla] as Array[String]))
	pr.de_datos({"nivel": 4, "faros": [isla, isla, 7, "atlantida", null]})
	_comprueba("y no se traga una lista mal escrita: %s" % [pr.faros], pr.faros == ([isla] as Array[String]))
	# se va y vuelve: esta encendido desde el principio
	await juego.quita_isla()
	juego.pon_isla(isla)
	await _espera(6)
	vivo = juego.get_node_or_null("Vivo")
	_comprueba("al volver a la isla sigue encendido", f.encendido() and not f._boton.visible and (vivo == null or not vivo.has_method("enciende") or vivo.get("encendido") == true))
	# si lo tumban con el dedo en el boton, no se enciende
	pr.faros.clear()
	_pon_en(pie)
	await _espera(4)
	j.a_salvo = 0.0
	j.recibe(99999.0, Vector3.FORWARD, 3.0)
	f.enciende()
	_comprueba("tumbado no se enciende", not f.mirando)
	await _hasta(func() -> bool: return not v.ocupado and j.en_pie(), 900)
	Partida.borra()


func _pon_en(p: Vector3) -> void:
	j.global_position = juego.escenario.sitio_libre(p, 0.45)
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	juego.camara.coloca()
