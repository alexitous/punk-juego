extends "res://pruebas/base_siesta.gd"
## Fotos de la fruta Siesta en una pelea de verdad: tres bots moviendose, el jugador con Siesta. Para mirarlas; solo comprueba que el sueno se pega.
## pruebas/corre.sh siesta_fotos <carpeta> 1600x720


func _corre() -> void:
	var j := await _prepara()
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.26
	j.rumbo = PI
	var gente := []
	for i in 3:
		var b: Bot = juego._bot(["forja", "nimbo", "geoda"][i], Vector3([-1.6, 1.4, 3.4][i], 0, [-6.0, -8.0, -5.0][i]))
		b.pelea = false
		gente.append(b)
	await _espera(60)
	for b: Bot in gente:
		b.pelea = true
	await _espera(20)
	var con_gorro := {}
	await _pulsa(1)
	for k in 230:
		await _espera(1)
		for i in 3:
			if _sueno(gente[i]) != null:
				con_gorro[i] = true
		if k > 30 and k % 22 == 0:
			await _foto("bostezo_%03d" % k)
	_comprueba("en una pelea se les pega a %d de 3" % con_gorro.size(), con_gorro.size() >= 1)
	j.repertorio.fruta[3].recarga = 0.0
	juego.seleccion.elegido = gente[0]
	await _pulsa(3)
	for k in 5:
		await _espera(20)
		await _foto("ovejas_%d" % k)
	j.repertorio.fruta[4].recarga = 0.0
	await _pulsa(4, 20)
	for k in 6:
		await _espera(24)
		await _foto("despertador_%d" % k)
