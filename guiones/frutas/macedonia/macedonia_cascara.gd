class_name MacedoniaCascara
extends MoldeTrampa
## Una cascara de platano en el suelo. Quien la pisa patina hacia donde iba y cae sentado; quien la tiro, tambien.

const VUELA := 0.34
const SUELO := 0.8             ## segundos sentado
const DANO := 3.0
const PATINA := 9.6            ## metros por segundo con que sale: casi tres metros

var _de := Vector3.ZERO
var _malla: MeshInstance3D
var _giro := 0.0


## Sale de `de` y cae ahi
static func deja(quien_: Luchador, id_: String, de: Vector3, donde: Vector3) -> MacedoniaCascara:
	var c := MacedoniaCascara.new()
	c._de = de
	c.radio = 0.62
	c.arma = VUELA + 0.06
	c.dura = 9.0
	c.suya = true
	c._giro = randf() * TAU
	c.queda(quien_, id_, donde)
	tope(quien_, "cascaras", 6)
	tope(quien_, "frutazo", 3)
	return c


func _forma() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_malla = ComunMalla.pieza(MacedoniaPiezas.cascara(), 0.0040)
	add_child(_malla)
	_coloca()


func _coloca() -> void:
	var u := clampf(t / VUELA, 0.0, 1.0)
	_malla.position = (_de - position).lerp(Vector3.ZERO, u) + Vector3.UP * 0.9 * 4.0 * u * (1.0 - u) * 0.6
	_malla.rotation = Vector3((1.0 - u) * 7.0, _giro + (1.0 - u) * 5.0, 0.0)
	var bota := 0.24 * sin(clampf((t - VUELA) / 0.20, 0.0, 1.0) * PI)      # se despanzurra al caer
	var seca := smoothstep(dura - 0.4, dura, t)
	_malla.scale = Vector3(1.0 + bota, 1.0 - bota, 1.0 + bota) * maxf(0.001, 1.0 - seca)


func _process(_dt: float) -> void:
	if not saltada:
		_coloca()


func _salta(e: Luchador) -> void:
	var va := Comun.llano(e.velocity)
	if va.length() < 0.6:
		va = Comun.llano(e.global_basis.z)
	va = va.normalized()
	if e != quien:
		Comun.hiere(quien, id, e, DANO, va, 0.0)
	ComunTumbo.tira(e, SUELO, va, PATINA)
	Efectos.humo(get_parent(), e.global_position + Vector3.UP * 0.1, Comun.POLVO, 5, 0.16, 2.4, 0.4, 0.3)
	Comun.sacude(quien, global_position, 0.02, 0.2)
	# la cascara sale volando hacia atras
	ComunTrozos.lanza(get_parent(), "cascara", [[global_position + Vector3.UP * 0.2, -va * 2.6 + Vector3.UP * 4.6, 0.42, MacedoniaPiezas.AMARILLO], [global_position + Vector3.UP * 0.2, -va * 1.4 + Vector3.UP * 5.4, 0.30, MacedoniaPiezas.CREMA]], 1.0)
	queue_free()
