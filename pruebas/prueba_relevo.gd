extends "res://pruebas/base_prueba.gd"
## Cambiar de fruta justo al acabar cada habilidad, a distintos tiempos: es cuando lo que ha dejado puesto se queda sin nadie que lo quite.
## No se guarda nunca la habilidad en una variable: eso la mantendria viva y taparia lo que pasa al soltarla.
## Escribe cada paso antes de darlo: si el juego se cae o se cuelga, el ultimo renglon dice donde.  FRUTA=<una> para probar solo esa

const PULSA := [4, 40]                  ## cuadros con el dedo puesto
const TARDE := [0, 1, 3, 8, 16, 32, 60] ## cuadros entre que deja de estar activa y el cambio
const MUY_TARDE := [180, 320, 460, 490, 510, 530, 550, 570, 590, 620]   ## solo para lo que sigue puesto al cabo de un segundo: el dios despierto dura nueve
const VUELVE := 420                     ## cuadros que se le dan para dejarlo todo en su sitio: hay efectos que se siguen viendo un rato


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	var peor := 0.0
	var donde := ""
	var veces := 0
	var dejan := []
	await _espera(60)
	for id: String in _frutas():
		var otra := "panal" if id != "panal" else "geoda"
		for i in 5:
			for pulsa: int in PULSA:
				var largo := false
				for tarde: int in TARDE + MUY_TARDE:
					if tarde > TARDE[-1] and not largo:
						break
					for k in 900:
						if j.repertorio.en_marcha() == null:
							break
						await _espera(1)
					await _come(id)
					j.repertorio.cambia(Repertorio.Modo.FRUTA)
					await _espera(2)
					for e: Enemigo in juego.enemigos:
						e.vida = 80.0
					j.vida = 100.0
					print("PASO %s/%s dedo %d, tarda %d" % [id, j.repertorio.fruta[i].id, pulsa, tarde])
					b._pulsa(i)
					await _espera(pulsa)
					b._suelta(i)
					for k in 900:
						if j.repertorio.en_marcha() == null:
							break
						await _espera(1)
					await _espera(tarde)
					if tarde == TARDE[-1]:
						largo = _puesto(j) != ""
					await get_tree().physics_frame      # como un toque de verdad: llega antes del paso de fisica, y lo que se borre aun da ese paso
					var t := Time.get_ticks_usec()
					if not j.come(otra):
						continue
					var ms := (Time.get_ticks_usec() - t) / 1000.0
					veces += 1
					if ms > peor:
						peor = ms
						donde = "%s con %s" % [id, i]
					await _espera(2)
					var n := 0
					while _puesto(j) != "" and n < VUELVE:
						await _espera(1)
						n += 1
					if n >= VUELVE:
						dejan.append("%s/%d dedo %d tarde %d: %s" % [id, i, pulsa, tarde, _puesto(j)])
						j.camara.lado = 0.0
						j.camara.aleja = 0.0
						j.apunta = NAN
						j.en_aire(false)
						j.postura(false)
	_comprueba("%d cambios de fruta nada mas acabar una habilidad; el mas lento, %.1f ms (%s)" % [veces, peor, donde], veces > 0)
	_comprueba("ninguna deja nada puesto al cambiar de fruta (%d casos: %s)" % [dejan.size(), dejan.slice(0, 6)], dejan.is_empty())
	await _espera(120)
	_comprueba("el jugador queda libre (apunta %s, brazos %.0f, aire %.0f, camara a %.1f)" % [j.apunta, j._postura_meta, j._aire_meta, j.camara.aleja], is_nan(j.apunta) and j._postura_meta == 0.0 and j._aire_meta == 0.0 and j.camara.aleja == 0.0 and not j.intocable and not j.oculto)


## Lo que sigue puesto de la habilidad de antes, que ya no existe para quitarlo
func _puesto(j: Jugador) -> String:
	var l := []
	if absf(j.camara.lado) > 0.01:
		l.append("camara a un lado %.2f" % j.camara.lado)
	if absf(j.camara.aleja) > 0.01:
		l.append("camara lejos %.2f" % j.camara.aleja)
	if not is_nan(j.apunta):
		l.append("apunta")
	if j._aire_meta > 0.0:
		l.append("postura de cuerpo")
	if j._postura_meta > 0.0:
		l.append("brazos")
	if j.intocable:
		l.append("intocable")
	if j.oculto:
		l.append("oculto")
	if not j._modelo.visible:
		l.append("invisible")
	return ", ".join(l)
