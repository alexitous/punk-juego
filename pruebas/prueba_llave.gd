extends "res://pruebas/prueba_viaje.gd"
## Lo que se consigue en una isla para cruzar a otro mar (Llave), y los pasos en la carta de navegar: mientras lo guarda alguien no se puede coger, se coge una vez, la
## partida lo recuerda, la carta se abre por el paso y dice lo que falta; y en el mar, delante del paso, tambien. ISLA=luna_nacar, en la de verdad; sin ella, en la
## plaza de Albada, con una carta de mentira.

const DE_PEGA := {"dueno": {"es": "cabo", "quien": "El cabo de la excavación", "nivel": 11}, "pista": Vector3(0.0, 0.0, 4.0), "carta": Vector3(0.0, 0.0, -8.0), "marines": 1, "nivel": Vector2i(9, 11)}

var isla := Islas.PRIMERA
var l: Llave
var dicho := []


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	l = juego.llave
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	if OS.get_environment("ISLA") != "":
		isla = OS.get_environment("ISLA")
	else:
		Islas.prueba[isla] = DE_PEGA
	Partida.archivo = "user://prueba_llave_%d.json" % OS.get_process_id()
	Partida.borra()
	juego._ayuda.visible = false
	v.donde = isla
	juego.pon_isla(isla)
	juego.empieza_carrera()
	var pr := j.progreso
	pr.guarda = true
	pr.talentos.pon_nivel(10)
	pr.premia.connect(func(que: Array) -> void: dicho.append(que))
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	juego.puebla(true)
	await _espera(6)
	var paso := "bisagra"
	var donde: Vector3 = Islas.ficha(isla)["carta"]
	j.intocable = true
	_pon_en(donde)
	await _espera(6)
	_comprueba("mientras la guardan no hay boton", l.guardada() and not l._boton.visible)
	l.consigue()
	_comprueba("ni se consigue por la fuerza", pr.llaves.is_empty())
	juego.duelo.dueno.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(6)
	_pon_en(donde + Vector3(0.0, 0.0, 6.0))
	await _espera(4)
	_comprueba("de lejos tampoco", not l.guardada() and not l._boton.visible)
	_pon_en(donde)
	await _espera(4)
	_comprueba("con el guardian en el suelo sale el boton: %s" % l._boton.dice, l._boton.visible and l._boton.dice == "Leer")
	await _foto("1_boton")
	dicho.clear()
	var antes := pr.total
	_toca(0, l._boton.centro(), true)
	await _espera(3)
	_toca(0, l._boton.centro(), false)
	await _espera(4)
	_comprueba("se consigue y se dice: %s, +%.0f" % [dicho, pr.total - antes], pr.llaves == ([isla if isla != Islas.PRIMERA else "albada"] as Array[String]) and dicho.size() == 1 and pr.total > antes)
	await _espera(40)
	await _foto("2_dicho")
	var abre := await _hasta(func() -> bool: return v.carta != null and v.carta.abierta, 300)
	_comprueba("y luego se abre la carta por el paso", abre and (v.carta._elegida == paso or isla == Islas.PRIMERA))
	if isla == Islas.PRIMERA and v.carta != null:      # Albada no abre ningun paso: se mira como quedaria con lo de Luna Nacar
		v.carta.llaves.assign(["luna_nacar"])
		v.carta.ensena(paso)
	await _espera(12)
	await _foto("3_carta")
	var c := v.carta
	_comprueba("con lo que falta (%d cosas)" % c.faltan(paso), c.faltan(paso) == 2)
	_comprueba("la ficha no lo tapa", not c.caja_ficha().has_point(c.sitio(paso)) and Rect2(Vector2.ZERO, c.size).has_point(c.sitio(paso)))
	_comprueba("a un paso no se le pone rumbo", c.pega(paso) != "" and c._que_hay(c.caja_rumbo().get_center()) != Carta.RUMBO)
	c._escoge("")
	await _espera(4)
	for p: Dictionary in CartaDatos.PASOS:
		c._zoom = 1.4
		c._centro = Vector2(p["punto"][0], p["punto"][1]) * CartaDibujo.ESCALA
		c._recoloca()
		await _espera(2)
		_comprueba("%s se elige con el dedo" % p["nombre"], c._isla_en(c.sitio(p["id"])) == p["id"])
		c._escoge(p["id"])
		await _espera(4)
		await _foto("4_" + p["id"])
		c._escoge("")
	c.llaves.assign(["luna_nacar", "quilla_vieja", "fuerte_cerrojo"])
	_comprueba("con las tres se puede cruzar", c.faltan(paso) == 0)
	c.ensena(paso)
	await _espera(6)
	await _foto("5_se_puede")
	c.cierra()
	await _espera(6)
	# la partida
	pr._sucio = true
	pr.escribe()
	var d: Dictionary = Partida.lee()
	pr.llaves.clear()
	pr.de_datos(d)
	_comprueba("la partida lo recuerda: %s" % [pr.llaves], pr.llaves == ([isla] as Array[String]))
	pr.de_datos({"nivel": 4, "llaves": [isla, isla, 7, "atlantida", null]})
	_comprueba("y no se traga una lista mal escrita: %s" % [pr.llaves], pr.llaves == ([isla] as Array[String]))
	_comprueba("la carta se puede volver a leer, sin otro premio", l._boton.visible and not pr.consigue(isla, "", ""))
	# en el mar, delante del paso
	pr.llaves.assign(["luna_nacar"])
	v.donde = isla
	await _al_muelle()
	v.embarca()
	await _hasta(func() -> bool: return v.mar != null and not v.ocupado)
	await _espera(6)
	if v.mar.carta.abierta:
		v.mar.carta.cierra()
	var q := Carta.paso(paso)
	var ahi := Vector2(q["punto"][0], q["punto"][1])
	v.mar.sitio = v.mar.islas.aparta(ahi + Vector2(-300.0, 0.0)) - v.mar.origen
	await _espera(30)
	_comprueba("en el mar, delante del paso, se dice (%s, faltan %d)" % [v.mar.mandos.paso, v.mar.mandos._faltan], v.mar.mandos.paso == paso and v.mar.mandos._faltan == 2 and v.mar.mandos._aviso.visible)
	await _foto("6_en_el_mar")
	v.mar.sitio = IslasMar.sitio("albada") + Vector2(-400.0, 0.0) - v.mar.origen
	await _espera(10)
	_comprueba("y lejos de el, no", v.mar.mandos.paso == "" and not v.mar.mandos._aviso.visible)
	v.mar.llega.emit("albada")
	await _hasta(func() -> bool: return v.mar == null and not v.ocupado)
	Partida.borra()


func _pon_en(p: Vector3) -> void:
	j.global_position = juego.escenario.sitio_libre(p, 0.45)
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	juego.camara.coloca()
