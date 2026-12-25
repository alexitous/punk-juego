extends "res://pruebas/prueba_viaje.gd"
## Los barcos que andan por el mar a lo suyo: cuantos hay, que no se meten con nadie, que ceden el paso y que solo se pelea si quien juega se arrima y pulsa «Abordar»; y la pelea en su cubierta,
## ganada, perdida y dejada, con la vuelta al mar en el mismo sitio y con el mismo rumbo. Nada de eso lo sabe la partida. PARTES=cuantos,suyo,ceden,boton,gana,vacio,pierde,deja,cierra,acumula,cuesta,fotos;
## y para ajustar los numeros, rutas (en cuantos viajes se ve alguno, y de cerca) y dura (la pelea con Auto). CUAL=pirata: con ese barco

const DE := "albada"
const A := "luna_nacar"        ## lejos, y con mar abierto por medio
const DEDO := 1

var tr: Trafico
var cual := "patrullera"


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
	juego.entrada.usado = true      # sin la ayuda de los primeros pasos
	if Islas.CUBIERTAS.has(OS.get_environment("CUAL")):
		cual = OS.get_environment("CUAL")
	await _espera(10)
	var partes := OS.get_environment("PARTES").split(",", false)
	for par: Array in [["cuantos", _cuantos], ["suyo", _a_lo_suyo], ["ceden", _ceden], ["rutas", _rutas], ["dura", _dura], ["boton", _con_el_boton], ["gana", _gana], ["vacio", _su_hueco], ["pierde", _pierde], ["deja", _lo_deja], ["cierra", _se_cierra], ["acumula", _nada_se_acumula], ["cuesta", _cuesta], ["fotos", _fotos]]:
		if partes.is_empty() and not par[0] in ["rutas", "dura"] or par[0] in partes:
			print("--- ", par[0])
			Trafico.fuerza = "0"
			Trafico._vacios.clear()
			await par[1].call()
	Partida.borra()


# ---------------------------------------------------------------- ayudas

func _segundos(cuando: Callable, tope: float) -> float:
	var n := 0
	while n < tope * 60.0 and not cuando.call():
		await get_tree().physics_frame
		n += 1
	return n / 60.0


## Sale al mar desde la isla en la que este. fuerza: la de Trafico. "0", sin barcos; el nombre de uno, con ese delante del muelle; "", como quien juega
func _zarpa(a := A, fuerza := "0") -> bool:
	Trafico.fuerza = fuerza
	v.rumbo = a
	await _al_muelle()
	v.embarca()
	var bien := await _hasta(func() -> bool: return v.mar != null and not v.ocupado, 3000)
	tr = v.mar.trafico if bien else null
	if bien:
		v.mar._chubasco._falta = INF      # que no le toque uno
	if bien and a == "" and v.mar.carta.abierta:
		v.mar.carta.cierra()
	return bien


## Vuelve a tierra desde donde este
func _a_tierra() -> void:
	v.mar.llega.emit(DE)
	await _hasta(func() -> bool: return v.mar == null and not v.ocupado, 3000)


## Los que saldrian, otra vez al azar
func _otros() -> void:
	tr.cambia_de_mar()
	while not tr._por_botar.is_empty():
		tr._bota(tr._por_botar.pop_front())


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


## Zarpa con un barco delante, se le planta al costado y salta a su cubierta
func _hasta_la_cubierta() -> bool:
	if not await _zarpa(A, cual) or tr.barcos.is_empty():
		return false
	return await _lo_aborda()


func _lo_aborda() -> bool:
	var m := v.mar
	var b := tr.barcos[0]
	m.sitio = b.sitio + Vector2(cos(b.rumbo), -sin(b.rumbo)) * (BarcoAjeno.ANCHO + 9.0)
	m.vel = Vector2.ZERO
	if await _segundos(func() -> bool: return tr.cerca == b, 3.0) >= 3.0:
		return false
	tr.alcanza()
	return await _en_cubierta()


## Los tumba quien juega, uno a uno. deja: con cuantos parar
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
		await _espera(2)      # la cuenta la lleva Abordaje en su paso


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


func _raro_en_el_mar() -> Array:
	return _raro().filter(func(q: String) -> bool: return not q.begins_with("la camara"))


# ---------------------------------------------------------------- los barcos, a lo suyo

func _cuantos() -> void:
	if not await _zarpa(A):
		_comprueba("se sale al mar", false)
		return
	_comprueba("con ?abordaje=0, ninguno", tr.barcos.is_empty())
	var m := v.mar
	Trafico.fuerza = ""
	var son := {}
	var de := {}
	var lejos := INF
	var tierra := INF
	var paso := INF
	for k in 60:
		_otros()
		son[tr.barcos.size()] = son.get(tr.barcos.size(), 0) + 1
		for b in tr.barcos:
			var p := b.sitio + m.origen
			de[b.cual] = de.get(b.cual, 0) + 1
			lejos = minf(lejos, b.sitio.distance_to(m.sitio))
			for u: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
				tierra = minf(tierra, m.islas.cercana(b.viene_de.lerp(b.va_a, u))[1])
			paso = minf(paso, p.distance_to(Bisagra.P))
	_comprueba("dos o tres en todo el mar: %s" % son, son.keys().all(func(n: int) -> bool: return n == 2 or n == 3) and son.size() == 2)
	_comprueba("de todas las clases: %s" % de, de.size() == Islas.CUBIERTAS.size())
	_comprueba("ninguno a menos de %.0f m del muelle, ni a menos de %.0f de una orilla, ni a menos de %.0f de La Bisagra" % [lejos, tierra, paso], lejos >= Trafico.EMPIEZA and tierra >= Trafico.HOLGURA - 6.0 and paso >= Trafico.DEL_PASO)
	_comprueba("sus cubiertas no son islas: ni hechas, ni en los encargos, ni en la carta", Islas.CUBIERTAS.keys().all(func(c: String) -> bool: return not Islas.hecha(c) and not Encargos._con_enemigos().has(c) and not CartaDatos.ISLAS.has(c) and not j.progreso.esconden().has(c)))
	await _a_tierra()
	await _zarpa_desde("candil")
	Trafico.fuerza = ""
	var cobre := {}
	for k in 20:
		_otros()
		cobre[tr.barcos.size()] = cobre.get(tr.barcos.size(), 0) + 1
	_comprueba("y en el Mar de Cobre lo mismo: %s" % cobre, v.mar.zona == 1 and cobre.keys().all(func(n: int) -> bool: return n == 2 or n == 3))
	v.mar.set_physics_process(true)
	await _a_tierra()


## Diez minutos de mar con el barco de quien juega quieto en medio de la ruta de uno
func _a_lo_suyo() -> void:
	await _zarpa(A)
	var m := v.mar
	Trafico.fuerza = ""
	_otros()
	m.set_physics_process(false)
	m.destino = ""
	var b := tr.barcos[0]
	m.sitio = b.sitio + (b.va_a - b.viene_de).normalized().orthogonal() * 300.0
	var tramos := {}
	var anduvo := {}
	var tierra := INF
	var andaba := {}
	for q in tr.barcos:
		andaba[q] = q.sitio
		anduvo[q] = 0.0
	for k in 10 * 60 * 20:      # a veinte pasos por segundo
		tr.paso(0.05)
		for q in tr.barcos:
			anduvo[q] += (andaba[q] as Vector2).distance_to(q.sitio)
			andaba[q] = q.sitio
			tramos[[q, q.hacia]] = true
			if k % 40 == 0:
				tierra = minf(tierra, m.islas.cercana(q.sitio + m.origen)[1])
	var va: Array = anduvo.values().map(func(d: float) -> float: return snappedf(d / 600.0, 0.1))
	_comprueba("en diez minutos no paran (%s m/s de media), van a %d islas y no pasan a menos de %.0f m de ninguna" % [va, tramos.size(), tierra], va.all(func(x: float) -> bool: return x > Mar.TOPE * Trafico.VA * 0.85) and tramos.size() > tr.barcos.size() and tierra > 40.0)
	_comprueba("y nadie ha abordado a nadie", tr.veces == 0 and tr.con == null and tr.barcos.all(func(q: BarcoAjeno) -> bool: return q.fase == BarcoAjeno.Fase.VA))
	m.set_physics_process(true)
	await _a_tierra()


func _ceden() -> void:
	await _zarpa(A, cual)
	var m := v.mar
	var b := tr.barcos[0]
	# quieto, en mitad de su camino
	m.destino = ""
	m.solo = false
	var va := (b.va_a - b.viene_de).normalized()
	for lejos: float in [900.0, 1200.0, 700.0, 1500.0]:      # a un sitio con agua por los cuatro costados
		var p := m.sitio + m.origen + Vector2(sin(m.rumbo), cos(m.rumbo)) * lejos
		if m.islas.cercana(p)[1] > 330.0 and IslasMar.dentro(p, m.islas.limite):
			m.sitio = p - m.origen
			break
	b.viene_de = m.sitio + m.origen - va * 260.0
	b.va_a = m.sitio + m.origen + va * 900.0
	b.sitio = b.viene_de - m.origen
	b.rumbo = atan2(va.x, va.y)
	var estaba := m.sitio
	var roza := INF
	var pasa := false
	for k in 90 * 60:
		await get_tree().physics_frame
		roza = minf(roza, b.al_costado(m.sitio))
		if (b.sitio - m.sitio).dot(va) > 120.0:
			pasa = true
			break
	_comprueba("a quien esta parado en su camino lo rodea: pasa a %.1f m, y al otro no lo mueve (%.1f m)" % [roza, estaba.distance_to(m.sitio)], pasa and roza > Trafico.AIRE + 1.0 and estaba.distance_to(m.sitio) < 4.0 and tr.veces == 0)
	# yendo solo, y el otro de cara
	m.pon_rumbo(A)
	await _segundos(func() -> bool: return m.vel.length() > 14.0, 30.0)
	va = m.vel.normalized()
	b.sitio = m.sitio + va * 420.0
	b.viene_de = b.sitio + m.origen
	b.va_a = m.sitio + m.origen - va * 700.0
	b.rumbo = atan2(-va.x, -va.y)
	var falta := m._falta()
	roza = INF
	for k in 60 * 40:
		await get_tree().physics_frame
		roza = minf(roza, b.al_costado(m.sitio))
	var hecho := (falta - m._falta()) / 40.0
	_comprueba("cruzandose de cara con uno, el rumbo solo sigue a %.1f m/s de media (pasa a %.1f m)" % [hecho, roza], hecho > Mar.TOPE * 0.9 and roza > 0.5 and tr.veces == 0 and v.abordaje == null)
	# y a la fuerza, contra su costado
	m.sitio = b.sitio + Vector2(cos(b.rumbo), -sin(b.rumbo)) * 40.0
	m.vel = Vector2.ZERO
	var mas_cerca := [INF]
	await _pilota(func() -> Vector2: return b.sitio - m.sitio, func() -> bool:
		mas_cerca[0] = minf(mas_cerca[0], b.al_costado(m.sitio))
		return false, 14.0)
	_comprueba("empujando contra el no se le atraviesa (a %.1f m)" % mas_cerca[0], mas_cerca[0] > Trafico.AIRE - 0.6 and mas_cerca[0] < 6.0 and tr.veces == 0)
	await _a_tierra()


# ---------------------------------------------------------------- abordar es cosa de quien juega

func _con_el_boton() -> void:
	await _zarpa(A, cual)
	var m := v.mar
	var b := tr.barcos[0]
	_comprueba("hay un %s a %.0f m, y no sale ningun boton" % [b.cual, b.sitio.distance_to(m.sitio)], b.cual == cual and b.visible and not m.mandos.abordable)
	_comprueba("se dice por donde anda: %s %s" % [m.mandos._entra, b.visto], await _segundos(func() -> bool: return b.visto, 20.0) < 20.0 and str(m.mandos._entra[0]).begins_with("¡Vela") and m.mandos._entra[1] == Islas.CUBIERTAS[cual]["asoma"])
	var hacia := func() -> Vector2: return b.sitio + Vector2(sin(b.rumbo), cos(b.rumbo)) * b.rapidez * clampf(b.sitio.distance_to(m.sitio) / 20.0, 0.0, 12.0) - m.sitio
	await _pilota(hacia, func() -> bool: return m.mandos.abordable, 120.0)
	_comprueba("a menos de %d m de su costado sale «Abordar» (a %.1f)" % [roundi(Trafico.BOTON), b.al_costado(m.sitio)], m.mandos.abordable and m.mandos._boton.visible and b.al_costado(m.sitio) < Trafico.BOTON)
	await _pilota(func() -> Vector2: return m.sitio - b.sitio, func() -> bool: return b.al_costado(m.sitio) > 70.0, 30.0)
	_comprueba("si no se toca y se aparta, no pasa nada", not m.mandos.abordable and tr.veces == 0 and v.abordaje == null)
	b.cual = "no_esta"
	await _pilota(hacia, func() -> bool: return b.al_costado(m.sitio) < 12.0, 60.0)
	_comprueba("si su cubierta no esta bajada, no sale", not m.mandos.abordable and b.al_costado(m.sitio) < 20.0)
	b.cual = cual
	await _pilota(hacia, func() -> bool: return m.mandos.abordable, 40.0)
	var iba := _donde_iba(m)
	_toca(3, m.mandos.centro_atraca(), true)
	await _espera(2)
	_toca(3, m.mandos.centro_atraca(), false)
	await _espera(3)
	_comprueba("al tocarlo, al abordaje", b.fase == BarcoAjeno.Fase.CHOCA and m.mandos._entra[0] == "¡Al abordaje!")
	_comprueba("y se pelea en su cubierta", await _en_cubierta())
	if v.abordaje == null:
		return
	var a := v.abordaje
	var n := Islas.ficha(cual)["nivel"] as Vector2i
	var suyos: Array = a.gente.map(func(q: Marine) -> int: return q.talentos.nivel if q.talentos != null else 1)
	_comprueba("la tripulacion esta entera en cubierta: %d, de nivel %s (el barco va a %s y quien juega tiene %d)" % [a.gente.size(), suyos, b.hacia, j.progreso.talentos.nivel], a.gente.size() == Abordaje.son(cual) and a.gente.size() == 6 and suyos.all(func(q: int) -> bool: return q >= n.x and q <= n.y) and n.y <= j.progreso.talentos.nivel + Abordaje.PASAN)
	_comprueba("de tierra solo esta la cubierta, con sus mandos: %s" % [_raro()], Escenario.actual.datos.id == cual and juego.botonera.visible and juego.minimapa.visible and _raro().is_empty() and v.mar == null and not m.is_inside_tree())
	_comprueba("la partida no se entera: sigue en %s" % Partida.lee().get("isla"), Partida.lee().get("isla") == DE and not j.progreso.pisadas.has(cual) and v.donde == DE)
	v.abre_carta()
	_comprueba("la carta de navegar no se abre alli", v.carta == null or not v.carta.abierta)
	await _limpia_la_cubierta()
	_comprueba("limpia, se gana", await _hasta(func() -> bool: return a.fase == Abordaje.Fase.GANADA, 200))
	await _hasta(func() -> bool: return a.cofre.abierto, 400)
	j.global_position = juego.escenario.sitio_libre(a.muelle(), j.radio + 0.1)
	await _espera(4)
	_comprueba("en la plancha sale el boton de volver", a._boton.visible)
	_toca(3, a._boton.centro(), true)
	await _espera(2)
	_toca(3, a._boton.centro(), false)
	_comprueba("y se vuelve al mar", await _al_mar())
	_comprueba("en el mismo sitio y con el mismo rumbo (%s, %s)" % [iba, _donde_iba(v.mar)], _es_lo_mismo(iba, v.mar))
	_comprueba("sin nada de la cubierta: %s" % [_solo_mar()], _solo_mar().is_empty())
	_comprueba("el barco vencido tiene las velas caidas: %s" % [m.mandos._entra], b.fase == BarcoAjeno.Fase.SE_HUNDE and b._piezas["caidas"].visible and not b._piezas["velas"].visible and m.mandos._entra[0] == "¡Barco vencido!")
	var sigue := await _segundos(func() -> bool: return v.mar.solo and v.mar.vel.length() > 12.0, 20.0)
	_comprueba("y el de quien juega sigue solo a su destino (%.1f s)" % sigue, sigue < 20.0)
	var estaban := b.queda_su_gente(b.sitio)
	await _segundos(func() -> bool: return b.hundido > 0.6, 60.0)
	_comprueba("los suyos se van remando: de %.0f m de su barco a %.0f" % [estaban, b.queda_su_gente(b.sitio)], b._piezas["bote"].visible and estaban < 45.0 and b.queda_su_gente(b.sitio) > estaban + 15.0)
	_comprueba("se va a pique (a %.0f m de hondo)" % -b.position.y, b.position.y < -6.0)
	var tarda := await _segundos(func() -> bool: return not is_instance_valid(b), 60.0)
	_comprueba("hasta que no queda nada", tarda < 60.0 and tr.barcos.is_empty())
	await _a_tierra()


# ---------------------------------------------------------------- la cubierta

func _gana() -> void:
	if not await _hasta_la_cubierta():
		_comprueba("se llega a la cubierta", false)
		return
	var b := v.abordaje
	var son := b.gente.size()
	var e := j.progreso.encargos
	var piratas := cual == "pirata"
	e.papeles[0] = {"tipo": "tumba", "isla": "albada", "rama": "", "n": 9, "va": 0, "cogido": true, "parte": 0.3}
	e.papeles[1] = {"tipo": "manera", "isla": "", "rama": "cuerpo", "n": 9, "va": 0, "cogido": true, "parte": 0.3}
	e.papeles[2] = {"tipo": "mando", "isla": "", "rama": "", "n": 2, "va": 0, "cogido": true, "parte": 0.3}
	_comprueba("el boton de volver no sale nada mas llegar", not b._boton.visible)
	j.mortal = false
	await _espera(30)
	var pelean: Array = b.gente.map(func(q: Pirata) -> bool: return not q.tranquilo())
	_comprueba("los de en medio defienden el barco y los de popa siguen a lo suyo: %s" % [pelean], b.cuadrillas.size() == 2 and pelean == [true, true, true, false, false, false])
	j.global_position = juego.escenario.sitio_libre(Vector3(0.0, 0.0, 9.0), j.radio + 0.1)
	var pasa := await _segundos(func() -> bool: return b.gente.all(func(q: Pirata) -> bool: return q.tranquilo()), 20.0)
	_comprueba("si no se les da, se les pasa (a los %.0f s)" % pasa, pasa < 16.0)
	await _espera(4)
	j.global_position = juego.escenario.sitio_libre(b.muelle(), j.radio + 0.1)
	await _espera(4)
	_comprueba("y entonces se puede volver por la plancha sin mas", b._boton.visible)
	var manda: Marine = b.gente[-1]
	_comprueba("quien manda es uno mas, algo mas fuerte: %s, de nivel %d, vestido de %s, con %.0f de vida y ellos %.0f; sin barra de jefe" % [manda.cargo(), manda.talentos.nivel, manda.ropa, manda.vida_maxima, b.gente[0].vida_maxima], manda.mando and juego.duelo == null and manda.vida_maxima > b.gente[0].vida_maxima and manda.cargo() == manda.nombre and (piratas or manda.ropa == "cabo" and manda.nombre.begins_with("Cabo ")))
	var van := b.gente.map(func(q: Pirata) -> String: return "%s (%s, %s)" % [q.nombre, q.ropa, "fusil" if q.arma == Marine.Arma.FUSIL else "sable"])
	_comprueba("la tripulacion es la suya: %s" % [van], b.gente.slice(0, -1).all(func(q: Pirata) -> bool: return not q.mando and (q.ropa.begins_with("pirata_") if piratas else q.ropa == "marine")))
	_comprueba("y nadie mas a bordo: ni vecinos ni gente paseando", juego.gente.vecinos.is_empty() and juego.poblacion.paisanos.is_empty() and juego.poblacion.quedan() == son)
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	manda.recibe(1.0, Vector3.FORWARD, 0.0)
	await _espera(2)
	_comprueba("a quien se le pega se defiende, con los suyos: %s" % [b.gente.map(func(q: Pirata) -> bool: return not q.tranquilo())], b.cuadrillas[1].suyos.all(func(q: Pirata) -> bool: return not q.tranquilo()))
	await _limpia_la_cubierta(son - 2)
	var caidos: Array = b.gente.filter(func(q: Marine) -> bool: return not q.en_pie())
	await _segundos(func() -> bool: return false, 6.0)
	_comprueba("el que cae no vuelve a salir: a los seis segundos siguen %d en el suelo, y no ha venido nadie (%d)" % [caidos.size(), juego.bots.size()], caidos.size() >= 2 and caidos.all(func(q: Marine) -> bool: return not q.en_pie() and q.muertes == 1) and juego.bots.size() == son)
	var xp := j.progreso.total
	var puntos := j.progreso.talentos.regalo
	await _limpia_la_cubierta()
	await _espera(3)
	_comprueba("caen los %d" % son, b.bajas.size() == son and b.fase == Abordaje.Fase.GANADA)
	var por_pelear := j.progreso.total - xp
	await _hasta(func() -> bool: return b.cofre.abierto, 600)
	await _espera(3)
	_comprueba("se abre el cofre: +%.0f de experiencia (un nivel pide %.0f), y ningun punto de talento" % [j.progreso.total - xp - por_pelear, Experiencia.pide(j.progreso.talentos.nivel)], j.progreso.total - xp - por_pelear > 20.0 and j.progreso.talentos.regalo == puntos)
	_comprueba("cuentan para los encargos que valen en cualquier sitio (%d, y %d de renombre), y no para los de una isla (%d)" % [e.papeles[1]["va"], e.papeles[2]["va"], e.papeles[0]["va"]], e.papeles[1]["va"] == son and e.papeles[2]["va"] == 1 and e.papeles[0]["va"] == 0)
	print("      por pelear, +%.0f de experiencia; con el cofre, %.2f niveles" % [por_pelear, (j.progreso.total - xp) / Experiencia.pide(j.progreso.talentos.nivel)])
	await _segundos(func() -> bool: return false, 2.0)
	_comprueba("la bandera ha bajado", b._bandera.position.y < Bandera.ABAJO + 0.05)
	juego.derrota.pon(j)
	b.acaba.emit(true)
	await _al_mar()
	await _a_tierra()


## Al vencido no lo releva nadie en un buen rato
func _su_hueco() -> void:
	if not await _hasta_la_cubierta():
		_comprueba("se llega a la cubierta", false)
		return
	await _limpia_la_cubierta()
	await _hasta(func() -> bool: return v.abordaje.fase == Abordaje.Fase.GANADA, 200)
	v.abordaje.acaba.emit(true)
	await _al_mar()
	Trafico.fuerza = ""
	var huecos := func() -> Array:
		var r := {}
		for k in 12:
			tr._llama_a_los_suyos()
			for h in tr._por_botar:
				r[h] = true
		tr._por_botar.clear()
		var s := r.keys()
		s.sort()
		return s
	var ahora: Array = huecos.call()
	_comprueba("en su mar quedan los otros: %s" % [ahora], ahora == [1, 2])
	await _a_tierra()
	await _zarpa(A, "")
	_comprueba("en el viaje siguiente tampoco hay otro en su lugar: %s" % [tr.barcos.map(func(b: BarcoAjeno) -> int: return b.hueco)], tr.barcos.all(func(b: BarcoAjeno) -> bool: return b.hueco != 0) and tr.barcos.size() <= 2)
	for k in Trafico._vacios:
		Trafico._vacios[k] -= Trafico.VACIO
	_comprueba("a los %d minutos, si" % roundi(Trafico.VACIO / 60.0), huecos.call() == [0, 1, 2])
	await _a_tierra()


func _pierde() -> void:
	if not await _hasta_la_cubierta():
		_comprueba("se llega a la cubierta", false)
		return
	var m := v.abordaje.mar
	var iba := _donde_iba(m)
	var xp := j.progreso.total
	var barco := tr.con
	await _limpia_la_cubierta(v.abordaje.gente.size() - 1)
	await _espera(60)
	j.a_salvo = 0.0
	j.recibe(99999.0, Vector3.FORWARD, 3.0)
	await _espera(3)
	_comprueba("lo tumban", not j.en_pie())
	await _hasta(func() -> bool: return v._papel.modulate.a >= 1.0, 600)
	_comprueba("«%s»" % v._titulo.text, v._titulo.text == "Te han tirado al agua")
	_comprueba("se despierta en su barco", await _al_mar() and v.mar == m)
	_comprueba("en el mismo sitio y con el mismo rumbo", _es_lo_mismo(iba, m))
	var a := barco.sitio.distance_to(m.sitio)
	m.destino = ""
	m.solo = false
	await _segundos(func() -> bool: return false, 5.0)
	_comprueba("con el otro a %.0f m, y a lo suyo (%.0f, a %.1f m/s), con %d menos a bordo" % [a, barco.sitio.distance_to(m.sitio), barco.rapidez, barco.bajas.size()], a > 250.0 and a < 380.0 and barco.fase == BarcoAjeno.Fase.VA and barco.rapidez > 4.0 and barco.bajas.size() == 1)
	_comprueba("entero, sin perder nada: %s %s" % [_solo_mar(), _raro_en_el_mar()], j.vida == j.vida_maxima and j.progreso.total >= xp and _solo_mar().is_empty() and _raro_en_el_mar().is_empty())
	await _a_tierra()
	_comprueba("y en tierra vuelve a ser el de siempre: %s %s" % [_raro(), _restos()], _raro().is_empty() and _restos().is_empty() and juego.botonera.visible)


## Por la plancha a mitad de la pelea, y otra vez al mismo barco: los que cayeron no estan
func _lo_deja() -> void:
	if not await _hasta_la_cubierta():
		_comprueba("se llega a la cubierta", false)
		return
	var b := v.abordaje
	var son := b.gente.size()
	var eran := b.gente.map(func(q: Marine) -> String: return q.nombre + q.ropa)
	await _limpia_la_cubierta(son - 2)
	for q in b.gente:
		q.set_physics_process(false)
	j.global_position = juego.escenario.sitio_libre(Vector3(0.0, 0.0, -2.0), j.radio + 0.1)
	await _espera(4)
	j.global_position = juego.escenario.sitio_libre(b.muelle(), j.radio + 0.1)
	await _espera(4)
	_comprueba("si se aleja y vuelve a la plancha, puede marcharse", b._boton.visible)
	_toca(3, b._boton.centro(), true)
	await _espera(2)
	_toca(3, b._boton.centro(), false)
	var bien := await _al_mar()
	_comprueba("vuelve al mar y el otro sigue a lo suyo: %s" % [tr.estado()], bien and tr.barcos[0].fase == BarcoAjeno.Fase.VA and _solo_mar().is_empty())
	await _segundos(func() -> bool: return false, 3.0)
	_comprueba("se le puede abordar otra vez", await _lo_aborda())
	if v.abordaje == null:
		return
	var son_ahora := v.abordaje.gente.map(func(q: Marine) -> String: return q.nombre + q.ropa)
	_comprueba("y a bordo quedan los %d que estaban en pie, y son los mismos: %s" % [v.abordaje.gente.size(), son_ahora], v.abordaje.gente.size() == son - 2 and v.abordaje.quedan() == son - 2 and v.abordaje.gente.all(func(q: Marine) -> bool: return q.en_pie()) and son_ahora == eran.slice(2))
	v.abordaje.acaba.emit(false)
	await _al_mar()
	await _a_tierra()


## Se cierra la pagina a mitad: la partida es la del ultimo muelle, y con ella se vuelve a empezar
func _se_cierra() -> void:
	if not await _hasta_la_cubierta():
		_comprueba("se llega a la cubierta", false)
		return
	await _limpia_la_cubierta(3)
	j.progreso._sucio = true
	j.progreso.se_va()
	var d := Partida.lee()
	_comprueba("lo guardado es de %s, y de la cubierta ni rastro" % d.get("isla"), d.get("isla") == DE and not JSON.stringify(d).contains(cual))
	var otra := Progreso.new(j)
	otra.de_datos(d)
	_comprueba("y se lee entero, a nivel %d" % otra.talentos.nivel, otra.isla == DE and otra.talentos.nivel == j.progreso.talentos.nivel and otra.pisadas == j.progreso.pisadas)
	v.abordaje.acaba.emit(false)
	await _al_mar()
	await _a_tierra()


## Varios abordajes seguidos no dejan nada que se note
## Medido con VUELTAS=30: la memoria va y viene 1,5 MB, segun que ropa este cargada, y de cada ida y vuelta quedan unos cuatro objetos, 18 KB
func _nada_se_acumula() -> void:
	juego.poblacion.semilla = 5      # al volver a tierra, la gente de siempre: si no, unos llevan mas cosas encima que otros y no se sabria si algo crece
	var cuentas := []
	var veces := int(OS.get_environment("VUELTAS")) if OS.get_environment("VUELTAS") != "" else 5
	for k in veces:
		if not await _hasta_la_cubierta():
			_comprueba("abordaje %d" % k, false)
			return
		v.abordaje.acaba.emit(k % 2 == 0)
		await _al_mar()
		await _a_tierra()
		await _espera(5)
		cuentas.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	print("      nodos, sueltos, objetos y MB: ", cuentas.map(func(c: Array) -> String: return "%d %d %d %.2f" % c))
	var a: Array = cuentas[1]
	var b: Array = cuentas[-1]
	_comprueba("%d abordajes: %d nodos y al final %d, %d sueltos y %d, %d objetos y %d, %.1f MB y %.1f" % [veces, a[0], b[0], a[1], b[1], a[2], b[2], a[3], b[3]], b[0] <= a[0] and b[1] <= a[1] and b[2] - b[0] <= a[2] - a[0] + 12 + 6 * (veces - 2) and b[3] < a[3] + 2.0)


# ---------------------------------------------------------------- con pantalla

func _dibuja() -> Vector2i:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var r := Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	RenderingServer.render_loop_enabled = false
	return r


## El tope del mar son 90.000 triangulos y 60 dibujos, y uno de estos no puede pasar de 4.000 y dos. En su cubierta, 25.000 contando solo lo que es suyo
func _cuesta() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var en_tierra: Array[Marine] = []      # con que compararla: la plaza de Albada, con los tres marines que tenia
	j.global_position = juego.escenario.sitio_libre(Vector3(0.0, 0.0, 8.0), j.radio + 0.1)
	for k in 3:
		en_tierra.append(juego._marine("", juego.escenario.sitio_libre(j.global_position + Vector3(2.0 * (k - 1), 0.0, -4.0), 0.42)))
	await _espera(40)
	var plaza := Vector2i.ZERO
	for k in 8:
		juego.camara.guinada = TAU * k / 8.0
		await _espera(3)
		var c := await _dibuja()
		plaza = Vector2i(maxi(plaza.x, c.x), maxi(plaza.y, c.y))
	for q in en_tierra:
		juego.bots.erase(q)
		q.queue_free()
	await _zarpa(A, cual)
	var m := v.mar
	var b := tr.barcos[0]
	m.set_physics_process(false)
	m.sitio = b.sitio + Vector2(cos(b.rumbo), -sin(b.rumbo)) * 45.0
	var peor := Vector2i.ZERO
	var suyo := Vector2i.ZERO
	for k in 8:
		m.camara.guinada = TAU * k / 8.0
		await _espera(3)
		var con := await _dibuja()
		b.visible = false
		var sin_el := await _dibuja()
		b.visible = true
		peor = Vector2i(maxi(peor.x, con.x), maxi(peor.y, con.y))
		suyo = Vector2i(maxi(suyo.x, con.x - sin_el.x), maxi(suyo.y, con.y - sin_el.y))
	_comprueba("%s: %d triangulos y %d dibujos" % [cual, suyo.x, suyo.y], suyo.x <= 4000 and suyo.y <= 2 and suyo.x > 500)
	print("      y con el encima, el mar dentro del juego entero: %d triangulos y %d dibujos en lo peor (los topes los mira MAR=cuesta)" % [peor.x, peor.y])
	m.set_physics_process(true)
	await _lo_aborda()
	for q in v.abordaje.gente:
		q.set_physics_process(false)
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
	_comprueba("su cubierta, %d triangulos y %d dibujos; con todos, %d y %d (en la plaza de Albada con tres marines, %d y %d)" % [solo_ella.x, solo_ella.y, peor.x, peor.y, plaza.x, plaza.y], solo_ella.x <= 25000 and peor.x <= plaza.x * 1.1)
	v.abordaje.acaba.emit(false)
	await _al_mar()
	await _a_tierra()


## La camara del mar, mirando a ese barco
func _miralo(b: BarcoAjeno, sube := 0.24) -> void:
	var d := b.sitio - v.mar.sitio
	v.mar.camara.guinada = atan2(-d.x, -d.y)
	v.mar.camara.cabeceo = sube


## Un abordaje entero, retratado como lo ve quien juega
func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _zarpa(A, cual)
	await _segundos(func() -> bool: return v.mar.islas.pendientes() == 0, 10.0)
	var m := v.mar
	var b := tr.barcos[0]
	await _segundos(func() -> bool: return b.visto, 20.0)
	await _segundos(func() -> bool: return false, 0.8)
	_miralo(b)
	await _espera(6)
	await _foto("1_vela")
	for q: Array in [["2_lejos", 600.0, 0.9], ["2_media", 230.0, 0.7], ["2_cerca", 85.0, 1.2]]:
		m.sitio = b.sitio + Vector2(sin(b.rumbo + q[2]), cos(b.rumbo + q[2])) * float(q[1])
		await _espera(4)
		_miralo(b)
		await _espera(8)
		await _foto(q[0])
	m.sitio = b.sitio + Vector2(cos(b.rumbo), -sin(b.rumbo)) * 26.0
	m.rumbo = b.rumbo
	m.vel = Vector2(sin(b.rumbo), cos(b.rumbo)) * b.rapidez
	await _segundos(func() -> bool: return m.mandos.abordable, 5.0)
	_miralo(b)
	await _espera(6)
	await _foto("3_abordar")
	tr.alcanza()
	await _segundos(func() -> bool: return false, 0.7)
	await _foto("4_al_abordaje")
	if not await _en_cubierta():
		return
	var a := v.abordaje
	j.mortal = false
	await _espera(2)
	await _foto("5_cubierta")
	for s: float in [1.5, 3.0]:
		await _segundos(func() -> bool: return false, s)
		j.vida = j.vida_maxima
		await _foto("6_pelea_%d" % roundi(s * 10.0))
	for q in a.gente:
		q.set_physics_process(false)
	var manda: Marine = a.gente[-1]
	manda.global_position = juego.escenario.sitio_libre(Vector3(0.2, 0.0, -11.0), 0.42)
	manda.rumbo = 0.0
	manda.rotation.y = 0.0
	j.global_position = juego.escenario.sitio_libre(Vector3(-0.6, 0.0, -7.6), j.radio + 0.1)
	j.rumbo = PI
	juego.camara.guinada = 0.0
	juego.camara.coloca()
	await _espera(12)
	await _foto("7_quien_manda")
	for q in a.gente:
		q.set_physics_process(true)
	await _limpia_la_cubierta()
	await _segundos(func() -> bool: return a._bandera._u > 0.45, 5.0)
	await _foto("8_baja_la_bandera")
	await _segundos(func() -> bool: return a.cofre.abierto, 5.0)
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
	a.acaba.emit(true)
	await _al_mar()
	v.mar.destino = ""      # se queda a verlo
	v.mar.solo = false
	await _espera(10)
	_miralo(b)
	await _espera(4)
	await _foto("12_vencido")
	var a_ellos := b._bote - v.mar.sitio
	v.mar.camara.guinada = atan2(-a_ellos.x, -a_ellos.y)
	await _espera(4)
	await _foto("12_los_suyos")
	for u: float in [0.25, 0.55, 0.8]:
		await _segundos(func() -> bool: return b.hundido > u, 40.0)
		_miralo(b)
		await _espera(6)
		await _foto("13_a_pique_%02d" % roundi(u * 100.0))
	await _a_tierra()
	juego.derrota.pon(j)


# ---------------------------------------------------------------- para ajustar los numeros

## Lo que cuesta la pelea con Auto, con los puntos gastados como en prueba_ritmo y otra fruta cada vez: segundos, si se gana y las vidas que le quitan (1, la suya entera).
## CASOS="4:migas 10:luna_nacar" (nivel y a que isla va el barco); FRUTAS=panal,tinta; VECES=2; AGUANTA=1.3
func _dura() -> void:
	var casos := OS.get_environment("CASOS") if OS.get_environment("CASOS") != "" else "2:socaire 4:faro_tuerto 7:cascabel 10:luna_nacar 13:cuartilla 18:fuerte_cerrojo 26:candil"
	var frutas := OS.get_environment("FRUTAS") if OS.get_environment("FRUTAS") != "" else "panal,tinta,nimbo,orbita"
	if OS.get_environment("AGUANTA") != "":
		Islas.prueba[cual] = {"aguanta": float(OS.get_environment("AGUANTA"))}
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
				if not await _zarpa(A, cual):
					dice.append("no sale")
					continue
				tr.barcos[0].hacia = caso.get_slice(":", 1)      # de ahi sale el nivel de los que hay a bordo
				if not await _lo_aborda():
					dice.append("no llega")
					continue
				var b := v.abordaje
				var veces: int = juego.derrota.veces
				quita[0] = 0.0
				j.piloto.pulsa()
				var s := await _segundos(func() -> bool: return v.abordaje == null or b.fase == Abordaje.Fase.GANADA or juego.derrota.veces > veces, 240.0)
				var bien: bool = v.abordaje != null and b.fase == Abordaje.Fase.GANADA
				gana += int(bien)
				j.piloto.suelta()
				en_total = [en_total[0] + 1, en_total[1] + int(bien), en_total[2] + s, en_total[3] + quita[0]]
				dice.append("%s %s %.0f s, %.1f vidas%s" % [fruta, "GANA" if bien else "pierde", s, quita[0], "" if bien or not is_instance_valid(b) else ", quedan %d" % b.quedan()])
				if v.abordaje != null and not v.ocupado:
					b.acaba.emit(bien)
				await _al_mar()
				await _a_tierra()
		print("      DURA %s, de nivel %s: gana %d de %d; %s" % [caso, Abordaje.nivel(caso.get_slice(":", 1), t.nivel), gana, dice.size(), "; ".join(dice)])
	print("      DURA en total: gana %d de %d, %.0f s y %.2f vidas de media; con que: %s" % [en_total[1], en_total[0], en_total[2] / en_total[0], en_total[3] / en_total[0], con.keys().map(func(q: String) -> String: return "%s %.2f" % [q, con[q] / en_total[0]])])


## De isla en isla, yendo solo por su ruta: en cuantos viajes se tiene algun barco a la vista, y a que distancia pasa
func _rutas() -> void:
	var son := 0
	var cuenta := {1500.0: 0, 620.0: 0, 300.0: 0, 120.0: 0}
	for a: String in Islas.HECHAS:
		if not Islas.hecha(a):
			continue
		await _zarpa_desde(a)
		var m := v.mar
		var parte := m.sitio
		var mira := m.rumbo
		Trafico.fuerza = ""
		for b: String in Islas.HECHAS:
			if b == a or not Islas.hecha(b) or CartaDatos.ISLAS[b]["zona"] != m.zona:
				continue
			m.sitio = parte
			m.rumbo = mira
			m.pon_rumbo(b)
			var ruta := m._ruta
			for vez in 6:
				m.sitio = parte
				_otros()
				var menos := INF
				var p := ruta[0]
				for q in ruta.slice(1):
					var largo := p.distance_to(q)
					var va := 0.0
					while va < largo:
						m.sitio = p.lerp(q, va / largo) - m.origen
						tr.paso(0.5)
						for o in tr.barcos:
							menos = minf(menos, o.sitio.distance_to(m.sitio))
						va += Mar.TOPE * 0.5
					p = q
				son += 1
				for d: float in cuenta:
					cuenta[d] += int(menos < d)
		await _a_tierra()
	for d: float in cuenta:
		print("      en %d viajes, alguno a menos de %d m: %.2f" % [son, roundi(d), float(cuenta[d]) / son])


func _zarpa_desde(a: String) -> void:
	Trafico.fuerza = "0"
	v.donde = a
	juego.jugador.progreso.isla = a
	v.rumbo = ""
	v.embarca()
	await _hasta(func() -> bool: return v.mar != null and not v.ocupado, 3000)
	v.mar.carta.cierra()
	v.mar.set_physics_process(false)
	tr = v.mar.trafico
