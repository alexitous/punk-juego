extends Node3D
## Lo que se mueve en Candil: la llama que no se apaga, con las lenguas y las chispas que suelta; el fuego de la fragua y de los braseros, los humos, el camino de luz de la cala, el aceite de la fuente y los vencejos.
## No choca nada. Es un solo dibujo: una malla (fuego.glb) con un hueso por cosa, que hace islas/candil/mueve.py del generador y se pinta con el sombreador de la isla. Son huesos y no un MultiMesh,
## que pediria otra version del programa, y en la web compilarla al llegar se nota.

const D := preload("res://islas/candil/vivo_datos.gd")
const VIENTO := Vector3(0.86, 0.0, 0.50)      ## por donde se va todo lo que arde
const SUBE := 9.0                             ## segundos que vive una bocanada de humo
const LEJANIA := Vector3(1.0, 0.70, 0.32)     ## el aire de lo que arde: de lejos se enciende en vez de apagarse

var _reloj := 0.0
var _e: Skeleton3D
var _h := {}                                  ## el primer hueso de cada clase


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n: Node = load("res://islas/candil/fuego.glb").instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-75.0, -1.6, -75.0), Vector3(110.0, 70.0, 135.0))      # se mueva lo que se mueva, no sale de aqui
	_e = n.find_children("*", "Skeleton3D", true, false)[0]
	for q: String in ["l0", "lengua0", "chispa0", "hogar_", "gota0", "brasa0", "humo0_0", "raya0", "onda0", "v0_0"]:
		_h[q] = _e.find_bone(q)
	_coloca()


## La de la isla. En UV2 no va un mapa, sino cuanto sol y cuanto cielo le toca a cada vertice: una rampa
func _pintura() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa.gdshader")
	mat.set_shader_parameter("capas", load(IslaDatos.COMUN + "capas.png"))
	if Escenario.actual:
		Escenario.actual._de_isla(mat)
	mat.set_shader_parameter("solea", Vector3.ONE)      # lo que arde lleva su color
	mat.set_shader_parameter("aire_calle", LEJANIA)
	mat.set_shader_parameter("aire_bosque", LEJANIA)
	var im := Image.create(36, 36, false, Image.FORMAT_RG8)
	for y in 36:
		for x in 36:
			im.set_pixel(x, y, Color(x / 35.0, y / 35.0, 0.0))
	mat.set_shader_parameter("luz", ImageTexture.create_from_image(im))
	return mat


func _process(dt: float) -> void:
	_reloj += dt
	_coloca()


## Lo que se aparta la llama de la vertical a la parte f de su alto: la onda nace en la mecha y corre hacia la punta
func _vence(f: float) -> Vector3:
	var g := pow(f, 1.45)
	var a := 1.05 * sin(2.1 * _reloj - 3.4 * f) + 0.42 * sin(5.3 * _reloj - 6.5 * f + 1.1)
	var b := 0.70 * sin(1.7 * _reloj - 3.0 * f + 2.0) + 0.34 * sin(4.4 * _reloj - 6.0 * f)
	return (VIENTO * (1.25 + 0.5 * sin(0.63 * _reloj) + 0.55 * a) + Vector3(-VIENTO.z, 0.0, VIENTO.x) * b) * g


func _coloca() -> void:
	var t := _reloj
	var alto := D.ALTO * (1.0 + 0.07 * sin(t * 3.3) + 0.035 * sin(t * 8.7 + 1.0))
	var h: int = _h["l0"]
	for k in D.ANILLOS.size():
		var f := D.ANILLOS[k]
		_e.set_bone_pose_position(h + k, D.LLAMA + _vence(f) + Vector3.UP * alto * f)
		_e.set_bone_pose_scale(h + k, Vector3(1.0 + 0.09 * sin(t * 6.1 - k * 1.3), 1.0, 1.0 + 0.09 * sin(t * 5.2 - k * 1.1 + 2.0)))
	h = _h["lengua0"]
	for i in D.LENGUAS:      # se sueltan de la punta y se deshacen
		var u := fposmod(t / 1.5 + float(i) / D.LENGUAS, 1.0)
		var r := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.35, 1.0, u))
		_e.set_bone_pose_position(h + i, D.LLAMA + _vence(0.85 + 0.35 * u) + Vector3.UP * alto * (0.74 + 0.62 * u) + Vector3(sin(i * 2.4 + t * 0.3), 0.0, cos(i * 2.4 + t * 0.3)) * 0.5)
		_e.set_bone_pose_scale(h + i, Vector3.ONE * maxf(r, 0.001))
	h = _h["chispa0"]
	for i in D.CHISPAS:
		var u := fposmod(t / 3.4 + i * 0.381, 1.0)
		var r := smoothstep(0.0, 0.05, u) * (1.0 - u) * (0.75 + 0.5 * sin(t * 19.0 + i * 2.0))
		_e.set_bone_pose_position(h + i, D.LLAMA + Vector3(VIENTO.x * 9.0 * u * u, 2.0 + 15.0 * u, VIENTO.z * 9.0 * u * u) + Vector3(sin(u * 9.0 + i * 1.9), 0.0, cos(u * 7.0 + i * 2.7)) * (0.7 + 1.3 * u))
		_e.set_bone_pose_scale(h + i, Vector3.ONE * maxf(1.5 * r, 0.001))
	# la fragua respira con el fuelle
	var f_ := 0.5 + 0.5 * sin(t * 1.5)
	_e.set_bone_pose_scale(_h["hogar_"], Vector3(1.0 + 0.05 * sin(t * 7.0), 0.80 + 0.34 * f_ + 0.07 * sin(t * 11.0), 1.0))
	h = _h["gota0"]
	for i in D.GOTAS:      # caen con el chorro: la misma curva que en fuente_de_aceite()
		var u := fposmod(t * 1.15 + float(i) / D.GOTAS, 1.0)
		var p := D.CHORRO[0].lerp(D.CHORRO[1], u)
		p.y = lerpf(D.CHORRO[0].y, D.CHORRO[1].y, pow(u, 1.9))
		_e.set_bone_pose_position(h + i, p + Vector3(0.05 * sin(i * 2.6), 0.0, 0.05 * cos(i * 2.6)))
		_e.set_bone_pose_rotation(h + i, Quaternion(Vector3.RIGHT, PI))
		_e.set_bone_pose_scale(h + i, Vector3(0.75, 0.8 + 0.5 * u, 0.75))
	h = _h["brasa0"]
	for i in D.BRASEROS.size():
		_e.set_bone_pose_position(h + i, D.BRASEROS[i] + Vector3.UP * 0.12)
		_e.set_bone_pose_rotation(h + i, Quaternion(Vector3.BACK, -0.16 + 0.12 * sin(t * 2.7 + i * 1.9)) * Quaternion(Vector3.RIGHT, 0.12 * sin(t * 3.4 + i)))
		_e.set_bone_pose_scale(h + i, Vector3(0.70, 0.46 + 0.07 * sin(t * 7.3 + i * 2.2) + 0.05 * sin(t * 12.1 + i), 0.70))
	h = _h["humo0_0"]
	for i in D.HUMOS.size():
		var o := D.HUMOS[i]
		for k in D.BOCANADAS:
			var u := fposmod(t / SUBE + float(k) / D.BOCANADAS + i * 0.37, 1.0)
			var r := o.w * (0.40 + 1.35 * u) * smoothstep(0.0, 0.07, u) * (1.0 - smoothstep(0.70, 1.0, u))
			_e.set_bone_pose_position(h, Vector3(o.x, o.y, o.z) + (VIENTO * 5.6 * pow(u, 1.5) + Vector3(0.35 * sin(u * 7.0 + k), 8.0 * u, 0.3 * cos(u * 5.0 + k))) * (0.45 + 0.55 * o.w))
			_e.set_bone_pose_scale(h, Vector3.ONE * maxf(r, 0.001))
			_e.set_bone_pose_rotation(h, Quaternion(Vector3.UP, k * 1.3 + u * 1.4))
			h += 1
	h = _h["raya0"]
	var mar := 0.04 * sin(t * 0.8)      # sube y baja con villa_agua.gdshader
	for i in D.RAYAS.size():
		var o := D.RAYAS[i]
		_e.set_bone_pose_position(h + i, Vector3(o.x, o.y + mar, o.z) + Vector3(cos(D.ATRAVIESA), 0.0, -sin(D.ATRAVIESA)) * 0.32 * sin(t * 0.9 + i * 1.9))
		_e.set_bone_pose_rotation(h + i, Quaternion(Vector3.UP, D.ATRAVIESA))
		_e.set_bone_pose_scale(h + i, Vector3(o.w * (0.72 + 0.34 * sin(t * 1.9 - i * 1.25)), 1.0, 1.0 + 0.35 * sin(t * 1.3 + i * 0.8)))
	h = _h["onda0"]
	for i in D.ONDAS:
		var u := fposmod(t / 1.8 + float(i) / D.ONDAS, 1.0)
		_e.set_bone_pose_position(h + i, D.PILA + Vector3.UP * (0.0 if u < 0.94 else -0.2))
		_e.set_bone_pose_scale(h + i, Vector3(0.10 + 0.46 * u, 1.0, 0.10 + 0.46 * u))
	h = _h["v0_0"]
	for i in D.VENCEJOS:      # vueltas alrededor del candil, cada uno a su aire; aletean a rachas
		var a := t * (0.34 + 0.05 * i) * (1.0 if i % 2 else -1.0) + i * 1.7
		var r := 17.0 + 4.5 * i + 3.0 * sin(t * 0.27 + i)
		var p := D.CANDIL + Vector3(sin(a) * r, 5.0 + 1.9 * i + 2.2 * sin(t * 0.5 + i * 2.0), cos(a) * r)
		var va := Quaternion(Vector3.UP, a + PI * 0.5 * (1.0 if i % 2 else -1.0)) * Quaternion(Vector3.BACK, -0.42 if i % 2 else 0.42)
		var ala := 0.10 + 0.62 * sin(t * 15.0 + i) * smoothstep(-0.1, 0.4, sin(t * 1.1 + i * 2.3))
		for s in 2:
			_e.set_bone_pose_position(h + i * 2 + s, p)
			_e.set_bone_pose_rotation(h + i * 2 + s, va * Quaternion(Vector3.BACK, ala if s else -ala))
