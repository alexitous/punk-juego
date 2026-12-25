extends "res://pruebas/base_prueba.gd"
## De isla en isla: el boton sale solo en el muelle y no pisa a ningun otro, se embarca con el dedo, en el mar no queda nada de tierra ni se puede pelear, y al
## desembarcar todo esta como recien empezado: con cada fruta, dejando a medias lo que estuviera haciendo. Tampoco se acumula nada de un viaje a otro.
## El mar de verdad lo mira `mar`: aqui se atraca en cuanto se sale. PARTES=boton,carta,dedo,demas,frutas,acumula,mundo; SITIOS_SOCAIRE="x,z,guinada;...", fotos desde ahi; FRUTA=<id> hace solo esa; VUELTAS=<n>, tantas para lo que se acumula.

var j: Jugador
var v: Viaje


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_viaje_%d.json" % OS.get_process_id()
	Partida.borra()
	v.donde = Islas.PRIMERA
	juego.pon_isla(Islas.PRIMERA)
	juego.empieza_carrera()
	j.progreso.guarda = true
	j.progreso.talentos.pon_nivel(40)
	j.progreso.talentos.libre = true      # con todo aprendido estan todas las habilidades
	for r: Script in Ramas.TODAS:
		for id: String in r.TALENTOS:
			j.progreso.talentos.aprende(id)
	juego.pon_auto()
	juego.listo = true
	juego.puebla()
	await _espera(10)
	var partes := OS.get_environment("PARTES").split(",", false)
	for par: Array in [["boton", _boton], ["carta", _con_la_carta], ["dedo", _con_el_dedo], ["demas", _las_demas], ["frutas", _cada_fruta], ["acumula", _nada_se_acumula], ["mundo", _la_vuelta_al_mundo]]:
		if partes.is_empty() or par[0] in partes:
			await par[1].call()
	Partida.borra()


# ---------------------------------------------------------------- ayudas

## "x,z,guinada;x,z,guinada": una foto desde cada sitio de la isla en la que se este
func _fotos_en(sitios: String) -> void:
	for s: String in sitios.split(";", false):
		var n := s.split_floats(",")
		j.global_position = juego.escenario.sitio_libre(Vector3(n[0], 0.0, n[1]), j.radio + 0.1)
		j.reset_physics_interpolation()
		juego.camara.guinada = n[2]
		juego.camara.coloca()
		await _espera(4)
		await _foto("%s_%d_%d_%d" % [v.donde, n[0], n[1], roundi(rad_to_deg(n[2]))])


func _al_muelle() -> void:
	j.global_position = juego.escenario.sitio_libre(v.muelle(), j.radio + 0.1)
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	juego.camara.coloca()
	await _espera(3)


func _hasta(que: Callable, cuadros := 1500) -> bool:
	for k in cuadros:
		if que.call():
			return true
		await get_tree().process_frame
	return false


## Embarca con el dedo y atraca en esa isla
func _viaja(a: String) -> bool:
	await _al_muelle()
	if not v._boton.visible:
		return false
	_toca(3, v.centro(), true)
	await _espera(2)
	_toca(3, v.centro(), false)
	if not await _hasta(func() -> bool: return v.mar != null and not v.ocupado):
		return false
	v.mar.llega.emit(a)
	return await _hasta(func() -> bool: return v.mar == null and not v.ocupado and v.donde == a)


## Lo que cuelga del juego y no es de siempre
func _restos() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return not juego._fijos.has(n.get_instance_id()) and not n in juego._de_la_isla and n != juego.escenario and n.name != &"Avisos" and n.name != &"Llamada" and not n is PenduloMarca and not n is Amarre and not n is Cofre and not n in juego.bots and not n.is_queued_for_deletion()).map(func(n: Node) -> String: return n.name)


## Lo que no esta como en quien acaba de empezar
func _raro() -> Array:
	var r := []
	for par: Array in [["preso", false], ["intocable", false], ["oculto", false], ["retiene", false], ["encaja", 1.0], ["aplomo", 1.0], ["tempo", 1.0], ["techo", INF], ["vuelco", 0.0], ["vuelta", 0.0], ["_encogido", false], ["impulso", 1.0]]:
		if j.get(par[0]) != par[1]:
			r.append("%s=%s" % [par[0], j.get(par[0])])
	if not is_nan(j.apunta):
		r.append("apunta")
	if not j._modelo.visible:
		r.append("no se le ve")
	if j._modelo.position.length() > 0.01 or j._modelo.scale.distance_to(Vector3.ONE) > 0.01:
		r.append("el modelo, movido")
	if j.repertorio.en_marcha() != null:
		r.append("sigue con " + j.repertorio.en_marcha().id)
	if j.transforma._partes.size() > 0:
		r.append("transformado")
	if absf(juego.camara.lente.fov - (CamaraTercera.CAMPO_ALTO if juego.get_window().size.x < juego.get_window().size.y else CamaraTercera.CAMPO)) > 4.0 or juego.camara.aleja != 0.0 or juego.camara.objetivo != j:
		r.append("la camara: campo %.1f, aleja %.1f, sigue a %s" % [juego.camara.lente.fov, juego.camara.aleja, juego.camara.objetivo])
	for n in j.get_children():
		if not n in j._propios and not n is LunasOrbita and not n.is_queued_for_deletion():      # las lunas las lleva siempre
			r.append("lleva " + n.name)
	return r


# ---------------------------------------------------------------- el boton

func _boton() -> void:
	j.global_position = Vector3(0.0, 0.0, 4.0)
	await _espera(3)
	_comprueba("en la plaza no hay boton de embarcar, pero el minimapa ensena por donde queda el muelle", not v._boton.visible and juego.minimapa._ancla.visible)
	await _al_muelle()
	_comprueba("en el muelle, si", v._boton.visible)
	var cam: CamaraTercera = juego.camara
	_comprueba("y la camara, recien llegado, ya esta con el (a %.1f m)" % cam.lente.global_position.distance_to(j.pecho()), cam.lente.global_position.distance_to(j.pecho()) < 8.0)
	var q := v.caja()
	var pisa := []
	for i in Botonera.HUECOS:
		var c: Vector2 = juego.botonera.centro(i)
		if c.distance_to(c.clamp(q.position, q.end)) < juego.botonera.radio(i) + 2.0:
			pisa.append("habilidad %d" % i)
	var auto: Vector2 = juego.auto_boton.centro()
	if auto.distance_to(auto.clamp(q.position, q.end)) < BotonAuto.RADIO + 6.0:
		pisa.append("auto")
	var palanca: Vector2 = juego.entrada._reposo()
	if palanca.distance_to(palanca.clamp(q.position, q.end)) < EntradaTactil.RADIO:
		pisa.append("joystick")
	for par: Array in [["mapa", juego.minimapa.caja()], ["talentos", juego.talentos_boton.caja()], ["selector", juego.botonera.caja_selector()], ["fruta", juego.botonera.caja_fruta()]]:
		if q.intersects(par[1]):
			pisa.append(par[0])
	_comprueba("y no pisa a ningun otro (%s)" % ", ".join(pisa), pisa.is_empty() and get_viewport().get_visible_rect().encloses(q))
	await _foto("muelle")
	await _fotos_en(OS.get_environment("SITIOS"))
	juego.minimapa.abre(true)
	await _espera(2)
	var escondido: bool = not v._boton.visible
	juego.minimapa.abre(false)
	await _espera(3)
	_toca(3, q.get_center(), true)
	await _espera(2)
	_toca(3, q.get_center() + Vector2(0.0, -260.0), false)
	await _espera(4)
	_comprueba("con el mapa abierto no sale por encima", escondido)
	_comprueba("si se quita el dedo de encima antes de soltar, no se embarca", not v.ocupado and v.mar == null)


## En tierra, desde el mapa: se elige a donde ir y el boton del muelle lo sabe
func _con_la_carta() -> void:
	var otras := Islas.HECHAS.keys().filter(func(id: String) -> bool: return id != Islas.PRIMERA)
	var a: String = otras[0] if otras else "socaire"
	await _al_muelle()
	var m: Minimapa = juego.minimapa
	_toca(5, m.centro(), true)
	await _espera(2)
	_toca(5, m.centro(), false)
	await _espera(3)
	_comprueba("el mapa abierto (%s) tiene el boton de la carta, %s no pisa el mapa, %s, ni se sale de %s" % [m.abierto, m.caja_carta(), m.caja_abierta(), get_viewport().get_visible_rect()], m.abierto and not m.caja_carta().intersects(m.caja_abierta()) and get_viewport().get_visible_rect().encloses(m.caja_carta()))
	await _foto("mapa_abierto")
	_toca(5, m.caja_carta().get_center(), true)
	await _espera(2)
	_toca(5, m.caja_carta().get_center(), false)
	await _espera(4)
	_comprueba("al tocarlo se abre la carta y el mapa se cierra", v.carta != null and v.carta.abierta and not m.abierto and get_tree().paused)
	await _foto("carta")
	_toca(5, v.carta.sitio(a), true)
	await _espera(2)
	_toca(5, v.carta.sitio(a), false)
	await _espera(4)
	_toca(5, v.carta.caja_rumbo().get_center(), true)
	await _espera(2)
	_toca(5, v.carta.caja_rumbo().get_center(), false)
	await _espera(6)
	_comprueba("se elige %s y se vuelve al juego (%s)" % [a, v.rumbo], v.rumbo == a and not v.carta.abierta and not get_tree().paused)
	_comprueba("el boton del muelle ya dice a donde: %s" % v._boton.dice, v._boton.dice.contains(CartaDatos.ISLAS[a]["nombre"]))
	await _foto("con_rumbo")
	v.rumbo = ""
	await _espera(3)


# ---------------------------------------------------------------- ida y vuelta

func _con_el_dedo() -> void:
	await _al_muelle()
	var tenia: int = j.progreso.talentos.nivel
	# con el joystick y una habilidad pulsados, como quien huye al barco
	_toca(0, juego.entrada._reposo(), true)
	await _mueve(0, juego.entrada._reposo(), juego.entrada._reposo() + Vector2(0.0, -20.0), 2)
	_toca(3, v.centro(), true)
	await _espera(2)
	_toca(3, v.centro(), false)
	await _espera(2)
	_comprueba("al pulsarlo se echa el telon, y desde ese momento no se recibe nada", v.ocupado and j.intocable and v._telon.visible)
	var sale := await _hasta(func() -> bool: return v.mar != null and not v.ocupado)
	_comprueba("se sale al mar", sale)
	if not sale:
		return
	_comprueba("no queda nada de la isla: %s" % [_restos()], Escenario.actual == null and Destrozos.actual == null and juego.bots.is_empty() and _restos() == [str(v.mar.name)] and get_tree().get_nodes_in_group(Luchador.GRUPO) == [j])
	var quietos := [juego.botonera, juego.marcador, juego.minimapa, juego.talentos_boton, juego.auto_boton].filter(func(n: CanvasItem) -> bool: return n.visible or n.can_process())
	_comprueba("ni los mandos de pelear", quietos.is_empty())
	_comprueba("ni vecinos apuntados: ya no estan", juego.gente.vecinos.is_empty())
	_comprueba("y el joystick esta suelto (%s)" % juego.entrada.vector, juego.entrada.vector == Vector2.ZERO)
	var antes: int = juego.botonera.lanzadas
	_toca(4, juego.botonera.centro(0), true)
	await _espera(3)
	_toca(4, juego.botonera.centro(0), false)
	_toca(4, juego.auto_boton.centro(), true)
	await _espera(3)
	_comprueba("tocar donde estaban no hace nada", juego.botonera.lanzadas == antes and not j.piloto.puesto)
	_toca(4, juego.auto_boton.centro(), false)
	await _foto("en_el_mar")
	v.mar.llega.emit(Islas.PRIMERA)
	var llega := await _hasta(func() -> bool: return v.mar == null and not v.ocupado)
	_comprueba("y se vuelve", llega and Escenario.actual == juego.escenario and juego.escenario.entera())
	_comprueba("en el muelle, a %.1f m, sin nada raro: %s %s" % [v._lejos(), _raro(), _restos()], v._lejos() < Viaje.CERCA and _raro().is_empty() and _restos().is_empty())
	_comprueba("con sus mandos, su nivel y sus dotes", juego.botonera.visible and juego.botonera.can_process() and juego.minimapa.visible and j.progreso.talentos.nivel == tenia and j.dotes != null)
	_comprueba("la partida guarda en que isla se esta: %s" % Partida.lee().get("isla"), Partida.lee().get("isla") == Islas.PRIMERA)
	await _foto("de_vuelta")
	var hay := Islas.piratas(v.donde)
	var de_mas: Array = juego.bots.filter(func(b: Bot) -> bool: return not juego.escenario.libre(b.global_position, b.radio * 0.8) or b.global_position.distance_to(j.global_position) < Poblacion.AL_LADO)
	_comprueba("al desembarcar ya estan los %d piratas, ninguno encima ni dentro de una pared %s" % [juego.bots.size(), de_mas], juego.bots.size() == hay and de_mas.is_empty())
	_toca(0, juego.entrada._reposo(), true)
	await _mueve(0, juego.entrada._reposo(), juego.entrada._reposo() + Vector2(0.0, -150.0), 4)
	await _espera(300)
	_toca(0, juego.entrada._reposo(), false)
	await _espera(400)
	_comprueba("y paseando por ahi, ni sale nadie mas ni va nadie a por el", juego.bots.size() == hay and juego.bots.all(func(b: Bot) -> bool: return b.tranquilo() and b.presa == null))


## A las otras que haya hechas, y cada una con lo suyo
func _las_demas() -> void:
	for id: String in Islas.HECHAS:
		if id == Islas.PRIMERA:
			continue
		if not Islas.hecha(id):
			_comprueba("%s tiene ficha y esta hecha" % id, false)
			continue
		var bien := await _viaja(id)
		_comprueba("%s: se llega, en su muelle, sin nada raro %s %s" % [id, _raro(), _restos()], bien and Escenario.actual.datos.id == id and v._lejos() < Viaje.CERCA and _raro().is_empty() and _restos().is_empty())
		_comprueba("   y la partida lo sabe", Partida.lee().get("isla") == id)
		await _espera(20)
		await _foto("en_" + id)
		await _fotos_en(OS.get_environment("SITIOS_" + id.to_upper()))
		var f := Islas.ficha(id)
		var niveles: Array = juego.bots.map(func(b: Bot) -> int: return b.talentos.nivel if b.talentos != null else 1)
		_comprueba("   con %d enemigos de nivel %s" % [juego.bots.size(), niveles], juego.bots.size() == Islas.piratas(id) and niveles.all(func(n: int) -> bool: return f["nivel"] == Vector2i.ZERO or (n >= f["nivel"].x and n <= f["nivel"].y)))
		await _espera(300)
	if v.donde != Islas.PRIMERA:
		_comprueba("y se vuelve a la primera", await _viaja(Islas.PRIMERA))


## Con cada fruta, con los punnos y con las armas: usa todas sus habilidades y embarca en medio de la ultima. Con TODAS=1, en medio de cada una
func _cada_fruta() -> void:
	_con_marines()      # los del proximo desembarco: de los que atacan
	_comprueba("se vuelve a desembarcar, ahora con marines", await _viaja(Islas.PRIMERA) and juego.bots.size() == 3)
	var turno := 0
	for id: String in _frutas():
		await _hasta(func() -> bool: return j.repertorio.en_marcha() == null, 400)      # con una habilidad en marcha no se cambia de fruta
		if not j.come(id) or j.repertorio.id_fruta != id:
			_comprueba("se pone %s" % id, false)
			continue
		turno += 1
		for k in (j.repertorio.fruta.size() if OS.get_environment("TODAS") == "1" else 1):
			await _embarca_en_medio(id, Repertorio.Modo.FRUTA, turno + k)
	if OS.get_environment("FRUTA") == "":
		for m: int in j.repertorio.modos():
			if m != Repertorio.Modo.FRUTA:
				for k in j.repertorio.de_modo(m).size():
					await _embarca_en_medio(j.repertorio.nombre_modo(m), m, k)


func _embarca_en_medio(id: String, modo: int, turno: int) -> void:
	await _al_muelle()
	for b: Bot in juego.bots:
		b.pelea = true
	await _espera(5)
	j.repertorio.modo = modo
	var suyas: Array = j.repertorio.de_modo(modo).duplicate()
	for k in turno % suyas.size():      # cada vez acaba en una distinta
		suyas.append(suyas.pop_front())
	for t: Tecnica in suyas:
		await _hasta(func() -> bool: return j.repertorio.en_marcha() == null and j.puede_actuar(), 200)
		t.recarga = 0.0
		t.pulsa(j)
		await _espera(4 if t == suyas[-1] else 18)
		if t != suyas[-1]:
			t.suelta(j)
			await _espera(25)
	v.embarca()
	await _hasta(func() -> bool: return v._papel.modulate.a >= 1.0)
	var en_medio := j.repertorio.en_marcha().id if j.repertorio.en_marcha() != null else "nada (%s)" % suyas[-1].id
	var bien := await _hasta(func() -> bool: return v.mar != null and not v.ocupado)
	var en_mar := _restos()
	if bien:
		v.mar.llega.emit(Islas.PRIMERA)
		bien = await _hasta(func() -> bool: return v.mar == null and not v.ocupado)
	for b: Bot in juego.bots:      # ya estan al desembarcar: que no llenen esto de chispas mientras se mira
		b.pelea = false
	await _espera(3)
	var raro := _raro()
	# y sigue pudiendo pelear: anda y lanza
	var p := j.global_position
	var palanca: Vector2 = juego.entrada._reposo()
	_toca(0, palanca, true)
	await _mueve(0, palanca, palanca + Vector2(0.0, -95.0), 3)
	await _espera(50)
	_toca(0, palanca, false)
	await _espera(2)
	var anda := p.distance_to(j.global_position)
	await _hasta(func() -> bool: return _restos().is_empty(), 240)      # el humo de un disparo, mientras se abria el telon, se apaga solo
	var restos := _restos()
	j.repertorio.modo = modo
	for t: Tecnica in suyas:
		await _hasta(func() -> bool: return j.repertorio.en_marcha() == null and j.puede_actuar(), 300)
		if not t.puede():
			raro.append(t.id + " no se puede lanzar")
		var blanco: Bot = juego.bots[0]      # con alguien delante: hay habilidades que sin blanco no salen
		for b: Bot in juego.bots:      # y suelto: al que tienen preso las Fauces no lo agarra el Cepo
			b._limpia()
			b.preso = false
		blanco.vida = blanco.vida_maxima
		blanco.global_position = juego.escenario.sitio_libre(j.global_position - Vector3(sin(juego.camara.guinada), 0.0, cos(juego.camara.guinada)) * 2.6, 0.4)
		await _espera(2)
		t.pulsa(j)
		await _espera(3)
		if not t.activa and t.recarga <= 0.0:
			raro.append(t.id + " no sale")
		t.suelta(j)
	if modo == Repertorio.Modo.FRUTA and j.repertorio.id_fruta != id:
		raro.append("lleva " + j.repertorio.id_fruta)
	_comprueba("%s, embarcando en medio de %s: vuelve como nuevo %s %s %s y anda %.1f m" % [id, en_medio, raro, restos, en_mar.slice(1), anda], bien and raro.is_empty() and restos.is_empty() and en_mar.size() == 1 and anda > 0.8)


## Diez viajes seguidos: ni nodos, ni objetos, ni memoria
## Los piratas salen al azar y unos llevan mas cosas encima que otros: aqui, siempre los mismos, o no se sabria si algo crece
func _nada_se_acumula() -> void:
	juego.poblacion.semilla = 5
	var vueltas := int(OS.get_environment("VUELTAS")) if OS.get_environment("VUELTAS") != "" else 10
	var cuentas := []
	for k in vueltas:
		j.come("panal")
		var bien := await _viaja(Islas.PRIMERA)
		await _espera(5)
		if not bien:
			_comprueba("viaje %d" % k, false)
			return
		cuentas.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	var a: Array = cuentas[1]
	var b: Array = cuentas[-1]
	_comprueba("%d viajes: %d nodos y al final %d, %d sueltos y %d, %d objetos y %d, %.1f MB y %.1f" % [vueltas, a[0], b[0], a[1], b[1], a[2], b[2], a[3], b[3]], b[0] <= a[0] and b[1] <= a[1] and b[2] <= a[2] + vueltas * 2 and b[3] < a[3] + 2.0)


## Tres vueltas por todas las islas: en la tercera no queda nada mas que en la segunda. Si una dejara sus mallas o sus texturas, un movil aguantaria pocos viajes.
## La primera no cuenta: de cada isla nueva se quedan para siempre sus guiones de datos (unos 2 MB), que Godot no suelta, y los sombreadores que estrene
## Al llegar, los nodos y los recursos bailan segun quien ande cerca y lo que lleve encima: en una isla suelta, hasta quince nodos y mas de un mega.
## Pero lo que se queda de verdad se queda en todas las que vienen detras: por eso se mira lo que crece la de en medio, que no perdona ni un mega
func _la_vuelta_al_mundo() -> void:
	juego.poblacion.semilla = 5
	var cuentas := {}
	var peor := [0.0, "ninguna"]
	var mal := []
	var crece := [[], [], []]      # nodos, recursos y megas de mas en la tercera vuelta, isla a isla
	for vuelta in 3:
		for id: String in Islas.HECHAS:
			j.come("panal")
			if not await _viaja(id):
				_comprueba("vuelta al mundo: se llega a %s" % id, false)
				return
			await _espera(20)
			var c := [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]
			print("CUENTA %d %s: %d nodos, %d sueltos, %d objetos, %d recursos, %.1f MB" % ([vuelta, id] + c))
			if vuelta < 2:
				cuentas[id] = c
				continue
			var a: Array = cuentas[id]
			crece[0].append(c[0] - a[0])
			crece[1].append(c[3] - a[3])
			crece[2].append(c[4] - a[4])
			if c[0] > a[0] + 40 or c[1] > a[1] or c[3] > a[3] + 40 or c[4] > a[4] + 4.0:
				mal.append("%s: %d nodos y %d, %d sueltos y %d, %d recursos y %d, %.1f MB y %.1f" % [id, a[0], c[0], a[1], c[1], a[3], c[3], a[4], c[4]])
			if c[4] - a[4] > peor[0]:
				peor = [c[4] - a[4], id]
	juego.poblacion.semilla = -1
	var queda := crece.map(func(q: Array) -> float:
		q.sort()
		return q[q.size() / 2])
	_comprueba("la vuelta al mundo, %d islas: de una vuelta a otra se quedan %d nodos, %d recursos y %.1f MB; la que mas baila, %s, %.1f MB %s" % [Islas.HECHAS.size(), queda[0], queda[1], queda[2], peor[1], peor[0], mal],
		mal.is_empty() and queda[0] <= 3 and queda[1] <= 3 and queda[2] <= 0.6)
