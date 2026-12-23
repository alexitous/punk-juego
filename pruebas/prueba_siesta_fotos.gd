extends "res://pruebas/base_siesta.gd"
## La fruta Siesta en una pelea de verdad: tres bots moviendose, el jugador con Siesta. En seco cuenta cuantos bostezos llegan y se contagian; con pantalla, fotos.
## pruebas/corre.sh siesta_fotos <carpeta> 1600x720


const LEJOS := Vector3(140, 0, 95)


func _corre() -> void:
	var j := await _prepara()
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.26
	j.rumbo = PI
	# lejos del origen: lo que se coloca en coordenadas del mundo tiene que verse igual
	j.global_position = LEJOS
	j.reset_physics_interpolation()
	juego.camara.coloca()
	var gente := []
	for i in 3:
		var b: Bot = juego._bot(["forja", "nimbo", "geoda"][i], LEJOS + Vector3([-1.6, 1.4, 3.4][i], 0, [-6.0, -8.0, -5.0][i]))
		b.pelea = false
		gente.append(b)
	await _espera(60)
	for b: Bot in gente:
		b.pelea = true
	await _espera(20)
	# en seco, muchos bostezos para saber cuantos llegan y cuantos se contagian; con pantalla, hasta fotografiar un contagio
	var seco := DisplayServer.get_name() == "headless"
	var llegan := 0
	var pasan := 0
	var anulan := {}
	juego.choque.chocan.connect(func(p: Choque.Ataque, q: Choque.Ataque, gana: Choque.Ataque, _d: Vector3) -> void:
		for x: Array in [[p, q], [q, p]]:
			if x[0].quien == j and x[0].id == "bostezo" and gana != x[0]:
				anulan[x[1].id] = int(anulan.get(x[1].id, 0)) + 1)
	var tiros := 0
	for v in (14 if seco else 6):
		tiros += 1
		j.vida = j.vida_maxima
		j.repertorio.fruta[1].recarga = 0.0
		var cerca: Bot = gente[0]
		for g: Bot in gente:
			if _lejos(g, j) < _lejos(cerca, j):
				cerca = g
		juego.seleccion.elegido = cerca
		await _pulsa(1)
		var gorros := {}
		var vistos := {}
		for k in 260:
			await _espera(1)
			for i in 3:
				if _sueno(gente[i]) != null:
					gorros[i] = true
			for n in get_tree().get_nodes_in_group(SiestaAro.GRUPO):
				var o := n as SiestaAro
				if not o.contagio or o.meta == null:
					continue
				var id := o.get_instance_id()
				if not vistos.has(id):
					vistos[id] = 0
				if vistos[id] == 0 and o._ido > 0.8:
					vistos[id] = 1
					await _foto("contagio_%d_vuela" % v)
				if vistos[id] < 2 and o.cadena.has(o.meta):
					vistos[id] = 2
					await _espera(6)
					await _foto("contagio_%d_llega" % v)
			if k == 40 and not seco:
				await _foto("bostezo_%d" % v)
		llegan += int(not gorros.is_empty())
		pasan += int(vistos.values().has(2))
		if not seco and pasan > 0:
			break
	print("OK    de %d bostezos en plena pelea, llegan %d y se contagian %d; los anulan %s" % [tiros, llegan, pasan, anulan])
	_comprueba("en una pelea el sueno se pega y pasa de uno a otro", llegan >= 1 and pasan >= 1)
	j.vida = j.vida_maxima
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
