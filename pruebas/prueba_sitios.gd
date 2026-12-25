extends "res://pruebas/prueba_viaje.gd"
## No comprueba nada: busca donde poner a un vecino (`gente` de Islas). ISLA=<id> HACIA="muelle;cofre;x,z" pruebas/seco.sh sitios, y se lee en su registro:
## a cuanto de cada cosa, donde (x, z), hacia donde miraria (de espaldas a lo que tenga detras) y a cuanto lo tiene. Nunca a menos de 6,5 m de donde se embarca.

func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	var isla := OS.get_environment("ISLA")
	if isla == "":
		isla = Islas.PRIMERA
	v.donde = isla
	juego.pon_isla(isla)
	await _espera(4)
	var f := Islas.ficha(isla)
	var e: Escenario = juego.escenario
	print("FICHA ", f)
	for cual: String in OS.get_environment("HACIA").split(";", false):
		var c: Vector3 = f[cual] if f.has(cual) else Vector3(cual.split_floats(",")[0], 0.0, cual.split_floats(",")[1])
		var muelle: Vector3 = f["muelle"]
		var buenos := []
		for r: float in [3.0, 4.5, 6.0, 7.5, 9.0, 11.0]:
			for k in 24:
				var a := TAU * k / 24.0
				var p := c + Vector3(sin(a), 0.0, cos(a)) * r
				if p.distance_to(muelle) < 6.5 or not e.libre(p, 0.6):
					continue
				# algo detras: que no este en medio de la nada; y sitio delante
				var pared := INF
				var hacia := 0.0
				for q in 16:
					var b := TAU * q / 16.0
					var d := Vector3(sin(b), 0.0, cos(b))
					for m: float in [1.0, 1.4, 1.8, 2.4]:
						if e.tapa(p + Vector3.UP * 0.9, p + d * m + Vector3.UP * 0.9, 0.05):
							if m < pared:
								pared = m
								hacia = b + PI
							break
				if pared < 2.0:
					buenos.append([snappedf(p.distance_to(c), 0.1), Vector2(snappedf(p.x, 0.1), snappedf(p.z, 0.1)), snappedf(wrapf(hacia, -PI, PI), 0.01), pared])
		print("CERCA DE ", cual, " ", c, ": ", buenos.size())
		for b: Array in buenos.slice(0, 16):
			print("   a %.1f m  %s  mira %.2f  pared a %.1f" % b)
