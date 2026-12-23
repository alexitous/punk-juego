class_name IngravidezOrbita
extends Node3D
## Zona donde nada pesa: los rivales suben girando despacio, sin poder hacer nada, y los disparos se quedan quietos en el aire. Al cabo de
## dos segundos la gravedad vuelve de golpe y caen a plomo. Vive por su cuenta y, pase lo que pase con ella, suelta a todos.

const RADIO := 4.0
const NACE := 0.20             ## el aro se abre; todavia no levanta a nadie
const FLOTA := 2.0
const CAE := 0.15              ## lo que tardan en llegar al suelo
const MUERE := 0.55
const SUBE := 1.5
const TARDA := 0.60            ## segundos en llegar arriba
const DANO := 20.0
const EMPUJE := 2.5
const PIEDRAS := 14
const ALTO := 3.3              ## de las cintas que suben por el borde

var quien: Jugador
var ficha: Choque.Ataque
var hecho := false             ## ya ha caido todo, o la han deshecho
var _t := 0.0
var _fin := -1.0
var _dentro := {}              ## a quien lleva en el aire -> sus datos
var _quietos := {}             ## disparos parados
var _rocas: MultiMeshInstance3D
var _piedra: Array[Dictionary] = []
var _suelo: MeshInstance3D
var _q: ShaderMaterial
var _cinta: CintaOrbita
static var _helice := PackedVector3Array()     ## una cinta del borde, de un metro de alto
static var _anchos := PackedFloat32Array()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_physics_priority = 40   # despues de que se hayan movido todos: la altura la dice este nodo
	_suelo = PiezasOrbita.suelo(RADIO, {"tira": -1.0, "opaco": 0.36, "brazos": 6.0, "enrosca": 1.2, "forma": 0.0, "vivo": PiezasOrbita.CREMA})
	_suelo.position.y = 0.015
	_q = _suelo.material_override
	add_child(_suelo)
	_cinta = CintaOrbita.crea([PiezasOrbita.COBALTO, PiezasOrbita.NARANJA, PiezasOrbita.COBALTO, PiezasOrbita.CREMA])
	add_child(_cinta)
	if _helice.is_empty():
		for i in CintaOrbita.PUNTOS:
			var s := float(i) / (CintaOrbita.PUNTOS - 1)
			var r := RADIO - 0.15 - 0.5 * (1.0 - s)
			_helice.append(Vector3(cos(-1.9 * s) * r, 1.0 - s, sin(-1.9 * s) * r))
			_anchos.append(0.13 * sin(PI * minf(1.0, 0.04 + s * 0.98)) + 0.01)
	_rocas = PiezasOrbita.copias(false, PIEDRAS)
	add_child(_rocas)
	for i in PIEDRAS:
		var a := TAU * i * 0.381966
		_piedra.append({"a": a, "r": RADIO * sqrt((i + 0.6) / PIEDRAS) * 0.92, "h": randf_range(0.5, 2.7), "k": randf_range(0.09, 0.15) if i % 3 else randf_range(0.20, 0.28), "eje": Vector3(randf_range(-1, 1), 0.7, randf_range(-1, 1)).normalized(), "tarde": randf_range(0.0, 0.35)})
	if quien != null:
		ficha = Choque.nuevo(quien, "ingravidez", _anula)


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_suelta_todo()
	_acaba()


func _physics_process(dt: float) -> void:
	_t += dt
	if _fin >= 0.0:
		return
	if not is_instance_valid(quien):
		queue_free()
		return
	var cae := _t - NACE - FLOTA
	if _t >= NACE and cae < -0.35:
		_recoge()
	_para_disparos(cae < -0.06)   # caen un poco antes: si no, chocarian con el golpe de su propia caida
	for e: Variant in _dentro.keys():
		_lleva(e, dt, cae)
	if cae >= CAE - 0.17:
		ficha.disco(global_position, RADIO, 2.4)
	if cae >= CAE:
		_golpe()


## Los que esten dentro y no protegidos empiezan a flotar
func _recoge() -> void:
	for e in PiezasOrbita.rivales(quien, global_position, RADIO):
		if _dentro.has(e) or e.preso or e.aplomo <= 0.0 or e.global_position.y > global_position.y + 2.5 or _tapado(e):
			continue
		_dentro[e] = {"t": 0.0, "x": e.global_position.x, "z": e.global_position.z, "y": e.global_position.y, "giro": e.global_rotation.y, "eje": Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1) + 0.01).normalized(), "s": 1.0 if randf() < 0.5 else -1.0, "alto": 0.0, "sube": _cabe(e)}
		e.preso = true
		if e is Jugador:
			(e as Jugador).en_aire(true, "vuela")
		Efectos.humo(get_parent(), e.global_position + Vector3.UP * 0.05, Color(0.80, 0.76, 0.70), 5, 0.16, 1.4, 0.5)


## Metros que puede subir sin dar con un techo
func _cabe(e: Luchador) -> float:
	var a := e.global_position + Vector3.UP * e.alto
	var techo := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a - Vector3.UP * 0.3, a + Vector3.UP * (SUBE + 0.3), 1))
	return SUBE if techo.is_empty() else clampf(techo["position"].y - a.y - 0.2, 0.0, SUBE)


func _tapado(e: Luchador) -> bool:
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		var b := n as Barrera
		if b.duenno != quien and b.bloquea() and not b.corta(global_position + Vector3.UP * 0.6, e.pecho(), 0.0).is_empty():
			return true
	return false


## Sube despacio dando vueltas sobre si mismo; al final cae de golpe
func _lleva(que: Variant, dt: float, cae: float) -> void:
	if not is_instance_valid(que):
		_dentro.erase(que)
		return
	var e: Luchador = que
	if not e.preso or not e.en_pie():   # se lo han llevado, o ha caido
		_suelta(e)
		return
	var d: Dictionary = _dentro[e]
	d["t"] += dt
	d["giro"] += 1.25 * d["s"] * dt
	var k := smoothstep(0.0, 1.0, d["t"] / TARDA)
	var tumba: float = (0.42 + 0.30 * sin(d["t"] * 1.7)) * k
	if cae < 0.0:
		d["alto"] = d["sube"] * k + 0.08 * sin(d["t"] * 2.6) * k
	else:
		var u := clampf(cae / CAE, 0.0, 1.0)
		d["alto"] = lerpf(d["alto"], 0.0, u * u)
		tumba *= 1.0 - u
	var b := Basis(d["eje"], tumba) * Basis(Vector3.UP, d["giro"])
	# gira alrededor de su cintura, no de los pies, y se mece en un circulo pequenno
	var medio := Vector3(d["x"] + 0.16 * k * sin(d["t"] * 1.9), d["y"] + d["alto"] + e.alto * 0.5, d["z"] + 0.16 * k * cos(d["t"] * 1.9))
	e.global_transform = Transform3D(b, medio - b.y * e.alto * 0.5)


func _suelta(e: Luchador) -> void:
	var d: Dictionary = _dentro.get(e, {})
	_dentro.erase(e)
	if e.preso:
		e.preso = false
	e.global_rotation = Vector3(0.0, d.get("giro", e.global_rotation.y), 0.0)
	if e is Jugador:
		(e as Jugador).en_aire(false)
		(e as Jugador).rumbo = e.global_rotation.y


func _para_disparos(si: bool) -> void:
	if si and _t >= NACE:
		for n in get_tree().get_nodes_in_group(Proyectil.GRUPO):
			var de: Variant = n.get("de")
			if not _quietos.has(n) and is_instance_valid(de) and de.bando != quien.bando and n.global_position.distance_to(global_position + Vector3.UP) < RADIO:
				_quietos[n] = true
				PenduloTempo.pon(n, get_instance_id(), 0.0)
	elif not si and not _quietos.is_empty():
		_suelta_disparos(true)


## caen: la gravedad vuelve y se estrellan contra el suelo
func _suelta_disparos(caen: bool) -> void:
	for n: Variant in _quietos:
		if is_instance_valid(n):
			PenduloTempo.quita(n, get_instance_id())
			if caen and n is Proyectil:   # ya no es un ataque: cae a plomo y se estrella
				(n as Proyectil).velocidad = Vector3(0.0, -15.0, 0.0)
				if (n as Proyectil).ficha != null:
					(n as Proyectil).ficha.vivo = false
	_quietos.clear()


func _suelta_todo() -> void:
	for e: Variant in _dentro.keys():
		if is_instance_valid(e):
			_suelta(e)
	_dentro.clear()
	_suelta_disparos(false)


func _golpe() -> void:
	var mundo: Node3D = get_parent()
	for e: Variant in _dentro.keys():
		if not is_instance_valid(e):
			continue
		if not ficha.ahora():
			return
		var l: Luchador = e
		_suelta(l)
		l.recibe(DANO, PiezasOrbita.llano(l.global_position - global_position) + Vector3(0.01, 0.0, 0.0), EMPUJE)
		Efectos.aro(mundo, l.global_position, 1.7, PiezasOrbita.NARANJA, 0.40, 0.30)
		Efectos.humo(mundo, l.global_position + Vector3.UP * 0.1, Color(0.80, 0.76, 0.70), 9, 0.28, 3.6, 0.6, 0.5)
		Efectos.chispas(mundo, l.global_position + Vector3.UP * 0.3, Vector3.UP, PiezasOrbita.CREMA, 10)
	ficha.vivo = false
	Efectos.aro(mundo, global_position, RADIO + 0.4, PiezasOrbita.COBALTO, 0.45, 0.16)
	var l := []
	for i in PIEDRAS:
		var p := _sitio(i)
		l.append([Vector3(p.x, maxf(0.15, p.y * 0.12), p.z), Vector3(randf_range(-1.2, 1.2), randf_range(1.6, 3.6), randf_range(-1.2, 1.2)), _piedra[i]["k"], PiezasOrbita.DE_ROCA[i % 6], 3.0])
	TrozosOrbita.lanza(mundo, l, 0.9)
	_rocas.visible = false
	quien.camara.sacude(0.09, 0.4)
	_suelta_todo()
	_acaba()


func _acaba() -> void:
	hecho = true
	_fin = 0.0
	if ficha != null:
		ficha.vivo = false


func _exit_tree() -> void:
	_suelta_todo()


func _sitio(i: int) -> Vector3:
	var d := _piedra[i]
	var t := maxf(0.0, _t - NACE - float(d["tarde"]))
	var cae := clampf((_t - NACE - FLOTA) / CAE, 0.0, 1.0)
	var y: float = d["h"] * (1.0 - exp(-t * 2.2)) + 0.08 * sin(t * 2.0 + i)
	var a: float = d["a"] + t * 0.45
	return global_position + Vector3(cos(a) * d["r"], y * (1.0 - cae * cae), sin(a) * d["r"])


func _process(dt: float) -> void:
	if _fin >= 0.0:
		_fin += dt
		if _fin > MUERE:
			queue_free()
			return
	_pinta()


func _pinta() -> void:
	var nace := clampf(_t / NACE, 0.0, 1.0)
	var rompe := clampf(_fin / MUERE, 0.0, 1.0)
	_q.set_shader_parameter("forma", 1.0 - pow(1.0 - nace, 2.0))
	_q.set_shader_parameter("rompe", rompe)
	_q.set_shader_parameter("reloj", _t * 0.55)
	var mm := _rocas.multimesh
	for i in PIEDRAS:
		var d := _piedra[i]
		var k: float = d["k"] * smoothstep(0.0, 0.3, _t - NACE * 0.5 - float(d["tarde"])) * (1.0 - rompe)
		mm.set_instance_transform(i, global_transform.affine_inverse() * Transform3D(Basis(d["eje"], _t * 1.6 + i).scaled_local(Vector3.ONE * maxf(k, 0.001)), _sitio(i)))
	# por el borde suben cuatro cintas enroscadas: hasta donde llega y que ahi lo de abajo va hacia arriba
	var cae := clampf((_t - NACE - FLOTA) / CAE, 0.0, 1.0)
	var alto := ALTO * smoothstep(0.0, 0.7, _t - NACE * 0.5) * (1.0 - cae * cae)
	for k in CintaOrbita.TIRAS:
		if _fin >= 0.0 or alto < 0.05:
			_cinta.apaga(k)
			continue
		var b := Basis(Vector3.UP, -(TAU * k / CintaOrbita.TIRAS + _t * 1.1)) * Basis.from_scale(Vector3(1.0, alto, 1.0))
		_cinta.sigue(k, Transform3D(b, global_position + Vector3.UP * 0.04), _helice, _anchos)
	_cinta.sube()


static func muestra(padre: Node3D) -> void:
	var g := IngravidezOrbita.new()
	g._t = 1.0
	padre.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g._pinta()
