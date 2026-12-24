class_name Dotes
extends RefCounted
## Lo que hacen los talentos de un personaje durante la pelea. Quien no tiene ninguno no tiene Dotes, y su juego es el de siempre.
## Entra por los sitios por los que pasa todo: Luchador.recibe (dano, aguante y lo que ocurre al acertar), Tecnica.sigue (recargas), Repertorio.lanza
## (al lanzar una habilidad) y Choque (poder y resultado). Los numeros estan en el archivo de cada rama, en N.

const T := RamaTemple.N
const E := RamaEspadas.N
const F := RamaFuego.N
const P := RamaFruta.N

const ROJO := Color(0.80, 0.18, 0.14)
const FRIO := Color(0.20, 0.42, 0.66)
const ORO := Color(0.86, 0.58, 0.10)
const VERDE := Color(0.24, 0.52, 0.20)
const TOPE_AGUANTA := 0.55        ## por mucho que se junte, siempre llega al menos esta parte de un golpe

var quien: Jugador
var t: Talentos

# lo fijo, que solo cambia al aprender
var _nivel := 1.0                 ## su fuerza: por cuanto multiplica todo el dano
var _dano := {}
var _prisa := {}
var _latido := 0.0
var tope := 0                     ## latidos que caben; 0 sin el talento

# temple
var latidos := 0
var _sin_latir := 0.0
var _sube := 0.0
var _respuesta := false           ## el proximo punetazo contesta
var _resuello_queda := 0.0
var _resuello_cd := 0.0
var _corazon := 0.0
var _corazon_cd := 0.0
var _salvo := 0.0
var _nimuerto_cd := 0.0
var guardia: TecnicaGuardia       ## la que tiene levantada

# espadas
var a_compas := false             ## el tajo que esta dando va a compas
var de_salida := false            ## es el primero tras un rato con el sable envainado
var _quite := false               ## el proximo tajo contesta a un quite
var _tajos: Array[float] = []     ## hace cuanto dio cada uno de los ultimos
var danza := 0.0
var sin_sable := 99.0             ## segundos desde el ultimo tajo
var _cortes: Array[Dictionary] = []

# armas de fuego
var _parado := 0.0
var _presa: Variant = null
var _marcas := 0
var tiros := 0
var ligero := false               ## el siguiente tiro casi no apunta
var _connombre := 0.0

# fruta
var _cascara := 0.0
var _cascara_t := 0.0
var _lista_hace := {}             ## tecnica -> segundos que lleva recargada
var _maduras := {}                ## id de habilidad -> lanzada madura
var _ultima := ""
var _usadas := {}                 ## id -> hace cuanto
var _lanzadas := 0
var _gratis: Tecnica              ## al acabar no gasta recarga
var _arbol := 0.0
var _injerto := 0.0
var _semillas := {}               ## a quien -> {"ids", "t"}
var _ecos: Array[Dictionary] = []


func _init(j: Jugador, talentos: Talentos) -> void:
	quien = j
	t = talentos
	relee()


## Ha cambiado lo aprendido
func relee() -> void:
	_nivel = t.cuerpo.veces(Estadisticas.FUERZA)
	for r: StringName in [Autoria.CUERPO, Autoria.ESPADAS, Autoria.FUEGO, Autoria.FRUTA]:
		_dano[r] = 1.0 + t.v("dano_" + r)
		_prisa[r] = 1.0 + t.v("prisa_" + r)
	_latido = t.v("latido_dano")
	tope = int(T["latidos"]) + int(t.v("latidos")) if t.tiene("pulso") else 0
	latidos = mini(latidos, tope)


# ---------------------------------------------------------------- pegar

## Lo que hace de verdad un golpe suyo
func dano(e: Luchador, cantidad: float, rama: StringName, id: String) -> float:
	if id == Autoria.ECO:
		return cantidad
	var m: float = _nivel * float(_dano.get(rama, 1.0))
	if latidos > 0:
		m *= 1.0 + latidos * _latido * (1.0 if rama == Autoria.CUERPO else t.v("contagio"))
	if _corazon > 0.0:
		m *= 1.0 + float(T["corazonada_dano"])
	if quien.vida < quien.vida_maxima * float(T["cabezon_vida"]):
		m *= 1.0 + t.v("cabezon")
	var mas := 0.0
	match rama:
		Autoria.CUERPO:
			if _respuesta:
				_respuesta = false
				m *= 1.0 + float(T["respuesta"])
				_dice("¡Respuesta!", FRIO)
		Autoria.ESPADAS:
			if e.vida < e.vida_maxima * float(E["puntilla_vida"]):
				m *= 1.0 + t.v("puntilla")
			if danza > 0.0:
				m *= 1.0 + float(E["danza_dano"])
			if id == "sable":
				if a_compas:
					m *= 1.0 + t.v("compas")
				if de_salida:
					m *= 1.0 + float(E["desenvaine_dano"])
				if _quite:
					_quite = false
					m *= 2.0
		Autoria.FUEGO:
			if _parado >= float(F["quieto_espera"]):
				m *= 1.0 + t.v("quieto")
			if is_instance_valid(_presa) and _presa == e:
				m *= 1.0 + t.v("presa") * _marcas
			m *= 1.0 + 0.5 * t.v("metralla")
		Autoria.FRUTA:
			var suya := id if id != "" else _ultima
			if _maduras.has(suya):
				m *= 1.0 + float(P["madura_dano"])
			if _arbol > 0.0:
				m *= 1.0 + float(P["arbol_dano"])
			if t.tiene("prohibida") and suya == _la_lenta():
				m *= 1.0 + float(P["prohibida_dano"])
	if _injerto > 0.0 and rama != Autoria.FRUTA:
		_injerto = 0.0
		mas = float(P["injerto_dano"]) * _nivel
		e.frena(P["injerto_freno"], 2.0)
		Efectos.chispas(quien.get_parent(), e.pecho(), Vector3.UP, VERDE, 14)
	return cantidad * m + mas


## Lo que confia un bot en esa tecnica: cuanto mejor la hace, mas la usa
func confia(tec: Tecnica) -> float:
	return pow(float(_dano.get(tec.rama, 1.0)) * (1.0 + tope * _latido if tec.rama == Autoria.CUERPO else 1.0), 1.2)


func empuja(rama: StringName) -> float:
	return 1.0 + t.v("empuje_" + rama)


## Le ha quitado esa vida. Lo que pasa despues de acertar
func ha_dado(e: Luchador, quita: float, rama: StringName, id: String) -> void:
	if id == Autoria.ECO or quita <= 0.0:
		return
	var cae := not e.en_pie()
	_late()
	var roba := t.v("robo_" + rama) + (float(T["corazonada_robo"]) if _corazon > 0.0 else 0.0)
	if roba > 0.0:
		quien.cura(quita * roba)
	match rama:
		Autoria.ESPADAS:
			_tras_un_tajo(e, quita, id, cae)
		Autoria.FUEGO:
			_tras_un_tiro(e, quita, id, cae)
		Autoria.FRUTA:
			_tras_la_fruta(e, quita, id if id != "" else _ultima, cae)


func _tras_un_tajo(e: Luchador, quita: float, id: String, cae: bool) -> void:
	if t.v("corte") > 0.0 and not cae and id == "sable":
		_corta(e, quita * t.v("corte"))
	if t.tiene("pesada") and id == "sable" and quien.lanza_tercero() and not cae:
		e.aturde(E["pesada_aturde"])
	if t.tiene("encadena"):
		_adelanta(t.v("encadena") * float(E["encadena_segundos"]), quien.repertorio.en_marcha())
	if t.tiene("danza") and id in ["sable", "remolino"] and danza <= 0.0:
		_tajos.append(0.0)
		if _tajos.size() >= int(E["danza_tajos"]):
			_tajos.clear()
			danza = E["danza_dura"]
			_dice("¡DANZA DE ACERO!", RamaEspadas.COLOR)
			Efectos.aro(quien.get_parent(), quien.global_position, 2.4, RamaEspadas.ACTIVA.darkened(0.2), 0.5)


## Un corte que sigue sangrando. Al llegar al tope, el nuevo ocupa el sitio del mas gastado
func _corta(e: Luchador, total: float) -> void:
	var suyos := _cortes.filter(func(c: Dictionary) -> bool: return is_instance_valid(c["e"]) and c["e"] == e)
	if suyos.size() >= int(E["corte_tope"]):
		_cortes.erase(suyos[0])
	_cortes.append({"e": e, "por": total / float(E["corte_dura"]) * 0.5, "queda": float(E["corte_dura"]), "toca": 0.5})


func _tras_un_tiro(e: Luchador, quita: float, id: String, cae: bool) -> void:
	if id == "bala":
		if t.v("presa") > 0.0:
			if is_instance_valid(_presa) and _presa == e:
				_marcas = mini(_marcas + 1, F["presa_tope"])
			else:
				_presa = e
				_marcas = 1
		if t.tiene("canon") and not cae:
			e.aturde(F["canon_aturde"])
	elif t.tiene("alvuelo"):
		var f := quien.tecnica("fusil")
		if f != null and not f.activa:
			f.recarga = 0.0
			ligero = t.rango("alvuelo") > 1
	if t.v("metralla") > 0.0 and id == "bala":
		Efectos.humo(quien.get_parent(), e.pecho(), Color(0.86, 0.60, 0.26), 6, 0.16, 3.2, 0.45, 0.6)
		_salpica(e, F["metralla_radio"], quita * t.v("metralla"), Autoria.FUEGO)


func _tras_la_fruta(e: Luchador, quita: float, id: String, cae: bool) -> void:
	if t.v("empacho") > 0.0:
		e.afloja(1.0 - t.v("empacho"), P["empacho_dura"])
	if t.v("racimo") > 0.0:
		_salpica(e, P["racimo_radio"], quita * t.v("racimo"), Autoria.FRUTA)
	if cae:
		_semillas.erase(e)
		return
	if t.v("regusto") > 0.0:
		_ecos.append({"e": e, "falta": float(P["regusto_tarda"]), "dano": quita * t.v("regusto"), "rama": Autoria.FRUTA})
	if t.tiene("semilla"):
		var s: Dictionary = _semillas.get_or_add(e, {"ids": {}, "t": 0.0})
		s["t"] = P["semilla_dura"]
		s["ids"][id] = true
		if s["ids"].size() >= int(P["semillas"]):
			_semillas.erase(e)
			var golpe := float(P["semilla_dano"]) * _nivel * float(_dano[Autoria.FRUTA])
			Efectos.aro(quien.get_parent(), e.global_position, P["semilla_radio"], VERDE, 0.5, 0.3)
			Efectos.chispas(quien.get_parent(), e.pecho(), Vector3.UP, RamaFruta.ACTIVA.darkened(0.25), 18)
			_salpica(e, P["semilla_radio"], golpe, Autoria.FRUTA)
			_eco(e, golpe, Autoria.FRUTA, 3.0)


## Dano a los que haya alrededor de el, sin contarlo a el
func _salpica(e: Luchador, radio: float, cuanto: float, rama: StringName) -> void:
	if cuanto < 0.5:
		return
	for o in Cuchillas.al_alcance(quien, 60.0):
		if o != e and o.global_position.distance_to(e.global_position) < radio + o.radio:
			_eco(o, cuanto, rama, 1.0)


## Dano que sale de un talento: ni lo aumenta nada ni dispara otros
func _eco(e: Luchador, cuanto: float, rama: StringName, fuerza := 0.0) -> void:
	Autoria.pon(quien, rama, Autoria.ECO)
	e.recibe(cuanto, e.global_position - quien.global_position, fuerza)
	Autoria.pon(quien, rama, Autoria.ECO)


# ---------------------------------------------------------------- encajar

## Lo que le llega de un golpe. 0: nada, como si no se lo hubieran dado
func encaja(cantidad: float, de: Luchador, direccion: Vector3) -> float:
	if _salvo > 0.0:
		return 0.0
	if guardia != null:
		cantidad = guardia.para(self, cantidad, de, direccion)
		if cantidad <= 0.0:
			return 0.0
	var m := 1.0 - t.v("menos_dano")
	if quien.vida < quien.vida_maxima * float(T["cabezon_vida"]):
		m *= 1.0 - t.v("cabezon_para")
	if t.v("guardia") > 0.0 and quien.empunna(Arsenal.SABLE):
		m *= 1.0 - t.v("guardia")
	if t.v("diana") > 0.0 and quien.rapidez > 1.0:
		m *= 1.0 - t.v("diana")
	m = maxf(m, TOPE_AGUANTA)
	if t.tiene("fria") and latidos >= tope and tope > 0:
		latidos = 0
		m *= 1.0 - float(T["fria_para"])
		_respuesta = true
		_dice("Sangre fría", FRIO)
	cantidad *= m
	if _cascara > 0.0:
		var para := minf(_cascara, cantidad)
		_cascara -= para
		cantidad -= para
		Efectos.chispas(quien.get_parent(), quien.pecho(), Vector3.UP, RamaFruta.COLOR, 7)
		if cantidad <= 0.0:
			return 0.0
	if t.tiene("nimuerto") and _nimuerto_cd <= 0.0 and cantidad * quien.encaja >= quien.vida and not quien.retiene:
		_no_cae()
		return 0.0
	return cantidad


func _no_cae() -> void:
	_nimuerto_cd = T["nimuerto_cada"]
	_salvo = T["nimuerto_salvo"]
	quien.cura(quien.vida_maxima * float(T["nimuerto_vida"]))
	latidos = tope
	_dice("¡NI UN PASO ATRÁS!", ROJO)
	Efectos.aro(quien.get_parent(), quien.global_position, T["nimuerto_radio"], RamaTemple.COLOR, 0.5, 0.3)
	for e in Cuchillas.al_alcance(quien, T["nimuerto_radio"]):
		var d := e.global_position - quien.global_position
		d.y = 0.0
		e.empuje += d.normalized() * 9.0 * e.aplomo


## Ha perdido vida
func tras_recibir(_quita: float) -> void:
	_late()
	if t.v("resuello") > 0.0 and _resuello_cd <= 0.0 and quien.vida < quien.vida_maxima * float(T["resuello_vida"]):
		_resuello_cd = T["resuello_cada"]
		_resuello_queda = T["resuello_dura"]
		_dice("Segundo resuello", VERDE)


## Parte de un empujon o de un aturdimiento que le llega
func firme() -> float:
	return 0.0 if _corazon > 0.0 or _salvo > 0.0 else 1.0 - t.v("firme")


func _late() -> void:
	if tope == 0 or _sube > 0.0 or _corazon > 0.0:
		return
	_sube = T["sube_cada"]
	_sin_latir = 0.0
	latidos = mini(tope, latidos + (2 if t.tiene("caliente") and quien.vida < quien.vida_maxima * 0.5 else 1))
	if latidos >= tope and t.tiene("corazonada") and _corazon_cd <= 0.0:
		_corazon = T["corazonada_dura"]
		_corazon_cd = T["corazonada_cada"]
		_dice("¡CORAZONADA!", ROJO)
		Efectos.aro(quien.get_parent(), quien.global_position, 2.2, ROJO, 0.5, 0.3)


func gana_latidos(n: int) -> void:
	for i in n:
		_sube = 0.0
		_late()


## El quite ha funcionado
func quite_hecho() -> void:
	_quite = true
	danza = maxf(danza, 0.0)


func en_corazonada() -> bool:
	return _corazon > 0.0


# ---------------------------------------------------------------- lanzar, recargar y chocar

## Cuanto mas deprisa se recarga esa tecnica
func prisa(tec: Tecnica) -> float:
	var m: float = _prisa.get(tec.rama, 1.0)
	if tec.rama == Autoria.FRUTA and t.tiene("hambre") and quien.vida < quien.vida_maxima * float(P["hambre_vida"]):
		m += float(P["hambre_prisa"])
	elif danza > 0.0 and tec.id == "sable":
		m *= 6.0
	return m


## Lo rapido que va lo que hace con el sable
func ritmo_sable() -> float:
	return (1.0 + t.v("ritmo_espadas") + (float(E["danza_ritmo"]) if danza > 0.0 else 0.0)) * quien.presteza()


## Acaba de empezar una tecnica
func lanzada(tec: Tecnica) -> void:
	if tec.rama != Autoria.FRUTA:
		return
	_ultima = tec.id
	_maduras.erase(tec.id)
	if t.tiene("madura") and float(_lista_hace.get(tec, 0.0)) >= float(P["madura_espera"]):
		_maduras[tec.id] = true
	_lista_hace[tec] = 0.0
	if t.v("cascara") > 0.0:
		_cascara = quien.vida_maxima * t.v("cascara")
		_cascara_t = P["cascara_dura"]
	if t.tiene("injerto"):
		_injerto = P["injerto_dura"]
	_lanzadas += 1
	if t.tiene("doble") and _lanzadas % int(P["doble_cada"]) == 0:
		_gratis = tec
		_dice("Doble fruto", VERDE)
	if t.tiene("prohibida") and tec.id == _la_lenta():
		var cuesta := quien.vida_maxima * float(P["prohibida_vida"])
		if quien.vida > cuesta + 1.0:
			quien.vida -= cuesta
			_dice("-%d" % roundi(cuesta), Color(0.50, 0.16, 0.40))
	if t.tiene("arbol"):
		_usadas[tec.id] = 0.0
		if _arbol <= 0.0 and _usadas.size() >= quien.repertorio.fruta.size():
			_usadas.clear()
			_arbol = P["arbol_dura"]
			for q in quien.repertorio.fruta:
				if q != tec:
					q.recarga = 0.0
			_gratis = tec
			_dice("¡ÁRBOL ENTERO!", VERDE)
			Efectos.aro(quien.get_parent(), quien.global_position, 3.0, VERDE, 0.6, 0.3)


## La que mas tarda en recargarse de su fruta
func _la_lenta() -> String:
	var mejor := ""
	var cuanto := -1.0
	for q in quien.repertorio.fruta:
		if q.espera > cuanto:
			cuanto = q.espera
			mejor = q.id
	return mejor


## Quita segundos de recarga a todas menos a esa
func _adelanta(segundos: float, menos: Tecnica) -> void:
	for q in quien.repertorio.todas():
		if q != menos:
			q.recarga = maxf(0.0, q.recarga - segundos)


## Poder con que choca un ataque suyo
func poder(rama: StringName, base: int) -> int:
	return base + roundi(t.v("poder_" + rama)) if base > 0 else base


## Un ataque suyo se ha encontrado con otro
func ha_chocado(id: String, rama: StringName, gana: bool) -> void:
	if gana:
		_late()
		if t.tiene("cosecha") and rama == Autoria.FRUTA:
			for q in quien.repertorio.fruta:
				if q.id == id:
					_gratis = q
					q.recarga = 0.0
				else:
					q.recarga = maxf(0.0, q.recarga - float(P["cosecha_resto"]))
			_dice("¡Cosecha!", VERDE)


# ---------------------------------------------------------------- armas de fuego

## Lo que lleva el tiro que va a salir: [veces el dano, si persigue]
func carga_tiro() -> Array:
	tiros += 1
	var m := 1.0
	var cada := int(F["recamara_menos"]) - int(t.v("recamara"))
	if t.tiene("recamara") and tiros % cada == 0:
		m += float(F["recamara_dano"])
		_dice("Recámara llena", ORO)
	var persigue := false
	if t.tiene("connombre") and _connombre <= 0.0:
		_connombre = F["connombre_cada"]
		m *= 1.0 + float(F["connombre_dano"])
		persigue = true
		_dice("¡Esta lleva tu nombre!", ORO)
	return [m, persigue]


# ---------------------------------------------------------------- cada paso

func paso(dt: float) -> void:
	_sube -= dt
	_sin_latir += dt
	if latidos > 0 and _sin_latir > (float(T["baja_caliente"]) if t.tiene("caliente") else float(T["baja"])):
		_sin_latir = 0.0
		latidos -= 1
	_salvo -= dt
	_nimuerto_cd -= dt
	_resuello_cd -= dt
	_corazon_cd -= dt
	if _corazon > 0.0:
		_corazon -= dt
		if _corazon <= 0.0:
			latidos = 0
	if _resuello_queda > 0.0 and quien.en_pie():
		_resuello_queda -= dt
		quien.vida = minf(quien.vida_maxima, quien.vida + quien.vida_maxima * t.v("resuello") * dt / float(T["resuello_dura"]))
	sin_sable += dt
	danza -= dt
	_connombre -= dt
	_arbol -= dt
	_injerto -= dt
	_parado = _parado + dt if quien.rapidez < float(F["quieto_metros"]) else 0.0
	_cascara_t -= dt
	if _cascara_t <= 0.0:
		_cascara = 0.0
	if not _tajos.is_empty():
		for i in _tajos.size():
			_tajos[i] += dt
		if _tajos[0] > float(E["danza_en"]):
			_tajos.pop_front()
	if t.tiene("madura"):
		for q in quien.repertorio.fruta:
			_lista_hace[q] = _lista_hace.get(q, 0.0) + dt if q.recarga <= 0.0 and not q.activa else 0.0
	if _gratis != null and not _gratis.activa and _gratis.recarga > 0.0:
		_gratis.recarga = 0.0
		_gratis = null
	for id: String in _usadas.keys():
		_usadas[id] += dt
		if _usadas[id] > float(P["arbol_en"]):
			_usadas.erase(id)
	for e: Variant in _semillas.keys():
		if not is_instance_valid(e):
			_semillas.erase(e)
			continue
		_semillas[e]["t"] -= dt
		if _semillas[e]["t"] <= 0.0:
			_semillas.erase(e)
	_sangran(dt)
	_repiten(dt)


func _sangran(dt: float) -> void:
	for i in range(_cortes.size() - 1, -1, -1):
		var c := _cortes[i]
		if not is_instance_valid(c["e"]) or not c["e"].en_pie():
			_cortes.remove_at(i)
			continue
		c["queda"] -= dt
		c["toca"] -= dt
		if c["toca"] <= 0.001:
			c["toca"] += 0.5
			Autoria.pon(quien, Autoria.ESPADAS, Autoria.ECO)
			(c["e"] as Luchador).desgasta(c["por"], ROJO)
			Autoria.quita()
		if c["queda"] <= 0.001:
			_cortes.remove_at(i)


func _repiten(dt: float) -> void:
	for i in range(_ecos.size() - 1, -1, -1):
		var c := _ecos[i]
		c["falta"] -= dt
		if c["falta"] > 0.0:
			continue
		_ecos.remove_at(i)
		if is_instance_valid(c["e"]) and c["e"].en_pie():
			Autoria.pon(quien, c["rama"], Autoria.ECO)
			(c["e"] as Luchador).desgasta(c["dano"], VERDE)
			Autoria.quita()


## Vuelve a la pelea tras caer: nada de lo de antes sigue en marcha
func limpia() -> void:
	latidos = 0
	_respuesta = false
	_corazon = 0.0
	_corazon_cd = 0.0
	_salvo = 0.0
	_nimuerto_cd = 0.0
	_resuello_cd = 0.0
	_resuello_queda = 0.0
	guardia = null
	danza = 0.0
	_quite = false
	_tajos.clear()
	_cortes.clear()
	_ecos.clear()
	_semillas.clear()
	_usadas.clear()
	_maduras.clear()
	_lista_hace.clear()
	_gratis = null
	_arbol = 0.0
	_injerto = 0.0
	_cascara = 0.0
	_connombre = 0.0
	_marcas = 0
	_presa = null


func _dice(que: String, color: Color) -> void:
	if quien.marcador:
		quien.marcador.texto(quien.global_position + Vector3.UP * (quien.alto + 0.35), que, color)
