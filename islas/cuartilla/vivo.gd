extends Node3D
## Lo que se mueve en Cuartilla: la rueda del molino con su espuma, los cuatro mazos que majan la pasta, el humo de la chimenea, los molinillos de las vallas y las cintas del este. No choca nada.
## Son dos dibujos: dos mallas (rueda.glb y molinillos.glb) con un hueso por cosa, que hace islas/cuartilla/mueve.py del generador y se pintan con el sombreador de la isla.
## Por eso son huesos y no un MultiMesh: pediria otra version del programa, y en la web compilarla al llegar se nota.

const D := preload("res://islas/cuartilla/vivo_datos.gd")
const VUELTA := 11.0                          ## segundos que tarda la rueda en dar una vuelta
const GOLPE := 2.2                            ## segundos entre dos golpes del mismo mazo
const ALZA := 0.66                            ## metros que sube
const SUBE := 10.0                            ## segundos que vive una bocanada
const BOCANADAS := 6
const VIENTO := Vector3(4.2, 8.4, 1.6)        ## por donde se va el humo, en metros
const SOPLA := 3.4                            ## radianes por segundo de un molinillo, sin racha

var giro := 0.0
var _reloj := 0.0
var _molino: Skeleton3D
var _valla: Skeleton3D
var _rueda := 0                               ## el hueso de la rueda; detras van los mazos, la espuma y el humo
var _primero := 0                             ## el del primer molinillo; detras, los demas y los nudos de las cintas
var _vueltas := PackedFloat32Array()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mat := _pintura()
	_molino = _cuelga("rueda", mat, AABB(Vector3(-62.0, -1.6, 2.0), Vector3(24.0, 28.0, 21.0)))
	_valla = _cuelga("molinillos", mat, AABB(Vector3(-32.0, 0.5, 0.0), Vector3(116.0, 13.5, 70.0)))
	_rueda = _molino.find_bone("rueda")
	_primero = _valla.find_bone("m0")
	_vueltas.resize(D.MOLINILLOS.size())
	for i in D.MOLINILLOS.size():
		_vueltas[i] = i * 1.1
	_coloca(0.0)


func _cuelga(nombre: String, mat: Material, caja: AABB) -> Skeleton3D:
	var n: Node = load("res://islas/cuartilla/%s.glb" % nombre).instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = mat
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = caja      # se mueva lo que se mueva, no sale de aqui
	return n.find_children("*", "Skeleton3D", true, false)[0]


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
	_coloca(dt)


func _coloca(dt: float) -> void:
	giro = fmod(giro + TAU * dt / VUELTA, TAU)
	var h := _rueda
	_molino.set_bone_pose_rotation(h, Quaternion(Vector3.BACK, giro))
	for i in D.MAZOS.size():      # sube despacio y cae de golpe
		var u := fposmod(_reloj / GOLPE + i * 0.25, 1.0)
		var alto := ALZA * (smoothstep(0.0, 0.74, u) if u < 0.80 else 1.0 - pow((u - 0.80) / 0.12, 2.0) if u < 0.92 else 0.0)
		_molino.set_bone_pose_position(h + 1 + i, D.MAZOS[i] + Vector3.UP * alto)
	h += 1 + D.MAZOS.size()
	_molino.set_bone_pose_scale(h, Vector3.ONE * (1.0 + 0.12 * sin(_reloj * 3.1)) * Vector3(1.0, 1.0 + 0.3 * sin(_reloj * 4.7), 1.0))
	_molino.set_bone_pose_rotation(h, Quaternion(Vector3.UP, 0.18 * sin(_reloj * 1.7)))
	for i in BOCANADAS:
		var u := fposmod(_reloj / SUBE + float(i) / BOCANADAS, 1.0)
		var r := (0.42 + 1.25 * u) * smoothstep(0.0, 0.07, u) * (1.0 - smoothstep(0.72, 1.0, u))
		_molino.set_bone_pose_position(h + 1 + i, D.HUMO + Vector3(VIENTO.x * pow(u, 1.5) + 0.35 * sin(u * 7.0 + i), VIENTO.y * u, VIENTO.z * u))
		_molino.set_bone_pose_scale(h + 1 + i, Vector3.ONE * maxf(r, 0.001))
		_molino.set_bone_pose_rotation(h + 1 + i, Quaternion(Vector3.UP, i * 1.3 + u * 1.4))
	for i in D.MOLINILLOS.size():
		var q := D.MOLINILLOS[i]
		_vueltas[i] = fmod(_vueltas[i] + dt * SOPLA * (1.0 + 0.8 * sin(_reloj * 0.6 + q.x * 0.11)), TAU)
		_valla.set_bone_pose_rotation(_primero + i, Quaternion(Vector3.UP, q.w) * Quaternion(Vector3.BACK, -_vueltas[i]))
	h = _primero + D.MOLINILLOS.size()
	for i in D.CINTAS.size():      # la onda corre hacia la punta. La misma cuenta que onda() de mueve.py
		var c := D.CINTAS[i]
		for k in range(1, D.NUDOS + 1):
			var f := float(k) / D.NUDOS
			_valla.set_bone_pose_position(h + k, Vector3(c.x + c.w * f * 0.9, c.y - c.w * 0.4 * pow(f, 1.25) + 0.42 * sin(f * 8.0 + i - 3.4 * _reloj) * f, c.z + 0.8 * sin(f * 5.0 + i * 1.7 - 2.3 * _reloj) * f))
		h += D.NUDOS + 1
