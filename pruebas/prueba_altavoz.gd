extends "res://pruebas/base_prueba.gd"
## El boton del sonido con dedos de verdad: no pisa a ningun otro, se calla todo en dos toques, cada mando cambia lo suyo, lo elegido se guarda con la partida, y con otra
## pantalla abierta encima no se entera. En vertical y en horizontal: pruebas/corre.sh altavoz <carpeta> 780x1688 (o 1600x720)

var j: Jugador
var b: BotonSonido


func _corre() -> void:
	j = juego.jugador
	b = Sonido.uno._boton
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_altavoz_%d.json" % OS.get_process_id()
	Partida.borra()
	juego.viaje.donde = Islas.PRIMERA
	juego.pon_isla(Islas.PRIMERA)
	juego.empieza_carrera()
	j.progreso.guarda = true
	juego.pon_auto()
	juego.listo = true
	await _espera(40)
	await _foto("1_cerrado")
	_estorba()
	await _pulsa(b.caja().get_center())
	_comprueba("un toque en el altavoz saca los mandos", b.abierto and b._panel.visible)
	await _foto("2_mandos")
	_dentro()
	await _pulsa(b.caja_mando(0).get_center())
	_comprueba("y otro lo calla todo", not Sonido.efectos and not Sonido.con_musica and not Sonido.vibra and BotonSonido.callado())
	await _foto("3_callado")
	var d: Dictionary = Partida.lee()
	_comprueba("se guarda con la partida %s" % [d.get("sonido")], d.get("sonido") == {"efectos": false, "musica": false, "vibra": false})
	await _pulsa(b.caja_mando(2).get_center())
	_comprueba("cada mando cambia lo suyo: solo la musica", not Sonido.efectos and Sonido.con_musica and not Sonido.vibra)
	await _pulsa(b.caja_mando(2).get_center())
	await _pulsa(b.caja_mando(0).get_center())
	_comprueba("y el primero lo devuelve todo", Sonido.efectos and Sonido.con_musica and Sonido.vibra)
	await _pulsa(Vector2(b.size.x * 0.5, b.size.y * 0.45))
	_comprueba("tocar en otro sitio los cierra", not b.abierto)
	await _pulsa(b.caja().get_center())
	await _espera(int(BotonSonido.SE_CIERRA * 60.0) + 10)
	_comprueba("y solos, al rato", not b.abierto)
	# con otra pantalla encima
	juego.talentos_pantalla.abre()
	await _espera(5)
	var antes := [Sonido.efectos, Sonido.con_musica]
	await _pulsa(b.caja().get_center())
	_comprueba("con los talentos abiertos no se entera", not b.abierto and [Sonido.efectos, Sonido.con_musica] == antes)
	await _foto("4_talentos")
	juego.talentos_pantalla.cierra()
	await _espera(5)
	juego.minimapa.abre(true)
	await _espera(20)
	await _foto("5_mapa")
	await _pulsa(b.caja().get_center())
	await _espera(10)
	_comprueba("con el mapa entero abierto, tampoco", not b.abierto)
	juego.minimapa.abre(false)
	await _espera(10)
	# en el mar
	juego.viaje.rumbo = "socaire"
	juego.viaje.embarca()
	for k in 900:
		if juego.viaje.mar != null and not juego.viaje.ocupado:
			break
		await _espera(1)
	await _espera(60)
	await _foto("6_mar")
	await _pulsa(b.caja().get_center())
	_comprueba("en el mar tambien esta", b.abierto)
	await _foto("7_mar_mandos")
	Partida.borra()


func _pulsa(p: Vector2) -> void:
	_toca(0, p, true)
	await _espera(3)
	_toca(0, p, false)
	await _espera(3)


func _estorba() -> void:
	var otros := {"la fruta": juego.botonera.caja_fruta(), "las posturas": juego.botonera.caja_selector(), "el minimapa": juego.minimapa.caja(), "los talentos": juego.talentos_boton.caja(), "Auto": juego.auto_boton.caja(),
		"los encargos": juego.encargos_renglones.caja()}
	for i in 5:
		otros["la habilidad %d" % i] = Rect2(juego.botonera.centro(i) - Vector2.ONE * juego.botonera.radio(i), Vector2.ONE * 2.0 * juego.botonera.radio(i))
	var pisa := otros.keys().filter(func(q: String) -> bool: return (otros[q] as Rect2).intersects(b.caja()))
	_comprueba("no pisa a nadie %s" % [pisa], pisa.is_empty() and Rect2(Vector2.ZERO, b.size).encloses(b.caja()))
	var tapa := otros.keys().filter(func(q: String) -> bool: return range(4).any(func(i: int) -> bool: return (otros[q] as Rect2).intersects(b.caja_mando(i))))
	print("-- con los mandos abiertos tapa: ", tapa)


func _dentro() -> void:
	_comprueba("los cuatro mandos caben y no se pisan", range(4).all(func(i: int) -> bool: return Rect2(Vector2.ZERO, b.size).encloses(b.caja_mando(i)) and not b.caja_mando(i).intersects(b.caja()) and (i == 0 or not b.caja_mando(i).intersects(b.caja_mando(i - 1)))))
