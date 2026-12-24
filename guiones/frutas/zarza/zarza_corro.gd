class_name ZarzaCorro
extends Node3D
## El jardin en el suelo: hierba, flores que se abren y un borde de zarzas bajas. Dentro cura a su duenno; a los enemigos los pincha
## al cruzar el borde y los frena. Se queda donde se planto y se borra solo.

const RADIO := 3.2
const DURA := 7.0
const CURA := 7.0                ## de vida por segundo
const DANO := 6.0                ## al cruzar el borde
const FRENO := 0.45
const NACE := 0.60
const MUERE := 1.0
const OTRA := 1.0                ## segundos hasta que el borde puede volver a pinchar al mismo

static var _malla: ArrayMesh
static var _cesped: ArrayMesh
static var _plano: PlaneMesh

var quien: Luchador
var curado := 0.0

var _t := 0.0
var _dentro := {}                ## luchador -> segundo en que el borde lo pincho
var _latido := 0.0
var _suma := 0.0
var _planta: ZarzaPlanta
var _hierba: ZarzaPlanta
var _prado: ShaderMaterial
var _golpe := 0.0


## Borde de zarzas y flores. Nace del centro hacia fuera, y cada flor se abre un poco despues que su tallo
static func malla() -> ArrayMesh:
	if _malla == null:
		var m := ZarzaMalla.new(41)
		var arcos := 15
		for k in arcos:
			var a := TAU * k / arcos
			var ancho := TAU / arcos * 1.75
			var p := []
			var alto := m.azar.randf_range(0.34, 0.56)
			for q: Array in [[0.0, -0.16, 0.10], [0.22, 0.62, -0.10], [0.5, 1.0, 0.12], [0.78, 0.62, -0.06], [1.0, -0.16, 0.08]]:
				var b: float = a + ancho * float(q[0])
				var r: float = RADIO - 0.10 + float(q[2]) * (1.0 if k % 2 == 0 else -1.0)
				p.append(Vector3(cos(b) * r, alto * float(q[1]), sin(b) * r))
			m.tallo(ZarzaMalla.curva(p, 9), 0.085, 0.065, 5, 0.27, Vector2(0.72, 0.86), 5)
		for i in 15:
			# cuatro cerca del personaje y el resto en un anillo
			var a := i * ZarzaMalla.GIRO + 0.4
			var r := 1.05 if i < 4 else m.azar.randf_range(1.75, 2.75)
			var o := Vector3(cos(a) * r, -0.03, sin(a) * r)
			var alto := m.azar.randf_range(0.26, 0.50)
			var punta := o + Vector3(m.azar.randf_range(-0.12, 0.12), alto, m.azar.randf_range(-0.12, 0.12))
			var t := r / RADIO * 0.62
			m.tallo(ZarzaMalla.curva([o, o.lerp(punta, 0.5) + Vector3(0.05, 0.0, 0.04), punta], 2), 0.028, 0.022, 0, 0.1, Vector2(t, t + 0.08), 4)
			m.hoja(o + Vector3.UP * alto * 0.35, Vector3(cos(a + 1.0), 0.5, sin(a + 1.0)), 0.24, 0.13, t + 0.06, ZarzaMalla.HOJA)
			m.flor(punta, Vector3(m.azar.randf_range(-0.35, 0.35), 1.0, m.azar.randf_range(-0.35, 0.35)), m.azar.randf_range(0.17, 0.25), t + 0.24, Vector3.INF, ZarzaMalla.FLOR if i % 3 != 2 else ZarzaMalla.FLOR.lerp(Color(1.0, 0.86, 0.90), 0.55))
		_malla = m.malla()
	return _malla


## Matas de hierba, sin contorno
static func cesped() -> ArrayMesh:
	if _cesped == null:
		var m := ZarzaMalla.new(42)
		for i in 95:
			var r := sqrt((i + 0.6) / 95.0) * (RADIO - 0.25)
			var a := i * ZarzaMalla.GIRO
			var o := Vector3(cos(a) * r, -0.02, sin(a) * r)
			for k in 4:
				var g := a * 3.0 + k * TAU / 4.0
				var d := Vector3(cos(g), 0.0, sin(g))
				var x := Vector3(-d.z, 0.0, d.x) * 0.034
				var alto := m.azar.randf_range(0.15, 0.30)
				var c := ZarzaMalla.HOJA.lerp(ZarzaMalla.TALLO, m.azar.randf_range(0.0, 0.55))
				var t := r / RADIO * 0.8
				var p := [m.punto(o - x, Vector3.UP, c.darkened(0.35), o, t), m.punto(o + x, Vector3.UP, c.darkened(0.35), o, t), m.punto(o + d * alto * 0.55 + Vector3.UP * alto, Vector3.UP, c, o, t)]
				m.cara(p[0], p[1], p[2])
				m.cara(p[0], p[2], p[1])
		_cesped = m.malla()
	return _cesped


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_planta = ZarzaPlanta.crea(malla(), 0.0)
	_planta.mece(0.05)
	add_child(_planta)
	_hierba = ZarzaPlanta.crea(cesped(), 0.0)
	_hierba.material_override.next_pass = null
	_hierba.mece(0.10)
	add_child(_hierba)
	add_child(prado(0.0))
	_prado = (get_child(2) as MeshInstance3D).material_override


static func prado(abre: float) -> MeshInstance3D:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2.ONE * 7.4
	var s := MeshInstance3D.new()
	s.mesh = _plano
	s.position.y = 0.011
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/zarza_prado.gdshader")
	q.set_shader_parameter("radio", RADIO)
	q.set_shader_parameter("abre", abre)
	s.material_override = q
	return s


func vivo() -> bool:
	return _t < DURA


func _dista(e: Luchador) -> float:
	return Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length()


func _physics_process(dt: float) -> void:
	_t += dt
	if _t >= DURA + MUERE or not is_instance_valid(quien):
		queue_free()
		return
	if not vivo():
		return
	if _dista(quien) <= RADIO and quien.en_pie():
		var antes := quien.vida
		quien.cura(CURA * dt)
		curado += quien.vida - antes
		_suma += quien.vida - antes
	_latido += dt
	if _latido >= 1.0:
		_latido -= 1.0
		if _suma >= 0.5:
			if quien.marcador:
				quien.marcador.texto(quien.global_position + Vector3.UP * (quien.alto + 0.15), "+%d" % roundi(_suma), Color(0.22, 0.52, 0.14))
			Efectos.aro(get_parent(), quien.global_position + Vector3.UP * 0.03, 1.0, ZarzaMalla.FLOR.lerp(ZarzaMalla.CENTRO, 0.25), 0.5, 0.20)
			Efectos.chispas(get_parent(), quien.global_position + Vector3.UP * 0.4, Vector3.UP, ZarzaMalla.FLOR, 6)
		_suma = 0.0
	if _t < NACE * 0.5:
		return
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando:
			continue
		var lejos := _dista(e)
		if not e.en_pie() or lejos > RADIO + 0.30 or e.global_position.y > 1.2:
			if _dentro.has(e) and _t - float(_dentro[e]) > OTRA:
				_dentro.erase(e)
			continue
		if lejos > RADIO or (Escenario.actual and Escenario.actual.tapa(global_position + Vector3.UP * 0.5, e.pecho(), 0.0)):   # tras una casa no llega
			continue
		e.frena(FRENO, 0.15)
		if not _dentro.has(e):
			_dentro[e] = _t
			_pincha(e)


func _pincha(e: Luchador) -> void:
	var d := e.global_position - global_position
	d.y = 0.0
	d = d.normalized() if d.length() > 0.05 else Vector3.BACK
	var filo := e.global_position + d * 0.4 + Vector3.UP * 0.35
	if Barrera.detiene(get_tree(), filo, e.pecho(), 0.05, quien) != null:
		return
	e.recibe(DANO, d, 0.0)
	_golpe = 1.0
	Efectos.chispas(get_parent(), filo, d + Vector3.UP, ZarzaMalla.ESPINA.darkened(0.15), 9)


func _process(dt: float) -> void:
	_golpe *= exp(-7.0 * dt)
	var nace := clampf(_t / NACE, 0.0, 1.0)
	var u := clampf((_t - DURA) / MUERE, 0.0, 1.0)
	for p: ZarzaPlanta in [_planta, _hierba]:
		p.crece = nace
		p.seca = smoothstep(0.0, 0.5, u)
		p.position.y = -0.75 * smoothstep(0.4, 1.0, u)
	_planta.scale = Vector3(1.0 - _golpe * 0.03, 1.0 + _golpe * 0.20, 1.0 - _golpe * 0.03)
	_prado.set_shader_parameter("abre", sqrt(nace) * (1.0 - smoothstep(0.55, 1.0, u)))
	_prado.set_shader_parameter("seca", smoothstep(0.0, 0.5, u))


static func muestra(padre: Node3D) -> void:
	padre.add_child(ZarzaPlanta.crea(malla()))
	padre.add_child(ZarzaPlanta.crea(cesped()))
	padre.add_child(prado(1.0))
