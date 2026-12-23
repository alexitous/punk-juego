class_name CamaraTercera
extends Node3D
## Camara en tercera persona: sigue al jugador con suavidad, se gira arrastrando y acompana los giros al correr.

const DISTANCIA := 3.6
const ALTURA := 1.22
const CAMPO := 52.0            ## grados que abarca de arriba abajo
const CAMPO_ALTO := 66.0       ## y con la pantalla en vertical: con 52, a los lados solo se verian 12 grados
const SENSIBILIDAD := 0.0052   ## radianes por unidad de pantalla
const CABECEO_MIN := -0.16
const CABECEO_MAX := 1.05

var objetivo: Node3D
var guinada := 0.0
var cabeceo := 0.20
var distancia := DISTANCIA
var lente := Camera3D.new()

var _sin_tocar := 99.0
var _foco := Vector3.ZERO
var _extra := 0.0
var aleja := 0.0            ## metros de mas, para que quepa el domo
var _aleja := 0.0
var lado := 0.0             ## metros que se aparta a la derecha, para apuntar por encima del hombro
var _lado := 0.0
var _sacude := 0.0
var _sacude_dura := 0.3
var _reloj := 0.0
var _tope := 99.0           ## metros que dejan las paredes de la villa


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lente.fov = CAMPO
	lente.near = 0.08
	lente.far = 260.0
	add_child(lente)
	lente.current = true


## Radianes que se ven a cada lado del centro de la pantalla
func medio_ancho() -> float:
	var v := get_viewport().get_visible_rect().size
	return atan(tan(deg_to_rad(lente.fov * 0.5)) * v.x / maxf(1.0, v.y))


func coloca() -> void:
	_foco = objetivo.global_position + Vector3.UP * ALTURA
	_actualiza(0.0)


func arrastra(d: Vector2) -> void:
	guinada -= d.x * SENSIBILIDAD
	cabeceo = clampf(cabeceo + d.y * SENSIBILIDAD, CABECEO_MIN, CABECEO_MAX)
	_sin_tocar = 0.0


func acerca(factor: float) -> void:
	distancia = clampf(distancia * factor, 2.0, 8.0)
	_sin_tocar = 0.0


## lado: componente lateral del joystick; ritmo: 0 parado, 1 trotando
func acompana(lado: float, ritmo: float, dt: float) -> void:
	_sin_tocar += dt
	if _sin_tocar > 0.6:
		guinada -= lado * ritmo * 0.95 * dt * smoothstep(0.6, 1.4, _sin_tocar)
	_extra = lerpf(_extra, clampf(ritmo - 0.4, 0.0, 1.0), 1.0 - exp(-3.0 * dt))


## Sacudida corta. fuerza en metros: 0.02 un golpe, 0.05 un remate, 0.12 una explosion cercana
func sacude(fuerza: float, dura := 0.3) -> void:
	if fuerza >= _sacude:
		_sacude = fuerza
		_sacude_dura = dura


func _process(dt: float) -> void:
	_actualiza(dt)


func _actualiza(dt: float) -> void:
	if objetivo == null:
		return
	var meta := objetivo.get_global_transform_interpolated().origin + Vector3.UP * ALTURA
	if dt > 0.0:
		_foco.x = lerpf(_foco.x, meta.x, 1.0 - exp(-14.0 * dt))
		_foco.z = lerpf(_foco.z, meta.z, 1.0 - exp(-14.0 * dt))
		_foco.y = lerpf(_foco.y, meta.y, 1.0 - exp(-9.0 * dt))
	var giro := Basis(Vector3.UP, guinada) * Basis(Vector3.RIGHT, -cabeceo)
	_aleja = lerpf(_aleja, aleja, 1.0 - exp(-7.0 * dt))
	var lejos := distancia + _extra * 0.5 + _aleja
	var pantalla := get_viewport().get_visible_rect().size
	if pantalla.x < pantalla.y:
		lejos = lejos * 1.25 + _aleja * 0.8   # en vertical se ve menos a los lados
	_lado = lerpf(_lado, lado, 1.0 - exp(-7.0 * dt))
	var foco := _foco + giro.x * _lado * (0.35 if pantalla.x < pantalla.y else 1.0)   # en vertical sacaria al blanco de la pantalla
	var pos := foco + giro * Vector3(0.0, 0.0, lejos)
	pos.y = maxf(pos.y, 0.22)
	if Escenario.actual:
		pos = _sin_paredes(foco, pos, dt)
	lente.global_transform = Transform3D(Basis.IDENTITY, pos).looking_at(foco + Vector3.UP * 0.05)
	lente.fov = (CAMPO_ALTO if pantalla.x < pantalla.y else CAMPO) + _extra * 5.0
	_reloj += dt
	_sacude *= exp(-dt * 4.0 / _sacude_dura)
	lente.h_offset = sin(_reloj * 83.0) * _sacude
	lente.v_offset = sin(_reloj * 67.0 + 1.3) * _sacude


## No atraviesa las paredes: se acerca en cuanto estorban y vuelve despacio
func _sin_paredes(foco: Vector3, pos: Vector3, dt: float) -> Vector3:
	var e := Escenario.actual
	var pecho := objetivo.global_position + Vector3.UP * ALTURA
	if e.tapa(pecho, foco, Escenario.OJO):   # al apartarse a un lado, o al ir muy deprisa, el foco se mete en la casa
		var c := e.corta(pecho, foco, Escenario.OJO)
		foco = c["punto"] + c["normal"] * (Escenario.OJO + 0.01)
	var v := e.vista(foco, pos)
	_tope = minf(v.x, lerpf(_tope, v.y, 1.0 - exp(-(14.0 if v.y < _tope else 3.5) * dt)) if dt > 0.0 else v.x)
	return foco + (pos - foco).normalized() * _tope
