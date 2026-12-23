class_name Prensa
extends Barrera
## Domo que encierra a un enemigo y se encoge hasta aplastarlo. No tiene duenno: estorba a todos, tambien a quien lo lanza.

const DURA := 3.0              ## segundos desde que brota hasta que aplasta
const DANO := 45.0
const RADIO := 1.9             ## al brotar
const RADIO_FINAL := 0.42      ## justo antes de estallar
const ALTO := 2.15             ## altura libre al brotar
const ALTO_FINAL := 0.50
const HUNDE := 0.13            ## altura del centro, en radios: el corte con el suelo no cambia al encoger
const NACE := 0.34             ## segundos que tarda en formarse
const MUERE := 0.42            ## si se deshace sin aplastar
const ESTALLA := 0.62          ## lo que vuelan los trozos
const FOGONAZO := 0.20
const EMPUJA := 9.0            ## m/s con que aparta a quien lo lanza, si estaba pegado al enemigo
const SACUDE := 0.34           ## segundos de sacudida de la camara
const TIEMBLA := 0.085         ## metros que se mueve la camara

static var _malla: ArrayMesh
static var _plano: PlaneMesh
static var _cuadro: QuadMesh

var quien: Luchador            ## quien la lanza
var cautivo: Luchador

var _t := 0.0
var _fin := -1.0
var _aplastado := false
var _muestra := false              ## copia quieta para la carga
var _cuerpo: MeshInstance3D
var _estrella: MeshInstance3D
var _frentes: Array[ShaderMaterial] = []
var _piso: ShaderMaterial
var _golpes: Array[Vector4] = []   ## direccion del impacto y edad
var _fuerzas: Array[float] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _malla == null:
		_malla = Celdas.esfera(5, -HUNDE - 0.12)
		_plano = PlaneMesh.new()
		_plano.size = Vector2.ONE * 8.0
		_cuadro = QuadMesh.new()
		_cuadro.size = Vector2.ONE * 2.0
	# primero las caras del fondo y encima las de delante
	for s in ["res://sombreadores/prensa_fondo.gdshader", "res://sombreadores/prensa.gdshader"]:
		var q := ShaderMaterial.new()
		q.shader = load(s)
		q.render_priority = _frentes.size()
		_frentes.append(q)
	_frentes[0].next_pass = _frentes[1]
	_cuerpo = _pieza(_malla, _frentes[0])
	_piso = ShaderMaterial.new()
	_piso.shader = load("res://sombreadores/prensa_suelo.gdshader")
	_piso.set_shader_parameter("inicial", _huella(RADIO))
	_pieza(_plano, _piso).position.y = 0.012
	var luz := ShaderMaterial.new()
	luz.shader = load("res://sombreadores/prensa_destello.gdshader")
	luz.render_priority = 2
	_estrella = _pieza(_cuadro, luz)
	_estrella.position.y = 0.55
	_muestra = cautivo == null
	_estrella.visible = _muestra   # en el juego, solo al aplastar
	if not _muestra:
		global_position = cautivo.global_position
		cautivo.preso = true
	_pinta()


func _pieza(malla: Mesh, pintura: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = pintura
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 2.0
	add_child(m)
	return m


func _exit_tree() -> void:
	_suelta_preso()
	_mueve_lente(Vector2.ZERO)


func bloquea() -> bool:
	return _fin < 0.0


## 0..1: lo que ha encogido. Primero despacio y al final deprisa
func avance() -> float:
	var u := clampf(_t / DURA, 0.0, 1.0)
	return 0.25 * u + 0.75 * pow(u, 3.2)


func radio_ahora() -> float:
	return lerpf(RADIO, RADIO_FINAL, avance())


func alto_ahora() -> float:
	return lerpf(ALTO, ALTO_FINAL, avance())


## Semiejes de la cupula
func _semi() -> Vector3:
	var v := alto_ahora() / (1.0 + HUNDE)
	return Vector3(radio_ahora(), v, radio_ahora())


func centro() -> Vector3:
	return global_position + Vector3.UP * _semi().y * HUNDE


## Radio de la cupula a la altura del suelo
func _huella(r: float) -> float:
	return r * sqrt(1.0 - HUNDE * HUNDE)


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	var d := Vector2(pos.x - global_position.x, pos.z - global_position.z)
	var tope := radio_ahora() + radio_
	if d.length_squared() >= tope * tope:
		return pos
	d = d.normalized() if d.length() > 0.01 else Vector2(0.0, -1.0)
	return Vector3(global_position.x + d.x * tope, pos.y, global_position.z + d.y * tope)


func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	var c := centro()
	var s := _semi()
	var e := s + Vector3.ONE * radio_
	# en el espacio en que la cupula es una esfera de radio 1
	var o := (a - c) / e
	var d := (b - a) / e
	var t := 0.0
	if o.length_squared() > 1.0:
		var aa := d.length_squared()
		var bb := o.dot(d)
		var det := bb * bb - aa * (o.length_squared() - 1.0)
		if aa < 1e-9 or det < 0.0:
			return {}
		t = (-bb - sqrt(det)) / aa
		if t < 0.0 or t > 1.0:
			return {}
	# si ya estaba dentro tampoco sale
	var n := (o + d * t).normalized() if o.length() > 0.01 else Vector3.UP
	return {"punto": c + n * s, "normal": (n / s).normalized()}


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	var n := (punto - centro()) / _semi()
	_onda(n.normalized(), fuerza)
	Efectos.chispas(get_parent(), punto + n * 0.05, n.normalized(), Color(0.83, 1.0, 0.45), 10)


func al_rozar(_e: Luchador, fuera: Vector3) -> void:
	_onda((fuera + Vector3.UP * 0.4).normalized(), 0.45)


func _onda(n: Vector3, fuerza: float) -> void:
	_golpes.push_front(Vector4(n.x, n.y, n.z, 0.0))
	_fuerzas.push_front(fuerza)
	if _golpes.size() > 4:
		_golpes.pop_back()
		_fuerzas.pop_back()


## Se rompe antes de tiempo, sin hacer dano
func deshace() -> void:
	if _fin < 0.0:
		_fin = 0.0
		_suelta_preso()


func _suelta_preso() -> void:
	if is_instance_valid(cautivo) and cautivo.preso:
		cautivo.preso = false


func _aplasta() -> void:
	_fin = 0.0
	_aplastado = true
	_estrella.visible = true
	cautivo.recibe(DANO, Vector3.ZERO, 0.0)
	_suelta_preso()


func _physics_process(dt: float) -> void:
	if not bloquea():
		return
	if not is_instance_valid(cautivo) or not cautivo.en_pie():
		deshace()
		return
	_t += dt
	if _t > DURA - dt * 0.5:
		_t = DURA
		_aplasta()
		return
	cautivo.techo = alto_ahora() - 0.07
	# clavado en el centro, aunque otra barrera quiera apartarlo
	cautivo.global_position = Vector3(global_position.x, cautivo.global_position.y, global_position.z)
	aparta([cautivo, quien])
	# a quien lo lanza lo saca empujando, no de un salto: la camara va con el
	if quien:
		quien.global_position = quien.global_position.move_toward(expulsa(quien.global_position, quien.radio), EMPUJA * dt)


func _process(dt: float) -> void:
	for i in range(_golpes.size() - 1, -1, -1):
		_golpes[i].w += dt
		if _golpes[i].w > 0.8:
			_golpes.remove_at(i)
			_fuerzas.remove_at(i)
	if _fin >= 0.0:
		_fin += dt
		if _fin > (ESTALLA if _aplastado else MUERE):
			queue_free()
			return
		if _aplastado:
			_estrella.visible = _fin < FOGONAZO
			var k := maxf(0.0, 1.0 - _fin / SACUDE)
			_mueve_lente(Vector2(sin(_fin * 97.0), cos(_fin * 74.0)) * TIEMBLA * k * k)
	_pinta()


## Sacudida: desplaza la lente sin tocar lo que hace la camara
func _mueve_lente(d: Vector2) -> void:
	var j := quien as Jugador
	if j and j.camara:
		var cerca := clampf(8.0 / maxf(1.0, j.global_position.distance_to(global_position)), 0.45, 1.0) if is_inside_tree() else 1.0
		j.camara.lente.h_offset = d.x * cerca
		j.camara.lente.v_offset = d.y * cerca


func _pinta() -> void:
	var s := _semi()
	_cuerpo.scale = s
	_cuerpo.position.y = s.y * HUNDE
	var aprieta := smoothstep(0.25, 0.90, _t / DURA)
	var cierra := smoothstep(0.74, 0.985, _t / DURA)
	var rompe := clampf(_fin / (ESTALLA if _aplastado else MUERE), 0.0, 1.0)
	var g := PackedVector4Array()
	var f := PackedFloat32Array()
	for i in 4:
		g.append(_golpes[i] if i < _golpes.size() else Vector4(0.0, 1.0, 0.0, 9.0))
		f.append(_fuerzas[i] if i < _fuerzas.size() else 0.0)
	for q in _frentes:
		q.set_shader_parameter("forma", 1.0 if _muestra else clampf(_t / NACE, 0.0, 1.0))
		q.set_shader_parameter("aprieta", aprieta)
		q.set_shader_parameter("cierra", cierra)
		q.set_shader_parameter("rompe", rompe)
		q.set_shader_parameter("vuelo", 3.8 if _aplastado else 0.42)
		q.set_shader_parameter("caida", 3.2 if _aplastado else 0.25)
		q.set_shader_parameter("trozo", 1.7 if _aplastado else 1.0)
		q.set_shader_parameter("golpes", g)
		q.set_shader_parameter("fuerzas", f)
	_piso.set_shader_parameter("radio", _huella(s.x))
	_piso.set_shader_parameter("edad", _t)
	_piso.set_shader_parameter("aprieta", aprieta)
	_piso.set_shader_parameter("borra", 0.0 if _aplastado else rompe)
	_piso.set_shader_parameter("golpe", _fin if _aplastado else -1.0)
	(_estrella.material_override as ShaderMaterial).set_shader_parameter("edad", clampf(_fin / FOGONAZO, 0.0, 1.0) if _aplastado else 0.3)
