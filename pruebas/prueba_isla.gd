extends "res://pruebas/base_prueba.gd"
## Una isla hecha con el generador: ISLA=<id> pruebas/seco.sh isla. Que cargue, que del muelle se llegue andando a cada lugar, que nadie acabe en el agua, que nada
## de lo que se ve se atraviese ni haya choques que no se ven, que la camara no se meta en nada y que se pueda pelear.
## PARTES=carga,lugares,orilla,paredes,camara,romper,pelea,coste,olas,fotos elige algunas. PELEA=<segundos>

const ENTRA := 0.06            ## metros que se admite que el cuerpo se meta en una pared al empujar
const TOPE_TRI := 66000
const TOPE_DIB := 100
const TOPE_CHOQUES := {"yunque": 200}      ## los demas, 160: sus canales, sus camas de moldes y su mina no caben
var id := OS.get_environment("ISLA") if OS.get_environment("ISLA") != "" else "socaire"
var e: Escenario
var d: IslaDatos
var j: Jugador
var ficha := {}
var plano := {}                ## lo que escribe junta.py para las pruebas: lugares, contorno y vistas


func _toca_hacer(que: String) -> bool:
	var solo := OS.get_environment("PARTES")
	return solo == "" or que in solo.split(",")


func _corre() -> void:
	_con_marines()
	_comprueba("%s esta entre las islas hechas" % id, Islas.hecha(id))
	ficha = Islas.ficha(id)
	plano = JSON.parse_string(FileAccess.get_file_as_string("res://pruebas/isla_%s.json" % id))
	var antes := Time.get_ticks_msec()
	juego.escenario = Escenario.new(id)
	juego.add_child(juego.escenario)
	var vivo := "res://islas/%s/vivo.gd" % id      # lo que se mueve en ella, como en principal.pon_isla
	if ResourceLoader.exists(vivo):
		juego.add_child(load(vivo).new())
	juego.ambiente.sky.sky_material = Escenario.cielo()
	juego.sol.rotation_degrees.x = Escenario.sol()
	juego._plano.visible = false
	juego.minimapa.visible = true
	juego.minimapa.pon_isla(juego.escenario.datos)
	e = Escenario.actual
	d = e.datos
	j = juego.jugador
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	print("-- cargada en %d ms" % (Time.get_ticks_msec() - antes))
	j.global_position = ficha["muelle"]
	j.reset_physics_interpolation()
	await _espera(4)
	if _toca_hacer("carga"):
		_carga()
	if _toca_hacer("lugares"):
		await _lugares()
	if _toca_hacer("orilla"):
		await _orilla()
	if _toca_hacer("paredes"):
		await _paredes()
	if _toca_hacer("camara"):
		await _camara()
	if _toca_hacer("romper"):
		await _romper()
	if _toca_hacer("abre"):
		await _abre()
	if _toca_hacer("pelea"):
		await _pelea()
	if _toca_hacer("coste"):
		await _coste()
	if _toca_hacer("olas"):
		await _olas()
	if _toca_hacer("fotos"):
		await _fotos()


func _al_azar(hueco := 0.4) -> Vector3:
	for k in 6000:
		var p := Vector3(randf_range(d.suelo.position.x, d.suelo.end.x), 0.0, randf_range(d.suelo.position.y, d.suelo.end.y))
		if e.libre(p, hueco) and not e._ruta.is_point_solid(e._celda(p)):
			return p
	return ficha["muelle"]


## Metros hasta el agua: positivos en tierra (o en una pasarela), negativos en el mar
func _a_la_orilla(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var mejor := -INF
	for c: Array in plano["contorno"]:
		var pol := PackedVector2Array(c.map(func(v: Array) -> Vector2: return Vector2(v[0], v[1])))
		var lejos := INF
		for i in pol.size():
			lejos = minf(lejos, q.distance_to(Geometry2D.get_closest_point_to_segment(q, pol[i], pol[(i + 1) % pol.size()])))
		mejor = maxf(mejor, lejos if Geometry2D.is_point_in_polygon(q, pol) else -lejos)
	for t: Array in plano["pasarelas"]:
		var a := Vector2(t[0][0], t[0][1])
		var b := Vector2(t[1][0], t[1][1])
		var u := (b - a).normalized()
		mejor = maxf(mejor, minf(t[2] * 0.5 - absf((q - a).cross(u)), minf((q - a).dot(u), (b - q).dot(u))))
	return mejor


## Con todo roto sigue sin pisarse el mar. Romper algo abre su sitio, y el hueco que cerrara, para andar por ahi: nunca el agua, y nunca un sitio al que no se llegue
func _abre() -> void:
	var x := e.destrozos
	var w := e._celdas.x
	for o in x._choques.size():
		x.rompe(o, Vector3.FORWARD, 0.3)
	for k in 4000:
		await get_tree().physics_frame
		if x._por_mirar.is_empty() and x._por_quitar.is_empty():
			break
	# por donde se puede ir desde el muelle, de celda en celda
	var llega := PackedByteArray()
	llega.resize(w * e._celdas.y)
	var m := e._celda(ficha["muelle"])
	var cola := PackedInt32Array([m.y * w + m.x])
	llega[cola[0]] = 1
	var k := 0
	while k < cola.size():
		for q in e.vecinas(cola[k]):
			if llega[q] == 0 and not e._ruta.is_point_solid(Vector2i(q % w, q / w)):
				llega[q] = 1
				cola.append(q)
		k += 1
	var agua := {}
	var sueltas := 0
	for o: int in x._abiertas:
		for c: int in x._abiertas[o]:
			sueltas += int(llega[c] == 0)
			var p := e._ruta.get_point_position(Vector2i(c % w, c / w))
			if _a_la_orilla(Vector3(p.x, 0.0, p.y)) < 0.0:
				agua[o] = agua.get(o, 0) + 1
	# y donde el juego cree que cabe alguien, sin ser de los caminos
	var fuera := 0
	var ejemplo := Vector3.ZERO
	for c in e._dentro.size():
		if e._dentro[c] == 1 and e._dentro0[c] == 0:
			var q := e._ruta.get_point_position(Vector2i(c % w, c / w))
			var p := Vector3(q.x, 0.0, q.y)
			if e.libre(p, j.radio * 0.8) and _a_la_orilla(p) < -0.3:
				fuera += 1
				ejemplo = p
	_comprueba("con todo roto (%d cosas) no se abre camino por el mar (%s) ni a donde no se llega (%d)" % [x.rotos.size(), agua, sueltas], agua.is_empty() and sueltas == 0)
	_comprueba("ni cabe nadie en el agua: %d sitios %s" % [fuera, ejemplo if fuera else ""], fuera == 0)
	x.limpia()
	await _espera(4)


func _carga() -> void:
	var faltan := 0
	for m in e._trozos:
		faltan += int(m == null or m.mesh == null)
	_comprueba("sus %d trozos de malla estan" % e._trozos.size(), faltan == 0 and e._trozos.size() > 3)
	_comprueba("es una isla: sin campo alrededor, con mar y con su nivel (%.2f m)" % d.nivel_del_mar, d.fuera.is_empty() and d.mar.size() == 4 and d.nivel_del_mar > -0.6)
	var tope: int = TOPE_CHOQUES.get(id, 160)
	_comprueba("como mucho %d choques (%d cajas y %d cilindros)" % [tope, d.cajas.size(), d.cilindros.size()], d.cajas.size() + d.cilindros.size() <= tope)
	var muelle: Vector3 = ficha["muelle"]
	_comprueba("en el muelle cabe alguien", e.libre(muelle, 0.6))
	var mar := muelle + Vector3(sin(ficha["mira"]), 0.0, cos(ficha["mira"])) * 6.0
	_comprueba("y hacia donde mira hay agua (%.1f m)" % _a_la_orilla(mar), _a_la_orilla(mar) < -2.0)
	var t := 0
	for m in e._trozos:
		t += m.mesh.surface_get_array_index_len(0) / 3
	_comprueba("la isla entera son %d triangulos (tope 60000)" % t, t <= 60000)
	var mat := e._mat_suelo(d.primer_barrio())
	_comprueba("el suelo tiene sus texturas y la arena mojada", mat.get_shader_parameter("suelo_b") != null and mat.get_shader_parameter("mojada") == 1.0)


const PASEO := 170          ## segundos que se le dan para llegar a un sitio: la espiral de Luna Nacar son 550 m andando

## Del muelle a cada sitio con nombre, siguiendo los caminos y andando de verdad
func _lugares() -> void:
	RenderingServer.render_loop_enabled = false
	for n: String in plano["lugares"]:
		var fin := Vector3(plano["lugares"][n][0], 0.0, plano["lugares"][n][1])
		j.global_position = ficha["muelle"]
		j.velocity = Vector3.ZERO
		j.reset_physics_interpolation()
		var pasos := 0
		var anda := 0.0
		var ultimo := j.global_position
		while j.global_position.distance_to(fin) > 1.2 and pasos < 60 * PASEO:
			var v := (e.camino(j.global_position, fin) - j.global_position).rotated(Vector3.UP, -j.camara.guinada)
			j.entrada.vector = Vector2(v.x, v.z).normalized()
			await get_tree().physics_frame
			anda += j.global_position.distance_to(ultimo)
			ultimo = j.global_position
			pasos += 1
		j.entrada.vector = Vector2.ZERO
		_comprueba("del muelle a %s se llega andando: %.0f m en %.0f s" % [n, anda, pasos / 60.0], j.global_position.distance_to(fin) <= 1.2)


## Un punto del agua a dos metros de ese, por donde menos tierra queda
func _agua_cerca(p: Vector3) -> Vector3:
	var mejor := p
	var menos := INF
	for k in 16:
		var c := p + Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0)) * 2.0
		if _a_la_orilla(c) < menos:
			menos = _a_la_orilla(c)
			mejor = c
	return mejor


## Toda la orilla: se corre contra ella, y a un bot se le empuja al agua
func _orilla() -> void:
	seed(12)
	var peor := INF
	var donde := Vector3.ZERO
	var fuera := 0
	var veces := 0
	var sitios: Array[Vector3] = []
	for c: Array in d.cajas:
		if absf(c[5] - 0.9) < 0.001 and absf(c[3] - 0.35) < 0.001:
			var n_s := maxi(3, roundi(c[2] * 0.7))      # una caja larga (el borde de La Sirga) se prueba cada tres metros
			for i_s in n_s:
				var s := lerpf(-0.6 if n_s == 3 else -0.9, 0.6 if n_s == 3 else 0.9, i_s / float(n_s - 1))
				var u := Vector3(cos(c[4]), 0.0, -sin(c[4]))
				var n := Vector3(sin(c[4]), 0.0, cos(c[4]))
				for lado: float in [1.0, -1.0]:
					var p: Vector3 = Vector3(c[0], 0.0, c[1]) + u * c[2] * s + n * lado * 1.0
					if e.libre(p, 0.4):
						sitios.append(p)
						break
	for p in sitios:
		var va := (_agua_cerca(p) - p).normalized()
		j.global_position = p
		j.velocity = Vector3.ZERO
		j.reset_physics_interpolation()
		veces += 1
		for k in 24:
			var v := va.rotated(Vector3.UP, -j.camara.guinada + sin(k * 0.25) * 0.7)
			j.entrada.vector = Vector2(v.x, v.z).normalized() * 1.5
			j.camara._sin_tocar = 0.0
			await get_tree().physics_frame
		var falta := _a_la_orilla(j.global_position)
		if falta < peor:
			peor = falta
			donde = j.global_position
		fuera += int(not e.libre(j.global_position, 0.0))
	j.entrada.vector = Vector2.ZERO
	_comprueba("%d carreras contra la orilla: lo mas cerca del agua que se llega es a %.2f m, en %s, y nadie sale (%d)" % [veces, peor, donde, fuera], veces > 60 and peor > 0.2 and fuera == 0)
	# lo mismo a toda velocidad, la que se alcanza con el nivel: diez veces mas, cogiendo carrera desde dentro
	var antes := j.velocidad
	j.velocidad = 10.0
	var pasan := 0
	var cuales := []
	var punta := 0.0
	veces = 0
	for i in range(0, sitios.size(), 3):
		var hacia := (sitios[i] - e.sitio_libre(sitios[i] + (sitios[i] - _agua_cerca(sitios[i])).normalized() * 9.0, 0.5))
		if hacia.length() < 4.0:
			continue
		j.global_position = sitios[i] - hacia
		j.velocity = Vector3.ZERO
		j.reset_physics_interpolation()
		veces += 1
		for k in 45:
			var v := hacia.normalized().rotated(Vector3.UP, -j.camara.guinada)
			j.entrada.vector = Vector2(v.x, v.z) * 1.6
			j.camara._sin_tocar = 0.0
			await get_tree().physics_frame
			punta = maxf(punta, Vector2(j.velocity.x, j.velocity.z).length())
		var pasa := not e.libre(j.global_position, 0.0) or _a_la_orilla(j.global_position) < 0.2
		pasan += int(pasa)
		if pasa and cuales.size() < 5:
			cuales.append("de (%.1f, %.1f) a (%.2f, %.2f), %s, a %.2f de la orilla" % [(sitios[i] - hacia).x, (sitios[i] - hacia).z, j.global_position.x, j.global_position.z, "libre" if e.libre(j.global_position, 0.0) else "sin sitio", _a_la_orilla(j.global_position)])
	j.velocidad = antes
	j.entrada.vector = Vector2.ZERO
	_comprueba("y a toda velocidad (hasta %.0f m/s, %d carreras) tampoco pasa (%d) %s" % [punta, veces, pasan, cuales], veces > 10 and pasan == 0)
	# empujado al agua, vuelve a tierra
	j.global_position = ficha["muelle"]
	juego._bot("", sitios[0])
	var b: Bot = juego.bots[-1]
	b.pelea = false
	await _espera(4)
	var mojados := 0
	var quienes := []
	var lejos := 0.0
	for i in sitios.size():
		var p := sitios[i]
		var q := p
		var menos := INF
		for k in 16:
			var c := p + Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0)) * randf_range(2.5, 9.0)
			if _a_la_orilla(c) < menos:
				menos = _a_la_orilla(c)
				q = c
		if menos > -0.5:
			continue
		b.global_position = q
		b.velocity = (q - p).normalized() * 9.0
		for k in 3:
			await get_tree().physics_frame
		var seco := e.libre(b.global_position, b.radio * 0.8) and _a_la_orilla(b.global_position) > 0.2
		mojados += int(not seco)
		if not seco and quienes.size() < 5:
			quienes.append("de (%.1f, %.1f) a (%.2f, %.2f), %s, a %.2f de la orilla" % [q.x, q.z, b.global_position.x, b.global_position.z, "libre" if e.libre(b.global_position, b.radio * 0.8) else "sin sitio", _a_la_orilla(b.global_position)])
		lejos = maxf(lejos, b.global_position.distance_to(q))
	_comprueba("empujado al agua por %d sitios, vuelve a tierra (%d veces no; a %.1f m como mucho) %s" % [sitios.size(), mojados, lejos, quienes], mojados == 0)
	juego.bots.erase(b)
	b.queue_free()


## Metros hasta el choque mas cercano, negativos dentro. No usa la cuadricula del juego. Lo que este roto no cuenta: por ahi se pasa
func _hondo(p: Vector3) -> float:
	var peor := 6.0
	for i in d.cajas.size():
		var c: Array = d.cajas[i]
		if e._formas[i].disabled or absf(c[0] - p.x) > 9.0 + c[2] + c[3] or absf(c[1] - p.z) > 9.0 + c[2] + c[3]:      # lo que se ha roto ya no choca
			continue
		var q := (Vector3(p.x - c[0], 0.0, p.z - c[1])).rotated(Vector3.UP, -c[4])
		var f := Vector2(absf(q.x) - c[2], absf(q.z) - c[3])
		peor = minf(peor, f.max(Vector2.ZERO).length() + minf(maxf(f.x, f.y), 0.0))
	for i in d.cilindros.size():
		var c: Array = d.cilindros[i]
		if not e._formas[d.cajas.size() + i].disabled:
			peor = minf(peor, Vector2(p.x - c[0], p.z - c[1]).length() - c[2])
	return peor


## Lo que se ve, choca: rayos contra la malla de verdad a la altura de las rodillas y del pecho, comparados con los choques, y carreras contra las paredes
func _paredes() -> void:
	seed(8)
	var peor := 0.0
	var donde := Vector3.ZERO
	var fuera := 0
	for i in 120:
		var p := Vector3.ZERO
		for k in 80:
			p = _al_azar(0.45)
			if not e.libre(p, 1.6) and _a_la_orilla(p) > 3.0:
				break
		j.global_position = p
		j.velocity = Vector3.ZERO
		j.reset_physics_interpolation()
		j.camara.guinada = randf_range(-PI, PI)
		for k in 40:
			j.entrada.vector = Vector2(0.0, -1.5).rotated(sin(k * 0.12) * 1.2)
			j.camara._sin_tocar = 0.0
			await get_tree().physics_frame
			var h := _hondo(j.global_position) - 0.32
			if h < peor:
				peor = h
				donde = j.global_position
			fuera += int(not e.libre(j.global_position, 0.0) or absf(j.global_position.y) > 0.05)
	j.entrada.vector = Vector2.ZERO
	_comprueba("120 carreras contra casas, arboles y muebles: el cuerpo se mete %.3f m como mucho, en %s, y no sale (%d)" % [-peor, donde, fuera], -peor < ENTRA and fuera == 0)
	# malla frente a choques
	var mallas := []
	for i in e._trozos.size():
		var n: String = d.trozos[i]
		if not n.ends_with("_suelo") and not n.ends_with("_agua") and not n.contains("_movil"):
			mallas.append([e._trozos[i].mesh.generate_triangle_mesh(), e._trozos[i].position, (e._trozos[i].mesh as Mesh).get_aabb().grow(0.1)])
	var atraviesa := {}
	var invisible := {}
	var n_rayos := 0
	for i in 2600:
		var a := _al_azar(0.40)
		var g := randf_range(0.0, TAU)
		var va := Vector3(sin(g), 0.0, cos(g))
		var y: float = [0.62, 1.1][i % 2]
		var o := a + Vector3.UP * y
		var ve := _ve(mallas, o, va)
		# los choques empiezan en el suelo: se miran a media pierna, que los de la orilla solo tienen 0,9 m
		o.y = 0.5
		var c := e.corta(o, o + va * 3.0, 0.0)
		var choca: float = 3.0 if c.is_empty() else (c["punto"] as Vector3).distance_to(o)
		n_rayos += 1
		if ve < 2.4 and choca > ve + 0.55:
			atraviesa[Vector2i((o + va * ve).x, (o + va * ve).z)] = "%s a %.1f m de alto" % [o + va * ve, y]
		if choca < 2.4 and ve > choca + 0.75 and _a_la_orilla(o + va * choca) > 3.2 and [0.3, 0.8, 1.4].all(func(h: float) -> bool: return _ve(mallas, a + Vector3.UP * h, va) > choca + 0.75) and _de_lleno(mallas, o, va, choca):
			invisible[Vector2i((o + va * choca).x, (o + va * choca).z)] = "%s" % (o + va * choca)
	_comprueba("lo que se ve no se atraviesa (%d rayos, %d sitios) %s" % [n_rayos, atraviesa.size(), atraviesa.values().slice(0, 8)], atraviesa.size() <= 3)
	_comprueba("no hay choques que no se vean (%d sitios) %s" % [invisible.size(), invisible.values().slice(0, 8)], invisible.size() <= 3)


## Que a los dos lados tambien se choque sin ver nada: si no, el rayo solo ha rozado una esquina
func _de_lleno(mallas: Array, o: Vector3, va: Vector3, choca: float) -> bool:
	for s: float in [-0.25, 0.25]:
		var p := o + va.cross(Vector3.UP) * s
		var c := e.corta(p, p + va * 3.0, 0.0)
		if c.is_empty() or absf((c["punto"] as Vector3).distance_to(p) - choca) > 0.5 or _ve(mallas, p, va) < choca + 0.75:
			return false
	return true


## A que distancia se ve algo desde `o` hacia `va`; 3 si no hay nada
func _ve(mallas: Array, o: Vector3, va: Vector3) -> float:
	var ve := 3.0
	for m: Array in mallas:
		var caja: AABB = m[2]
		if not caja.intersects_segment(o - m[1], o - m[1] + va * 3.0):
			continue
		var q: Dictionary = (m[0] as TriangleMesh).intersect_segment(o - m[1], o - m[1] + va * 3.0)
		if not q.is_empty():
			ve = minf(ve, (q["position"] + m[1] - o).length())
	return ve


func _camara() -> void:
	seed(21)
	var c := j.camara
	c.set_process(false)
	j.set_physics_process(false)
	var dentro := 0
	var tapada := 0
	var cerca := INF
	var agua := 0
	for i in 500:
		var p := _al_azar(0.36)
		j.global_position = p
		for k in 2:
			await get_tree().physics_frame
		c.guinada = randf_range(-PI, PI)
		c.cabeceo = randf_range(CamaraTercera.CABECEO_MIN, CamaraTercera.CABECEO_MAX)
		c.distancia = randf_range(2.0, 8.0)
		c._foco = p + Vector3.UP * CamaraTercera.ALTURA
		c._tope = 99.0
		c._actualiza(0.016)
		var pecho := p + Vector3.UP * 1.2
		var ojo := c.lente.global_position - c.lente.global_basis.z * c.lente.near
		dentro += int(_hondo(ojo) < -0.02 and ojo.y < _alto_en(ojo) and ojo.distance_to(pecho) > 1.0)
		var pega := e.corta(ojo, pecho, 0.02)
		if not pega.is_empty() and (pega["punto"] as Vector3).distance_to(pecho) > CamaraTercera.ESPALDA + 0.3:
			tapada += 1
			print("-- no se ve al jugador en %s desde %s: tapa algo en %s" % [p, ojo, pega["punto"]])
		cerca = minf(cerca, c.lente.global_position.distance_to(pecho) / minf(c.distancia, CamaraTercera.DISTANCIA))
		agua += int(c.lente.global_position.y < 0.05)
	j.set_physics_process(true)
	c.set_process(true)
	_comprueba("camara en 500 sitios: %d veces desde dentro de algo, %d sin ver al jugador, %d por debajo del suelo, y no se acerca a menos del %.0f %% de lo normal" % [dentro, tapada, agua, cerca * 100.0], dentro < 10 and tapada <= 1 and agua == 0 and cerca > 0.6)


## Lo que se rompe: de cada clase, uno. Se rompe, se puede pisar donde estaba y recompuesto queda como al principio. Y los golpes al suelo, a cada lado de la orilla
func _romper() -> void:
	var des := e.destrozos
	var vistos := {}
	var mal := []
	for o in d.cuantos:
		var n := des.nombre(o)
		if n in vistos or not des.entero(o):
			continue
		vistos[n] = o
		des.rompe(o, Vector3(1.0, 0.0, 0.3), 2.0)
	await _espera(30 if des.derrumbes == null else 70)      # una casa entera tiembla antes de ceder
	for n: String in vistos:
		if des.entero(vistos[n]):
			mal.append(n)
		for i in des._choques[vistos[n]]:
			if not e._formas[i].disabled:
				mal.append(n + " (choque)")
	des.limpia()
	await _espera(3)
	var faltan: int = e._formas.filter(func(f: CollisionShape3D) -> bool: return f.disabled).size() - (des.derrumbes.guardados() if des.derrumbes else 0)
	_comprueba("se rompen %d clases de cosas (%s) y vuelven enteras (%d choques sin volver) %s" % [vistos.size(), ", ".join(vistos.keys()), faltan, mal], vistos.size() > 0 and mal.is_empty() and faltan == 0)


## La espuma y el agua se mueven: fotos de la misma orilla cada segundo y pico
func _olas() -> void:
	if DisplayServer.get_name() == "headless" or not plano["vistas"].has("playa"):
		return
	_sin_nadie(true)
	var ojo := Camera3D.new()
	juego.add_child(ojo)
	ojo.current = true
	var v: Array = plano["vistas"]["playa"]
	ojo.position = Vector3(v[0][0], v[0][1], v[0][2])
	ojo.look_at(Vector3(v[1][0], v[1][1], v[1][2]))
	ojo.fov = v[2]
	var antes: Image = null
	var menos := INF
	for k in 4:
		RenderingServer.render_loop_enabled = true      # el reloj de los sombreadores solo corre mientras se dibuja
		await _espera(3 if k == 0 else 80)
		await _foto("olas_%d" % k)
		var im := get_viewport().get_texture().get_image()
		im.resize(96, 96, Image.INTERPOLATE_BILINEAR)
		if antes:
			var suma := 0.0
			for y in 96:
				for x in 96:
					var a := im.get_pixel(x, y)
					var b := antes.get_pixel(x, y)
					suma += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
			menos = minf(menos, suma / 96.0 / 96.0 / 3.0)
		antes = im
	_comprueba("la orilla se mueve (%.4f de cambio medio)" % menos, menos > 0.0015)
	ojo.queue_free()
	j.camara.lente.current = true
	_sin_nadie(false)


## Lo que mide de alto el choque en el que cae ese punto
func _alto_en(p: Vector3) -> float:
	var alto := 0.0
	for c: Array in d.cajas:
		var q := (Vector3(p.x - c[0], 0.0, p.z - c[1])).rotated(Vector3.UP, -c[4])
		if absf(q.x) < c[2] and absf(q.z) < c[3]:
			alto = maxf(alto, c[5])
	for c: Array in d.cilindros:
		if Vector2(p.x - c[0], p.z - c[1]).length() < c[2]:
			alto = maxf(alto, c[3])
	return alto


## Tres marines contra el jugador, que se pasea por los lugares de la isla
func _pelea() -> void:
	var segundos := int(OS.get_environment("PELEA")) if OS.get_environment("PELEA") != "" else 100
	seed(int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5)
	var metas := []
	for n: String in plano["lugares"]:
		metas.append(Vector3(plano["lugares"][n][0], 0.0, plano["lugares"][n][1]))
	j.global_position = metas[1 % metas.size()]
	j.reset_physics_interpolation()
	await juego._salen_los_bots()
	for b: Bot in juego.bots:
		b.pelea = true
		b.global_position = e.sitio_libre(j.global_position + Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0)), 0.5)
	var va := 0
	var quieto := {}
	var sitio := {}
	var peor := 0.0
	var quien := ""
	var dentro := 0
	var mojado := 0
	var donde := []      ## quien se mete donde no debe, y que hacia
	var recorre := 0.0
	var ultimo := j.global_position
	var golpes := 0
	for k in segundos * 60:
		if j.global_position.distance_to(metas[va]) < 2.0:
			va = (va + 1) % metas.size()
		if k % 240 < 150 and j.puede_actuar():
			var h := e.camino(j.global_position, metas[va]) - j.global_position
			var v := h.rotated(Vector3.UP, -j.camara.guinada)
			j.entrada.vector = Vector2(v.x, v.z).normalized()
			j.camara.guinada = lerp_angle(j.camara.guinada, atan2(-h.x, -h.z), 0.05)
		else:
			j.entrada.vector = Vector2.ZERO
		golpes += int(j.vida < 60.0)
		j.vida = maxf(j.vida, 60.0)
		await get_tree().physics_frame
		recorre += j.global_position.distance_to(ultimo)
		ultimo = j.global_position
		mojado += int(not e.libre(j.global_position, 0.1))
		for b: Bot in juego.bots:
			var p := b.global_position
			if not b.en_pie():
				quieto[b] = 0.0
				continue
			var mal := _hondo(p) < 0.1 and not b.preso
			var agua := not e.libre(p, 0.1) and not b.preso
			dentro += int(mal)
			mojado += int(agua)
			if (mal or agua) and donde.size() < 6:
				donde.append("%s en (%.2f, %.2f, %.2f) a %.2f, %s, %s" % [b.rotulo(), p.x, p.y, p.z, _hondo(p), b._usa.id if b._usa != null else "sin habilidad", "aturdido" if not b.puede_actuar() else "suelto"])
			var quiere := b.entrada.vector.length() > 0.5 and b.puede_actuar() and b.freno() > 0.5 and (b._usa == null or b._usa.paso() > 0.5)
			if not quiere or p.distance_to(sitio.get(b, Vector3.INF)) > 0.5:
				sitio[b] = p
				quieto[b] = 0.0
			quieto[b] = quieto.get(b, 0.0) + 1.0 / 60.0
			if quieto[b] > peor:
				peor = quieto[b]
				quien = "%s en (%.1f, %.1f)" % [b.rotulo(), p.x, p.z]
	_comprueba("%d s de pelea con %d marines: el jugador anda %.0f m" % [segundos, juego.bots.size(), recorre], juego.bots.size() >= 3 and recorre > segundos)
	_comprueba("ninguno pasa mas de 3 s atascado (el peor, %.1f s: %s)" % [peor, quien], peor <= 3.0)
	_comprueba("nadie se queda dentro de una pared ni en el agua (%d, %d) %s" % [dentro, mojado, donde], dentro == 0 and mojado == 0)
	for b: Bot in juego.bots:
		b.queue_free()
	juego.bots.clear()


func _sin_nadie(si: bool) -> void:
	for n in juego.get_children():
		if n is CanvasLayer:
			n.visible = not si
	j.visible = not si


## Lo que cuesta dibujar solo la isla, desde las casillas desde las que mas se ve
func _coste() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_sin_nadie(true)
	var ojo := Camera3D.new()
	ojo.near = 0.08
	ojo.far = j.camara.lente.far
	juego.add_child(ojo)
	ojo.current = true
	var v := get_viewport().get_visible_rect().size
	ojo.fov = CamaraTercera.CAMPO_ALTO if v.x < v.y else CamaraTercera.CAMPO
	var tris := e._trozos.map(func(m: MeshInstance3D) -> int: return m.mesh.surface_get_array_index_len(0) / 3)
	RenderingServer.render_loop_enabled = true
	var sitios: Array[Vector3] = []
	for piso in 2:
		var lista := []
		for z in d.fondo:
			for x in d.ancho:
				var p := Vector3(d.suelo.position.x + (x + 0.5) * d.lado, 0.0, d.suelo.position.y + (z + 0.5) * d.lado)
				if not e.libre(p, 0.3):
					continue
				var k := e._ve_desde(p, piso)
				var suma := 0
				for i in tris.size():
					suma += tris[i] * ((e._ve[k + (i >> 3)] >> (i & 7)) & 1)
				lista.append([suma, p + Vector3.UP * (4.2 if piso else 1.9)])
		lista.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
		for q: Array in lista.slice(0, 5):
			sitios.append(q[1])
	var tri := 0
	var dib := 0
	var donde := ""
	for p in sitios:
		for k in 8:
			ojo.position = p
			ojo.rotation = Vector3(-0.3 if p.y > 3.0 else -0.12, k * TAU / 8.0, 0.0)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var t := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			if t > tri:
				tri = t
				donde = "%s a %d grados" % [p, k * 45]
			dib = maxi(dib, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	RenderingServer.render_loop_enabled = false
	_comprueba("en la peor vista, %d triangulos (%s) y %d dibujos" % [tri, donde, dib], tri <= TOPE_TRI and dib <= TOPE_DIB)
	print("-- texturas en la tarjeta: %d MB; mallas: %d MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])
	ojo.queue_free()
	j.camara.lente.current = true
	_sin_nadie(false)


## Lo que ve quien juega en cada lugar, y las VISTAS del modulo de la isla. VISTA=<nombre,nombre> solo esas
func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var solo := OS.get_environment("VISTA")
	for n: String in plano["lugares"]:
		if solo != "" and not n in solo.split(","):
			continue
		var p := Vector3(plano["lugares"][n][0], 0.0, plano["lugares"][n][1])
		j.global_position = p
		j.velocity = Vector3.ZERO
		j.reset_physics_interpolation()
		var mira: Vector3 = Vector3(plano["miran"][n][0], 0.0, plano["miran"][n][1]) - p if plano["miran"].has(n) else -p
		j.camara.guinada = atan2(-mira.x, -mira.z)
		j.camara.cabeceo = 0.16
		await _espera(20)
		await _foto("juega_" + n)
	_sin_nadie(true)
	e.mirilla.clear()      # si la del jugador se quedo metida en una pared, las vistas dibujarian lo que se ve desde alli
	var ojo := Camera3D.new()
	ojo.near = 0.08
	ojo.far = j.camara.lente.far
	juego.add_child(ojo)
	ojo.current = true
	for n: String in plano["vistas"]:
		if solo != "" and not n in solo.split(","):
			continue
		var v: Array = plano["vistas"][n]
		ojo.position = Vector3(v[0][0], v[0][1], v[0][2])
		ojo.look_at(Vector3(v[1][0], v[1][1], v[1][2]))
		ojo.fov = v[2]
		j.global_position = Vector3(v[0][0], 0.0, v[0][2])
		await _espera(3)
		await _foto("vista_" + n)
	ojo.queue_free()
	j.camara.lente.current = true
	_sin_nadie(false)
