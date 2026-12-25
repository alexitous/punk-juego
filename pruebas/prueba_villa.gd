extends "res://pruebas/base_prueba.gd"
## El pueblo: paredes que no se atraviesan, camara que no entra en las casas, `corta` y `libre`, y una pelea larga por los cinco barrios.
## VILLA=paredes,camara,cuentas,pelea,coste elige partes. PELEA=<segundos> BARRIO=<id> lo limita a ese

const ENTRA := 0.02            ## metros que se admite que el cuerpo se meta en una pared al empujar
const TOPE_TRI := 65000        ## lo que puede costar el pueblo en un cuadro. En una pelea, personajes y ataques suman unos 150000
const TOPE_DIB := 55
var e: Escenario
var j: Jugador
var _mapa := {}


func _toca_hacer(que: String) -> bool:
	var solo := OS.get_environment("VILLA")
	return solo == "" or que in solo.split(",")


## Un sitio al azar por el que se puede andar, con ese hueco alrededor
func _al_azar(b := "", hueco := 0.4) -> Vector3:
	if b == "":
		b = OS.get_environment("BARRIO")
	if b == "":
		b = VillaDatos.BARRIOS.keys().pick_random()
	var d: Array = VillaDatos.BARRIOS[b]
	for k in 4000:
		var p := Vector3(randf_range(d[1], d[3]), 0.0, randf_range(d[2], d[4]))
		if e.libre(p, hueco) and not e._ruta.is_point_solid(e._celda(p)):
			return p
	return Vector3.ZERO


func _corre() -> void:
	_con_marines()
	juego.pon_villa()
	e = Escenario.actual
	j = juego.jugador
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	await _espera(4)
	_comprueba("el escenario esta puesto y a la vista de todos", e != null and is_instance_valid(e))
	if _toca_hacer("cuentas"):
		_cuentas()
	if _toca_hacer("cuentas"):
		_mide()
	if _toca_hacer("paredes"):
		await _paredes()
	if _toca_hacer("camara"):
		await _camara()
	if _toca_hacer("pelea"):
		await _pelea()
	if _toca_hacer("coste"):
		await _coste()


## Las paredes que pueden quedar a menos de 6 m de ese punto: [cajas, cilindros]. Mirarlas todas cada vez, con cinco barrios, no acaba nunca.
## Lo que se haya roto (Destrozos) ya no cuenta: por ahi se pasa
func _cercanas(p: Vector3) -> Array:
	var k := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
	if not _mapa.has(k):
		var m := (Vector2(k) + Vector2.ONE * 0.5) * 8.0
		var cabe := func(c: Array, r: float) -> bool: return absf(c[0] - m.x) < 10.0 + r and absf(c[1] - m.y) < 10.0 + r
		var ca := range(VillaDatos.CAJAS.size()).filter(func(i: int) -> bool: return cabe.call(VillaDatos.CAJAS[i], Vector2(VillaDatos.CAJAS[i][2], VillaDatos.CAJAS[i][3]).length()))
		var ci := range(VillaDatos.CILINDROS.size()).filter(func(i: int) -> bool: return cabe.call(VillaDatos.CILINDROS[i], VillaDatos.CILINDROS[i][2]))
		var en_pie := ca.filter(func(i: int) -> bool: return e.destrozos.derrumbes == null or not e.destrozos.derrumbes.es_ruina(i))      # los de una ruina no estan hasta que cae
		_mapa[k] = [en_pie.map(func(i: int) -> Array: return VillaDatos.CAJAS[i]), ci.map(func(i: int) -> Array: return VillaDatos.CILINDROS[i]), ca, ci]
	var l: Array = _mapa[k]
	if e.destrozos.rotos.is_empty():
		return l
	var n := VillaDatos.CAJAS.size()
	return [l[2].filter(func(i: int) -> bool: return not e._formas[i].disabled).map(func(i: int) -> Array: return VillaDatos.CAJAS[i]),
		l[3].filter(func(i: int) -> bool: return not e._formas[n + i].disabled).map(func(i: int) -> Array: return VillaDatos.CILINDROS[i])]


## Metros hasta la pared mas cercana, negativos dentro: como `_despejado`, pero sin su cuadricula. Mas alla de 6 m da 6
func _hondo(p: Vector3) -> float:
	var peor := 6.0
	var q0 := _cercanas(p)
	for c: Array in q0[0]:
		var q := (Vector3(p.x - c[0], 0.0, p.z - c[1])).rotated(Vector3.UP, -c[4])
		var d := Vector2(absf(q.x) - c[2], absf(q.z) - c[3])
		peor = minf(peor, d.max(Vector2.ZERO).length() + minf(maxf(d.x, d.y), 0.0))
	for c: Array in q0[1]:
		peor = minf(peor, Vector2(p.x - c[0], p.z - c[1]).length() - c[2])
	return peor


func _cuentas() -> void:
	_comprueba("el centro de la plaza esta libre, y a 15 m a la redonda", e.libre(Vector3.ZERO, 15.0) or _radio_libre() >= 14.0)
	print("-- radio libre de la plaza: %.1f m" % _radio_libre())
	var dentro := 0
	for c: Array in VillaDatos.CAJAS + VillaDatos.CILINDROS.map(func(q: Array) -> Array: return [q[0], q[1]]):
		dentro += int(e.libre(Vector3(c[0], 0.0, c[1]), 0.3))
	_comprueba("dentro de una casa nunca esta libre (%d)" % dentro, dentro == 0)
	var s0: Array = VillaDatos.SUELO
	_comprueba("fuera del mapa y en el mar tampoco", not e.libre(Vector3(s0[0] + s0[2] + 2.0, 0.0, 0.0), 0.3) and not e.libre(Vector3(0.0, 0.0, s0[1] - 2.0), 0.3) and not e.libre(Vector3(s0[0] + 2.0, 0.0, 0.0), 0.3))
	var malos := 0
	var lejos := 0.0
	seed(3)
	for i in 1200:
		var p := Vector3(randf_range(s0[0], s0[0] + s0[2]), 0.4, randf_range(s0[1], s0[1] + s0[3]))
		var s := e.sitio_libre(p, 0.34)
		malos += int(not e.libre(s, 0.34) or _hondo(s) < 0.33 or s.y != p.y)
		if e.libre(p, 0.34):
			malos += int(s != p)
		elif e.libre(p, 0.0):
			lejos = maxf(lejos, s.distance_to(p))
	_comprueba("sitio_libre da siempre un sitio que lo es (%d mal; pegado a una pared se aparta %.2f m como mucho)" % [malos, lejos], malos == 0 and lejos < 1.2)
	# corta, contra pasos pequenos
	var fallos := 0
	var error := 0.0
	var tocan := 0
	for i in 900:
		var a := Vector3(randf_range(-14.0, 14.0), randf_range(0.3, 3.0), randf_range(-14.0, 14.0)) if i % 3 == 0 else _al_azar() + Vector3.UP * randf_range(0.6, 2.0)
		var radio: float = [0.0, 0.1, 0.35, 0.8][i % 4]
		if not e.libre(a, radio + 0.05):
			continue
		var b := a + Vector3(randf_range(-1.0, 1.0), randf_range(-0.05, 0.05), randf_range(-1.0, 1.0)).normalized() * 16.0
		var c := e.corta(a, b, radio)
		var t := 0.0
		while t < 1.0 and (_lejos(a.lerp(b, t)) > radio):
			t += 0.002
		if c.is_empty() != (t >= 1.0):
			# a pasos se puede saltar una esquina que corta si ve: entonces, que de verdad toque ahi
			var mal: bool = t < 0.995 if c.is_empty() else absf(_lejos(c["punto"] + c["normal"] * radio) - radio) > 0.02
			fallos += int(mal)
			if mal:
				print("      corta falla de ", a, " a ", b, " con radio ", radio, ": dice ", c, "; a pasos toca en ", a.lerp(b, t), " (", t, "), a ", _lejos(a.lerp(b, t)))
		elif not c.is_empty():
			tocan += 1
			var centro: Vector3 = c["punto"] + c["normal"] * radio
			error = maxf(error, absf(_lejos(centro) - radio))
			var vuelta: bool = absf(c["normal"].length() - 1.0) > 0.01 or c["normal"].dot(b - a) > 0.01 * a.distance_to(b)      # de refilon por un canto, casi de lado
			fallos += int(vuelta)
			if vuelta:
				print("      corta da mal la normal de ", a, " a ", b, " con radio ", radio, ": ", c, ", de ", e.cual, " ", e._cajas[e.cual] if e.cual < e._cajas.size() else e._cilindros[e.cual - e._cajas.size()])
	_comprueba("corta acierta donde toca cada tramo (%d tocan, a %.3f m de la pared como mucho, %d mal)" % [tocan, error, fallos], fallos == 0 and tocan > 150 and error < 0.02)
	_comprueba("lo que sale de pegado a una pared no choca con ella", not e.corta(Vector3(0.0, 1.0, -15.0), Vector3(0.0, 1.0, 0.0), 0.5) and e.corta(_junto() + Vector3.UP, Vector3.UP, 0.6).is_empty())
	# caminos: siguiendolos se llega, tambien de un barrio a otro
	var pares := [[Vector3(3, 0, 8), Vector3(-12.5, 0, -30)], [Vector3(-14, 0, 12), Vector3(3, 0, -45)], [Vector3(20, 0, 0), Vector3(0, 0, 30)]]
	for b: String in VillaDatos.BARRIOS:
		pares.append([Vector3.ZERO, _al_azar(b)])
		pares.append([_al_azar(b), _al_azar(b)])
		pares.append([_al_azar(b), _al_azar(VillaDatos.BARRIOS.keys().pick_random())])
	var llegan := 0
	var anda := 0.0
	var roza := INF
	var peores := []
	for par: Array in pares:
		var p: Vector3 = e.sitio_libre(par[0], 0.4)
		var fin: Vector3 = e.sitio_libre(par[1], 0.4)
		var suyo := 0.0
		var hueco := INF
		while p.distance_to(fin) > 0.3 and suyo < 700.0:
			p = p.move_toward(e.camino(p, fin), 0.1)
			suyo += 0.1
			hueco = minf(hueco, _lejos(p + Vector3.UP * 0.5))
		anda += suyo
		roza = minf(roza, hueco)
		if p.distance_to(fin) <= 0.3 and hueco > 0.33:
			llegan += 1
		else:
			peores.append([par, snappedf(hueco, 0.01), p])
	_comprueba("camino lleva en %d de %d viajes, %.0f m en total, sin rozar nada (%.2f m) %s" % [llegan, pares.size(), anda, roza, peores], llegan == pares.size())


## Microsegundos por llamada, para saber lo que se puede pedir en cada paso
func _mide() -> void:
	seed(4)
	var puntos: Array[Vector3] = []
	while puntos.size() < 200:
		puntos.append(_al_azar() + Vector3.UP)
	var que := {
		"corta 16 m": func(a: Vector3, b: Vector3) -> void: e.corta(a, a + (b - a).normalized() * 16.0, 0.3),
		"corta 1 m": func(a: Vector3, b: Vector3) -> void: e.corta(a, a + (b - a).normalized(), 0.3),
		"libre": func(a: Vector3, _b: Vector3) -> void: e.libre(a, 0.34),
		"camino por el barrio": func(a: Vector3, b: Vector3) -> void: e.camino(a, a + (b - a).limit_length(25.0)),
		"camino de punta a punta": func(a: Vector3, b: Vector3) -> void: e.camino(a, b),
		"vista": func(a: Vector3, b: Vector3) -> void: e.vista(a, a + (b - a).normalized() * 4.5),
	}
	var dice := []
	for n: String in que:
		var veces := []
		for i in 200:
			var t := Time.get_ticks_usec()
			que[n].call(puntos[i], puntos[(i * 7 + 3) % 200])
			veces.append(Time.get_ticks_usec() - t)
		veces.sort()      # la mediana y el peor de cada veinte: la media la estropea un solo paron del servidor
		dice.append("%s %d (%d)" % [n, veces[100], veces[190]])
	print("-- microsegundos por llamada: ", ", ".join(dice))


func _lejos(p: Vector3) -> float:
	var peor := 6.0
	var q0 := _cercanas(p)
	for c: Array in q0[0]:
		var q := (Vector3(p.x - c[0], p.y, p.z - c[1])).rotated(Vector3.UP, -c[4])
		var d := Vector3(maxf(absf(q.x) - c[2], 0.0), maxf(q.y - c[5], 0.0), maxf(absf(q.z) - c[3], 0.0))
		peor = minf(peor, d.length())
	for c: Array in q0[1]:
		peor = minf(peor, Vector2(maxf(Vector2(p.x - c[0], p.z - c[1]).length() - c[2], 0.0), maxf(p.y - c[3], 0.0)).length())
	return peor


func _radio_libre() -> float:
	var r := 1.0
	while r < 20.0:
		for i in 72:
			if not e.libre(Vector3(sin(i * TAU / 72.0), 0.0, cos(i * TAU / 72.0)) * r, 0.3):
				return r
		r += 0.25
	return r


## Un sitio pegado a la pared oeste de la plaza
func _junto() -> Vector3:
	var p := Vector3(-10.0, 0.0, 2.6)
	while e.libre(p, 0.34):
		p.x -= 0.05
	return p + Vector3.RIGHT * 0.05


## Recorre el borde: desde cada sitio corre contra la pared de al lado y luego a lo largo de ella
func _paredes() -> void:
	RenderingServer.render_loop_enabled = false
	seed(8)
	var peor := 0.0
	var donde := Vector3.ZERO
	var fuera := 0
	var veces := 0
	j.entrada.vector = Vector2.ZERO
	for i in 200:
		var p := Vector3.ZERO
		for k in 60:   # cerca de una pared cualquiera, o de la orilla
			p = _al_azar("", 0.45)
			if not e.libre(p, 1.6):
				break
		if not e.libre(p, 0.45):
			continue
		j.global_position = p
		j.velocity = Vector3.ZERO
		j.reset_physics_interpolation()
		j.camara.guinada = randf_range(-PI, PI)
		j.camara._sin_tocar = 0.0
		veces += 1
		for k in 50:
			j.entrada.vector = Vector2(0.0, -1.5).rotated(sin(k * 0.12) * 1.2)
			j.camara._sin_tocar = 0.0
			await get_tree().physics_frame
			var hondo := _hondo(j.global_position) - 0.32
			if hondo < peor:
				peor = hondo
				donde = j.global_position
			fuera += int(not e.libre(j.global_position, 0.0) or absf(j.global_position.y) > 0.05)
	j.entrada.vector = Vector2.ZERO
	_comprueba("%d carreras contra las paredes: el cuerpo se mete %.3f m como mucho, en %s, y no sale del mapa (%d)" % [veces, -peor, donde, fuera], veces >= 150 and -peor < ENTRA + 0.04 and fuera == 0)
	# de golpe dentro de una casa: sale
	var mal := 0
	var paso := 0.0
	for c: Array in VillaDatos.CAJAS:
		if c[2] < 1.0:
			continue
		var p := Vector3(c[0] + randf_range(-0.8, 0.8) * c[2], 0.0, c[1] + randf_range(-0.8, 0.8) * c[3])
		var meta := e.sitio_libre(p, j.radio)
		j.global_position = p
		e._physics_process(0.0)   # lo que pasa al final del mismo paso en que una habilidad lo mete ahi
		await get_tree().physics_frame
		mal += int(not e.libre(j.global_position, 0.25))
		paso = maxf(paso, j.global_position.distance_to(meta))
	_comprueba("quien acaba dentro de una casa sale al sitio libre mas cercano (%d mal, a %.2f m)" % [mal, paso], mal == 0 and paso < 0.3)
	j.global_position = Vector3.ZERO


## Con el jugador en todas partes y la camara en todas direcciones: no hay pared entre lo que empieza a dibujarse y el jugador.
## La lente si puede quedar dentro de una casa: lo que se ve entonces lo mira prueba_ojo
func _camara() -> void:
	seed(21)
	var c := j.camara
	c.set_process(false)
	var dentro := 0
	var tapada := 0
	var n := 0
	var cerca := INF
	j.set_physics_process(false)
	for i in 900:
		var p := _al_azar("", 0.36)
		n += 1
		j.global_position = p
		for k in 2:
			await get_tree().physics_frame      # su posicion interpolada solo cambia una vez por paso
		c.guinada = randf_range(-PI, PI)
		c.cabeceo = randf_range(CamaraTercera.CABECEO_MIN, CamaraTercera.CABECEO_MAX)
		c.distancia = randf_range(2.0, 8.0)
		c._foco = p + Vector3.UP * CamaraTercera.ALTURA + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
		c._tope = 99.0
		c._actualiza(0.016)
		var pecho := p + Vector3.UP * 1.2
		var ojo := c.lente.global_position - c.lente.global_basis.z * c.lente.near
		dentro += int(_lejos(ojo) < 0.02 and ojo.distance_to(pecho) > 1.0)
		var pega := e.corta(ojo, pecho, 0.02)
		tapada += int(not pega.is_empty() and (pega["punto"] as Vector3).distance_to(pecho) > CamaraTercera.ESPALDA + 0.3)
		cerca = minf(cerca, c.lente.global_position.distance_to(pecho) / minf(c.distancia, CamaraTercera.DISTANCIA))
	j.set_physics_process(true)
	_comprueba("camara en %d sitios: %d veces se dibuja desde dentro de una pared, %d sin ver al jugador, y no se acerca a menos del %.0f %% de lo normal" % [n, dentro, tapada, cerca * 100.0], n > 150 and dentro < n / 50 and tapada == 0 and cerca > 0.6)      # si lo frena el suelo, empieza aun dentro de la casa: por dentro no se ve
	# andando de verdad: sin saltos hacia fuera
	c.set_process(true)
	c.distancia = CamaraTercera.DISTANCIA
	c.cabeceo = 0.2
	j.global_position = Vector3(-4.6, 0.0, -20.0)
	j.reset_physics_interpolation()
	c.guinada = 0.0
	c.coloca()
	await _espera(20)
	var antes := c._tope
	var salto := 0.0
	var brusco := 0.0
	dentro = 0
	for k in 500:
		j.entrada.vector = Vector2(0.0, -1.0)
		c.guinada = sin(k * 0.02) * 2.6
		c._sin_tocar = 0.0
		await get_tree().process_frame
		salto = maxf(salto, c._tope - antes)
		brusco = maxf(brusco, antes - c._tope)
		antes = c._tope
		dentro += int(_lejos(c.lente.global_position - c.lente.global_basis.z * c.lente.near) < 0.02)
	j.entrada.vector = Vector2.ZERO
	_comprueba("andando pegado a las casas no se dibuja desde dentro de ellas (%d), y la camara se acerca y vuelve sin saltos (%.2f y %.2f m por cuadro)" % [dentro, brusco, salto], dentro == 0 and salto < 0.35 and brusco < 0.35)


## Los rivales de una partida y el jugador, que pasea por todo el mapa. Mide quien se atasca y quien aparece donde no debe
func _pelea() -> void:
	var segundos := int(OS.get_environment("PELEA")) if OS.get_environment("PELEA") != "" else 100
	seed(int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5)
	j.global_position = Vector3.ZERO
	j.reset_physics_interpolation()
	await juego._salen_los_bots()
	juego._bot("", Vector3(3.0, 0.0, -6.0))      # uno con fruta, aunque no salga en la partida: sus habilidades tambien tienen que respetar las paredes
	for b: Bot in juego.bots:
		b.pelea = true
	# la villa de punta a punta y, de ahi, una vuelta por los demas barrios
	var metas := [Vector3(0, 0, -30), Vector3(-12.5, 0, -40), Vector3(-12, 0, -14), Vector3(10, 0, 8), Vector3(23, 0, 24), Vector3(5, 0, 32)]
	for b: String in VillaDatos.BARRIOS:
		if b != "villa":
			metas.append_array([_al_azar(b), _al_azar(b), _al_azar(b)])
	if OS.get_environment("BARRIO") != "":
		metas = range(12).map(func(_i: int) -> Vector3: return _al_azar())
		j.global_position = metas[0]
	metas = metas.filter(func(p: Vector3) -> bool: return e.libre(p, 0.4))
	var va := 0
	var quieto := {}
	var sitio := {}
	var peor := 0.0
	var quien := ""
	var dentro := 0
	var mal_sitio := 0
	var antes := {}
	var tapados := 0
	var lanzan := 0
	var recorre := 0.0
	var ultimo := j.global_position
	var usos := {}
	for k in segundos * 60:
		# el jugador da la vuelta al mapa sin prisa, parandose a ratos
		if j.global_position.distance_to(metas[va]) < 1.5:
			va = (va + 1) % metas.size()
		if k % 240 < 150 and j.puede_actuar():
			var d := e.camino(j.global_position, metas[va]) - j.global_position
			var v := d.rotated(Vector3.UP, -j.camara.guinada)
			j.entrada.vector = Vector2(v.x, v.z).normalized()
			j.camara.guinada = lerp_angle(j.camara.guinada, atan2(-d.x, -d.z), 0.05)
		else:
			j.entrada.vector = Vector2.ZERO
		j.vida = maxf(j.vida, 60.0)
		await get_tree().physics_frame
		recorre += j.global_position.distance_to(ultimo)
		ultimo = j.global_position
		for b: Bot in juego.bots:
			var p := b.global_position
			if not b.en_pie():
				quieto[b] = 0.0
				antes[b] = false
				continue
			if not antes.get(b, true):   # acaba de volver
				mal_sitio += int(not e.libre(p, b.radio - 0.01))
			antes[b] = true
			dentro += int(_hondo(p) < 0.1 and not b.preso)
			# atascado: quiere andar, puede, y en ese rato no ha salido de un corro de medio metro
			var quiere := b.entrada.vector.length() > 0.5 and b.puede_actuar() and b.freno() > 0.5 and (b._usa == null or b._usa.paso() > 0.5)
			if not quiere or p.distance_to(sitio.get(b, Vector3.INF)) > 0.5:
				sitio[b] = p
				quieto[b] = 0.0
			quieto[b] += 1.0 / 60.0
			if quieto[b] > peor:
				peor = quieto[b]
				quien = "%s en (%.1f, %.1f)" % [b.rotulo(), p.x, p.z]
			var total: int = b.usadas.values().reduce(func(x: int, y: int) -> int: return x + y, 0)
			if total > usos.get(b, 0):
				usos[b] = total
				lanzan += 1
				if b.presa and b._plan.get("hace", "ataca") == "ataca" and e.tapa(p + Vector3.UP * 1.1, b.presa.global_position + Vector3.UP * 1.1, 0.0):
					tapados += 1
		if k % 1500 == 1499:
			await _foto("pelea_%d" % (k / 60))
	var muertes: int = juego.bots.reduce(func(a: int, b: Bot) -> int: return a + b.muertes, 0)
	_comprueba("%d s de pelea: %d habilidades, %d muertes, el jugador anda %.0f m" % [segundos, lanzan, muertes, recorre], lanzan > segundos / 3 and muertes >= 1)
	_comprueba("ningun bot pasa mas de 3 s atascado (el peor, %.1f s: %s)" % [peor, quien], peor <= 3.0)
	_comprueba("ninguno aparece ni se queda dentro de una pared (%d, %d)" % [mal_sitio, dentro], mal_sitio == 0 and dentro == 0)
	_comprueba("no atacan a traves de una pared (%d de %d)" % [tapados, lanzan], tapados <= lanzan / 50)


## Lo que cuesta dibujar solo el pueblo: en cada barrio, las casillas desde las que mas se ve y otras al azar, en ocho direcciones y en las dos formas de pantalla
func _coste() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for n in juego.get_children():
		if n is CanvasLayer:
			n.visible = false
	for b: Bot in juego.bots:
		b.visible = false
		b.pelea = false
	j.visible = false
	var ojo := Camera3D.new()
	ojo.near = 0.08
	ojo.far = j.camara.lente.far
	juego.add_child(ojo)
	ojo.current = true
	var v := get_viewport().get_visible_rect().size
	ojo.fov = CamaraTercera.CAMPO_ALTO if v.x < v.y else CamaraTercera.CAMPO
	var tris := e._trozos.map(func(m: MeshInstance3D) -> int: return m.mesh.surface_get_array_index_len(0) / 3)
	seed(6)
	RenderingServer.render_loop_enabled = true
	for b: String in VillaDatos.BARRIOS:
		if OS.get_environment("BARRIO") not in ["", b]:
			continue
		var sitios: Array[Vector3] = []
		for piso in 2:      # a la altura normal y con alguien por el aire, que la camara sube y ve por encima
			var lista := []
			for z in VillaVistas.FONDO:
				for x in VillaVistas.ANCHO:
					var p := Vector3(VillaDatos.SUELO[0] + (x + 0.5) * VillaVistas.LADO, 0.0, VillaDatos.SUELO[1] + (z + 0.5) * VillaVistas.LADO)
					if Escenario.barrio(p) != b or not e.libre(p, 0.3):
						continue
					var k := e._ve_desde(p, piso)
					var suma := 0
					for i in tris.size():
						suma += tris[i] * ((e._ve[k + (i >> 3)] >> (i & 7)) & 1)
					lista.append([suma, p + Vector3.UP * (4.2 if piso else 1.9)])
			lista.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
			for q: Array in lista.slice(0, 5):
				sitios.append(q[1])
		for k in 6:
			sitios.append(_al_azar(b) + Vector3.UP * 1.9)
		var tri := 0
		var dib := 0
		var donde := ""
		var donde_d := ""
		var suma_t := 0.0
		for p in sitios:
			for k in 8:
				ojo.position = p
				ojo.rotation = Vector3(-0.3 if p.y > 3.0 else -0.12, k * TAU / 8.0, 0.0)
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var t := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
				var d := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				suma_t += t
				if t > tri:
					tri = t
					donde = "%s a %d grados" % [p, k * 45]
				if d > dib:
					dib = d
					donde_d = "%s a %d grados" % [p, k * 45]
		_comprueba("%s cuesta como mucho %d triangulos (%s) y %d dibujos (%s); de media, %d en %d vistas" % [b, tri, donde, dib, donde_d, suma_t / (8 * sitios.size()), 8 * sitios.size()], tri <= TOPE_TRI and dib <= TOPE_DIB)
	RenderingServer.render_loop_enabled = false
	print("-- texturas en la tarjeta: %d MB; mallas: %d MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])
