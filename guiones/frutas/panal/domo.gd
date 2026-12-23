class_name Domo
extends Barrera
## Cupula de vidrio liso alrededor de su duenno. Aparta a los personajes, para los proyectiles y se mueve con el.

const RADIO := 2.05
const CENTRO := 0.25           ## altura del centro de la esfera
const NACE := 0.18             ## segundos que tarda en formarse; protege desde el primero
const MUERE := 0.42

static var _malla: ArrayMesh

var _frentes: Array[ShaderMaterial] = []
var _piso: ShaderMaterial
var _edad := 0.0
var _fin := -1.0
var _golpes: Array[Vector4] = []   ## direccion del impacto y edad
var _fuerzas: Array[float] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _malla == null:
		_malla = Vidrio.cupula(7, -CENTRO / RADIO - 0.05)
	var m := MeshInstance3D.new()
	m.mesh = _malla
	m.scale = Vector3.ONE * RADIO
	m.position.y = CENTRO
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frentes = Vidrio.pinta_cupula()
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
	if _golpes.size() > 4:
		_golpes.pop_back()
		_fuerzas.pop_back()


func deshace() -> void:
	_fin = 0.0


func _physics_process(_dt: float) -> void:
	if bloquea():
		aparta()


func al_rozar(_e: Luchador, fuera: Vector3) -> void:
	_onda((fuera * RADIO + Vector3.UP * 0.75).normalized(), 0.45)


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
	for q in _frentes:
		q.set_shader_parameter("nace", forma)
		q.set_shader_parameter("rompe", rompe)
	Vidrio.impactos(_golpes, _fuerzas, _frentes)
	_piso.set_shader_parameter("edad", _edad)
	_piso.set_shader_parameter("rompe", rompe)
