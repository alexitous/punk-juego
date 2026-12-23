class_name PenduloMarca
extends Node3D
## Relojito tenue en el suelo que ensenna a donde se volveria al rebobinar. Si nadie la renueva, se borra sola:
## asi desaparece al cambiar de modo o de fruta.

const RADIO := 0.55
const OLVIDA := 0.12         ## segundos sin noticias

var _esfera: MeshInstance3D
var _reloj: ShaderMaterial
var _sin_ver := 0.0
var _t := 0.0


func _ready() -> void:
	_esfera = PenduloPiezas.esfera(RADIO, {"opaco": 0.25, "trazo": 1.9, "aro": PenduloPiezas.AZUL, "alfa": 0.0})
	_esfera.position.y = 0.011
	_reloj = _esfera.material_override
	add_child(_esfera)


func ve(donde: Vector3, fuerza: float) -> void:
	_sin_ver = 0.0
	global_position = Vector3(donde.x, maxf(donde.y, 0.0), donde.z)
	_esfera.visible = fuerza > 0.02
	_reloj.set_shader_parameter("alfa", fuerza)


func _physics_process(dt: float) -> void:
	_sin_ver += dt
	_t += dt
	if _sin_ver > OLVIDA:
		queue_free()
		return
	if _esfera.visible:   # las agujas van hacia atras
		_reloj.set_shader_parameter("minuto", fposmod(-_t * 0.45, 1.0))
		_reloj.set_shader_parameter("hora", fposmod(-_t * 0.0375, 1.0))
