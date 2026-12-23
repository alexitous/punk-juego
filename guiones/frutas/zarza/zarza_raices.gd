class_name ZarzaRaices
extends Node3D
## Las raices del Cepo: corren por el suelo desde el personaje hasta el blanco, lo envuelven a el y a los que tenga al lado,
## aprietan unos segundos y se marchitan. Suelta a todos pase lo que pase: al acabar, si uno cae, o si este nodo desaparece.

const GRUPO := "zarza_raices"
const CORRE := 0.35              ## segundos en llegar
const LARGO := 14.0              ## metros de la malla del camino; crece solo hasta el blanco
const AGARRA := 1.9              ## metros alrededor del blanco
const DURA := 2.6
const CADA := 0.5
const DANO := 4.0
const MUERE := 0.7
const TECHO := 1.52              ## los dobla hasta esta altura
const ENVUELVE := 0.22           ## segundos que tardan en subir por el cuerpo

static var _camino: ArrayMesh
static var _jaula: ArrayMesh

var quien: Luchador
var blanco: Luchador
var presos := {}                 ## luchador -> {planta, suelto}
var parada := false              ## una barrera les corto el paso

var _t := 0.0
var _llega := -1.0               ## segundos desde que llegaron
var _fin := -1.0
var _dolor := CADA
var _aprieta := 0.0
var _frente := 0.0
var _rastro: ZarzaPlanta
var _suelo: ZarzaSuelo
var _ficha: Choque.Ataque        ## solo mientras avanzan


## Tres raices trenzadas a lo largo de +Z que entran y salen de la tierra
static func camino() -> ArrayMesh:
	if _camino == null:
		var m := ZarzaMalla.new(31)
		for k in 3:
			var c := PackedVector3Array()
			for i in 41:
				var z := LARGO * i / 40.0
				var abre := minf(1.0, z / 1.2)
				c.append(Vector3((0.21 * sin(z * 1.75 + k * 2.1) + 0.08 * sin(z * 4.3 + k)) * abre, 0.05 + 0.15 * sin(z * 2.6 + k * 1.9), z))
			m.tallo(c, 0.085, 0.075, 19, 0.26, Vector2(0.0, 1.0), 5)
		_camino = m.malla()
	return _camino


## Cinco raices que suben del suelo, se enroscan en las piernas y cierran sobre el pecho
static func jaula() -> ArrayMesh:
	if _jaula == null:
		var m := ZarzaMalla.new(32)
		for k in 5:
			var a := TAU * k / 5.0
			var g := 1.0 if k % 2 == 0 else -1.0
			var p := []
			for q: Array in [[1.02, -0.14, -0.35], [0.78, 0.20, -0.18], [0.52, 0.34, 0.15], [0.42, 0.52, 0.85], [0.40, 0.74, 1.65], [0.37, 0.95, 2.45], [0.35, 1.12, 3.2], [0.24, 1.26 + 0.05 * (k % 3), 3.8]]:
				var b: float = a + g * float(q[2])
				p.append(Vector3(cos(b) * float(q[0]), float(q[1]) - 0.045 * (k % 3), sin(b) * float(q[0])))
			var c := ZarzaMalla.curva(p, 16)
			m.tallo(c, 0.095, 0.045, 7, 0.24, Vector2(0.0, 0.92), 5)
			if k % 2 == 0:   # una flor abierta sobre la propia raiz
				var o := c[[9, 0, 12, 0, 14][k]]
				var d := Vector3(o.x, 0.10, o.z).normalized()
				m.flor(o + d * 0.07, d, 0.16, 1.0)
		_jaula = m.malla()
	return _jaula


func _enter_tree() -> void:
	add_to_group(GRUPO)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rastro = ZarzaPlanta.crea(camino(), 0.0)
	_rastro.afila(0.05)
	add_child(_rastro)
	_rastro.top_level = true
	_rastro.global_position = Vector3(global_position.x, 0.0, global_position.z)
	_ficha = Choque.nuevo(quien, "cepo", _anula)
	_mira()


func _donde() -> Vector3:
	return Vector3(blanco.global_position.x, 0.0, blanco.global_position.z)


func _mira() -> float:
	var d := _donde() - _rastro.global_position
	_rastro.rotation.y = atan2(d.x, d.z)
	return d.length()


func _physics_process(dt: float) -> void:
	_t += dt
	if _fin >= 0.0:
		_fin += dt
		if _fin >= MUERE:
			queue_free()
	elif _llega < 0.0:
		_corre()
	else:
		_llega += dt
		_sujeta(dt)


func _corre() -> void:
	if not is_instance_valid(blanco) or not is_instance_valid(quien):
		_acaba()
		return
	var lejos := _mira()
	var o := _rastro.global_position + Vector3.UP * 0.35
	var hacia := _rastro.basis.z
	var nuevo := lejos * clampf(_t / CORRE, 0.0, 1.0)
	var q := Barrera.detiene(get_tree(), o + hacia * _frente, o + hacia * nuevo, 0.10, quien, 1.0, _ficha)
	if q != null:
		_anula(o + hacia * _frente, null)
		return
	_ficha.tramo(o + hacia * _frente, o + hacia * nuevo, 0.35)
	_ficha.alto = 1.5   # al topar con algo saltan hasta el
	_frente = nuevo
	if _t >= CORRE and _ficha.ahora():
		_ficha.vivo = false
		_llega = 0.0
		_prende()


## Una barrera o un ataque mas fuerte les corta el paso
func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	parada = true
	Efectos.humo(get_parent(), punto, Color(0.74, 0.66, 0.55), 7, 0.22, 2.2, 0.5)
	_acaba()


## Brotan debajo del blanco y atrapan a los que esten cerca
func _prende() -> void:
	global_position = _donde()
	_suelo = ZarzaSuelo.crea(5.4, {"tierra": 0.95, "radio": 2.0, "aro": AGARRA, "ramas": 11.0, "gordo": 0.16, "color_aro": ZarzaMalla.TALLO.lerp(ZarzaMalla.HOJA, 0.4)}, 0.0)
	add_child(_suelo)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.preso or e.intocable or e.global_position.y > 1.3:
			continue
		if Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() > AGARRA:
			continue
		if e != blanco and ZarzaLatigo.tapado(get_tree(), global_position + Vector3.UP * 0.35, e.global_position + Vector3.UP * 0.35, quien):
			continue
		e.preso = true
		var p := ZarzaPlanta.crea(jaula(), 0.0, false, 0.0032)
		p.rotation.y = randf() * TAU
		p.position = to_local(Vector3(e.global_position.x, 0.0, e.global_position.z))
		add_child(p)
		presos[e] = {"planta": p, "suelto": -1.0, "donde": e.global_position}
		if e == blanco and e.marcador:
			e.marcador.texto(e.global_position + Vector3.UP * (e.alto + 0.4), "ATRAPADO", ZarzaMalla.TALLO)
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.12, Color(0.74, 0.66, 0.55), 9, 0.26, 3.2, 0.55)
	if quien is Jugador:
		(quien as Jugador).camara.sacude(0.03, 0.25)
	if presos.is_empty():
		_acaba()


func _sujeta(dt: float) -> void:
	_dolor -= dt
	var toca := _dolor <= 0.0
	if toca:
		_dolor += CADA
		_aprieta = 1.0
	var quedan := 0
	for e: Variant in presos.keys():
		var p: Dictionary = presos[e]
		if p["suelto"] >= 0.0:
			continue
		if not is_instance_valid(e) or not e.en_pie() or not e.preso or _llega >= DURA:
			_suelta(e)
			continue
		quedan += 1
		if toca:
			e.recibe(DANO, Vector3.ZERO, 0.0)
			Efectos.chispas(get_parent(), e.global_position + Vector3.UP * 0.95, Vector3.UP, ZarzaMalla.FLOR, 5)
		if is_instance_valid(e) and e.en_pie():
			e.techo = lerpf(e.alto, TECHO - 0.10 * _aprieta, smoothstep(0.0, ENVUELVE, _llega))
		else:
			_suelta(e)
	if quedan == 0:
		_acaba()


## Otra planta se lo queda
func cede(e: Luchador) -> void:
	if presos.has(e):
		_suelta(e)


## Deja libre a uno. Se puede llamar varias veces
func _suelta(e: Variant) -> void:
	var p: Dictionary = presos[e]
	if p["suelto"] >= 0.0:
		return
	p["suelto"] = 0.0
	if is_instance_valid(e) and e.preso:
		e.preso = false
		e.techo = INF


func _acaba() -> void:
	for e: Variant in presos:
		_suelta(e)
	if _fin < 0.0:
		_fin = 0.0


func _exit_tree() -> void:
	for e: Variant in presos:
		_suelta(e)


func _process(dt: float) -> void:
	_aprieta *= exp(-6.0 * dt)
	var seca := clampf(_fin / MUERE, 0.0, 1.0)
	# el camino se marchita en cuanto han brotado las jaulas
	var viejo := clampf((_llega - 0.35) / 0.6, 0.0, 1.0) if _llega > 0.0 else 0.0
	viejo = maxf(viejo, seca)
	_rastro.crece = clampf(_frente / LARGO, 0.0, 1.0)
	_rastro.seca = smoothstep(0.0, 0.6, viejo)
	_rastro.global_position.y = -0.45 * smoothstep(0.4, 1.0, viejo)
	_rastro.visible = viejo < 1.0
	if _suelo:
		_suelo.abre = smoothstep(0.0, 0.16, _llega)
		_suelo.borra = smoothstep(0.4, 1.0, seca)
	for e: Variant in presos:
		var p: Dictionary = presos[e]
		var planta: ZarzaPlanta = p["planta"]
		planta.crece = smoothstep(0.0, 1.0, _llega / ENVUELVE)
		var a := _aprieta * 0.11
		planta.scale = Vector3(1.0 - a, 1.0 - a * 0.4, 1.0 - a)
		if p["suelto"] >= 0.0:
			p["suelto"] += dt
			var u := clampf(float(p["suelto"]) / MUERE, 0.0, 1.0)
			planta.seca = smoothstep(0.0, 0.45, u)
			planta.scale = Vector3(1.0 + 0.35 * u, 1.0 - 0.3 * u, 1.0 + 0.35 * u)
			planta.position.y = -1.5 * smoothstep(0.25, 1.0, u)


static func muestra(padre: Node3D) -> void:
	padre.add_child(ZarzaPlanta.crea(jaula()))
	padre.add_child(ZarzaPlanta.crea(camino()))
