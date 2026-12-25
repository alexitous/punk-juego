extends Node3D
## Lo que se mueve en Luna Nacar: cinco esquirlas de la luna que no acaban de caer, flotando sobre la grieta y girando muy poco, y petalos que cruzan despacio alrededor
## de donde este la camara. No choca nada.
## Es un solo dibujo: una malla (viva.glb) con un hueso por pieza. La hace islas/luna_nacar/viva.py del generador con los mismos vertices que los de la isla, y se pinta
## con el mismo sombreador, como la noria de Cascabel.

const ESQUIRLAS: Array[Vector3] = [Vector3(-1.2, 17.0, -28.5), Vector3(2.4, 23.5, -23.0), Vector3(-4.0, 30.0, -17.5), Vector3(4.6, 36.5, -12.5), Vector3(-1.0, 42.0, -8.0)]
const SUBE := 0.55             ## metros que suben y bajan
const VUELTA := 95.0           ## segundos en dar una vuelta la mas lenta
const PETALOS := 28
const VIENTO := Vector3(1.15, -0.16, -0.62)      ## metros por segundo
const CERCA := 6.0             ## a menos metros de la camara no se ven: taparian a quien pelea
const CAJA := Vector3(46.0, 7.5, 46.0)           ## alrededor de la camara: el petalo que sale por un lado entra por el otro

var _reloj := 0.0
var _huesos: Skeleton3D
var _es := PackedInt32Array()
var _pe := PackedInt32Array()
var _sale: Array[Vector3] = []      ## de donde sale cada petalo


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var viva: Node = load("res://islas/luna_nacar/viva.glb").instantiate()
	add_child(viva)
	var malla: MeshInstance3D = viva.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-160.0, -2.0, -160.0), Vector3(320.0, 60.0, 320.0))      # los petalos van con quien juega
	_huesos = viva.find_children("*", "Skeleton3D", true, false)[0]
	var azar := RandomNumberGenerator.new()
	azar.seed = 1084
	for i in ESQUIRLAS.size():
		_es.append(_huesos.find_bone("esquirla%d" % i))
	for i in PETALOS:
		_pe.append(_huesos.find_bone("petalo%d" % i))
		_sale.append(Vector3(azar.randf() * CAJA.x, azar.randf() * CAJA.y, azar.randf() * CAJA.z))
	_coloca()


## La de la isla. En UV2 no va un mapa, sino cuanto sol y cuanto cielo le toca a cada vertice: una rampa
func _pintura() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa.gdshader")
	mat.set_shader_parameter("capas", load(IslaDatos.COMUN + "capas.png"))
	if Escenario.actual:
		Escenario.actual._de_isla(mat)
	var im := Image.create(36, 36, false, Image.FORMAT_RG8)
	for y in 36:
		for x in 36:
			im.set_pixel(x, y, Color(x / 35.0, y / 35.0, 0.0))
	mat.set_shader_parameter("luz", ImageTexture.create_from_image(im))
	return mat


func _process(dt: float) -> void:
	_reloj += dt
	_coloca()


func _coloca() -> void:
	for i in _es.size():
		var t := _reloj * (1.0 - 0.09 * i)
		_huesos.set_bone_pose_position(_es[i], ESQUIRLAS[i] + Vector3.UP * SUBE * sin(t * 0.42 + i * 1.9))
		_huesos.set_bone_pose_rotation(_es[i], Quaternion(Vector3.UP, TAU * t / VUELTA + i * 2.2) * Quaternion(Vector3(0.6, 0.0, 0.8), 0.35 + 0.16 * sin(t * 0.31 + i)))
	var ojo := get_viewport().get_camera_3d()
	var c := ojo.global_position if ojo != null else Vector3.ZERO
	var medio := CAJA * 0.5
	for i in _pe.size():
		var p := _sale[i] + VIENTO * (_reloj * (0.8 + 0.05 * (i % 9))) + Vector3(0.5 * sin(_reloj * 0.7 + i), 0.35 * sin(_reloj * 1.1 + i * 2.0), 0.4 * sin(_reloj * 0.6 + i * 3.0))
		var x := fposmod(p.x - c.x + medio.x, CAJA.x) - medio.x
		var z := fposmod(p.z - c.z + medio.z, CAJA.z) - medio.z
		var y := fposmod(p.y, CAJA.y)
		var borde := minf(minf(medio.x - absf(x), medio.z - absf(z)) * 0.35, minf(y, CAJA.y - y) * 1.4)      # en los bordes de la caja, encoge
		borde = minf(borde, (Vector3(x, y + 0.15 - c.y, z).length() - CERCA) * 0.4)      # y pegado a la camara, tambien: a un metro tapaba media pantalla
		_huesos.set_bone_pose_position(_pe[i], Vector3(c.x + x, y + 0.15, c.z + z))
		_huesos.set_bone_pose_rotation(_pe[i], Quaternion(Vector3(0.3, 0.9, 0.3).normalized(), _reloj * (0.6 + 0.05 * (i % 7)) + i) * Quaternion(Vector3.RIGHT, _reloj * (1.1 + 0.08 * (i % 5)) + i * 1.7))
		_huesos.set_bone_pose_scale(_pe[i], Vector3.ONE * clampf(borde, 0.01, 1.0))
