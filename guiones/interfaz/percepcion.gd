class_name Percepcion
extends Control
## Lo que nota quien tiene Oido fino: el pulso de los enemigos que no se ven, detras de una pared o escondidos, y en el suelo, alrededor de sus pies, una
## marca que apunta por donde le viene cada golpe y crece y enrojece segun se acerca. Solo la tiene quien juega. El dibujo de cada pulso se hace una vez;
## despues solo se mueve.

const LEJOS := 30.0            ## metros a los que se oye un corazon
const MIRA := 0.15             ## segundos entre dos miradas a ver a quien tapa una pared
const CABEN := 4               ## marcas a la vez
const ANTES := 1.1             ## segundos antes de llegar en que ya avisa algo que vuela
const RADIO := 1.75            ## metros del cuadro de las marcas
const PIENSA := 0.45           ## segundos antes de que un rival empiece a atacar en que ya se le nota: con el mas rapido, pegar son dos decimas y no da tiempo
const VIENE := 0.6             ## y segundos antes de tenerlo a tiro, si viene corriendo
const TINTA := Color(0.06, 0.05, 0.06)
const VERDIN := RamaTemple.CARDENILLO

var quien: Jugador
var avisos: Array[Vector3] = []      ## [hacia donde (x, z), lo cerca que esta] de cada golpe que viene

var _marca := MeshInstance3D.new()
var _q: ShaderMaterial
var _pulsos := {}              ## luchador -> su corazon en pantalla
var _tapados := {}             ## luchador -> no se le ve
var _mira_t := 0.0
var _reloj := 0.0
var _fuerza := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _puestos := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_q = SelloTemple._pintura(2.0)
	_q.render_priority = 5      # por encima de tajos y estelas: es lo que hay que ver
	_q.set_shader_parameter("golpes", _puestos)
	_marca.mesh = SelloTemple.cuadro()
	_marca.material_override = _q
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marca.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_marca.scale = Vector3(RADIO, 1.0, RADIO)
	_marca.visible = false
	_marca.name = "Avisos"
	quien.get_parent().add_child.call_deferred(_marca)


func _exit_tree() -> void:
	if is_instance_valid(_marca):
		_marca.queue_free()


func _physics_process(_dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	avisos = _peligros()


## Por donde viene cada golpe: lo que ya vuela o ya ha salido, los rivales que estan a medio ataque de cara a el y los que ya han decidido atacarlo.
## Todo se cuenta con lo que corren los dos: a 66 m/s es el quien se mete en el golpe, y en un cuadro anda un metro
func _peligros() -> Array[Vector3]:
	var de := {}               # quien lo lanza -> [hacia el, lo cerca que esta]
	var yo := Vector2(quien.global_position.x, quien.global_position.z)
	var voy := Vector2(quien.velocity.x, quien.velocity.z)
	for lista: Array in [Choque._antes, Choque._lista]:
		for x: Choque.Ataque in lista:
			if not x.vivo or x.bando == quien.bando or not is_instance_valid(x.quien):
				continue
			var arco := x.forma == Choque.ARCO
			var d := yo - (x.b if x.forma == Choque.TRAMO else x.a)
			var va := (Vector2.ZERO if arco else (x.b - x.a) * float(Engine.physics_ticks_per_second)) - voy
			var falta := _falta(d, va, x.radio + (0.7 if arco else 0.8))
			if falta > ANTES or (arco and x.coseno > -0.9 and (d - va * falta).normalized().dot(x.b) <= x.coseno - 0.2):
				continue
			_apunta(de, x.quien, -d, 1.0 - falta / ANTES)
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Jugador
		if e == null or e.bando == quien.bando or not e.en_pie() or de.has(e):
			continue
		var d := Vector2(e.global_position.x, e.global_position.z) - yo
		var va_a_por := e is Bot and (e as Bot).presa == quien      # si es a el a quien busca, da igual hacia donde este vuelto: al pegar se gira
		if not va_a_por and Vector2(e.global_basis.z.x, e.global_basis.z.z).dot(-d.normalized()) < 0.75:
			continue
		var cierra := maxf(0.0, (voy - Vector2(e.velocity.x, e.velocity.z)).dot(d.normalized()))      # m/s a los que se acercan los dos
		var t := e.repertorio.en_marcha()
		var plan := {}
		if t != null:
			plan = Tacticas.de(t.id)
		elif va_a_por:      # aun no ha empezado, pero se le oye: ya sabe lo que va a hacer, o viene corriendo a por el
			if (e as Bot)._idea != null and (e as Bot).cabeza._pausa < PIENSA:
				plan = (e as Bot)._plan
			elif cierra > 4.0:
				plan = {"hace": "ataca", "hasta": 2.0}
		if plan.get("hace", "") != "ataca":
			continue
		if d.length() < minf(float(plan["hasta"]) + (2.0 if t != null else 0.5), 16.0) + cierra * (ANTES if t != null else VIENE):
			_apunta(de, e, d, 0.35 if t != null else 0.2)
	var r: Array[Vector3] = []
	for v: Vector3 in de.values():
		r.append(v)
	r.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	return r.slice(0, CABEN)


## Segundos que tarda en alcanzarlo algo que esta a esa distancia y se mueve asi respecto a el. INF: pasa de largo
static func _falta(d: Vector2, va: Vector2, r: float) -> float:
	if d.length() < r:
		return 0.0
	if va.length() < 1.0 or va.dot(d) <= 0.0 or absf(va.normalized().cross(d)) > r + 0.1:
		return INF
	return (d.length() - r) / va.length()


func _apunta(de: Dictionary, a: Luchador, hacia: Vector2, cerca: float) -> void:
	if hacia.length() < 0.05:
		hacia = Vector2(a.global_position.x - quien.global_position.x, a.global_position.z - quien.global_position.z)
	hacia = hacia.normalized()
	if not de.has(a) or (de[a] as Vector3).z < cerca:
		de[a] = Vector3(hacia.x, hacia.y, clampf(cerca, 0.05, 1.0))


func _process(dt: float) -> void:
	if not is_instance_valid(quien):
		return
	_reloj += dt
	_pon_marcas(dt)
	_mira_t -= dt
	if _mira_t <= 0.0:
		_mira_t = MIRA
		_mira_quien_se_esconde()
	_pon_pulsos()


func _pon_marcas(dt: float) -> void:
	var algo := false
	for i in CABEN:
		var hay := i < avisos.size() and quien.en_pie()
		_fuerza[i] = move_toward(_fuerza[i], 1.0 if hay else 0.0, dt * (14.0 if hay else 6.0))
		if hay:
			_puestos[i] = Vector4(avisos[i].x, avisos[i].y, avisos[i].z, _fuerza[i])
		else:
			_puestos[i].w = _fuerza[i]
		algo = algo or _fuerza[i] > 0.0
	_marca.visible = algo
	if algo:
		var p := quien.get_global_transform_interpolated().origin
		_marca.position = Vector3(p.x, maxf(p.y, 0.0) + 0.045, p.z)
		_q.set_shader_parameter("golpes", _puestos)


func _mira_quien_se_esconde() -> void:
	_tapados.clear()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == quien.bando or not e.en_pie() or e.global_position.distance_to(quien.global_position) > LEJOS:
			continue
		if e.oculto or (Escenario.actual and Escenario.actual.tapa(cam.global_position, e.pecho(), 0.05)):
			_tapados[e] = true


func _pon_pulsos() -> void:
	var cam := get_viewport().get_camera_3d()
	for e: Variant in _pulsos.keys():
		if not is_instance_valid(e) or not _tapados.has(e):
			_pulsos[e].queue_free()
			_pulsos.erase(e)
	for e: Variant in _tapados:
		if not is_instance_valid(e) or cam == null:
			continue
		var l := e as Luchador
		if not _pulsos.has(l):
			var nuevo := Node2D.new()
			nuevo.draw.connect(_pinta_pulso.bind(nuevo))
			add_child(nuevo)
			_pulsos[l] = nuevo
		var p: Node2D = _pulsos[l]
		p.visible = not cam.is_position_behind(l.pecho())
		if not p.visible:
			continue
		p.position = cam.unproject_position(l.pecho())
		# late mas deprisa cuanta menos vida le queda, y dos golpes seguidos como un corazon
		var u := fposmod(_reloj * lerpf(2.3, 1.1, clampf(l.vida / l.vida_maxima, 0.0, 1.0)), 1.0)
		var salta := maxf(0.0, sin(u * 14.0)) * step_(0.45, u)
		p.scale = Vector2.ONE * clampf(9.0 / cam.global_position.distance_to(l.pecho()), 0.75, 1.15) * (1.0 + 0.28 * salta)
		p.modulate.a = 0.62 + 0.38 * salta


static func step_(hasta: float, x: float) -> float:
	return 1.0 if x < hasta else 0.0


func _pinta_pulso(l: Node2D) -> void:
	for d: Array in [[TINTA, 12.0], [RamaTemple.GRUPOS["observacion"]["activa"], 6.0]]:
		l.draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 36, d[0], d[1], true)
		l.draw_polyline(PackedVector2Array([Vector2(-20, 2), Vector2(-9, 2), Vector2(-4, -8), Vector2(1, 13), Vector2(7, -15), Vector2(11, 2), Vector2(20, 2)]), d[0], d[1] * 0.85, true)
