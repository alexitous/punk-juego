extends "res://pruebas/base_prueba.gd"
## Cambiar de fruta justo al acabar cada habilidad, a distintos tiempos: es cuando lo que ha dejado puesto se queda sin nadie que lo quite.
## No se guarda nunca la habilidad en una variable: eso la mantendria viva y taparia lo que pasa al soltarla.
## Escribe cada paso antes de darlo: si el juego se cae o se cuelga, el ultimo renglon dice donde.  FRUTA=<una> para probar solo esa

const PULSA := [4, 40]                  ## cuadros con el dedo puesto
const TARDE := [0, 1, 3, 8, 16, 32, 60] ## cuadros entre que deja de estar activa y el cambio


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	var peor := 0.0
	var donde := ""
	var veces := 0
	await _espera(60)
	for id: String in Frutas.TODAS:
		if OS.get_environment("FRUTA") not in ["", id]:
			continue
		var otra := "panal" if id != "panal" else "geoda"
		for i in 5:
			for pulsa: int in PULSA:
				for tarde: int in TARDE:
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
					var t := Time.get_ticks_usec()
					if not j.come(otra):
						continue
					var ms := (Time.get_ticks_usec() - t) / 1000.0
					veces += 1
					if ms > peor:
						peor = ms
						donde = "%s con %s" % [id, i]
					await _espera(2)
	_comprueba("%d cambios de fruta nada mas acabar una habilidad; el mas lento, %.1f ms (%s)" % [veces, peor, donde], veces > 0)
	await _espera(120)
	_comprueba("el jugador queda libre (apunta %s, brazos %.0f, aire %.0f, camara a %.1f)" % [j.apunta, j._postura_meta, j._aire_meta, j.camara.aleja], is_nan(j.apunta) and j._postura_meta == 0.0 and j._aire_meta == 0.0 and j.camara.aleja == 0.0 and not j.intocable and not j.oculto)
