class_name AnilloNimbo
extends Node3D
## Anillo de nubes de la Tormenta: gira despacio por encima del personaje y lo sigue. Las bolas que taparian la vista se encogen solas.

const FORMA := 0.55
const ROMPE := 0.7
const GIRA := 0.22            ## radianes por segundo
const BOLAS := 27

static var _malla: ArrayMesh

var quien: Jugador
var altura := 4.5
var radio := 7.0
var _nube: MeshInstance3D
var _t := 0.0
var _fin := -1.0
var _foco := Vector4.ZERO
var _aprieta := 0.0


static func crea(j: Jugador, altura_: float, radio_: float) -> AnilloNimbo:
	var a := _hazlo(radio_)
	a.quien = j
	a.altura = altura_
	a.radio = radio_
	a.position = j.global_position + Vector3.UP * altura_
	j.get_parent().add_child(a)
	return a


static func _hazlo(radio_: float) -> AnilloNimbo:
	if _malla == null:
		_malla = CumuloNimbo.malla(_reparte(radio_), 14, 5)
	var a := AnilloNimbo.new()
	a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	a._nube = CumuloNimbo.pieza(_malla)
	a._nube.extra_cull_margin = 3.0
	var q: ShaderMaterial = a._nube.material_override
	q.set_shader_parameter("aparta", 1.0)
	q.set_shader_parameter("forma", 0.0)
	q.set_shader_parameter("grosor", 0.017)
	a.add_child(a._nube)
	return a


static func muestra(padre: Node3D) -> void:
	var a := _hazlo(7.0)
	(a._nube.material_override as ShaderMaterial).set_shader_parameter("forma", 1.0)
	padre.add_child(a)
	a.set_process(false)


## Nueve nubes de tres bolas: la grande, otra al lado y un copete encima, con tamanos distintos
static func _reparte(radio_: float) -> Array[Vector4]:
	var l: Array[Vector4] = []
	for i in BOLAS:
		var grupo := i / 3
		var cual := i % 3
		var lado := 1.0 if grupo % 2 == 0 else -1.0
		var talla := 1.0 + 0.13 * sin(grupo * 4.1)
		var a: float = TAU * (grupo + [0.0, 0.40, 0.17][cual] * lado * talla) / (BOLAS / 3.0)
		var r: float = radio_ + [0.0, 0.25, 0.10][cual] + 0.30 * sin(grupo * 2.4)
		l.append(Vector4(cos(a) * r, talla * [0.34, 0.22, 1.02][cual], sin(a) * r, talla * [1.22, 1.00, 0.80][cual]))
	return l


## Punto de la panza del anillo por ese lado, mas o menos desviado
func boca(hacia: Vector3, desvio := 0.0) -> Vector3:
	var d := TrazosNimbo.llano(hacia - global_position)
	d = d.normalized() if d.length() > 0.3 else Vector3(sin(_t * 9.0), 0.0, cos(_t * 9.0))
	return Vector3(global_position.x, global_position.y, global_position.z) + d.rotated(Vector3.UP, desvio) * radio


## Se enciende solo la nube de la que sale el rayo: con todo el anillo a la vez, cada 0,35 s, molestaria a la vista
func relampago(donde: Vector3) -> void:
	_foco = Vector4(donde.x, donde.y, donde.z, 1.0)


## Se encoge y se enciende: va a caer el grande
func carga() -> void:
	_aprieta = 1.0


func rompe() -> void:
	if _fin < 0.0:
		_fin = 0.0


func _process(dt: float) -> void:
	_t += dt
	_foco.w = maxf(0.0, _foco.w - dt * 5.0)
	if is_instance_valid(quien):
		global_position = quien.get_global_transform_interpolated().origin + Vector3.UP * altura
	rotation.y += GIRA * dt
	var q: ShaderMaterial = _nube.material_override
	q.set_shader_parameter("forma", clampf(_t / FORMA, 0.0, 1.0))
	q.set_shader_parameter("destello", clampf(_aprieta * 0.9, 0.0, 1.0))
	q.set_shader_parameter("foco", Vector4(_foco.x, _foco.y, _foco.z, minf(1.0, _foco.w * 1.4)))
	q.set_shader_parameter("aprieta", _aprieta)
	q.set_shader_parameter("cuerpo", global_position + Vector3.UP * (1.3 - altura))
	if _fin >= 0.0:
		_fin += dt
		_aprieta = maxf(0.0, _aprieta - dt * 5.0)
		q.set_shader_parameter("rompe", clampf(_fin / ROMPE, 0.0, 1.0))
		if _fin > ROMPE:
			queue_free()
