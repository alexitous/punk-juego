class_name ZarzaBoca
extends Node3D
## La planta de Fauces: el suelo se agrieta, asoman los dientes, sale con la boca abierta y se cierra de golpe sobre lo que haya.
## Si atrapa a alguien lo mastica, se echa atras y lo escupe lejos de quien la planto. Suelta a todos pase lo que pase.

const RADIO := 1.9
const AVISA := 0.55              ## segundos de temblor y grietas
const SALE := 0.13               ## lo que tarda en asomar entera
const CIERRA := 0.08             ## y la boca en cerrarse
const MUERDE := AVISA + SALE + CIERRA
const MASTICA := 0.9
const DANO := 34.0
const ESCUPE := 8.0
const LEJOS := 6.0               ## metros a los que lo escupe...
const LADEA := 38.0              ## ...y grados a un lado: recto lo taparia la propia planta
const CABEN := 2                 ## en la boca; a los demas los hiere y los aparta
const QUEDA := 0.45              ## segundos que aguanta despues
const MUERE := 0.95
const TALLO := 1.12              ## metros hasta las valvas...
const VALVA := 1.86              ## ...y lo que miden; con los dientes llega a 3,2
const ABIERTA := 64.0            ## grados de cada valva
const LLENA := 9.0               ## con alguien dentro no cierra del todo
const ASOMA := 0.18              ## segundos antes de salir en que ya choca con otros ataques

static var _valva: ArrayMesh
static var _tronco: ArrayMesh
static var _raigones: ArrayMesh

var quien: Luchador
var hacia := Vector3.BACK        ## hacia donde escupe
var presas: Array[Luchador] = []
var parada := false              ## una barrera no la deja salir
var mordidos := 0

var _t := 0.0
var _escupe_t := -1.0            ## cuando escupe
var _acaba_t := INF              ## cuando empieza a marchitarse
var _hecho := {}
var _angulo := ABIERTA
var _cabeza := Node3D.new()
var _valvas: Array[ZarzaPlanta] = []
var _tallo: ZarzaPlanta
var _raices: ZarzaPlanta
var _suelo: ZarzaSuelo
var _ficha: Choque.Ataque


## Media boca: concha con el hueco hacia +Z, la bisagra en el eje X y dientes de espina que se cruzan con los de enfrente
static func valva() -> ArrayMesh:
	if _valva != null:
		return _valva
	var m := ZarzaMalla.new(51)
	var filas := 9
	var columnas := 11
	var sitio := func(s: float, w: float) -> Vector3:
		var ancho := 1.02 * sqrt(maxf(0.0, 1.0 - pow((s - 0.42) / 0.62, 2.0)))
		var hondo := 0.60 * pow(sin(PI * (0.03 + 0.94 * s)), 0.75) * pow(maxf(0.0, 1.0 - w * w), 0.55)
		return Vector3(w * ancho, s * VALVA, -hondo)
	var normal := func(s: float, w: float) -> Vector3:
		var ds: Vector3 = sitio.call(minf(s + 0.02, 1.0), w) - sitio.call(maxf(s - 0.02, 0.0), w)
		var dw: Vector3 = sitio.call(s, minf(w + 0.02, 1.0)) - sitio.call(s, maxf(w - 0.02, -1.0))
		return dw.cross(ds).normalized()
	for dentro: bool in [false, true]:
		var fila := -1
		for i in filas:
			for k in columnas:
				var s := float(i) / (filas - 1)
				var w := lerpf(-1.0, 1.0, float(k) / (columnas - 1))
				var q: Vector3 = sitio.call(s, w)
				var n: Vector3 = normal.call(s, w)
				var canto := i == 0 or i == filas - 1 or k == 0 or k == columnas - 1
				var c: Color
				if dentro:
					c = ZarzaMalla.FLOR.darkened(0.42 * (1.0 - s)) if k % 2 == 0 else ZarzaMalla.FLOR.lerp(Color(1.0, 0.62, 0.70), 0.35 * s).darkened(0.30 * (1.0 - s))
				else:
					c = ZarzaMalla.HOJA.lerp(ZarzaMalla.TALLO, 0.85 - 0.75 * s) if k % 2 == 0 else ZarzaMalla.HOJA.lerp(ZarzaMalla.TALLO, 1.0 - 0.45 * s)
				if canto:
					var fuera := Vector3(q.x, q.y - 0.42 * VALVA, 0.0).normalized()
					n = (fuera + n * (0.7 if dentro else -0.7)).normalized()
					c = ZarzaMalla.HOJA if not dentro else ZarzaMalla.FLOR.darkened(0.25)
				elif dentro:
					q += n * 0.035
				else:
					q -= n * 0.055
					n = -n
				var v := m.punto(q, n, c)
				if fila < 0:
					fila = v
		for i in filas - 1:
			for k in columnas - 1:
				var a := fila + i * columnas + k
				var b := a + 1
				var c := a + columnas
				var d := c + 1
				if dentro:
					m.cara(a, c, d)
					m.cara(a, d, b)
				else:
					m.cara(a, d, c)
					m.cara(a, b, d)
	for q: Vector2 in [Vector2(0.16, -1), Vector2(0.32, -1), Vector2(0.48, -1), Vector2(0.64, -1), Vector2(0.79, -1), Vector2(0.92, -1), Vector2(1, -0.55), Vector2(1, 0.25),
			Vector2(0.97, 1), Vector2(0.86, 1), Vector2(0.72, 1), Vector2(0.56, 1), Vector2(0.40, 1), Vector2(0.24, 1)]:
		var o: Vector3 = sitio.call(q.x, q.y)
		var fuera := Vector3(o.x, o.y - 0.40 * VALVA, 0.0).normalized()
		m.espina(o - fuera * 0.05, fuera + Vector3.BACK * 0.50, 0.34 + 0.20 * q.x, Vector3.ZERO, 0.0, ZarzaMalla.ESPINA, 0.17, Vector3.BACK * 0.22)
	for q: Vector2 in [Vector2(0.30, 0.0), Vector2(0.52, -0.42), Vector2(0.52, 0.42), Vector2(0.74, 0.0), Vector2(0.26, -0.58), Vector2(0.26, 0.58)]:
		var n: Vector3 = normal.call(q.x, q.y)
		m.espina((sitio.call(q.x, q.y) as Vector3) - n * 0.03, -n + Vector3.UP * 0.35, 0.36, Vector3.ZERO, 0.0, ZarzaMalla.ESPINA, 0.21)
	for q: Vector2 in [Vector2(0.34, -0.34), Vector2(0.34, 0.34), Vector2(0.55, 0.0), Vector2(0.72, -0.40), Vector2(0.72, 0.40)]:
		var n: Vector3 = normal.call(q.x, q.y)
		var x := n.cross(Vector3.UP).normalized()
		m.torno(PackedVector2Array([Vector2(0.085, 0.0), Vector2(0.075, 0.045), Vector2(0.0, 0.075)]), Transform3D(Basis(x, n, x.cross(n)), (sitio.call(q.x, q.y) as Vector3) + n * 0.03), [ZarzaMalla.CENTRO], Vector3.ZERO, 0.0, 6)
	_valva = m.malla()
	return _valva


## Tallo grueso con hojas tumbadas en la base, el caliz y la lengua
static func tronco() -> ArrayMesh:
	if _tronco == null:
		var m := ZarzaMalla.new(52).recto(14, 0.27, 0.20, 11, 0.34, 8)
		for i in 6:
			var a := TAU * i / 6.0 + 0.5
			var d := Vector3(cos(a), 0.0, sin(a))
			m.hoja(d * 0.16, d + Vector3.UP * 0.75, 1.15, 0.52, 0.30, ZarzaMalla.HOJA if i % 2 == 0 else ZarzaMalla.HOJA.darkened(0.16), Vector3.ZERO, Vector3.UP, 0.62)
		m.torno(PackedVector2Array([Vector2(0.17, -0.16), Vector2(0.34, -0.04), Vector2(0.50, 0.12), Vector2(0.44, 0.14), Vector2(0.22, 0.04), Vector2(0.0, 0.0)]), Transform3D(), [ZarzaMalla.TALLO, ZarzaMalla.TALLO, ZarzaMalla.HOJA, ZarzaMalla.FLOR.darkened(0.4)], Vector3.ZERO, 1.0, 10)
		for i in 5:
			var a := TAU * i / 5.0
			var d := Vector3(cos(a), 0.0, sin(a))
			m.hoja(d * 0.24 + Vector3.DOWN * 0.08, d + Vector3.UP * 0.35, 0.62, 0.36, 1.0, ZarzaMalla.HOJA, Vector3.ZERO, Vector3.UP, 0.75)
		m.tallo(ZarzaMalla.curva([Vector3(0, 0, 0), Vector3(0.02, 0.40, 0.04), Vector3(0.12, 0.80, -0.02), Vector3(0.40, 1.06, 0.0), Vector3(0.74, 0.98, 0.04), Vector3(0.88, 0.74, 0.05)], 12), 0.17, 0.10, 0, 0.1, Vector2.ONE, 7, ZarzaMalla.FLOR.lerp(Color(1.0, 0.55, 0.66), 0.45))
		_tronco = m.malla()
	return _tronco


## Raices gordas que revientan el suelo alrededor
static func raigones() -> ArrayMesh:
	if _raigones == null:
		var m := ZarzaMalla.new(53)
		for i in 6:
			var a := TAU * i / 6.0 + 0.2
			var r := m.azar.randf_range(1.35, 1.75)
			var alto := m.azar.randf_range(0.42, 0.78)
			var p := []
			for q: Array in [[0.30, -0.15, 0.0], [0.55, 0.75, 0.10], [0.80, 1.0, 0.26], [1.0, 0.35, 0.42], [1.05, -0.35, 0.50]]:
				p.append(Vector3(cos(a + float(q[2])) * r * float(q[0]), alto * float(q[1]), sin(a + float(q[2])) * r * float(q[0])))
			m.tallo(ZarzaMalla.curva(p, 11), 0.15, 0.07, 5, 0.32, Vector2(0.0, 0.85), 6)
		_raigones = m.malla()
	return _raigones


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hacia = hacia.rotated(Vector3.UP, deg_to_rad(LADEA) * (1.0 if randf() < 0.5 else -1.0))
	_ficha = Choque.nuevo(quien, "fauces", _anula)
	_suelo = ZarzaSuelo.crea(6.2, {"tierra": 1.25, "hueco": 0.72, "radio": 2.7, "ramas": 11.0, "gordo": 0.30}, 0.0)
	add_child(_suelo)
	add_child(_cabeza)
	for i in 2:
		var v := ZarzaPlanta.crea(valva(), 1.0, false, 0.0042)
		_valvas.append(v)
		_cabeza.add_child(v)
	_tallo = ZarzaPlanta.crea(tronco(), 1.0, true, 0.0042)
	add_child(_tallo)
	_raices = ZarzaPlanta.crea(raigones(), 0.0, false, 0.0036)
	add_child(_raices)
	_pinta()


func _una_vez(que: String, cuando: float) -> bool:
	if _t < cuando or _hecho.has(que):
		return false
	_hecho[que] = true
	return true


func _sacude(fuerza: float, dura: float) -> void:
	if quien is Jugador:
		(quien as Jugador).camara.sacude(fuerza, dura)


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien) or _t >= _acaba_t + MUERE:
		queue_free()
		return
	var tierra := Color(0.74, 0.66, 0.55)
	if _una_vez("cruje", 0.02):
		_sacude(0.018, 0.5)
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.1, tierra, 6, 0.18, 2.6, 0.6)
	if _una_vez("cruje2", AVISA * 0.6):
		_sacude(0.030, 0.4)
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.1, tierra, 7, 0.24, 3.4, 0.6)
	if _t >= AVISA - ASOMA and _t < MUERDE and not parada:
		_ficha.disco(global_position, RADIO, 2.6)
	if _una_vez("sale", AVISA) and not parada and _ficha.ahora():
		_brota()
	if parada:
		return
	if _una_vez("muerde", MUERDE) and _ficha.ahora():
		_ficha.vivo = false
		_muerde()
	if _escupe_t > 0.0 and _una_vez("escupe", _escupe_t):
		_suelta(true)
	if not presas.is_empty():
		_lleva()


## Un ataque mas fuerte no la deja cerrarse: suelta lo que tuviera y se hunde
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	parada = true
	_suelta(false)
	_acaba_t = _t + 0.25


## Lo que haya encima cuando sale se queda en la boca
func _brota() -> void:
	var arbol := get_tree()
	if Barrera.detiene(arbol, global_position + Vector3.UP * 3.0, global_position + Vector3.UP * 0.3, 0.1, quien, 1.0, _ficha) != null:
		parada = true
		_acaba_t = _t + 0.25
		return
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.2, Color(0.74, 0.66, 0.55), 12, 0.34, 5.0, 0.7)
	Efectos.chispas(get_parent(), global_position + Vector3.UP * 0.3, Vector3.UP, Color(0.40, 0.30, 0.20), 16)
	var cerca := _alcanzados()
	cerca.sort_custom(func(a: Luchador, b: Luchador) -> bool: return _dista(a) < _dista(b))
	for e: Luchador in cerca:
		if e.preso:   # las raices del Cepo se lo ceden
			for n in get_tree().get_nodes_in_group(ZarzaRaices.GRUPO):
				(n as ZarzaRaices).cede(e)
		if presas.size() < CABEN and not e.preso and _dista(e) < RADIO:
			e.preso = true
			presas.append(e)


func _dista(e: Luchador) -> float:
	return Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length()


func _alcanzados() -> Array[Luchador]:
	var r: Array[Luchador] = []
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable or e in presas or _dista(e) > RADIO + e.radio * 0.5 or e.global_position.y > 3.2:
			continue
		if Barrera.detiene(get_tree(), global_position + Vector3.UP * 3.0, e.pecho(), 0.05, quien, 1.0, _ficha) != null:
			continue
		r.append(e)
	return r


func _muerde() -> void:
	_sacude(0.12, 0.45)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 3.4, Color(0.42, 0.31, 0.22), 0.45, 0.24)
	for e: Luchador in _alcanzados():   # los que no caben
		var d := e.global_position - global_position
		mordidos += 1
		e.recibe(DANO, d, 6.0)
	for e: Variant in presas:
		if is_instance_valid(e):
			mordidos += 1
			e.recibe(DANO, hacia, 0.0)
			Efectos.chispas(get_parent(), global_position + Vector3.UP * 2.6, Vector3.UP, ZarzaMalla.FLOR, 14)
	if presas.is_empty():
		_acaba_t = _t + QUEDA
	else:
		_escupe_t = _t + MASTICA
		_acaba_t = _escupe_t + QUEDA


## Los lleva en la boca: sacan medio cuerpo y suben y bajan mientras mastica
func _lleva() -> void:
	var i := 0
	for e: Variant in presas:
		var lado := 0.0 if presas.size() == 1 else (0.42 if i == 0 else -0.42)
		i += 1
		if not is_instance_valid(e):
			continue
		var sube := smoothstep(0.0, 1.0, (_t - AVISA) / (SALE + CIERRA))
		var hondo := lerpf(0.55, 0.98, 0.5 + 0.5 * cos((_t - MUERDE) / MASTICA * TAU * 3.0)) if _t > MUERDE else 0.98
		if not e.en_pie():
			hondo = 1.55   # tumbado, entre los dientes
		var p := to_global(_cabeza.transform * Vector3(lado, hondo, 0.0))
		e.global_position = Vector3(lerpf(e.global_position.x, p.x, sube), maxf(0.0, p.y * sube), lerpf(e.global_position.z, p.z, sube))


## Los deja libres; con `lejos`, escupidos
func _suelta(lejos: bool) -> void:
	for e: Variant in presas:
		if not is_instance_valid(e):
			continue
		if e.preso:
			e.preso = false
			e.techo = INF
		if lejos:
			e.recibe(ESCUPE, hacia, 0.0)
			e.empuje = hacia * sqrt(2.0 * 16.0 * LEJOS) * e.aplomo   # Luchador frena los empujones a 16 m/s2
			e.eleva(4.2)
			Efectos.chispas(get_parent(), e.global_position + Vector3.UP * 0.6, hacia + Vector3.UP * 0.5, ZarzaMalla.FLOR, 14)
	if lejos:
		_sacude(0.05, 0.3)
	presas.clear()


func _exit_tree() -> void:
	_suelta(false)


func _process(_dt: float) -> void:
	_pinta()


func _pinta() -> void:
	var seca := clampf((_t - _acaba_t) / MUERE, 0.0, 1.0)
	_suelo.abre = pow(clampf(_t / AVISA, 0.0, 1.0), 0.6)
	_suelo.borra = smoothstep(0.65, 1.0, seca)
	# altura: los dientes asoman antes de que salga
	var y := lerpf(-3.4, -2.02, smoothstep(0.25, 1.0, _t / AVISA)) + 0.03 * sin(_t * 90.0) * float(_t < AVISA)
	if _t > AVISA:
		y = -2.02 if parada else lerpf(-2.02, 0.0, _rebota((_t - AVISA) / SALE))
	y -= 3.6 * smoothstep(0.40, 1.0, seca)
	# boca
	var a := ABIERTA
	var aplasta := 0.0
	if _t > AVISA + SALE and not parada:
		var u := (_t - AVISA - SALE) / CIERRA
		var tope := LLENA if not presas.is_empty() else -2.0
		a = lerpf(ABIERTA, tope, minf(u * u, 1.0))
		if _t > MUERDE:
			var s := _t - MUERDE
			a = tope + 9.0 * exp(-s * 16.0) * absf(sin(s * 40.0))
			aplasta = 0.13 * exp(-s * 9.0) * cos(s * 34.0)
			if _escupe_t > 0.0 and _t < _escupe_t:
				var ciclo := absf(sin(s / MASTICA * PI * 3.0))
				a += 15.0 * ciclo
				aplasta += 0.07 * ciclo
	# se echa atras para coger impulso y escupe hacia delante
	var vence := 0.0
	if _escupe_t > 0.0:
		var s := _t - _escupe_t
		vence = -0.42 * smoothstep(-0.26, -0.05, s) + 1.05 * smoothstep(-0.05, 0.06, s) - 0.50 * smoothstep(0.10, 0.40, s)
		a += 46.0 * smoothstep(-0.05, 0.03, s) * (1.0 - smoothstep(0.12, 0.40, s))
		if s < 0.0 and _t > MUERDE:
			vence += 0.13 * sin((_t - MUERDE) / MASTICA * TAU * 1.5)
	vence += 0.35 * smoothstep(0.0, 0.5, seca)
	_angulo = a + 20.0 * smoothstep(0.0, 0.4, seca)
	var h := basis.inverse() * hacia
	var eje := Vector3.UP.cross(h).normalized()
	var p := PackedVector3Array()
	for i in ZarzaPlanta.PUNTOS:
		var u := float(i) / (ZarzaPlanta.PUNTOS - 1)
		p.append(h * (vence * 0.75 * u * u) + Vector3(0.0, lerpf(-0.55, TALLO * (1.0 - 0.10 * absf(vence)) - aplasta, u) + y, 0.0))
	_tallo.dobla(p, Vector3.RIGHT)
	_cabeza.position = p[ZarzaPlanta.PUNTOS - 1]
	_cabeza.basis = Basis(eje, vence * 0.85) * Basis.from_scale(Vector3(1.0 + aplasta * 0.6, 1.0 - aplasta, 1.0 + aplasta * 0.6))
	for i in 2:
		_valvas[i].basis = Basis(Vector3.UP, PI * i) * Basis(Vector3.RIGHT, -deg_to_rad(_angulo))
		_valvas[i].seca = smoothstep(0.0, 0.45, seca)
	_tallo.seca = _valvas[0].seca
	_raices.seca = _valvas[0].seca
	_raices.crece = 0.0 if parada else smoothstep(0.0, 1.0, (_t - AVISA * 0.85) / 0.22)
	_raices.position.y = -1.0 * smoothstep(0.40, 1.0, seca)
	var fuera := not parada or _t < AVISA
	_cabeza.visible = fuera
	_tallo.visible = fuera and _t > AVISA * 0.9


## 0..1 que se pasa un poco y vuelve
static func _rebota(x: float) -> float:
	x = clampf(x, 0.0, 2.6)
	return 1.0 - exp(-4.2 * x) * cos(x * 3.4) if x < 2.6 else 1.0


static func muestra(padre: Node3D) -> void:
	padre.add_child(ZarzaPlanta.crea(valva()))
	padre.add_child(ZarzaPlanta.crea(raigones()))
	var t := ZarzaPlanta.crea(tronco(), 1.0, true)
	t.estira(TALLO)
	padre.add_child(t)
