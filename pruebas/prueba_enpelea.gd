extends "res://pruebas/base_prueba.gd"
## Los marines peleando en la villa, vistos como los ve el jugador. Fotos en los momentos que cuentan

func _corre() -> void:
	_con_marines()
	juego.pon_villa()
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	var j: Jugador = juego.jugador
	j.global_position = Vector3(0.0, 0.0, -10.0)
	j.rumbo = PI
	j.reset_physics_interpolation()
	juego.camara.guinada = 0.0
	await _espera(20)
	juego._salen_los_bots()
	for k in 1500:
		if not juego.bots.is_empty():
			break
		await _espera(1)
	await _espera(60)
	await _foto("a")
	var b: Botonera = juego.botonera
	_toca(1, b.centro(0), true)
	await _espera(6)
	_toca(1, b.centro(0), false)
	var hechas := {}
	var ultima := -99
	for k in 60 * 100:
		await _espera(1)
		j.vida = maxf(j.vida, 60.0)
		# que la camara mire a quien le ataca
		var cerca: Bot = juego.bots.reduce(func(x: Bot, y: Bot) -> Bot: return x if x.global_position.distance_to(j.global_position) < y.global_position.distance_to(j.global_position) else y)
		var d := cerca.global_position - j.global_position
		if cerca.en_pie():
			juego.camara.guinada = lerp_angle(juego.camara.guinada, atan2(-d.x, -d.z), 0.02)
		if k - ultima < 25:
			continue
		for m: Bot in juego.bots:
			if not m is Marine or not m.en_pie() or not juego.camara.lente.is_position_in_frustum(m.pecho()):
				continue
			var t: Tecnica = m.repertorio.en_marcha()
			var que := ""
			if t is TecnicaFusil and m.mira.visible:
				que = "fija" if (t as TecnicaFusil)._t > 0.75 else "apunta"
			if t is TecnicaFusil and m._fusil.get_node("Fogonazo").visible:
				que = "fuego"
			elif t is TecnicaSable and (t as TecnicaSable)._s > 0.24:
				que = "tajo"
			elif t is TecnicaCarga and (t as TecnicaCarga)._s > 0.33 and (t as TecnicaCarga)._s < 0.45:
				que = "carga"
			elif t is TecnicaCulatazo and (t as TecnicaCulatazo)._t > 0.27:
				que = "culatazo"
			if que != "" and hechas.get(que, 0) < 3:
				hechas[que] = hechas.get(que, 0) + 1
				ultima = k
				await _foto("%s%d" % [que, hechas[que]])
				break
	print("OK    ", hechas)
