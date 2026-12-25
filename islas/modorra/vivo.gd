extends Node3D
## Lo que se mueve en Modorra. Mientras duerme: la hamaca, muy despacio, y las zetas que salen de las chimeneas; las persianas echadas, los toldos caidos y las palomas hechas una bola. Cuando cae el sereno,
## Duelo llama a `libre(ya)` y el pueblo despierta: las persianas suben a tirones, una casa detras de otra, los toldos se levantan, salen las palomas de la plaza y en vez de zetas sale humo de cocina.
## Con `ya` (se llega con el tumbado de antes) se encuentra asi, sin que se vea el cambio. No choca nada. Dos dibujos: la hamaca es un trozo de la isla, con su luz y su sombra, y lo demas una sola malla
## (sueno.glb) con un hueso por cosa, que hace islas/modorra/mueve.py del generador y se pinta con el sombreador de la isla.

const D := preload("res://islas/modorra/vivo_datos.gd")
const VIENTO := Vector3(0.62, 0.0, -0.78)
const ENTRE_CASAS := 0.42                     ## segundos de una casa a la siguiente
const SUBE := 1.5                             ## lo que tarda una persiana, en cuatro tirones
const TODO := 14.0                            ## a los que ya esta todo quieto
const CAIDO := 1.38                           ## radianes de un toldo caido y de uno puesto. Caido va contra la fachada; si cambia, cambia tambien su VUELOS (modorra.py), que es lo que lo quita de delante de la camara
const PUESTO := 0.30

var _reloj := 0.0
var _hace := -1.0                             ## segundos desde que desperto; menos de cero, aun duerme
var _quietas := false                         ## persianas y toldos ya no se mueven
var _e: Skeleton3D
var _h := {}                                  ## el primer hueso de cada clase
var _hamaca: Node3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n: Node = load("res://islas/modorra/sueno.glb").instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-45.0, 0.0, -65.0), Vector3(90.0, 40.0, 90.0))      # se mueva lo que se mueva, no sale de aqui
	_e = n.find_children("*", "Skeleton3D", true, false)[0]
	for q: String in ["p0", "t0", "v0", "z0_0", "h0_0"]:
		_h[q] = _e.find_bone(q)
	for i in D.PERSIANAS.size():
		var p := D.PERSIANAS[i]
		_e.set_bone_pose_position(_h["p0"] + i, Vector3(p[0], p[1], p[2]))
		_e.set_bone_pose_rotation(_h["p0"] + i, Quaternion(Vector3.UP, p[3]) * Quaternion(Vector3.BACK, p[8]))
	_echa()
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


## Ya no manda nadie: el pueblo despierta. Lo llama Duelo; con `ya`, estaba despierto antes de llegar
func libre(ya: bool) -> void:
	_hace = TODO * 4.0 if ya else 0.0
	_quietas = false


func despierto() -> bool:
	return _hace >= 0.0


func _process(dt: float) -> void:
	_reloj += dt
	if _hace >= 0.0:
		_hace += dt
	_echa()
	_coloca()


## De 0 a 1 en cuatro tirones, con su parada entre uno y otro
static func _tirones(u: float) -> float:
	var k := floorf(clampf(u, 0.0, 0.9999) * 4.0)
	return (k + smoothstep(0.0, 0.5, clampf(u, 0.0, 1.0) * 4.0 - k)) * 0.25


## Persianas y toldos: solo se tocan mientras cambian
func _echa() -> void:
	if _quietas:
		return
	_quietas = _hace < 0.0 or _hace > TODO
	for i in D.PERSIANAS.size():
		var p := D.PERSIANAS[i]
		var u := (_hace - 0.5 - ENTRE_CASAS * float(p[6]) - 0.16 * float(i % 4)) / SUBE if _hace >= 0.0 else 0.0
		_e.set_bone_pose_scale(_h["p0"] + i, Vector3(p[4], p[5] * lerpf(p[7], 0.09, _tirones(u)), 1.0))
	for i in D.TOLDOS.size():
		var t := D.TOLDOS[i]
		var u := clampf((_hace - 1.4 - ENTRE_CASAS * float(t[4])) / 1.2, 0.0, 1.0) if _hace >= 0.0 else 0.0
		var a := lerpf(CAIDO, PUESTO, u * u * (3.0 - 2.0 * u)) - 0.10 * sin(u * PI * 2.0)
		_e.set_bone_pose_position(_h["t0"] + i, Vector3(t[0], t[1], t[2]))
		_e.set_bone_pose_rotation(_h["t0"] + i, Quaternion(Vector3.UP, t[3]) * Quaternion(Vector3.RIGHT, a))


func _coloca() -> void:
	var t := _reloj
	if _hamaca == null and Escenario.actual:
		_hamaca = Escenario.actual.find_child(D.HAMACA, true, false)
	if _hamaca != null:
		_hamaca.rotation.x = 0.060 * sin(t * 0.55) + 0.012 * sin(t * 1.27)
	_palomas(t)
	var ronca := 1.0 if _hace < 0.0 else clampf(1.0 - _hace / 0.8, 0.0, 1.0)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	for i in D.ZETAS.size() * D.CUANTAS:
		var o := D.ZETAS[i / D.CUANTAS]
		var u := fposmod(t / 7.5 + float(i % D.CUANTAS) / D.CUANTAS + (i / D.CUANTAS) * 0.13, 1.0)
		var r := ronca * (0.45 + 0.95 * u) * smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.78, 1.0, u))
		var p := o + Vector3.UP * 5.2 * u + VIENTO * 1.9 * u + Vector3(VIENTO.z, 0.0, -VIENTO.x) * 0.42 * sin(u * 8.0)
		var a := atan2(cam.global_position.x - p.x, cam.global_position.z - p.z) if cam != null else 0.0
		_e.set_bone_pose_position(_h["z0_0"] + i, p)
		_e.set_bone_pose_rotation(_h["z0_0"] + i, Quaternion(Vector3.UP, a) * Quaternion(Vector3.BACK, 0.30 * sin(u * 6.0 + i)))
		_e.set_bone_pose_scale(_h["z0_0"] + i, Vector3.ONE * maxf(r, 0.001))
	var humea := smoothstep(4.0, 9.0, _hace)
	for i in D.HUMOS.size() * D.BOCANADAS:
		var u := fposmod(t / 6.5 + float(i % D.BOCANADAS) / D.BOCANADAS + (i / D.BOCANADAS) * 0.29, 1.0)
		var r := humea * (0.42 + 1.15 * u) * smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.66, 1.0, u))
		_e.set_bone_pose_position(_h["h0_0"] + i, D.HUMOS[i / D.BOCANADAS] + Vector3.UP * (4.6 * u - 0.3) + VIENTO * 2.4 * u * u)
		_e.set_bone_pose_rotation(_h["h0_0"] + i, Quaternion(Vector3.UP, i * 1.7 + u))
		_e.set_bone_pose_scale(_h["h0_0"] + i, Vector3.ONE * maxf(r, 0.001))


## Dormidas, posadas y con las alas plegadas. Al despertar salen una detras de otra y se quedan dando vueltas sobre los tejados
func _palomas(t: float) -> void:
	for i in D.PALOMAS.size():
		var q := D.PALOMAS[i]
		var posa := Vector3(q[0], q[1], q[2])
		var v := smoothstep(0.0, 3.2, _hace - 0.2 - 0.13 * i) if _hace >= 0.0 else 0.0
		var lado := 1.0 if i % 2 else -1.0
		var a := t * (0.36 + 0.03 * (i % 4)) * lado + i * 0.9
		var r := 13.0 + 2.6 * (i % 4) + 2.0 * sin(t * 0.31 + i)
		var gira := D.PLAZA + Vector3(sin(a) * r, 12.5 + 1.1 * (i % 5) + 1.3 * sin(t * 0.6 + i * 2.0), cos(a) * r)
		var p := posa.lerp(gira, v)
		p.y = lerpf(posa.y, gira.y, sqrt(v))
		var rumbo := Quaternion(Vector3.UP, q[3]).slerp(Quaternion(Vector3.UP, a + PI * 0.5 * lado) * Quaternion(Vector3.BACK, -0.30 * lado), minf(v * 2.0, 1.0))
		var sopla := 0.02 * sin(t * 1.6 + i) * (1.0 - v)      # respira
		var ala := lerpf(-1.42, 0.12 + 0.80 * sin(t * 17.0 + i * 1.3) * (1.0 if v < 0.98 else smoothstep(-0.3, 0.3, sin(t * 0.9 + i))), minf(v * 6.0, 1.0))
		var e := lerpf(1.25, 1.0, v)
		var h: int = _h["v0"] + i * 3
		_e.set_bone_pose_position(h, p)
		_e.set_bone_pose_rotation(h, rumbo)
		_e.set_bone_pose_scale(h, Vector3(e * (1.0 + sopla), e * (lerpf(0.86, 1.0, v) + sopla), e * lerpf(0.92, 1.0, v)))
		for s in 2:
			_e.set_bone_pose_position(h + 1 + s, p + Vector3.UP * lerpf(0.055, 0.03, v))
			_e.set_bone_pose_rotation(h + 1 + s, rumbo * Quaternion(Vector3.BACK, ala if s else -ala))
			_e.set_bone_pose_scale(h + 1 + s, Vector3(e * lerpf(0.55, 1.0, v), e, e * lerpf(1.5, 1.0, v)))
