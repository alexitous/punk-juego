extends "res://pruebas/base_prueba.gd"
## La puntuacion de poder: cada grado de Alex dentro de sus margenes, con la misma formula para todos.

## Los que manda Alex no se tocan: raso 5-10, almirante 700-800, emperador pirata 800-950 y dios 950-1000
const FICHAS := [
	# nombre, nivel, corpulencia, fruta, {rama: 0..1}, desde, hasta
	["Raso (marine de hoy)", 1, 0.24, 0, {"espadas": 0.02}, 5, 10],
	["Cabo", 6, 0.7, 0, {"espadas": 0.15}, 11, 70],
	["Sargento", 15, 0.8, 0, {"espadas": 0.3, "temple": 0.1}, 71, 150],
	["Capitán", 32, 1.0, 5, {"espadas": 0.4, "temple": 0.2, "fruta": 0.2}, 151, 300],
	["Comandante", 55, 1.0, 6, {"espadas": 0.5, "temple": 0.5, "fuego": 0.3, "fruta": 0.4}, 301, 499],
	["Mariscal", 72, 1.0, 7, {"espadas": 0.7, "temple": 0.8, "fuego": 0.4, "fruta": 0.7}, 500, 699],
	["Almirante", 80, 1.0, 8, {"espadas": 0.9, "temple": 0.85, "fuego": 0.4, "fruta": 0.85}, 700, 800],
	["Emperador pirata", 95, 1.0, 9, {"espadas": 1.0, "temple": 1.0, "fuego": 0.6, "fruta": 1.0}, 800, 950],
	["Dios", 100, 1.05, 10, {"espadas": 1.0, "temple": 1.0, "fuego": 1.0, "fruta": 1.0}, 950, 1000],
]


func _corre() -> void:
	print("-- grado                nivel cuerpo temple espada fuego fruta  = poder")
	for f: Array in FICHAS:
		var x := _ficha(f[1], f[2], f[3], f[4])
		var p := x.poderio()
		print("-- %-20s %5d  %s = %4d  (%s)" % [f[0], f[1], " ".join(x.partes().map(func(q: Array) -> String: return "%5d" % roundi(q[1]))), p, FichaPoder.grado(p)])
		_comprueba("%s: %d, entre %d y %d" % [f[0], p, f[5], f[6]], p >= f[5] and p <= f[6])
		if f[0] != "Raso (marine de hoy)" and f[0] != "Dios":
			_comprueba("y su grado es %s" % FichaPoder.grado(p), f[0].begins_with(FichaPoder.grado(p)))
	# los de verdad
	for arma in ["sable", "fusil"]:
		var m: Marine = juego._marine(arma, Vector3(30, 0, 0))
		m.pelea = false
		_comprueba("un marine con %s: %d" % [arma, m.poderio()], m.poderio() >= 5 and m.poderio() <= 10)
		m.queue_free()
	var j: Jugador = juego.jugador
	for id: String in ["verbena", "zarza", "panal"]:
		await _come(id)
		print("-- el jugador al empezar, con %s (nivel %d): %d" % [id, Frutas.PODER[id], j.poderio()])
	await _come("panal")
	_comprueba("al empezar, el jugador no llega a sargento (%d)" % j.poderio(), j.poderio() < 71)
	# uno que sube repartiendo entre la fruta y otra rama
	print("-- el jugador subiendo, con una fruta de nivel 7")
	var antes := 0
	for n in [1, 10, 25, 50, 75, 100]:
		var t := _reparte(n, [RamaFruta, RamaEspadas])
		var x := FichaPoder.new()
		x.nivel = n
		x.fruta = 7
		for r: Script in Ramas.TODAS:
			x.ramas[r.ID] = t.maestria(r)
		var p := x.poderio()
		print("--   nivel %3d: %4d  %s" % [n, p, FichaPoder.grado(p)])
		_comprueba("sube con el nivel", p > antes)
		antes = p
	var tope := FichaPoder.de_jugador(100, 10)
	_comprueba("al máximo, repartiendo en tres ramas, %d: %s" % [tope.poderio(), FichaPoder.grado(tope.poderio())], tope.poderio() > 800 and tope.poderio() < 950)
	# las cuatro ramas cuentan parecido
	var suben := []
	for r: Script in Ramas.TODAS:
		var x := _ficha(40, 1.0, 7, {})
		var base := x.poderio()
		x.ramas[r.ID] = 18.0 / Ramas.caben(r)      # los mismos puntos en todas: en Temple caben casi el doble, y media rama no es lo mismo
		suben.append(x.poderio() - base)
	print("-- 18 puntos en cada una suben: %s" % [suben])
	_comprueba("los mismos puntos en cualquier rama suben parecido", suben.max() - suben.min() <= 0.35 * suben.max())


func _ficha(nivel: int, corpulencia: float, fruta: int, ramas: Dictionary) -> FichaPoder:
	var x := FichaPoder.new()
	x.nivel = nivel
	x.corpulencia = corpulencia
	x.fruta = fruta
	for r: String in ramas:
		x.ramas[StringName(r)] = ramas[r]
	return x


func _reparte(nivel: int, entre: Array) -> Talentos:
	var t := Talentos.new()
	t.nivel = nivel
	var planes := entre.map(func(r: Script) -> Array: return r.TALENTOS.keys())
	for vuelta in 200:
		var algo := false
		for p: Array in planes:
			algo = t.sigue_plan(p, 1) > 0 or algo
		if not algo:
			break
	return t
