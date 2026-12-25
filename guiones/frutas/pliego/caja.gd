class_name PliegoCaja
extends Node3D
## La caja de carton: se pliega en el aire, le cae encima y anda a saltitos con el debajo. Al acabar se abre como un recortable o queda aplastada.
## Vigila que el personaje no se quede escondido si la tecnica desaparece a medias.

enum Fase { CAE, PUESTA, ABRE, APLASTADA }

const PLIEGA := 0.27           ## segundos en hacerse caja, en el aire
const CAE := 0.15              ## y en caer
const DESDE := 1.95            ## metros sobre el suelo: justo encima de la cabeza
const ABRE := 0.24
const QUEDA := 0.75            ## segundos que el carton sigue en el suelo
const ENCOGE := 0.22

var quien: Luchador
var fase := Fase.CAE
var _t := 0.0
var _reloj := 0.0
var _anda := 0.0               ## fase del bamboleo
var _bota := 0.0
var _q: ShaderMaterial
var _carton: MeshInstance3D
var _ojos: Array[MeshInstance3D] = []
var _mira := Vector2.ZERO


static func pon(j: Jugador) -> PliegoCaja:
	var c := PliegoCaja.new()
	c.sobre(j)
	return c


## Le cae encima a ese, que tiene que estar ya en la escena
func sobre(a: Luchador) -> void:
	quien = a
	_monta()
	position = a.global_position
	rotation.y = _rumbo()
	a.get_parent().add_child(self)
	_coloca()


func _rumbo() -> float:
	return (quien as Jugador).rumbo


func _rapidez() -> float:
	return (quien as Jugador).rapidez


## Un respingo
func bota() -> void:
	_bota = 1.0


func _monta() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_q = PliegoPapel.pintura({"pliega": 0.0, "alza": 0.06, "solapa": 0.25, "grosor": 0.0072})
	_carton = PliegoPapel.pieza(PliegoFiguras.caja(), _q)
	_carton.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_carton)
	for s: float in [1.0, -1.0]:
		var o := PliegoPapel.pieza(PliegoFiguras.ojos(), PliegoPapel.pintura())
		o.position = Vector3(0.0, PliegoFiguras.CAJA.y * 0.63, s * (PliegoFiguras.CAJA.z * 0.5 + 0.016))
		o.rotation.y = 0.0 if s > 0.0 else PI
		o.visible = false
		_carton.add_child(o)
		_ojos.append(o)


static func muestra(padre: Node3D) -> void:
	var c := PliegoCaja.new()
	c._monta()
	c._q.set_shader_parameter("pliega", 1.0)
	for o in c._ojos:
		o.visible = true
	padre.add_child(c)
	c.set_process(false)


func puesta() -> bool:
	return fase == Fase.PUESTA


## Las cuatro paredes caen hacia fuera
func abre() -> void:
	if fase == Fase.PUESTA or fase == Fase.CAE:
		fase = Fase.ABRE
		_t = 0.0
		_cierra_los_ojos()


## Un golpe la deja como un acordeon
func aplasta() -> void:
	if fase == Fase.PUESTA or fase == Fase.CAE:
		fase = Fase.APLASTADA
		_t = 0.0
		_cierra_los_ojos()
		Efectos.chispas(get_parent(), global_position + Vector3.UP * 0.5, Vector3.UP, PliegoPapel.ESTRAZA, 16)
		PliegoRestos.revienta(get_parent(), global_position + Vector3.UP * 0.8, 4, 2.6, 0.13, [PliegoPapel.ESTRAZA, PliegoPapel.BERMELLON, PliegoPapel.ESTRAZA])


func _cierra_los_ojos() -> void:
	for o in _ojos:
		o.visible = false


func _process(dt: float) -> void:
	_t += dt
	_reloj += dt
	_coloca()
	if fase == Fase.CAE and _t >= PLIEGA + CAE:
		fase = Fase.PUESTA
		_t = 0.0
		bota()
	if fase == Fase.PUESTA:
		_pasea(dt)
	elif fase == Fase.ABRE and _t > ABRE + QUEDA + ENCOGE or fase == Fase.APLASTADA and _t > 0.14 + QUEDA + ENCOGE:
		queue_free()


func _coloca() -> void:
	match fase:
		Fase.CAE:
			global_position = quien.get_global_transform_interpolated().origin if is_instance_valid(quien) else global_position
			var u := clampf((_t - PLIEGA) / CAE, 0.0, 1.0)
			_carton.position.y = DESDE * (1.0 - u * u)
			_q.set_shader_parameter("pliega", PliegoPapel.a_golpes(_t / PLIEGA, 3))
		Fase.ABRE:
			_q.set_shader_parameter("pliega", 1.0 - smoothstep(0.0, 1.0, _t / ABRE))
			_carton.position.y = 0.0
			_carton.rotation = Vector3.ZERO
			_carton.scale = Vector3.ONE * maxf(0.001, 1.0 - smoothstep(0.0, 1.0, (_t - ABRE - QUEDA) / ENCOGE))
		Fase.APLASTADA:
			var u := clampf(_t / 0.14, 0.0, 1.0)
			_carton.position.y = 0.0
			_carton.rotation = Vector3(0.0, 0.3 * u, 0.0)
			var k := maxf(0.001, 1.0 - smoothstep(0.0, 1.0, (_t - 0.14 - QUEDA) / ENCOGE))
			_carton.scale = Vector3((1.0 + 0.22 * u) * k, (lerpf(1.0, 0.13, u * u) + 0.10 * exp(-(_t - 0.14) * 14.0) * sin(maxf(0.0, _t - 0.14) * 50.0)) * k, (1.0 + 0.14 * u) * k)


## Debajo va el: anda a saltitos, ladeandose a cada paso, y parado asoma los ojos y mira a los lados
func _pasea(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	var p := quien.get_global_transform_interpolated().origin
	global_position = p
	rotation.y = lerp_angle(rotation.y, _rumbo(), 1.0 - exp(-10.0 * dt))
	var va := clampf(_rapidez() / 1.8, 0.0, 1.0)
	_anda += dt * 13.0 * va
	_bota = maxf(0.0, _bota - dt * 4.0)
	var salto := sin(_bota * PI * 3.0) * _bota * 0.16
	_carton.position.y = absf(sin(_anda)) * 0.13 * va
	_carton.rotation = Vector3(0.0, 0.0, sin(_anda) * 0.13 * va + sin(_reloj * 2.3) * 0.012)
	_carton.scale = Vector3(1.0 + salto * 0.6, 1.0 - salto, 1.0 + salto * 0.6)
	var parpadea := fmod(_reloj, 1.9) > 1.80
	_mira = _mira.lerp(Vector2(signf(sin(_reloj * 1.7)) * 0.075, 0.0) if va < 0.3 else Vector2.ZERO, 1.0 - exp(-12.0 * dt))
	for i in 2:
		_ojos[i].visible = true
		_ojos[i].position.x = _mira.x
		_ojos[i].scale = Vector3(1.0, 0.12 if parpadea else 1.0, 1.0)
