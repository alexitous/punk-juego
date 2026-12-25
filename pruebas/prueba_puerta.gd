extends "res://pruebas/prueba_viaje.gd"
## Con Auto puesto a la puerta de la pista del dueno y su tropa alrededor, va a por el: la tropa no se acaba nunca y, si no, la pelea no empezaba (Piloto.PUERTA).
## ISLA=cuartilla: en otra. Sin ella, en Quilla Vieja, que es donde mas tropa hay cerca.

const VECES := 4
const TOPE := 15.0      ## segundos que puede tardar


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	Partida.archivo = "user://prueba_puerta_%d.json" % OS.get_process_id()
	Partida.borra()
	var isla := OS.get_environment("ISLA")
	if isla == "":
		isla = "quilla_vieja"
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	v.donde = isla
	juego.pon_isla(isla)
	juego.empieza_carrera()
	j.progreso.talentos.pon_nivel(int(Islas.ficha(isla)["dueno"]["nivel"]))
	j.pon_talentos(j.progreso.talentos)
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	for vez in VECES:
		juego._al_sitio("dueno")
		await _espera(5)
		juego.puebla(true)
		await _espera(60)
		_comprueba("%s: el dueno espera, con %d de los suyos por la isla" % [isla, juego.bots.size() - 1], juego.duelo.fase == Duelo.Fase.ESPERA and juego.bots.size() > 1)
		j.piloto.pulsa()
		var s := 0
		while juego.duelo.fase != Duelo.Fase.PELEA and s < TOPE * 60.0:
			await get_tree().physics_frame
			s += 1
		_comprueba("   con Auto puesto a su puerta empieza a los %.1f s" % (s / 60.0), juego.duelo.fase == Duelo.Fase.PELEA)
		j.piloto.suelta()
		await juego.despeja()
		juego.pon_isla(isla)
	Partida.borra()
