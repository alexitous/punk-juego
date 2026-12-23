class_name Domo
extends Barrera
## Esfera de celdas hexagonales alrededor de su duenno. Aparta a los personajes, para los proyectiles y se mueve con el.

const RADIO := 2.05
const CENTRO := 0.25           ## altura del centro de la esfera
const NACE := 0.26             ## segundos que tarda en formarse
const MUERE := 0.42

static var _malla: ArrayMesh

var _frentes: Array[ShaderMaterial] = []
var _piso: ShaderMaterial
var _edad := 0.0
var _fin := -1.0
var _golpes: Array[Vector4] = []   ## direccion del impacto y edad
var _fuerzas: Array[float] = []
var _roce := {}
var _primero := true


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _malla == null:
		_malla = Celdas.esfera(6, -CENTRO / RADIO - 0.12)
	var m := MeshInstance3D.new()
	m.mesh = _malla
	m.scale = Vector3.ONE * RADIO
	m.position.y = CENTRO
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# primero las caras del fondo y encima las de delante
	for s in ["res://sombreadores/barrera_fondo.gdshader", "res://sombreadores/barrera.gdshader"]:
		var q := ShaderMaterial.new()
		q.shader = load(s)
		_frentes.append(q)
	_frentes[0].render_priority = 0
	_frentes[1].render_priority = 1
	_frentes[0].next_pass = _frentes[1]
	m.material_override = _frentes[0]
	add_child(m)
	var aro := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 8.0
	aro.mesh = plano
	aro.position.y = 0.012
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_piso = ShaderMaterial.new()
	_piso.shader = load("res://sombreadores/barrera_suelo.gdshader")
	_piso.set_shader_parameter("radio", sqrt(RADIO * RADIO - CENTRO * CENTRO))
	aro.material_override = _piso
	add_child(aro)
	if duenno:
		global_position = duenno.global_position
		var f := duenno.global_basis.z
		for q in _frentes:
			q.set_shader_parameter("frente", f)
	_pinta()


func bloquea() -> bool:
	return _fin < 0.0


func centro() -> Vector3:
	return (duenno.global_position if duenno else global_position) + Vector3.UP * CENTRO


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	var c := centro()
	var d := Vector2(pos.x - c.x, pos.z - c.z)
	var tope := RADIO + radio_
	if d.length_squared() >= tope * tope:
		return pos
	d = d.normalized() if d.length() > 0.01 else Vector2(0.0, -1.0)
	return Vector3(c.x + d.x * tope, pos.y, c.z + d.y * tope)


func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	var c := centro()
	var r := RADIO + radio_
	var o := a - c
	var d := b - a
	if o.length_squared() <= r * r:   # ya estaba dentro cuando aparecio el domo
		var n0 := o.normalized() if o.length() > 0.01 else Vector3.UP
		return {"punto": c + n0 * RADIO, "normal": n0}
	var aa := d.length_squared()
	var bb := o.dot(d)
	var cc := o.length_squared() - r * r
	var det := bb * bb - aa * cc
	if aa < 1e-9 or det < 0.0:
		return {}
	var t := (-bb - sqrt(det)) / aa
	if t < 0.0 or t > 1.0:
		return {}
	var n := (a + d * t - c).normalized()
	return {"punto": c + n * RADIO, "normal": n}


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	var n := (punto - centro()).normalized()
	_onda(n, fuerza)
	Efectos.chispas(get_parent(), punto + n * 0.05, n, Color(0.83, 1.0, 0.45), 12)
	if duenno and duenno.marcador:
		duenno.marcador.texto(punto + n * 0.25, "BLOQUEADO", Color(0.12, 0.52, 0.47))


func _onda(n: Vector3, fuerza: float) -> void:
	_golpes.push_front(Vector4(n.x, n.y, n.z, 0.0))
	_fuerzas.push_front(fuerza)
	if _golpes.size() > 6:
		_golpes.pop_back()
		_fuerzas.pop_back()


func deshace() -> void:
	_fin = 0.0


func _physics_process(_dt: float) -> void:
	if not bloquea():
		return
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == duenno:
			continue
		var p := expulsa(e.global_position, e.radio)
		if p.is_equal_approx(e.global_position):
			continue
		var fuera := (p - centro())
		fuera.y = 0.0
		fuera = fuera.normalized()
		e.global_position = p
		e.apartado(self, fuera, _primero)
		var ahora := Time.get_ticks_msec()
		if ahora - int(_roce.get(e, -9999)) > 420:
			_roce[e] = ahora
			_onda((fuera * RADIO + Vector3.UP * 0.75).normalized(), 0.45)
	_primero = false


func _process(dt: float) -> void:
	_edad += dt
	if duenno:
		global_position = duenno.get_global_transform_interpolated().origin
	for i in range(_golpes.size() - 1, -1, -1):
		_golpes[i].w += dt
		if _golpes[i].w > 0.8:
			_golpes.remove_at(i)
			_fuerzas.remove_at(i)
	if _fin >= 0.0:
		_fin += dt
		if _fin > MUERE:
			queue_free()
			return
	_pinta()


func _pinta() -> void:
	var forma := clampf(_edad / NACE, 0.0, 1.0)
	var rompe := clampf(_fin / MUERE, 0.0, 1.0)
	var g := PackedVector4Array()
	var f := PackedFloat32Array()
	for i in 6:
		g.append(_golpes[i] if i < _golpes.size() else Vector4(0.0, 1.0, 0.0, 9.0))
		f.append(_fuerzas[i] if i < _fuerzas.size() else 0.0)
	for q in _frentes:
		q.set_shader_parameter("forma", forma)
		q.set_shader_parameter("rompe", rompe)
		q.set_shader_parameter("golpes", g)
		q.set_shader_parameter("fuerzas", f)
	_piso.set_shader_parameter("edad", _edad)
	_piso.set_shader_parameter("rompe", rompe)
