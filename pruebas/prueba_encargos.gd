extends "res://pruebas/base_prueba.gd"
## Los encargos: que cada clase avance con lo suyo y con nada mas, que se cobren, que se guarden y que lo que se pide se pueda cumplir siempre; y el tablon de Socaire
## con el dedo: el boton, coger, dejar y cerrar, sin que nada se salga del papel en ninguna pantalla. PARTES=logica,partida,sorteo,rumbo,juego,tablon

var j: Jugador
var en: Encargos


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_encargos_%d.json" % OS.get_process_id()
	Partida.borra()
	juego.viaje.donde = Islas.PRIMERA
	juego.pon_isla(Islas.PRIMERA)
	juego.empieza_carrera()
	juego.listo = true
	en = j.progreso.encargos
	await _espera(4)
	var partes := OS.get_environment("PARTES").split(",", false)
	for par: Array in [["logica", _logica], ["partida", _partida], ["sorteo", _sorteo], ["rumbo", _el_rumbo], ["juego", _jugando], ["tablon", _con_el_dedo]]:
		if partes.is_empty() or par[0] in partes:
			await par[1].call()
	Partida.borra()


func _pon(tipo: String, isla := "", n := 3, rama := "") -> Dictionary:
	var e := {"tipo": tipo, "isla": isla, "rama": rama, "n": n, "va": 0, "cogido": true, "parte": 0.3}
	en.papeles[0] = e
	for i in [1, 2]:
		en.papeles[i]["cogido"] = false
	return e


func _logica() -> void:
	en.empieza()
	_comprueba("se empieza con uno cogido, zarpar a Socaire, y dos por coger", en.papeles.size() == 3 and en.papeles[0]["tipo"] == "llega" and en.papeles[0]["isla"] == "socaire" and en.cogidos().size() == 1)
	var m: Marine = juego._marine("sable", Vector3(3, 0, 3))
	m.pelea = false
	m.mando = false
	var e := _pon("tumba", "albada")
	en.tumba(m, &"fruta")
	_comprueba("tumbar en su isla cuenta (%d de 3)" % e["va"], e["va"] == 1)
	e = _pon("tumba", "migas")
	en.tumba(m, &"fruta")
	_comprueba("en otra, no", e["va"] == 0)
	e = _pon("manera", "", 3, "espadas")
	en.tumba(m, &"fruta")
	en.tumba(m, &"espadas")
	_comprueba("el de la espada solo cuenta los de la espada", e["va"] == 1)
	e = _pon("mando", "", 1)
	en.tumba(m, &"fruta")
	var raso: int = e["va"]
	m.mando = true
	en.tumba(m, &"fruta")
	_comprueba("el del mando no se cumple con un raso, y con un mando si", raso == 0 and not en.papeles.has(e))
	m.mando = false
	e = _pon("seguidos", "albada", 4)
	en.tumba(m, &"")
	en.tumba(m, &"")
	var antes: int = e["va"]
	en.cae()
	_comprueba("si lo tumban, los seguidos vuelven a cero (%d, %d)" % [antes, e["va"]], antes == 2 and e["va"] == 0)
	e = _pon("deprisa", "albada", 3)
	en._caidos.clear()
	en.tumba(m, &"")
	en.tumba(m, &"")
	en.paso(Encargos.SEGUNDOS + 1.0)
	var tarde: int = e["va"]
	for k in 3:
		en.tumba(m, &"")
		en.paso(5.0)
	_comprueba("contra el reloj: los de hace rato dejan de contar (%d) y tres seguidos lo cumplen" % tarde, tarde == 0 and not en.papeles.has(e))
	e = _pon("rompe", "albada", 3)
	en.rompe()
	_comprueba("romper cuenta en el de romper", e["va"] == 1)
	e = _pon("cofre", "migas", 1)
	en.abre_cofre("albada")
	var ese: bool = en.papeles.has(e)
	en.abre_cofre("migas")
	_comprueba("el cofre, solo el de su isla", ese and not en.papeles.has(e))
	e = _pon("cofre", "migas", 1)
	e["cogido"] = false
	var van := en.hechos
	en.abre_cofre("migas")
	_comprueba("si se abre sin haberlo cogido, el papel se cambia y no se cobra", not en.papeles.has(e) and en.hechos == van)
	# cobrar
	var dice := []
	var oye := func(que: Array) -> void: dice.append(que)
	j.progreso.premia.connect(oye)
	j.progreso.talentos.nivel = 5
	j.progreso.talentos.rehace()
	j.progreso.xp = 0.0
	e = _pon("tumba", "albada", 1)
	en.tumba(m, &"")
	var paga := roundf(0.3 * Experiencia.pide(5))
	_comprueba("al cumplirlo se cobra en el acto: %.0f de %.0f de experiencia, y se dice %s" % [j.progreso.xp, paga, dice], absf(j.progreso.xp - paga) < 0.01 and dice.size() == 1 and "cumplido" in dice[0][0])
	_comprueba("y en su sitio hay otro, sin coger: %s" % Encargos.titulo(en.papeles[0]), en.papeles[0] != e and not en.papeles[0]["cogido"])
	j.progreso.premia.disconnect(oye)
	e = _pon("tumba", "albada", 5)
	en.tumba(m, &"")
	en.deja(0)
	en.tumba(m, &"")
	_comprueba("si se deja, no avanza y se pierde lo hecho", e["va"] == 0 and not e["cogido"])
	juego.bots.erase(m)
	m.queue_free()


func _partida() -> void:
	en.empieza()
	en.hechos = 7
	en.papeles[1] = {"tipo": "seguidos", "isla": "migas", "rama": "", "n": 6, "va": 2, "cogido": true, "parte": 0.35}
	en.papeles[2] = {"tipo": "manera", "isla": "", "rama": "fuego", "n": 5, "va": 1, "cogido": true, "parte": 0.3}
	var otra := Progreso.new(j)
	otra.de_datos(JSON.parse_string(JSON.stringify(j.progreso.a_datos())))
	_comprueba("al volver estan los mismos y por donde iban", otra.encargos.hechos == 7 and otra.encargos.papeles == en.papeles)
	var vieja: Dictionary = j.progreso.a_datos()
	vieja.erase("encargos")
	otra.de_datos(vieja)
	_comprueba("una partida de antes de que los hubiera empieza con el de zarpar a Socaire", otra.encargos.papeles[0]["tipo"] == "llega" and otra.encargos.papeles.size() == 3)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var basura := [null, "", 3, -1, NAN, [], {}, true, "albada", "tumba", 1e30, {"tipo": "tumba"}, {"tipo": "cofre", "isla": "perigeo", "n": 1}, {"tipo": "manera", "isla": "", "n": 3}, {"tipo": "tumba", "isla": "", "n": 3}]
	var mal := 0
	for k in 400:
		var q := func() -> Variant: return basura[r.randi() % basura.size()]
		var d: Variant = {"hechos": q.call(), "papeles": [q.call(), {"tipo": q.call(), "isla": q.call(), "rama": q.call(), "n": q.call(), "va": q.call(), "cogido": q.call(), "parte": q.call()}, q.call()].slice(0, r.randi() % 4)} if k % 5 else q.call()
		otra.encargos.de_datos(d)
		mal += int(otra.encargos.papeles.size() != 3 or otra.encargos.papeles.any(func(p: Dictionary) -> bool: return not _se_puede(p, otra)))
	_comprueba("400 partidas rotas: siempre quedan tres encargos que se pueden cumplir (%d mal)" % mal, mal == 0)


func _se_puede(p: Dictionary, de: Progreso) -> bool:
	if p["isla"] != "" and int(CartaDatos.ISLAS[p["isla"]]["zona"]) > 0 and de.llaves.size() < 3:
		return false      # es de un mar al que no se puede cruzar
	if not Encargos.PAGA.has(p["tipo"]) or p["n"] < 1 or p["va"] >= p["n"] or p["parte"] < 0.0 or p["parte"] > 0.5 or Encargos.titulo(p) == "" or Encargos.texto(p).contains("%"):
		return false
	match p["tipo"]:
		"llega":
			return Islas.hecha(p["isla"])
		"cofre":
			return Islas.ficha(p["isla"]).has("cofre") and not de.cofres.has(p["isla"])
		"manera":
			return p["isla"] == "" and Encargos.RAMAS.has(p["rama"]) and (p["cogido"] or de.encargos._lleva(p["rama"]))
		"mando":
			return p["isla"] == ""
	return Islas.hecha(p["isla"]) and int(Islas.ficha(p["isla"])["marines"]) > 0


## Mil encargos seguidos, a varios niveles
func _sorteo() -> void:
	var otra := Progreso.new(j)
	for nivel: int in [1, 3, 6, 12, 40, 100]:
		otra.talentos.nivel = nivel
		if nivel == 12:      # desde aqui, con sable
			otra.talentos.rangos["sable"] = 1
		otra.cofres.assign(["migas"] if nivel > 6 else [])
		otra.encargos.empieza()
		var salen := {}
		var mal := 0
		var repes := 0
		var lejos := 0
		var maneras := {}
		var pagan := 0.0
		for k in 200:
			var i := k % 3
			otra.talentos.nivel = nivel      # lo que cobra lo haria subir
			otra.xp = 0.0
			otra.encargos.papeles[i]["cogido"] = true
			otra.encargos._acaba(otra.encargos.papeles[i])
			var p: Dictionary = otra.encargos.papeles[i]
			mal += int(not _se_puede(p, otra))
			salen[p["tipo"]] = salen.get(p["tipo"], 0) + 1
			lejos += int(p["isla"] != "" and Islas.ficha(p["isla"])["nivel"].x > nivel + Encargos.SE_ATREVE)
			if p["tipo"] == "manera":
				maneras[p["rama"]] = true
			pagan += p["parte"]
			var clases := otra.encargos.papeles.map(func(x: Dictionary) -> String: return x["tipo"])
			repes += int(clases.count(p["tipo"]) > 1)
		_comprueba("nivel %d: 200 encargos, %d imposibles, %d repetidos en el tablon; pagan %.2f niveles de media; %s; a una isla que le viene grande, %d; %s" % [nivel, mal, repes, pagan / 200.0, salen, lejos, maneras.keys()], mal == 0 and repes == 0 and lejos == 0 and maneras.has("espadas") == (nivel >= 12) and not maneras.has("fuego") and salen.size() >= 5 and (nivel >= Encargos.MANDO_DESDE or not salen.has("mando")) and pagan / 200.0 > 0.15 and pagan / 200.0 < 0.4)
	# lo de otro mar, solo con las llaves de su paso
	var alla := Islas.HECHAS.keys().filter(func(id: String) -> bool: return Islas.hecha(id) and int(CartaDatos.ISLAS[id]["zona"]) == 1)
	var antes := alla.filter(otra.encargos._alcanza)
	otra.llaves.assign(["luna_nacar", "quilla_vieja", "fuerte_cerrojo"])
	_comprueba("a las %d islas hechas de Cobre no se manda a nadie sin las tres llaves (%d), y con ellas si (%d)" % [alla.size(), antes.size(), alla.filter(otra.encargos._alcanza).size()], antes.is_empty() and alla.all(otra.encargos._alcanza))


## Lo siguiente del camino: ni antes del primer encargo, ni a donde ya no pinta nada, ni a repetir lo hecho
func _el_rumbo() -> void:
	var p := Progreso.new(j)
	_comprueba("con el primer encargo en la mano no dice nada mas", Rumbo.siguiente(p).is_empty())
	p.encargos.papeles[0]["cogido"] = false
	var va := func(nivel: int) -> String:
		p.talentos.nivel = nivel
		var r := Rumbo.siguiente(p)
		return "" if r.is_empty() else r["dice"] + (" (nivel %d)" % r["pide"] if r["pide"] > 0 else "")
	_comprueba("a nivel 1: %s" % va.call(1), va.call(1) == "Las Migas: busca el cofre (nivel 2)" and va.call(2) == "Las Migas: busca el cofre")
	p.cofres.append("migas")
	_comprueba("con el cofre abierto: %s" % va.call(3), va.call(3) == "Faro Tuerto: enciende el faro (nivel 4)")
	p.cofres.clear()
	_comprueba("a nivel 10, sin nada hecho, no lo manda a Las Migas: %s" % va.call(10), va.call(10).begins_with("Cascabel") and va.call(11) == "Luna Nácar: la carta de mareas")
	_comprueba("ya en la isla, primero quien manda: %s; y luego: %s" % [Rumbo._aqui("luna_nacar", "la carta de mareas", p), Rumbo._aqui("migas", "busca el cofre", p)],
		Rumbo._aqui("luna_nacar", "la carta de mareas", p) == "Tumba al cabo de la excavación" and Rumbo._aqui("migas", "busca el cofre", p) == "Busca el cofre")
	p.duenos.append("luna_nacar")
	_comprueba("con el tumbado: %s" % Rumbo._aqui("luna_nacar", "la carta de mareas", p), Rumbo._aqui("luna_nacar", "la carta de mareas", p) == "La carta de mareas")
	var vistos := []
	for paso: Array in Rumbo.CAMINO:      # haciendo cada cosa en cuanto la manda
		var r := Rumbo.siguiente(p)
		if r.is_empty():      # ya no queda nada
			break
		vistos.append(r["isla"])
		if r["pronto"]:
			break
		p.talentos.nivel = maxi(p.talentos.nivel, Islas.ficha(r["isla"])["nivel"].x)
		for q: Array in Rumbo.CAMINO:
			if q[0] == r["isla"]:
				(p.get(q[1]) as Array).append(q[0])
	_comprueba("nunca manda dos veces a lo mismo: %s" % [vistos], vistos.size() > 2 and vistos.all(func(x: String) -> bool: return vistos.count(x) == 1))
	for paso: Array in Rumbo.CAMINO:
		(p.get(paso[1]) as Array).append(paso[0])
	_comprueba("con todo hecho, nada", Rumbo.siguiente(p).is_empty())
	var otro := Progreso.new(j)
	otro.encargos.papeles[0]["cogido"] = false
	var orden := []      # con lo de antes hecho, cada paso en su sitio: a Yunque se va dos veces, y la segunda es con el cobre
	for paso: Array in Rumbo.CAMINO:
		otro.talentos.nivel = (Islas.ficha(paso[0])["nivel"] as Vector2i).x if Islas.hecha(paso[0]) else 30
		var r := Rumbo.siguiente(otro)
		orden.append("" if r.get("isla", "") == paso[0] else "%s en vez de %s" % [r.get("isla", "nada"), paso[0]])
		(otro.get(paso[1]) as Array).append(paso[0])
	_comprueba("y el camino entero, por orden %s" % [orden.filter(func(x: String) -> bool: return x != "")], orden.all(func(x: String) -> bool: return x == ""))


## Peleando de verdad en Albada
func _jugando() -> void:
	j.progreso.talentos.pon_nivel(40)
	j.global_position = Vector3(0, 0, 4)
	j.reset_physics_interpolation()
	await _espera(3)
	var e := _pon("tumba", "albada", 9)
	var m: Marine = juego._marine("sable", Vector3(0, 0, 6))
	m.pelea = false
	await _espera(3)
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	m.recibe(9999.0, Vector3.FORWARD, 1.0)
	await _espera(3)
	_comprueba("tumbar a uno de un golpe suma uno (%d)" % e["va"], e["va"] == 1)
	e = _pon("rompe", "albada", 9)
	var x: Destrozos = juego.escenario.destrozos
	var o := range(x._choques.size()).filter(func(i: int) -> bool: return not x.nombre(i) in Destrozos.ANIMALES and x.centro(i).length() < 60.0)
	x.estalla(x.centro(o[0]), 0.6, j, 0.0, 9999.0)
	var suyo: int = e["va"]
	var con := x.cuenta
	x.estalla(x.centro(o[40]), 0.6, m, 0.0, 9999.0)
	_comprueba("lo que rompe el cuenta (%d) y lo que rompe un marine no (%d)" % [suyo, e["va"] - suyo], suyo > 0 and e["va"] == suyo and x.cuenta > con)
	e = _pon("seguidos", "albada", 9)
	e["va"] = 4
	juego.derrota.pon(j)      # sin esto no se le puede tumbar
	Autoria.pon(m, Autoria.ESPADAS, "sable")
	j.recibe(99999.0, Vector3.FORWARD, 1.0)
	await _espera(2)
	_comprueba("si lo tumban a el, los seguidos a cero (%d; le quedan %.0f de vida, intocable %s)" % [e["va"], j.vida, j.intocable], e["va"] == 0 and not j.en_pie())
	juego.bots.erase(m)
	m.queue_free()
	await _hasta(func() -> bool: return j.en_pie() and not juego.viaje.ocupado)
	x.limpia()


func _hasta(que: Callable, cuadros := 1500) -> bool:
	for k in cuadros:
		if que.call():
			return true
		await get_tree().process_frame
	return false


func _pulsa(p: Vector2) -> void:
	_toca(2, p, true)
	await _espera(2)
	_toca(2, p, false)
	await _espera(2)


func _con_el_dedo() -> void:
	en.empieza()
	var t: Tablon = juego.tablon
	var p := t.pantalla
	await _hasta(func() -> bool: return j.en_pie())
	_comprueba("en Albada no hay tablon", t._isla == "" and not t._boton.visible)
	await _foto("0_albada")
	juego.quita_isla()
	await _espera(6)
	juego.pon_isla("socaire")
	juego.viaje.donde = "socaire"
	juego.viaje.pisa_tierra()
	await _espera(6)
	_comprueba("al desembarcar en Socaire se cumple el primero (%s)" % Encargos.titulo(en.papeles[0]), en.hechos == 1 and en.papeles[0]["tipo"] != "llega")
	_comprueba("en el muelle no sale el boton, y el minimapa ensena donde esta", not t._boton.visible and juego.minimapa._papel.visible and is_instance_valid(t._llama) and t._llama.visible)
	await _foto("1_muelle")
	var ante: Vector3 = Islas.ficha("socaire")["tablon_ante"]
	j.global_position = juego.escenario.sitio_libre(ante, j.radio + 0.1)
	j.reset_physics_interpolation()
	juego.camara.guinada = atan2(ante.x - 10.6, ante.z + 49.6)
	juego.camara.coloca()
	await _espera(20)
	_comprueba("delante del tablon si, con %d papeles por coger" % t._boton.chapa, t._boton.visible and t._boton.chapa == 3 and j.global_position.distance_to(ante) < 0.6)
	await _foto("2_delante")
	await _pulsa(t._boton.centro())
	_comprueba("se abre con el dedo y el juego se para", p.abierta and get_tree().paused)
	await _foto("3_tablon")
	await _pulsa(p.caja_boton(1).get_center())
	await _pulsa(p.caja_boton(2).get_center())
	_comprueba("se cogen dos", en.papeles[1]["cogido"] and en.papeles[2]["cogido"] and not en.papeles[0]["cogido"])
	if en.papeles[1]["n"] > 1:
		en.papeles[1]["va"] = en.papeles[1]["n"] / 2
	p._hoja.queue_redraw()
	await _foto("4_cogidos")
	await _pulsa(p.caja_boton(2).get_center())
	_comprueba("y se deja uno", en.papeles[1]["cogido"] and not en.papeles[2]["cogido"])
	await _pulsa(p.caja_cierra().get_center())
	_comprueba("se cierra y el juego sigue", not p.abierta and not get_tree().paused)
	await _espera(4)
	await _foto("5_renglones")
	await _cabe(p)
	# las tres clases mas largas, para mirarlas
	en.papeles[0] = {"tipo": "seguidos", "isla": "socaire", "rama": "", "n": 9, "va": 3, "cogido": true, "parte": 0.35}
	en.papeles[1] = {"tipo": "rompe", "isla": "migas", "rama": "", "n": 20, "va": 11, "cogido": true, "parte": 0.2}
	en.papeles[2] = {"tipo": "mando", "isla": "", "rama": "", "n": 1, "va": 0, "cogido": false, "parte": 0.35}
	en.avanza.emit()
	await _espera(3)
	await _foto("6_renglones")
	p.abre()
	await _espera(3)
	await _foto("7_tablon")
	p.cierra()
	await _espera(3)
	# en la carta de navegar, un papel en las islas donde hay algo que hacer
	var v: Viaje = juego.viaje
	v.abre_carta()
	await _espera(4)
	v.carta._escoge("migas")
	await _espera(40)
	_comprueba("la carta dice que hay que hacer y donde: %s" % v.carta.encargos, v.carta.encargos == {"socaire": ["Seguidos 3/9"], "migas": ["Rotos 11/20"]})
	await _foto("8_carta")
	v.carta.cierra()
	await _espera(3)
	# los que piden algo que solo tienen algunas islas: con su dibujo y su texto
	var antes := en.papeles.duplicate(true)
	en.papeles.assign([{"tipo": "dueno", "isla": "cascabel", "rama": "", "n": 1, "va": 0, "cogido": true, "parte": 0.45}, {"tipo": "faro", "isla": "faro_tuerto", "rama": "", "n": 1, "va": 0, "cogido": false, "parte": 0.3},
		{"tipo": "mando", "isla": "", "rama": "", "n": 1, "va": 0, "cogido": false, "parte": 0.35}])
	juego.tablon.pantalla.abre()
	await _espera(20)
	await _foto("9_dueno_y_faro")
	juego.tablon.pantalla.cierra()
	await _espera(3)
	en.papeles.assign(antes)


## Ningun texto se sale de su papel, ni los botones se pisan, en pantallas de todas las formas y con el encargo mas largo de cada clase
func _cabe(p: PantallaEncargos) -> void:
	var letra := p._letra
	var malas := []
	for talla: Vector2 in [Vector2(720, 1558), Vector2(720, 1280), Vector2(720, 1180), Vector2(720, 960), Vector2(960, 720), Vector2(1280, 720), Vector2(1558, 720), Vector2(1760, 720)]:
		p._hoja.set_anchors_preset(Control.PRESET_TOP_LEFT)
		p._hoja.size = talla
		var tabla := p.caja_tabla()
		if not Rect2(Vector2.ZERO, talla).encloses(tabla) or not tabla.encloses(p.caja_cierra()):
			malas.append("%s: la tabla" % talla)
		for i in 3:
			var q := p.caja_papel(i)
			if not tabla.encloses(q) or not q.encloses(p.caja_boton(i)) or q.intersects(p.caja_cierra()):
				malas.append("%s: el papel %d" % [talla, i])
			for k in 2:
				if k != i and q.intersects(p.caja_papel(k)):
					malas.append("%s: los papeles %d y %d" % [talla, i, k])
			var ancho := q.size.x - 136.0
			var alto := p.caja_boton(i).position.y - q.position.y - 78.0
			for e: Dictionary in _los_mas_largos():
				var h := letra.get_multiline_string_size(Encargos.texto(e), HORIZONTAL_ALIGNMENT_LEFT, ancho, 25).y
				if h > alto:
					malas.append("%s: «%s», %d de %d" % [talla, Encargos.titulo(e), h, alto])
	p._hoja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_comprueba("cabe todo en ocho formas de pantalla %s" % [malas.slice(0, 6)], malas.is_empty())
	var r := juego.encargos_renglones as RenglonesEncargos
	var largo := 0.0
	for e: Dictionary in _los_mas_largos():
		largo = maxf(largo, letra.get_string_size(Encargos.corto(e) + "  20/20", HORIZONTAL_ALIGNMENT_LEFT, -1, RenglonesEncargos.LETRA).x)
	for paso: Array in Rumbo.CAMINO:
		for que: String in ["%s: %s  nv 17" % [CartaDatos.ISLAS[paso[0]]["nombre"], paso[2]], Rumbo._aqui(paso[0], paso[2], Progreso.new(j)) if Islas.hecha(paso[0]) else ""]:
			largo = maxf(largo, letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, RenglonesEncargos.LETRA).x)
	var hasta := RenglonesEncargos.X + 19.0 + largo
	_comprueba("los renglones llegan como mucho a %.0f y el minimapa empieza en %.0f" % [hasta, juego.minimapa.caja().position.x], hasta < juego.minimapa.caja().position.x and r.visible)
	await _espera(2)


func _los_mas_largos() -> Array:
	var l := []
	for tipo: String in Encargos.PAGA:
		for isla: String in Islas.HECHAS:
			for rama: String in Encargos.RAMAS:
				l.append({"tipo": tipo, "isla": isla, "rama": rama, "n": 20, "va": 0, "cogido": false, "parte": 0.3})
	return l
