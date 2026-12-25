extends "res://pruebas/prueba_duelo.gd"
## Lo que comparten las pruebas de los duenos que avisan siempre con la verdad (Comandante, Sereno): en cada fase, lo que cantan es lo que hacen, con su color y con tiempo.

const COMO := ["entera", "en la segunda fase", "al final"]


func _bien_caida() -> bool:
	return duelo.dueno._modelo.visible


## Cuantos ataques distintos tiene que ensenar en esa fase
func _distintos(_f: int) -> int:
	return 4


## Que el golpe que la cambia de fase le llegue entero
func _sin_guardia() -> void:
	pass


## Lo que hace sin cantarlo
func _callado(_t: Tecnica) -> bool:
	return false


func _escucha() -> void:
	oidos.clear()
	hechos.clear()
	_hacia = null
	duelo.dueno.canta.connect(func(que: String, c: Color, _s: float) -> void:
		if c != Dueno.NEUTRO:
			oidos.append({"que": que, "tinte": c, "cuando": _cuadro, "fase": duelo.dueno.fase}))
	_oye = true


func _avisos() -> void:
	await _otra_visita()
	var d := duelo.dueno
	juego.entrada.set_process(false)
	_escucha()
	_a(8.0)
	for f in 3:
		var tope: float = 1.0 if f == 0 else float(d.fases()[f - 1]) - 0.01
		if f > 0:
			d.se_repone()
			d.fase = f - 1
			d.vida = d.vida_maxima * (tope + 0.02)
			_sin_guardia()
			d.recibe(d.vida_maxima * 0.02, Vector3.FORWARD, 0.0)
			_comprueba("cambia de fase (%d) y se lee: %s" % [d.fase, juego.barra_dueno._consejo], d.fase == f and juego.barra_dueno._consejo != "")
			oidos.clear()
			hechos.clear()
		for k in 3:
			d.vida = maxf(d.vida, d.vida_maxima * tope)
			await _corretea(20.0)
		_mira_lo_oido(COMO[f], f, false)
	_oye = false
	juego.entrada.set_process(true)


func _mira_lo_oido(como: String, en_fase: int, _miente: bool) -> void:
	var d := duelo.dueno
	var callados := hechos.filter(func(h: Dictionary) -> bool: return _callado(h["cual"]))
	var suyos := hechos.filter(func(h: Dictionary) -> bool: return h["fase"] == en_fase and not _callado(h["cual"]) and not h["aviso"].is_empty())
	var mal := suyos.filter(func(h: Dictionary) -> bool: return h["aviso"]["tinte"] != d.tinte(h["cual"]) or h["aviso"]["que"] != d._grito(h["cual"]))
	var tarde := suyos.filter(func(h: Dictionary) -> bool: return h["cuando"] - h["aviso"]["cuando"] < CabezaDueno.AVISA[en_fase] * 60.0 - 2.0 or h["cuando"] - h["aviso"]["cuando"] > 120)
	var distintas := {}
	for h: Dictionary in suyos:
		distintas[h["cual"].id] = distintas.get(h["cual"].id, 0) + 1
	_comprueba("%s: %d ataques cantados %s y %d sin cantar" % [como, suyos.size(), JSON.stringify(distintas), callados.size()], suyos.size() >= 8 and distintas.size() >= _distintos(en_fase))
	_comprueba("%s: la palabra y el color son los del ataque que viene (%d mal) y avisa con tiempo (%d tarde)" % [como, mal.size(), tarde.size()], mal.is_empty() and tarde.is_empty())
