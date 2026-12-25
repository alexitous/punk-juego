extends Node3D
## Lo que se mueve en Ovillo: las ovejas, que pastan, levantan la cabeza y dan un paso; las tres devanaderas, que giran con el viento; y los ocho telares, parados mientras manda la sastra mayor.
## Cuando cae se ponen en marcha uno detras de otro. No choca nada. Es un solo dibujo: una malla (viva.glb) con dos huesos por oveja, uno por devanadera y dos por telar, que hace
## islas/ovillo/mueve.py del generador, con el sombreador de la isla.

const D := preload("res://islas/ovillo/vivo_datos.gd")
const PASEO := 0.50           ## metros del centro de su vuelta a cada sitio en el que para una oveja, en llano
const EN_CUESTA := 0.20       ## y en una ladera
const COME := 1.02            ## radianes que baja la cabeza para pastar
const ARRANCA := 0.55         ## segundos entre un telar y el siguiente al ponerse en marcha
const TELAR := 2.6            ## segundos de cada pasada
const ALTO := 4.15            ## a que altura espera el peine

var _reloj := 0.0
var _libre := false
var _marcha := 0.0            ## segundos desde que se pusieron en marcha los telares
var _huesos: Skeleton3D
var _devanan := 0             ## el primer hueso de las devanaderas; el de las ovejas es _oveja
var _oveja := 0
var _tejen := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n: Node = load("res://islas/ovillo/viva.glb").instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-100.0, 0.0, -95.0), Vector3(205.0, 16.0, 200.0))      # se mueva lo que se mueva, no sale de aqui
	_huesos = n.find_children("*", "Skeleton3D", true, false)[0]
	_oveja = _huesos.find_bone("o0")
	_devanan = _huesos.find_bone("d0")
	_tejen = _huesos.find_bone("p0")
	for i in D.OVEJAS.size():      # unas mayores que otras, y alguna cordera
		var talla := Vector3.ONE * (0.62 if i % 7 == 5 else 0.92 + 0.16 * fposmod(i * 0.618, 1.0))
		_huesos.set_bone_pose_scale(_oveja + 2 * i, talla)
		_huesos.set_bone_pose_scale(_oveja + 2 * i + 1, talla)
	for i in D.TELARES.size():
		var gira := Quaternion(Vector3.UP, D.TELARES[i].w)
		_huesos.set_bone_pose_rotation(_tejen + 2 * i, gira)
		_huesos.set_bone_pose_rotation(_tejen + 2 * i + 1, gira)
		_teje(i)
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
	if _libre:
		_marcha += dt
		for i in D.TELARES.size():
			_teje(i)
	_coloca()


## Se pone en marcha (principal.gd, al poner la isla). `ya`: desde antes de llegar, sin que se vea arrancar
func libre(ya: bool) -> void:
	_libre = true
	if ya:
		_marcha = 60.0


## Cuanto anda ya ese telar: de 0, parado, a 1
func en_marcha(i: int) -> float:
	return smoothstep(0.0, 1.6, _marcha - ARRANCA * i) if _libre else 0.0


func _coloca() -> void:
	for i in D.OVEJAS.size():
		_pasta(i)
	for k in D.DEVANADERAS.size():      # con rachas
		_huesos.set_bone_pose_rotation(_devanan + k, Quaternion(Vector3.UP, _reloj * (0.52 + 0.09 * k) + 0.55 * sin(_reloj * 0.31 + k * 2.0) + k))


## Pasta, levanta la cabeza, se vuelve y anda hasta el sitio siguiente: son cuatro, en corro, y vuelta a empezar
func _pasta(i: int) -> void:
	var o := D.OVEJAS[i]
	var u := _reloj / (10.0 + 6.0 * fposmod(i * 0.618, 1.0)) + i * 0.37
	var n := floori(u)
	var f := u - n
	var a := o.w + n * PI * 0.5
	var r := EN_CUESTA if o.y > 0.01 else PASEO
	var anda := smoothstep(0.80, 1.0, f)
	var p := Vector3(cos(a), 0.0, sin(a)).lerp(Vector3(-sin(a), 0.0, cos(a)), anda) * r
	var rumbo := atan2(-sin(a) - cos(a), cos(a) - sin(a)) + PI * 0.5 * (1.0 - smoothstep(0.64, 0.80, f))
	var come := smoothstep(0.0, 0.07, f) * (1.0 - smoothstep(0.52, 0.59, f))
	var q := Quaternion(Vector3.UP, rumbo)
	var b := _oveja + 2 * i
	var talla := _huesos.get_bone_pose_scale(b).x
	var en := Vector3(o.x, o.y + 0.035 * absf(sin(anda * TAU)), o.z) + p
	_huesos.set_bone_pose_position(b, en)
	_huesos.set_bone_pose_rotation(b, q * Quaternion(Vector3.BACK, 0.05 * sin(anda * TAU * 2.0)))
	_huesos.set_bone_pose_position(b + 1, en + q * (D.CUELLO * talla))
	_huesos.set_bone_pose_rotation(b + 1, q * Quaternion(Vector3.UP, (1.0 - come) * 0.42 * sin(_reloj * 0.9 + i)) * Quaternion(Vector3.RIGHT, come * (COME + 0.07 * sin(_reloj * 7.0 + i * 2.0)) - 0.10))


## Una pasada: la lanzadera cruza con el peine arriba, y el peine baja a apretar
func _teje(i: int) -> void:
	var t := D.TELARES[i]
	var hace := en_marcha(i)
	var u := _marcha / TELAR + i * 0.43
	var f := fposmod(u, 1.0)
	var lado := 1.0 if floori(u) % 2 == 0 else -1.0
	var cruza := lerpf(-1.0, 1.0, smoothstep(0.05, 0.50, f)) * lado
	var baja := smoothstep(0.56, 0.68, f) * (1.0 - smoothstep(0.76, 0.98, f)) * hace
	var g := Basis(Vector3.UP, t.w)
	var pie := Vector3(t.x, t.y, t.z)
	_huesos.set_bone_pose_position(_tejen + 2 * i, pie + g * Vector3(0.0, lerpf(ALTO, D.TELA + 0.52, baja), 0.34))
	_huesos.set_bone_pose_position(_tejen + 2 * i + 1, pie + g * Vector3(lerpf(-1.0, cruza, hace) * (D.ANCHO - 0.55), D.TELA + 0.34, 0.36))
