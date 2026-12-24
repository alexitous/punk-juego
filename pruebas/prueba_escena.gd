extends "res://pruebas/base_prueba.gd"
## Los destrozos como los ve quien juega: habilidades de verdad contra un enemigo que tiene trastos y una pared al lado.
## QUE=menhir,palma elige habilidades; PUNTOS=<1 a 1000> la puntuacion de quien ataca; BARRIO=<uno>; HUD=1 deja los botones. Una hoja por habilidad: antes, al caer, y 6, 20, 60 y 150 pasos despues

const Tapias := preload("res://pruebas/prueba_tapias.gd")
const TRAS := [1, 6, 20, 60, 150]
const SALEN := ["menhir", "palma", "bombarda", "mediodia", "ballena", "rafaga", "tormenta", "ariete", "colapso", "jaque"]

var casa: Escenario
var des: Destrozos
var j: Jugador
var a: Enemigo


func _corre() -> void:
	juego.pon_villa()
	casa = juego.escenario
	des = casa.destrozos
	j = juego.jugador
	Destrozos.forzado = int(OS.get_environment("PUNTOS")) if OS.get_environment("PUNTOS") != "" else 0
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	await _espera(4)
	if OS.get_environment("HUD") == "":
		for n in juego.get_children():
			if n is CanvasLayer:
				n.visible = false
	a = _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, -4), false)
	var pide := OS.get_environment("QUE").split(",", false)
	var de := {}
	for id: String in Frutas.TODAS:
		for t in Frutas.tecnicas(id):
			de[t.id] = id
	var usados := []
	for h: String in (pide if not pide.is_empty() else PackedStringArray(SALEN)):
		var id: String = de[h]
		await _come(id)
		j.repertorio.cambia(Repertorio.Modo.FRUTA)
		var i := j.repertorio.fruta.find_custom(func(t: Tecnica) -> bool: return t.id == h)
		var como: Array = Tapias.VIEJAS.get(h, [40, 3.0])
		if Frutas.NUEVAS.has(id) and Frutas.NUEVAS[id][Frutas.CHOCAN].has(h):
			como = [Frutas.NUEVAS[id][Frutas.CHOCAN][h][1], Frutas.NUEVAS[id][Frutas.CHOCAN][h][2]]
		var s := _sitio(maxf(1.8, como[1]), usados)
		if s.is_empty():
			print("     sin sitio para ", h)
			continue
		usados.append(s[1])
		await _lanza(h, i, como[0], s[0], s[1])
		des.limpia()
		await _espera(10)


## [quien ataca, el enemigo]: con trastos y pared al lado, y sitio detras para la camara
func _sitio(lejos: float, usados: Array) -> Array:
	var mejor := []
	var nota := 0.0
	for o in VillaRompible.CUANTOS:
		if not des.nombre(o) in ["puesto", "barril", "cajon", "macetero", "velador", "carro", "tina"] or (OS.get_environment("BARRIO") != "" and Escenario.barrio(des.centro(o)) != OS.get_environment("BARRIO")):
			continue
		var c := des.centro(o)
		c.y = 0.0
		for k in 8:
			var d := Vector3(cos(TAU * k / 8.0), 0.0, sin(TAU * k / 8.0))
			var e := c + d * (des._d[o * des._n + Destrozos.RADIO] + 0.6)
			if not casa.libre(e, 0.4) or usados.any(func(q: Vector3) -> bool: return q.distance_to(e) < 14.0):
				continue
			var hay := 0
			for q in des._cerca(Vector2(e.x, e.z), Vector2(e.x, e.z), 2.6, 0.0, 2.0):
				hay += 2 if des.nombre(q) == "puesto" else 1
			var m := 0.0
			for w in 8:
				var va := Vector3(cos(TAU * w / 8.0), 0.0, sin(TAU * w / 8.0))
				var l := casa.corta(e + Vector3.UP * 1.6, e + Vector3.UP * 1.6 + va * 3.2, 0.0)
				if l.is_empty() or des._duenos.has(casa.cual):
					continue
				var p: Vector3 = e - va.rotated(Vector3.UP, 0.45) * lejos      # la pared, al fondo y algo a un lado
				if casa.libre(p, 0.5) and casa.corta(p + Vector3.UP, e + Vector3.UP, 0.0).is_empty() and casa.corta(p + Vector3.UP * 1.7, p + Vector3.UP * 2.2 + (p - e).normalized() * 3.6, 0.2).is_empty():
					m = 1.0
					if hay * m > nota:
						nota = hay * m
						mejor = [p, e]
	return mejor


func _lanza(h: String, i: int, dedo: int, p: Vector3, e: Vector3) -> void:
	var t: Tecnica = j.repertorio.fruta[i]
	j.global_position = p
	j.velocity = Vector3.ZERO
	j.vida = j.vida_maxima
	j.rumbo = atan2(e.x - p.x, e.z - p.z)
	j.rotation.y = j.rumbo
	j.reset_physics_interpolation()
	juego.camara.guinada = j.rumbo + PI
	a.global_position = e
	a.velocity = Vector3.ZERO
	a.empuje = Vector3.ZERO
	a.vida = a.vida_maxima
	a.reset_physics_interpolation()
	juego.seleccion.elige(a)
	t.recarga = 0.0
	await _espera(50)
	await _foto("%s_0" % h)
	juego.botonera._pulsa(i)
	var antes := des.cuenta
	var cae := -1
	var hechas := 0
	for k in 700:
		await _espera(1)
		a.vida = a.vida_maxima
		if k == dedo:
			juego.botonera._suelta(i)
		if cae < 0 and (des.cuenta > antes or not casa.heridas.crateres.is_empty() or not casa.heridas.paredes.is_empty()):
			cae = k
		if cae >= 0 and hechas < TRAS.size() and k - cae >= int(TRAS[hechas]):
			hechas += 1
			await _foto("%s_%d" % [h, hechas])
		if hechas == TRAS.size():
			break
	if t.id == "arpon" or j.repertorio.en_marcha() != null:
		await _espera(120)
	print("-- %s en %s: rompe %d, crateres %s, boquetes %s" % [h, Escenario.barrio(e), des.cuenta - antes, casa.heridas.crateres.map(func(q: Heridas.Herida) -> String: return "%.1f" % q.mayor),
		casa.heridas.paredes.map(func(q: Heridas.Herida) -> String: return "%.1f" % q.mayor)])
	var quedan := des._cerca(Vector2(e.x, e.z), Vector2(e.x, e.z), 3.0, 0.0, 2.5).map(func(o: int) -> String:
		return "%s a %.1f m, aguante %.1f, lleva %.1f%s" % [des.nombre(o), Vector2(des.centro(o).x - e.x, des.centro(o).z - e.z).length(), des._d[o * des._n + Destrozos.AGUANTE], des._lleva[o], ", tapado" if des._tapado(o, e + Vector3.UP * 0.9) else ""])
	print("     siguen enteros a menos de 3 m: ", "; ".join(quedan))
