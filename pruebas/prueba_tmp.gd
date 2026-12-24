extends "res://pruebas/base_prueba.gd"
func _corre() -> void:
	juego.pon_villa()
	var casa: Escenario = juego.escenario
	var h := casa.heridas
	await _espera(5)
	var mal := 0
	var n := 0
	for k in 1500:
		var celda := Vector2i(randi() % casa._celdas.x, randi() % casa._celdas.y)
		var p := Vector3(VillaDatos.SUELO[0] + celda.x * 0.5, randf_range(0.8, 5.0), VillaDatos.SUELO[1] + celda.y * 0.5)
		if not casa.libre(p, 0.4):
			continue
		var g := randf() * TAU
		var c := casa.corta(p, p + Vector3(cos(g), 0.0, sin(g)) * 25.0, 0.1)
		if c.is_empty() or absf((c["normal"] as Vector3).y) > 0.75:
			continue
		var q := h._cara(c["punto"], c["normal"])
		if q.is_empty():
			continue
		n += 1
		var w := Heridas.Herida.new()
		w.punto = q["punto"]; w.normal = q["normal"]; w.curva = q["curva"]; w.tope = q["tope"]; w.radio = 1.0
		var de := w.punto
		w.asentada = false
		var ca := h._candidatos(w)
		for i in ca:
			if not (VillaVistas.TROZOS[i] as String).ends_with("_d"):
				h._tantea(w, i)
		var ok := h._elige(w, true)
		if not ok:
			mal += 1
			var num: int = q["cara"] >> 2
			print("MAL ", Escenario.barrio(p), " punto ", de.snapped(Vector3.ONE * 0.01), " n ", w.normal.snapped(Vector3.ONE * 0.01), " ", casa._cajas[num] if num < casa._cajas.size() else casa._cilindros[num - casa._cajas.size()], " rayos ", w.puntos.size(), " limite ", q["limite"], " d ", w.puntos.map(func(r: Vector3) -> float: return snappedf((r - de).dot(q["normal"]), 0.01)))
	print("RESUMEN ", n, " mal ", mal)
