class_name Proyectil
extends Node3D
## Bola que lanza el enemigo de entrenamiento. La paran las barreras y hace dano al jugador.

const RADIO := 0.15

var de: Luchador
var velocidad := Vector3.ZERO
var dano := 9.0

var _edad := 0.0
static var _malla: SphereMesh
static var _pintura: ShaderMaterial


func _ready() -> void:
	if _malla == null:
		_malla = SphereMesh.new()
		_malla.radius = RADIO
		_malla.height = RADIO * 2.0
		_malla.radial_segments = 14
		_malla.rings = 8
		_pintura = Aspecto.liso(Color(0.93, 0.36, 0.16), 0.016)
	var m := MeshInstance3D.new()
	m.mesh = _malla
	m.material_override = _pintura
	add_child(m)


func _physics_process(dt: float) -> void:
	_edad += dt
	velocidad.y -= 3.2 * dt
	var a := global_position
	var b := a + velocidad * dt
	if Barrera.detiene(get_tree(), a, b, RADIO, de) != null:
		queue_free()
		return
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == de or e.bando == de.bando or not e.en_pie():
			continue
		var eje := Vector3(e.global_position.x, clampf(b.y, e.global_position.y + 0.2, e.global_position.y + e.alto - 0.1), e.global_position.z)
		if eje.distance_to(b) < e.radio + RADIO:
			e.recibe(dano, velocidad, 2.4)
			Efectos.chispas(get_parent(), b, -velocidad.normalized(), Color(0.98, 0.55, 0.25), 12)
			queue_free()
			return
	global_position = b
	if b.y < RADIO or _edad > 4.0:
		Efectos.chispas(get_parent(), b, Vector3.UP, Color(0.98, 0.55, 0.25), 7)
		queue_free()
