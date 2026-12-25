extends "res://pruebas/prueba_viaje.gd"
## El barco que a veces sale al paso: cuando puede, como persigue y como se le escapa uno, y la pelea en su cubierta, ganada, perdida y dejada, con la vuelta al mar en el mismo sitio y con el
## mismo rumbo. Nada de eso lo sabe la partida. PARTES=cuando,sale,popa,cansado,boton,gana,pierde,deja,cierra,acumula,cuesta,fotos;
## y para ajustar los numeros, maniobras (cuando se le escapa uno), rutas (en que viajes le da tiempo a salir), dura (la pelea con Auto) y bichos

const DE := "albada"
const A := "luna_nacar"        ## lejos, y con mar abierto por medio
const DEDO := 1

var en: Encuentro


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_abordaje_%d.json" % OS.get_process_id()
	Partida.borra()
	v.donde = DE
	juego.pon_isla(DE)
	juego.empieza_carrera()
	j.progreso.guarda = true
	j.progreso.talentos.pon_nivel(10)
	j.progreso.pisadas.assign([DE, "socaire"])
	j.progreso.llega_a(DE)
	juego.pon_auto()
	juego.derrota.pon(j)
	juego.listo = true
	juego._empezado = true
	await _espera(10)
	var partes := OS.get_environment("PARTES").split(",", false)
	for par: Array in [["cuando", _cuando], ["sale", _sale], ["popa", _por_la_popa], ["cansado", _se_cansa], ["maniobras", _maniobras], ["bichos", _bichos], ["rutas", _rutas], ["dura", _dura], ["boton", _con_el_boton], ["gana", _gana], ["pierde", _pierde], ["deja", _lo_deja], ["cierra", _se_cierra], ["acumula", _nada_se_acumula], ["cuesta", _cuesta], ["fotos", _fotos]]:
		if partes.is_empty() and not par[0] in ["maniobras", "bichos", "rutas", "dura"] or par[0] in partes:
			print("--- ", par[0])
			Encuentro.fuerza = 0.0
			await par[1].call()
	Partida.borra()


# ---------------------------------------------------------------- ayudas

func _segundos(cuando: Callable, tope: float) -> float:
	var n := 0
	while n < tope * 60.0 and not cuando.call():
		await get_tree().physics_frame
		n += 1
	return n / 60.0


## Sale al mar desde la isla en la que este. fuerza: segundos a los que sale el barco
func _zarpa(a := A, fuerza := 0.0) -> bool:
	Encuentro.fuerza = fuerza
	v.rumbo = a
	await _al_muelle()
	v.embarca()
	var bien := await _hasta(func() -> bool: return v.mar != null and not v.ocupado, 3000)
	en = v.mar.encuentro if bien else null
	if bien:
		v.mar._chubasco._falta = INF      # que no le toque uno: lo retrasaria
	if bien and a == "" and v.mar.carta.abierta:
		v.mar.carta.cierra()
	return bien


## Vuelve a tierra desde donde este
func _a_tierra() -> void:
	v.mar.llega.emit(DE)
	await _hasta(func() -> bool: return v.mar == null and not v.ocupado, 3000)
	v.esperan = false


## En mar abierto, lejos de todo, yendo a toda vela por el camino que lleva
func _a_mar_abierto() -> void:
	var m := v.mar
	await _segundos(func() -> bool: return m.islas.cercana(m.sitio + m.origen)[1] > Encuentro.DE_TIERRA + 5.0 and m.vel.length() > 12.0, 90.0)


## Hasta que asome
func _asoma() -> bool:
	return await _segundos(func() -> bool: return en.fase == Encuentro.Fase.VIENE, 90.0) < 90.0


## Lleva el joystick hacia donde diga `va` (una direccion), como haria un pulgar, hasta que se cumpla
func _pilota(va: Callable, para: Callable, segundos: float) -> float:
	var base := Vector2(200.0, v.mar.mandos.size.y - 260.0)
	_toca(DEDO, base, true)
	await _espera(1)
	var antes := base
	var n := 0.0
	while n < segundos and not para.call():
		var d: Vector2 = va.call()
		var a: float = atan2(d.x, d.y) - v.mar.camara.guinada
		var p := base + Vector2(sin(a), cos(a)) * 105.0
		await _mueve(DEDO, antes, p, 2)
		antes = p
		n += await _segundos(para, 0.25)
	_toca(DEDO, antes, false)
	await _espera(2)
	return n


func _en_cubierta() -> bool:
	return await _hasta(func() -> bool: return v.abordaje != null and v.abordaje.fase == Abordaje.Fase.PELEA, 4000)


func _al_mar() -> bool:
	return await _hasta(func() -> bool: return v.mar != null and v.abordaje == null and not v.ocupado, 4000)


## Los tumba quien juega, uno a uno, segun salen. deja: con cuantos parar
func _limpia_la_cubierta(deja := 0) -> void:
	var b := v.abordaje
	for k in 4000:
		if b.quedan() <= deja:
			return
		for m in b.gente:
			if m.en_pie() and m._nace >= 1.0:
				Autoria.pon(j, Autoria.CUERPO, "golpe")
				m.recibe(9999.0, Vector3.FORWARD, 1.0)
				break
		await get_tree().physics_frame


## Como estaba el barco en el mar, para ver que se vuelve a lo mismo
func _donde_iba(m: Mar) -> Array:
	return [m.sitio + m.origen, m.rumbo, m.destino]


func _es_lo_mismo(antes: Array, m: Mar) -> bool:
	return (antes[0] as Vector2).distance_to(m.sitio + m.origen) < 25.0 and absf(wrapf(float(antes[1]) - m.rumbo, -PI, PI)) < 0.35 and antes[2] == m.destino


## Nadie de la cubierta, ni ella, y con los mandos del mar
func _solo_mar() -> Array:
	var r := []
	if Escenario.actual != null or juego.escenario != null:
		r.append("la cubierta sigue puesta")
	if not juego.bots.is_empty() or get_tree().get_nodes_in_group(Luchador.GRUPO) != [j]:
		r.append("siguen los enemigos")
	if _restos() != [str(v.mar.name)]:
		r.append("quedan %s" % [_restos()])
	if juego.botonera.visible or juego.minimapa.visible or juego.auto_boton.visible:
		r.append("se ven los mandos de pelear")
	if not v.mar.mandos.visible or not v.mar.mandos.can_process() or not v.mar.lente.current:
		r.append("no estan los del mar")
	return r


# ---------------------------------------------------------------- cuando

func _cuando() -> void:
	if not await _zarpa(A):
		_comprueba("se sale al mar", false)
		return
	var m := v.mar
	var t := j.progreso.talentos
	var veces := func() -> float:
		var si := 0
		for k in 4000:
			si += int(en._se_lo_encuentra())
		return si / 4000.0
	var toca: float = veces.call()
	_comprueba("toca en uno de cada tres viajes, mas o menos (%.2f)" % toca, toca > 0.28 and toca < 0.42)
	t.pon_nivel(2)
	_comprueba("a nivel 2, nunca", veces.call() == 0.0)
	t.pon_nivel(10)
	var pisadas := j.progreso.pisadas.duplicate()
	j.progreso.pisadas.clear()
	_comprueba("en el primer viaje de una partida, tampoco", veces.call() == 0.0)
	j.progreso.pisadas.assign(pisadas)
	_comprueba("junto al muelle no puede salir", not en._puede())
	await _a_mar_abierto()
	_comprueba("en mar abierto, a %d m de tierra y a toda vela, si" % roundi(m.islas.cercana(m.sitio + m.origen)[1]), en._puede())
	en.cual = "no_esta"
	_comprueba("si su cubierta no esta bajada, no", not en._puede())
	en.cual = "patrullera"
	m._chubasco.empieza()
	_comprueba("con chubasco, no", not en._puede())
	m._chubasco._t = 9999.0
	_comprueba("pasado el chubasco, otra vez si", en._puede())
	m.abre_carta()
	_comprueba("con la carta abierta, no", not en._puede())
	m.carta.cierra()
	var p := m.sitio
	var bien := true
	for d: float in [Encuentro.DEL_PASO - 60.0, Encuentro.DEL_PASO * 0.5]:
		m.sitio = Bisagra.mundo(Vector2(-d, 0.0)) - m.origen
		bien = bien and not en._puede()
	_comprueba("a menos de %d m de La Bisagra, no" % roundi(Encuentro.DEL_PASO), bien)
	m.sitio = p
	_comprueba("la cubierta no es una isla: ni hecha, ni en los encargos, ni en la carta", not Islas.hecha("patrullera") and not Encargos._con_enemigos().has("patrullera") and not CartaDatos.ISLAS.has("patrullera") and not j.progreso.esconden().has("patrullera"))
	await _a_tierra()


# ---------------------------------------------------------------- como sale y como se le escapa uno

func _sale() -> void:
	await _zarpa(A, 1.0)
	_comprueba("a 1 s de zarpar aun no: esta la isla al lado", en.fase == Encuentro.Fase.ESPERA and not en.barco.visible)
	if not await _asoma():
		_comprueba("asoma", false)
		await _a_tierra()
		return
	var m := v.mar
	var d := en.sitio - m.sitio
	var a := rad_to_deg(absf(m.vel.angle_to(d)))
	_comprueba("asoma a %.0f m, por delante y a un lado (%.0f grados)" % [d.length(), a], absf(d.length() - 600.0) < 15.0 and a > 22.0 and a < 52.0)
	var derecha := Vector2(cos(m.rumbo + PI), -sin(m.rumbo + PI))      # la de quien mira a proa
	var estribor := derecha.dot(d) > 0.0
	_comprueba("y se dice por que banda: %s" % m.mandos._entra[0], m.mandos._entra[0] == ("¡Vela a estribor!" if estribor else "¡Vela a babor!") and m.mandos._rotulo.visible)
	m.camara.guinada = atan2(-d.x, -d.y) + PI      # de espaldas a ella
	await _espera(6)
	var f: Vector2 = m.mandos._acecho.position
	_comprueba("si no se la ve, una flecha en el borde dice por donde viene (%s)" % f, m.mandos._acecho.visible and get_viewport().get_visible_rect().has_point(f))
	m.camara.guinada = atan2(-d.x, -d.y)
	await _espera(6)
	_comprueba("y al mirarla se quita", not m.mandos._acecho.visible)
	# yendo solo, lo alcanza
	var antes := en.sitio.distance_to(m.sitio)
	var tarda := await _segundos(func() -> bool: return en.fase != Encuentro.Fase.VIENE, 60.0)
	_comprueba("yendo solo, el rumbo no la esquiva: lo alcanza en %.0f s (%s, estaba a %.0f m)" % [tarda, Encuentro.Fase.keys()[en.fase], antes], en.fase == Encuentro.Fase.CHOCA)
	var iba := _donde_iba(m)
	_comprueba("y se pelea en su cubierta", await _en_cubierta())
	if v.abordaje == null:
		return
	var b := v.abordaje
	var n := Islas.ficha("patrullera")["nivel"] as Vector2i
	var suyos: Array = b.gente.map(func(q: Marine) -> int: return q.talentos.nivel if q.talentos != null else 1)
	_comprueba("hay %d marines de nivel %s (la isla es de %s y el tiene %d)" % [b.gente.size(), suyos, Islas.ficha(A)["nivel"], j.progreso.talentos.nivel], b.gente.size() == 4 and suyos.all(func(q: int) -> bool: return q >= n.x and q <= n.y) and n.y <= j.progreso.talentos.nivel + Abordaje.PASAN)
	_comprueba("de tierra solo esta la cubierta, con sus mandos: %s" % [_raro()], Escenario.actual.datos.id == "patrullera" and juego.botonera.visible and juego.minimapa.visible and _raro().is_empty() and v.mar == null and not m.is_inside_tree())
	_comprueba("la partida no se entera: sigue en %s" % Partida.lee().get("isla"), Partida.lee().get("isla") == DE and not j.progreso.pisadas.has("patrullera") and v.donde == DE)
	v.abre_carta()
	_comprueba("la carta de navegar no se abre alli", v.carta == null or not v.carta.abierta)
	await _limpia_la_cubierta()
	_comprueba("limpia, se gana", await _hasta(func() -> bool: return b.fase == Abordaje.Fase.GANADA, 200))
	await _hasta(func() -> bool: return b.cofre.abierto, 400)
	j.global_position = juego.escenario.sitio_libre(b.muelle(), j.radio + 0.1)
	await _espera(4)
	_comprueba("en la plancha sale el boton de volver", b._boton.visible)
	_toca(3, b._boton.centro(), true)
	await _espera(2)
	_toca(3, b._boton.centro(), false)
	_comprueba("y se vuelve al mar", await _al_mar())
	_comprueba("en el mismo sitio y con el mismo rumbo (%s, %s)" % [iba, _donde_iba(v.mar)], _es_lo_mismo(iba, v.mar))
	_comprueba("sin nada de la cubierta: %s" % [_solo_mar()], _solo_mar().is_empty())
	_comprueba("la patrullera se queda atras, con las velas caidas", en.fase == Encuentro.Fase.VENCIDO and en.barco._piezas["caidas"].visible and not en.barco._piezas["velas"].visible)
	var sigue := await _segundos(func() -> bool: return v.mar.solo and v.mar.vel.length() > 12.0, 20.0)
	_comprueba("y el barco sigue solo a su destino (%.1f s)" % sigue, sigue < 20.0)
	await _segundos(func() -> bool: return en.fase == Encuentro.Fase.NADA, 120.0)
	_comprueba("lejos ya, desaparece, y no sale otro", en.fase == Encuentro.Fase.NADA and not en.toca())
	await _a_tierra()


## Va de frente hacia ella y, a esos metros, vira: una vez que la ha pasado, sigue recto
func _quiebra(m: Mar, lejos: float, gira: float) -> Callable:
	var ya := [false, 0.0]
	return func() -> Vector2:
		var d := en.sitio - m.sitio
		if d.length() < lejos and not ya[0]:
			ya[0] = true
			ya[1] = atan2(d.x, d.y)
		if not ya[0]:
			return d
		var a: float = ya[1] if Vector2(sin(ya[1]), cos(ya[1])).dot(d) < 0.0 else ya[1] + gira
		return Vector2(sin(a), cos(a))


## Se le gana la popa: se deja que se acerque y se le quiebra a tiempo
func _por_la_popa() -> void:
	await _zarpa(A, 1.0)
	await _asoma()
	var m := v.mar
	var tarda := await _pilota(_quiebra(m, 120.0, deg_to_rad(50.0)), func() -> bool: return en.fase != Encuentro.Fase.VIENE, 70.0)
	_comprueba("pasando por detras se le gana la popa en %.0f s, y lo deja (%s, %s)" % [tarda, Encuentro.Fase.keys()[en.fase], en.por_que], en.fase == Encuentro.Fase.SE_VA and en.por_que == "popa")
	_comprueba("«Hoy no.»", m.mandos._entra[0] == "«Hoy no.»")
	var a := en.sitio.distance_to(m.sitio)
	await _segundos(func() -> bool: return en.fase == Encuentro.Fase.NADA, 150.0)
	_comprueba("se aleja (estaba a %.0f m) y desaparece" % a, en.fase == Encuentro.Fase.NADA)
	await _a_tierra()


## Que tal se le escapa uno segun a cuantos metros vira y cuanto. PARTES=maniobras
func _maniobras() -> void:
	await _zarpa(A, 1.0)
	await _asoma()
	var m := v.mar
	var p0 := m.sitio
	var r0 := m.rumbo
	var bien := 0
	var son := 0
	for lejos: float in [70.0, 100.0, 140.0]:
		var fila := ""
		for gira: float in [50.0, 80.0]:
			for banda: float in [1.0, -1.0]:
				m.sitio = p0
				m.rumbo = r0
				m.vel = Vector2(sin(r0), cos(r0)) * Mar.TOPE
				en.fase = Encuentro.Fase.ESPERA
				en._asoma()
				var s := await _pilota(_quiebra(m, lejos, deg_to_rad(gira) * banda), func() -> bool: return en.fase != Encuentro.Fase.VIENE, 70.0)
				var escapa := en.fase == Encuentro.Fase.SE_VA
				son += 1
				bien += int(escapa)
				fila += "  %3.0f%s %s %2.0f s" % [gira, "e" if banda > 0.0 else "b", en.por_que if escapa else "ALCANZA", s]
				m.la_abordan(false)
		print("      virando a %3.0f m: %s" % [lejos, fila])
	print("      se escapa en %d de %d" % [bien, son])
	await _a_tierra()


## Se le aguanta: huyendo no lo alcanza
func _se_cansa() -> void:
	await _zarpa(A, 1.0)
	await _asoma()
	var m := v.mar
	var tarda := await _pilota(func() -> Vector2: return m.sitio - en.sitio, func() -> bool: return en.fase != Encuentro.Fase.VIENE, 70.0)
	_comprueba("huyendo de ella, a los %.0f s se cansa (%s, %s)" % [tarda, Encuentro.Fase.keys()[en.fase], en.por_que], en.fase == Encuentro.Fase.SE_VA and en.por_que in ["cansado", "tierra"])
	await _a_tierra()


## O a por ella: el boton
func _con_el_boton() -> void:
	await _zarpa(A, 1.0)
	await _asoma()
	var m := v.mar
	await _pilota(func() -> Vector2: return en.sitio - m.sitio, func() -> bool: return m.mandos.abordable or en.fase != Encuentro.Fase.VIENE, 70.0)
	_comprueba("a menos de %d m sale «Abordar» (a %.1f)" % [roundi(Encuentro.BOTON), BarcoAjeno.al_casco(m.sitio, en.sitio, en.rumbo)], m.mandos.abordable and m.mandos._boton.visible)
	_toca(3, m.mandos.centro_atraca(), true)
	await _espera(2)
	_toca(3, m.mandos.centro_atraca(), false)
	await _espera(3)
	_comprueba("al tocarlo, al abordaje", en.fase == Encuentro.Fase.CHOCA and m.mandos._entra[0] == "¡Al abordaje!")
	_comprueba("y se pelea igual", await _en_cubierta())
	v.abordaje.acaba.emit(false)
	await _al_mar()
	await _a_tierra()


# ---------------------------------------------------------------- la cubierta

## Zarpa y va directo a la cubierta
func _hasta_la_cubierta() -> bool:
	if not await _zarpa(A, 1.0) or not await _asoma():
		return false
	en.alcanza()
	return await _en_cubierta()


func _gana() -> void:
	if not await _hasta_la_cubierta():
		_comprueba("se llega a la cubierta", false)
		return
	var b := v.abordaje
	var e := j.progreso.encargos
	e.papeles[0] = {"tipo": "tumba", "isla": "albada", "rama": "", "n": 9, "va": 0, "cogido": true, "parte": 0.3}
	e.papeles[1] = {"tipo": "tumba", "isla": "cascabel", "rama": "", "n": 9, "va": 0, "cogido": true, "parte": 0.3}
	e.papeles[2] = {"tipo": "mando", "isla": "", "rama": "", "n": 2, "va": 0, "cogido": true, "parte": 0.3}
	_comprueba("el boton de volver no sale nada mas llegar", not b._boton.visible)
	await _limpia_la_cubierta(5)
	await _segundos(func() -> bool: return b.jefe != null and b.jefe._nace >= 1.0, 5.0)
	_comprueba("cuando queda uno en pie sale quien manda: %s, de nivel %d, vestido de %s" % [b.jefe.cargo(), b.jefe.talentos.nivel, b.jefe.ropa], b.jefe.mando and b.jefe.ropa == "cabo" and b.jefe.cargo() == "El cabo de la patrullera")
	var salen: Array = b.gente.filter(func(q: Marine) -> bool: return q.muertes > 0)
	await _segundos(func() -> bool: return salen.any(func(q: Marine) -> bool: return q.en_pie()), 6.0)
	var de_lejos := salen.filter(func(q: Marine) -> bool: return q.en_pie()).map(func(q: Marine) -> float: return q.global_position.distance_to(Islas.ficha("patrullera")["puerta"]))
	_comprueba("los que faltan salen por la puerta de popa (a %s m)" % [de_lejos], not de_lejos.is_empty() and de_lejos.all(func(q: float) -> bool: return q < 4.0))
	var xp := j.progreso.total
	var puntos := j.progreso.talentos.regalo
	var antes: int = b.caidos
	await _limpia_la_cubierta()
	var son := int(Islas.ficha("patrullera")["en_total"]) + 1
	_comprueba("son %d en total (%d caidos al final)" % [son, b.caidos], b.caidos == son and son in [6, 7, 8] and antes >= 2)
	var por_pelear := j.progreso.total - xp
	await _hasta(func() -> bool: return b.cofre.abierto, 600)
	await _espera(3)
	_comprueba("se abre el cofre: +%.0f de experiencia (un nivel pide %.0f), y ningun punto de talento" % [j.progreso.total - xp - por_pelear, Experiencia.pide(j.progreso.talentos.nivel)], j.progreso.total - xp - por_pelear > 20.0 and j.progreso.talentos.regalo == puntos and not j.progreso.cofres.has("patrullera"))
	_comprueba("los de tumbar marines cuentan (%d), los de contrabandistas no (%d) y el cabo es un mando (%d)" % [e.papeles[0]["va"], e.papeles[1]["va"], e.papeles[2]["va"]], e.papeles[0]["va"] == son and e.papeles[1]["va"] == 0 and e.papeles[2]["va"] == 1)
	await _segundos(func() -> bool: return false, 2.0)
	_comprueba("la bandera ha bajado", b._bandera.position.y < Bandera.ABAJO + 0.05)
	_comprueba("y no sale nadie mas", b.estado()["en_pie"] == 0)
	b.acaba.emit(true)
	await _al_mar()
	await _a_tierra()


func _pierde() -> void:
	if not await _hasta_la_cubierta():
		_comprueba("se llega a la cubierta", false)
		return
	var m := v.abordaje.mar
	var iba := _donde_iba(m)
	var xp := j.progreso.total
	await _espera(60)
	j.a_salvo = 0.0
	j.recibe(99999.0, Vector3.FORWARD, 3.0)
	await _espera(3)
	_comprueba("lo tumban", not j.en_pie())
	await _hasta(func() -> bool: return v._papel.modulate.a >= 1.0, 600)
	_comprueba("«%s»" % v._titulo.text, v._titulo.text == "Te han tirado al agua")
	_comprueba("se despierta en su barco", await _al_mar() and v.mar == m)
	_comprueba("en el mismo sitio y con el mismo rumbo", _es_lo_mismo(iba, m))
	var a := en.sitio.distance_to(m.sitio)
	await _segundos(func() -> bool: return false, 4.0)
	_comprueba("con la patrullera a %.0f m, y alejandose (%.0f)" % [a, en.sitio.distance_to(m.sitio)], a > 250.0 and a < 380.0 and en.sitio.distance_to(m.sitio) > a and en.fase == Encuentro.Fase.SE_VA)
	_comprueba("entero, sin perder nada: %s %s" % [_solo_mar(), _raro_en_el_mar()], j.vida == j.vida_maxima and j.progreso.total >= xp and _solo_mar().is_empty() and _raro_en_el_mar().is_empty())
	await _a_tierra()
	_comprueba("y en tierra vuelve a ser el de siempre: %s %s" % [_raro(), _restos()], _raro().is_empty() and _restos().is_empty() and juego.botonera.visible)


func _raro_en_el_mar() -> Array:
	return _raro().filter(func(q: String) -> bool: return not q.begins_with("la camara"))


## Por la plancha a mitad de la pelea
func _lo_deja() -> void:
	if not await _hasta_la_cubierta():
		_comprueba("se llega a la cubierta", false)
		return
	var b := v.abordaje
	for q in b.gente:
		q.pelea = false
	j.global_position = juego.escenario.sitio_libre(Vector3(0.0, 0.0, -2.0), j.radio + 0.1)
	await _espera(4)
	j.global_position = juego.escenario.sitio_libre(b.muelle(), j.radio + 0.1)
	await _espera(4)
	_comprueba("si se aleja y vuelve a la plancha, puede marcharse", b._boton.visible)
	_toca(3, b._boton.centro(), true)
	await _espera(2)
	_toca(3, b._boton.centro(), false)
	_comprueba("vuelve al mar y la patrullera se va", await _al_mar() and en.fase == Encuentro.Fase.SE_VA and _solo_mar().is_empty())
	await _a_tierra()


## Se cierra la pagina a mitad: la partida es la del ultimo muelle, y con ella se vuelve a empezar
func _se_cierra() -> void:
	if not await _hasta_la_cubierta():
		_comprueba("se llega a la cubierta", false)
		return
	await _limpia_la_cubierta(5)
	j.progreso._sucio = true
	j.progreso.se_va()
	var d := Partida.lee()
	_comprueba("lo guardado es de %s, y de la cubierta ni rastro" % d.get("isla"), d.get("isla") == DE and not JSON.stringify(d).contains("patrullera"))
	var otra := Progreso.new(j)
	otra.de_datos(d)
	_comprueba("y se lee entero, a nivel %d" % otra.talentos.nivel, otra.isla == DE and otra.talentos.nivel == j.progreso.talentos.nivel and otra.pisadas == j.progreso.pisadas)
	v.abordaje.acaba.emit(false)
	await _al_mar()
	await _a_tierra()


## Varios abordajes seguidos no dejan nada. Cada marine que sale, aqui o en tierra, si: cuatro objetos menudos, porque sus Dotes y su Voluntad se guardan la una a la otra
func _nada_se_acumula() -> void:
	var cuentas := []
	for k in 4:
		if not await _hasta_la_cubierta():
			_comprueba("abordaje %d" % k, false)
			return
		v.abordaje.acaba.emit(k % 2 == 0)
		await _al_mar()
		await _a_tierra()
		await _espera(5)
		cuentas.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	var a: Array = cuentas[1]
	var b: Array = cuentas[-1]
	_comprueba("cuatro abordajes: %d nodos y al final %d, %d sueltos y %d, %d objetos y %d, %.1f MB y %.1f" % [a[0], b[0], a[1], b[1], a[2], b[2], a[3], b[3]], b[0] <= a[0] and b[1] <= a[1] and b[2] <= a[2] + 2 * 5 * 4 + 8 and b[3] < a[3] + 1.0)


func _bichos() -> void:
	var cuenta := func() -> Array: return [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]
	for k in 5:
		for i in 4:
			juego._marine("", Vector3(3.0 * i, 0.0, 6.0))
		await _espera(20)
		await juego.despeja()
		await _espera(5)
		print("      marines %d: %s" % [k, cuenta.call()])


# ---------------------------------------------------------------- con pantalla

func _dibuja() -> Vector2i:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var r := Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	RenderingServer.render_loop_enabled = false
	return r


## El tope del mar son 90.000 triangulos y 60 dibujos, y ella no puede pasar de 4.000 y dos. En su cubierta, 25.000 contando solo lo que es suyo
func _cuesta() -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _zarpa(A, 1.0)
	await _asoma()
	var m := v.mar
	await _segundos(func() -> bool: return en.sitio.distance_to(m.sitio) < 60.0, 60.0)
	m.set_physics_process(false)
	var peor := Vector2i.ZERO
	var suyo := Vector2i.ZERO
	for k in 8:
		m.camara.guinada = TAU * k / 8.0
		await _espera(3)
		var con := await _dibuja()
		en.barco.visible = false
		var sin_ella := await _dibuja()
		en.barco.visible = true
		peor = Vector2i(maxi(peor.x, con.x), maxi(peor.y, con.y))
		suyo = Vector2i(maxi(suyo.x, con.x - sin_ella.x), maxi(suyo.y, con.y - sin_ella.y))
	_comprueba("la patrullera, %d triangulos y %d dibujos" % [suyo.x, suyo.y], suyo.x <= 4000 and suyo.y <= 2 and suyo.x > 500)
	_comprueba("y con ella encima, el mar se queda en %d triangulos y %d dibujos en lo peor" % [peor.x, peor.y], peor.x <= 90000 and peor.y <= 60)
	m.set_physics_process(true)
	en.alcanza()
	await _en_cubierta()
	for q in v.abordaje.gente:
		q.pelea = false
	peor = Vector2i.ZERO
	var solo_ella := Vector2i.ZERO
	for k in 8:
		juego.camara.guinada = TAU * k / 8.0
		await _espera(3)
		var con := await _dibuja()
		juego.escenario.visible = false
		var sin_ella := await _dibuja()
		juego.escenario.visible = true
		peor = Vector2i(maxi(peor.x, con.x), maxi(peor.y, con.y))
		solo_ella = Vector2i(maxi(solo_ella.x, con.x - sin_ella.x), maxi(solo_ella.y, con.y - sin_ella.y))
	_comprueba("su cubierta, %d triangulos y %d dibujos; con todos, %d y %d" % [solo_ella.x, solo_ella.y, peor.x, peor.y], solo_ella.x <= 25000)
	v.abordaje.acaba.emit(false)
	await _al_mar()
	await _a_tierra()


## Un viaje entero, retratado como lo ve quien juega
func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _zarpa(A, 1.0)
	await _segundos(func() -> bool: return v.mar.islas.pendientes() == 0, 10.0)
	await _asoma()
	var m := v.mar
	await _segundos(func() -> bool: return false, 1.2)
	await _foto("1_asoma")
	m.camara.guinada = m.rumbo + PI + 2.4
	await _espera(8)
	await _foto("1b_de_espaldas")
	m.camara.guinada = m.rumbo + PI
	for d: float in [300.0, 140.0, 60.0]:
		await _segundos(func() -> bool: return en.sitio.distance_to(m.sitio) < d, 40.0)
		await _foto("2_viene_%03d" % d)
	await _segundos(func() -> bool: return m.mandos.abordable, 20.0)
	await _espera(4)
	await _foto("3_abordar")
	await _segundos(func() -> bool: return en.fase == Encuentro.Fase.CHOCA, 20.0)
	await _segundos(func() -> bool: return false, 0.7)
	await _foto("4_al_abordaje")
	if not await _en_cubierta():
		return
	var b := v.abordaje
	j.mortal = false
	await _espera(2)
	await _foto("5_cubierta")
	for s: float in [1.5, 3.0]:
		await _segundos(func() -> bool: return false, s)
		j.vida = j.vida_maxima
		await _foto("6_pelea_%d" % roundi(s * 10.0))
	await _limpia_la_cubierta(5)
	await _segundos(func() -> bool: return b.jefe != null and b.jefe._nace >= 1.0, 5.0)
	for q in b.gente:
		q.pelea = false
	j.global_position = juego.escenario.sitio_libre(Vector3(-0.4, 0.0, -9.0), j.radio + 0.1)
	j.rumbo = PI
	juego.camara.guinada = 0.0
	juego.camara.coloca()
	await _espera(12)
	await _foto("7_quien_manda")
	await _limpia_la_cubierta()
	await _segundos(func() -> bool: return b._bandera._u > 0.45, 5.0)
	await _foto("8_baja_la_bandera")
	await _segundos(func() -> bool: return b.cofre.abierto, 5.0)
	await _segundos(func() -> bool: return false, 0.8)
	await _foto("9_ganada")
	j.global_position = juego.escenario.sitio_libre(Vector3(-2.6, 0.0, 9.0), j.radio + 0.1)
	j.rumbo = -PI * 0.5
	juego.camara.guinada = PI * 0.5 - 0.35
	juego.camara.coloca()
	await _segundos(func() -> bool: return false, 2.5)
	await _foto("10_la_plancha")
	for g: Array in [["proa", Vector3(0.0, 0.0, -4.0), PI], ["popa", Vector3(0.6, 0.0, 3.0), 0.0], ["babor", Vector3(-3.0, 0.0, -1.0), -PI * 0.5]]:
		j.global_position = juego.escenario.sitio_libre(g[1], j.radio + 0.1)
		juego.camara.guinada = g[2]
		juego.camara.coloca()
		await _espera(5)
		await _foto("11_" + g[0])
	b.acaba.emit(true)
	await _al_mar()
	await _espera(10)
	await _foto("12_de_vuelta")
	await _segundos(func() -> bool: return en.sitio.distance_to(m.sitio) > 45.0, 20.0)
	var d := en.sitio - m.sitio
	m.camara.guinada = atan2(-d.x, -d.y)
	await _espera(8)
	await _foto("13_vencida")
	await _a_tierra()
	juego.derrota.pon(j)


## Lo que cuesta la pelea con Auto, con los puntos gastados como en prueba_ritmo y otra fruta cada vez: segundos, si se gana y las vidas que le quitan (1, la suya entera).
## CASOS="4:migas 10:luna_nacar" (nivel y a que isla se va); FRUTAS=panal,tinta; VECES=2
func _dura() -> void:
	var casos := OS.get_environment("CASOS") if OS.get_environment("CASOS") != "" else "4:faro_tuerto 7:cascabel 10:luna_nacar 13:cuartilla 18:fuerte_cerrojo 26:candil"
	var frutas := OS.get_environment("FRUTAS") if OS.get_environment("FRUTAS") != "" else "panal,tinta,nimbo,orbita"
	var quita := [0.0]
	var con := {}      ## con que se la quitan: habilidad -> vidas
	j.golpeado.connect(func(c: float, _d: Vector3) -> void:
		quita[0] += c / j.vida_maxima
		con[Autoria.id] = con.get(Autoria.id, 0.0) + c / j.vida_maxima)
	var en_total := [0, 0, 0.0, 0.0]
	for caso: String in casos.split(" "):
		var t := j.progreso.talentos
		t.reinicia()
		t.pon_nivel(int(caso.get_slice(":", 0)))
		for r: Script in [RamaFruta, RamaTemple]:
			t.sigue_plan(r.TALENTOS.keys())
		t.rehace()
		var gana := 0
		var dice := []
		for vez in maxi(1, int(OS.get_environment("VECES"))):
			for fruta: String in frutas.split(","):
				seed(hash([caso, fruta, vez]))
				j.come(fruta)
				if not await _zarpa(A, 1.0) or not await _asoma():
					dice.append("no sale")
					continue
				v.mar.destino = caso.get_slice(":", 1)      # de ahi sale el nivel de los que hay a bordo
				en.alcanza()
				if not await _en_cubierta():
					dice.append("no llega")
					continue
				var b := v.abordaje
				var veces: int = juego.derrota.veces
				quita[0] = 0.0
				j.piloto.pulsa()
				var sale := [-1.0]      # quien manda
				var va := [0]
				var s := await _segundos(func() -> bool:
					va[0] += 1
					if sale[0] < 0.0 and is_instance_valid(b) and b.jefe != null:
						sale[0] = va[0] / 60.0
					return v.abordaje == null or b.fase == Abordaje.Fase.GANADA or juego.derrota.veces > veces, 240.0)
				var bien: bool = v.abordaje != null and b.fase == Abordaje.Fase.GANADA
				gana += int(bien)
				j.piloto.suelta()
				en_total = [en_total[0] + 1, en_total[1] + int(bien), en_total[2] + s, en_total[3] + quita[0]]
				dice.append("%s %s %.0f s (el cabo, a los %.0f), %.1f vidas%s" % [fruta, "GANA" if bien else "pierde", s, sale[0], quita[0], "" if bien or not is_instance_valid(b) else ", quedan %d" % b.quedan()])
				if v.abordaje != null and not v.ocupado:
					b.acaba.emit(bien)
				await _al_mar()
				await _a_tierra()
		print("      DURA %s, marines de %s: gana %d de %d; %s" % [caso, Abordaje.nivel(caso.get_slice(":", 1), t.nivel), gana, dice.size(), "; ".join(dice)])
	print("      DURA en total: gana %d de %d, %.0f s y %.2f vidas de media; con que: %s" % [en_total[1], en_total[0], en_total[2] / en_total[0], en_total[3] / en_total[0], con.keys().map(func(q: String) -> String: return "%s %.2f" % [q, con[q] / en_total[0]])])


## Con las rutas de verdad, a que parte de los viajes les da tiempo a que salga: con TOCA, uno de cada tres
func _rutas() -> void:
	var son := 0
	var cabe := 0.0
	for a: String in Islas.HECHAS:
		if not Islas.hecha(a):
			continue
		await _zarpa_desde(a)
		var m := v.mar
		for b: String in Islas.HECHAS:
			if b == a or not Islas.hecha(b) or CartaDatos.ISLAS[b]["zona"] != m.zona:
				continue
			m.sitio = _parte
			m.rumbo = 0.0
			m.pon_rumbo(b)
			var falta := m._falta()
			var puede := 0.0      # segundos del viaje en los que podria salir
			var primero := INF
			var p := m._ruta[0]
			var s := 0.0
			for q in m._ruta.slice(1):
				var largo := p.distance_to(q)
				var va := 0.0
				while va < largo:
					var aqui := p.lerp(q, va / largo)
					if falta - s - va > Encuentro.QUEDA and m.islas.cercana(aqui)[1] >= Encuentro.DE_TIERRA and not Bisagra.cerca(aqui, Encuentro.DEL_PASO):
						primero = minf(primero, (s + va) / Mar.TOPE)
						puede = (s + va) / Mar.TOPE
					va += 16.0
				s += largo
				p = q
			# sale en cuanto puede pasado un rato al azar: cabe si ese rato no pasa del ultimo momento en que se puede
			var parte := clampf((puede - Encuentro.CUANDO.x) / (Encuentro.CUANDO.y - Encuentro.CUANDO.x), 0.0, 1.0) if primero < INF else 0.0
			son += 1
			cabe += parte
			print("      %-15s %-15s %5.0f m, %3.0f s; puede entre %3.0f y %3.0f s: %.2f" % [a, b, falta, falta / Mar.TOPE, primero if primero < INF else 0.0, puede, parte])
		await _a_tierra()
	print("      en %d rutas, a %.2f les da tiempo: sale en %.2f de los viajes" % [son, cabe / son, cabe / son * Encuentro.TOCA])


var _parte := Vector2.ZERO


func _zarpa_desde(a: String) -> void:
	Encuentro.fuerza = 0.0
	v.donde = a
	juego.jugador.progreso.isla = a
	v.rumbo = ""
	v.embarca()
	await _hasta(func() -> bool: return v.mar != null and not v.ocupado, 3000)
	v.mar.carta.cierra()
	v.mar.set_physics_process(false)
	_parte = v.mar.sitio
