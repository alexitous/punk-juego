extends "res://pruebas/base_prueba.gd"
func _corre() -> void:
	juego.pon_villa()
	await _espera(4)
	var casa: Escenario = juego.escenario
	var des := casa.destrozos
	var mal := {}
	var n := 0
	for o in VillaRompible.CUANTOS:
		var c := des.centro(o)
		# desde los ocho lados, a un palmo de su borde: lo tapa algo que no es de nadie?
		var tapado := 0
		var libres := 0
		var quien := {}
		for k in 8:
			var d := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0))
			var p := Vector3(c.x, 0.9, c.z) + d * (des._d[o * des._n + Destrozos.RADIO] + Vector2(des._d[o * des._n + Destrozos.EX], des._d[o * des._n + Destrozos.EZ]).length() + 0.7)
			if not casa.libre(p, 0.35):
				continue
			libres += 1
			if des._tapado(o, p):
				tapado += 1
				var z := casa._zonas[casa.cual]
				quien["%d %s %s" % [casa.cual, z.position.snapped(Vector2(0.1, 0.1)), z.size.snapped(Vector2(0.1, 0.1))]] = true
		if libres > 0 and tapado * 2 >= libres:
			n += 1
			var b := Escenario.barrio(c)
			mal[b + "/" + des.nombre(o)] = int(mal.get(b + "/" + des.nombre(o), 0)) + 1
			if des.nombre(o) in ["tina", "tonel", "barril", "puesto", "farola"]:
				print("-- ", b, " ", des.nombre(o), " en ", c.snapped(Vector3(0.1, 0.1, 0.1)), " tapado ", tapado, " de ", libres, " por ", quien.keys(), "; suyos ", des._choques[o])
	print("OK    tapados ", n, " ", mal)
