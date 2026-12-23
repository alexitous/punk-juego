class_name PenduloRemanso
extends Node3D
## Burbuja de tiempo: dentro, los rivales y sus proyectiles van a camara lenta; al salir recuperan el suyo.
## Vive por su cuenta y, pase lo que pase con ella, devuelve el tiempo a todos.

const RADIO := 3.4
const DURA := 5.0
const LENTO := 0.22          ## tempo de los rivales
const LENTO_BOLAS := 0.15    ## y de los proyectiles
const NACE := 0.32
const MUERE := 0.45

var quien: Luchador
var _t := 0.0
var _dentro := {}            ## a quien frena ahora mismo
var _reloj: ShaderMaterial
var _velo: ShaderMaterial
static var _media: SphereMesh


func _ready() -> void:
	var e := PenduloPiezas.esfera(RADIO, {"opaco": 0.30, "opaco_lleno": 0.62, "lleno": PenduloPiezas.CELESTE, "con_minutos": 1.0, "forma": 0.0})
	e.position.y = 0.014
	_reloj = e.material_override
	add_child(e)
	if _media == null:
		_media = SphereMesh.new()
		_media.radius = 1.0
		_media.height = 1.0
		_media.is_hemisphere = true
		_media.radial_segments = 48
		_media.rings = 14
	var c := MeshInstance3D.new()
	c.mesh = _media
	c.scale = Vector3.ONE * RADIO
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_velo = ShaderMaterial.new()
	_velo.shader = load("res://sombreadores/pendulo_cupula.gdshader")
	_velo.render_priority = 1
	c.material_override = _velo
	add_child(c)
	_pinta()


func activo() -> bool:
	return _t < DURA


func _physics_process(dt: float) -> void:
	_t += dt
	if not activo():
		_libera()
		return
	var ahora := {}
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando != quien.bando and _cubre(e.global_position + Vector3.UP * 0.2) and not _tapado(e):
			ahora[e] = LENTO
	for n in get_tree().get_nodes_in_group(Proyectil.GRUPO):
		var de: Variant = n.get("de")
		if is_instance_valid(de) and de.bando != quien.bando and _cubre(n.global_position):
			ahora[n] = LENTO_BOLAS
	for n: Node in ahora:
		PenduloTempo.pon(n, get_instance_id(), ahora[n])
	for n: Variant in _dentro:
		if is_instance_valid(n) and not ahora.has(n):
			PenduloTempo.quita(n, get_instance_id())
	_dentro = ahora


func _cubre(p: Vector3) -> bool:
	return p.distance_squared_to(global_position) < RADIO * RADIO


## Lo que protege una barrera ajena no se frena
func _tapado(e: Luchador) -> bool:
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		var b := n as Barrera
		if b.duenno != quien and b.bloquea() and not b.corta(global_position + Vector3.UP * 0.6, e.pecho(), 0.0).is_empty():
			return true
	return false


func _libera() -> void:
	for n: Variant in _dentro:
		if is_instance_valid(n):
			PenduloTempo.quita(n, get_instance_id())
	_dentro.clear()


func _exit_tree() -> void:
	_libera()


func _process(_dt: float) -> void:
	if _t > DURA + MUERE:
		queue_free()
		return
	_pinta()


func _pinta() -> void:
	var forma := clampf(_t / NACE, 0.0, 1.0)
	var rompe := clampf((_t - DURA) / MUERE, 0.0, 1.0)
	_reloj.set_shader_parameter("forma", forma)
	_reloj.set_shader_parameter("rompe", rompe)
	# las agujas llegan corriendo y se quedan casi paradas; el sector celeste es el tiempo que le queda
	_reloj.set_shader_parameter("minuto", 0.12 + _t * 0.012 - 1.6 * exp(-_t * 5.0))
	_reloj.set_shader_parameter("hora", 0.80 + _t * 0.002 - 0.3 * exp(-_t * 5.0))
	_reloj.set_shader_parameter("llena", clampf(1.0 - _t / DURA, 0.0, 1.0))
	_velo.set_shader_parameter("forma", 1.0 - pow(1.0 - forma, 2.0))
	_velo.set_shader_parameter("rompe", rompe)


static func muestra(padre: Node3D) -> void:
	var r := PenduloRemanso.new()
	r._t = 1.0
	padre.add_child(r)
	r.set_process(false)
	r.set_physics_process(false)
