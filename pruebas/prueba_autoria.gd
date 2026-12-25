extends "res://pruebas/base_prueba.gd"
## De quien es cada golpe (Autoria). El jugador usa las cinco habilidades de las 17 frutas contra un marine quieto, y todo lo que pierda tiene que quedar
## a nombre del jugador y como dano de fruta: tambien lo que no pregunta a su ataque antes de herir (charcos, plantas, soles, rebanos). Despues, otra vez
## con un rival con fruta al lado, que no hace nada y no tiene que cargar con la culpa. FRUTA=<id> prueba solo esa.

const VIDA := 9000.0

var j: Jugador
var m: Marine
var otro: Otro
var _base: Array[Node] = []


## Apunta con que se ha herido al marine, en vez de dar experiencia
class Espia:
	extends Progreso

	var suma_por := {}
	var de_quien: Luchador

	func _init(q: Jugador, victima: Luchador) -> void:
		super(q)
		de_quien = victima

	func por_dano(e: Luchador, quita: float, _rama := &"") -> void:
		if e == de_quien:
			suma_por[String(Autoria.rama)] = suma_por.get(String(Autoria.rama), 0.0) + quita

	func por_choque(_otro: Luchador) -> void:
		pass


class Otro:
	extends Bot

	var culpa := 0.0
	var de_quien: Luchador

	func ha_dado(a: Luchador, quita: float, rama: StringName, id: String) -> void:
		if a == de_quien:
			culpa += quita
		super(a, quita, rama, id)


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	m = juego._marine("sable", Vector3(0, 0, -3))
	m.pelea = false
	await _espera(20)
	m.vida_maxima = VIDA
	_base.assign(juego.get_children())
	var hieren := 0
	var malas := []
	for vuelta in 2:
		if vuelta == 1:
			otro = Otro.new()
			otro.bando = 10
			otro.primera = "geoda"
			otro.pelea = false
			otro.de_quien = m
			otro.position = Vector3(3.0, 0, -4)
			juego.add_child(otro)
			juego.bots.append(otro)
			_base.append(otro)
			await _espera(20)
			otro.vida_maxima = VIDA
		for fruta: String in _frutas():
			var dice := []
			var bien := true
			for i in 5:
				var r := await _lanza(fruta, i)
				if r["quita"] < 0.5:
					continue
				hieren += 1 - vuelta
				var suyo: float = r["por"].get("fruta", 0.0)
				var ok: bool = absf(suyo - r["quita"]) < 0.02 * r["quita"] + 0.1 and r["por"].size() == 1 and r["culpa"] == 0.0
				bien = bien and ok
				dice.append("%s %d%s" % [r["id"], roundi(r["quita"]), "" if ok else " MAL %s, al otro %.0f" % [r["por"], r["culpa"]]])
				if not ok:
					malas.append(r["id"])
			_comprueba("%s%s: %s" % [Frutas.FICHAS[fruta][0], " con otro al lado" if vuelta == 1 else "", ", ".join(dice)], bien and not dice.is_empty())
	_comprueba("hieren %d habilidades y todas quedan a nombre de quien las lanza %s" % [hieren, malas], malas.is_empty() and hieren >= (40 if _frutas().size() > 1 else 1))


## Lanza esa habilidad como lo haria un bot y espera a que acabe todo lo que deja puesto
func _lanza(fruta: String, i: int) -> Dictionary:
	for n in juego.get_children():
		if not n in _base:
			n.queue_free()
	j.repertorio.come("panal" if fruta != "panal" else "forja")      # asi cada una empieza de cero
	j.repertorio.come(fruta)
	j.repertorio.modo = Repertorio.Modo.FRUTA
	var t := j.repertorio.fruta[i]
	var p := Tacticas.de(t.id)
	var lejos := clampf((float(p["desde"]) + float(p["hasta"])) * 0.5, 1.1, 5.0)
	for q: Jugador in [j, m]:
		q.velocity = Vector3.ZERO
		q.empuje = Vector3.ZERO
		q.preso = false
		q.tempo = 1.0
	j.vida = j.vida_maxima
	j._aturdido = 0.0
	j.global_position = Vector3.ZERO
	j.rumbo = PI
	j.rotation.y = PI
	juego.camara.guinada = 0.0
	m._limpia()
	m.vida = VIDA
	m.global_position = Vector3(0, 0, -lejos)
	m.reset_physics_interpolation()
	j.reset_physics_interpolation()
	juego.seleccion.elegido = m
	if is_instance_valid(otro):
		otro._limpia()
		otro.vida = VIDA
		otro.culpa = 0.0
		otro.global_position = Vector3(2.2, 0, -lejos)
		otro.reset_physics_interpolation()
	var espia := Espia.new(j, m)
	j.progreso = espia
	await _espera(4)
	j.repertorio.lanza(t, j)
	match p["como"]:
		Tacticas.SERIE:
			for k in int(p["toques"]) - 1:
				await _espera(roundi(60.0 * float(p["ritmo"])))
				j.repertorio.lanza(t, j)
			await _espera(5)
		Tacticas.TOQUE:
			await _espera(5)
		_:
			await _espera(roundi(60.0 * p["dura"].y))
	t.suelta(j)
	var quieto := 0
	var antes := m.vida
	for k in 540:      # hasta dos segundos sin que le duela nada
		await _espera(1)
		quieto = 0 if m.vida != antes else quieto + 1
		antes = m.vida
		if quieto > 130 and not t.activa:
			break
	j.progreso = null
	return {"id": t.id, "quita": VIDA - m.vida, "por": espia.suma_por, "culpa": otro.culpa if is_instance_valid(otro) else 0.0}
