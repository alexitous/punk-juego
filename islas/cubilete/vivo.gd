extends Node3D
## Lo que se mueve en Cubilete: la rueda de la suerte, que gira a rachas con el viento, y la fila de dominó, de pie mientras manda el crupier. Cuando cae él, caen las fichas una tras otra,
## de la boca del cubilete al muelle; la última da en la caja de los pagarés, se abren sus puertas y los papeles echan a volar sobre el mar. No choca nada. Es un solo dibujo: una malla
## (viva.glb) con un hueso por ficha, que hace islas/cubilete/mueve.py del generador, con el sombreador de la isla.

const D := preload("res://islas/cubilete/vivo_datos.gd")
const CAE := 0.143            ## segundos de cada ficha a la siguiente: las 56, en ocho
const DETRAS := 14            ## cuántas de las que ya han caído se siguen moviendo: acaban de tumbarse mientras cae la de delante
const PORTAZO := 0.9          ## lo que tardan en abrirse las puertas
const ABIERTA := 1.95         ## y cuánto, en radianes
const VUELO := 13.0           ## segundos que se ve volar cada puñado de papeles

var _reloj := 0.0
var _libre := false
var _marcha := 0.0            ## segundos desde que empezó a caer la primera
var _huesos: Skeleton3D
var _ficha := 0               ## el primer hueso de cada cosa
var _rueda := 0
var _puerta := 0
var _papel := 0
var _toca := 0.0              ## lo que se ha inclinado una ficha cuando da en la siguiente
var _suenan := 0              ## cuántas se han oído ya
var _acabado := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n: Node = load("res://islas/cubilete/viva.glb").instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-110.0, 0.0, -20.0), Vector3(220.0, 30.0, 220.0))      # se mueva lo que se mueva, no sale de aquí
	_huesos = n.find_children("*", "Skeleton3D", true, false)[0]
	_ficha = _huesos.find_bone("f0")
	_rueda = _huesos.find_bone("rueda")
	_puerta = _huesos.find_bone("puerta0")
	_papel = _huesos.find_bone("papel0")
	_toca = asin((D.PASO - D.GRUESO) / D.ALTO)
	for i in D.FICHAS.size():
		_tumba(i, 0.0)
	_gira()
	_abre(0.0)
	for k in D.PAPELES.size():
		_vuela(k, 0.0)


## La de la isla. En UV2 no va un mapa, sino cuánto sol y cuánto cielo le toca a cada vértice: una rampa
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
	_gira()
	if _libre and not _acabado:
		_marcha += dt
		_todo()


## Ya no manda nadie en la isla (Duelo). `ya`: desde antes de llegar, sin que se vea caer nada
func libre(ya: bool) -> void:
	if _libre:
		return
	_libre = true
	if ya:
		_marcha = 600.0
		_suenan = D.FICHAS.size() + 1
		_cae(D.FICHAS.size() - 1, D.FICHAS.size())      # de golpe hay que pasar por todas
	_todo()


func _todo() -> void:
	var n := D.FICHAS.size()
	var u := _marcha / CAE
	_cae(mini(floori(u), n - 1), DETRAS)
	var t := _marcha - llega()
	_abre(t)
	for k in D.PAPELES.size():
		_vuela(k, t - 0.25 - 0.16 * k)
	_acabado = t > VUELO + 4.0
	if _suenan < mini(floori(u) + 1, n):
		_suenan = mini(floori(u) + 1, n)
		if _suenan % 2 == 1:
			_suena(_suenan - 1)
	if _suenan == n and t >= 0.0:
		_suenan = n + 1
		Sonido.toca("rompe_madera", D.CAJA + Vector3.UP * 1.6, 0.8)
		Sonido.toca("rompe_papel", D.CAJA + Vector3.UP * 1.6)


## Segundos que tarda en llegar a la caja
func llega() -> float:
	return CAE * D.FICHAS.size()


## La ficha k, que es la que va cayendo, y las de detrás, que se le apoyan en la espalda: con su canto de arriba en la cara de la siguiente
func _cae(k: int, detras: int) -> void:
	var u := _marcha / CAE - k
	var a := _toca * pow(clampf(u, 0.0, 1.0), 1.5)
	if k == D.FICHAS.size() - 1:      # la última no tiene otra delante: se queda apoyada en la caja
		a = asin(clampf(D.APOYO / D.ALTO, 0.0, 1.0)) * smoothstep(0.0, 1.0, u)
	for i in range(k, maxi(k - detras, 0) - 1, -1):
		_tumba(i, a)
		a += asin(clampf((D.PASO * cos(a) - D.GRUESO) / D.ALTO, 0.0, 1.0))


func _tumba(i: int, a: float) -> void:
	_huesos.set_bone_pose_rotation(_ficha + i, Quaternion(Vector3.UP, D.FICHAS[i].w) * Quaternion(Vector3.RIGHT, a))


## Con rachas: unas veces casi se para, y nunca va hacia atrás
func _gira() -> void:
	_huesos.set_bone_pose_rotation(_rueda, Quaternion(Vector3.UP, D.RUEDA_MIRA) * Quaternion(Vector3.BACK, -(_reloj * 0.62 + 0.80 * sin(_reloj * 0.37) + 0.35 * sin(_reloj * 0.71 + 1.0))))


## t: segundos desde que da la última ficha. De un portazo, y vuelven un poco
func _abre(t: float) -> void:
	var f := 0.0 if t <= 0.0 else 1.0 - exp(-5.0 * t / PORTAZO) * cos(7.0 * t / PORTAZO)
	for k in 2:
		_huesos.set_bone_pose_rotation(_puerta + k, Quaternion(Vector3.UP, D.CAJA_MIRA + (1.0 if k == 1 else -1.0) * ABIERTA * f))


## Cada puñado sale por delante, coge altura y se va con el viento, hacia el mar, abriéndose y dando vueltas
func _vuela(k: int, t: float) -> void:
	var g := Quaternion(Vector3.UP, D.CAJA_MIRA)
	var b := _papel + k
	if t <= 0.0:
		_huesos.set_bone_pose_position(b, D.CAJA + g * D.PAPELES[k])
		_huesos.set_bone_pose_rotation(b, g)
		return
	if t > VUELO:
		_huesos.set_bone_pose_position(b, Vector3(0.0, -8.0, 0.0))
		_huesos.set_bone_pose_scale(b, Vector3.ONE * 0.01)
		return
	var lado := (fposmod(k * 0.618, 1.0) - 0.5) * 2.0
	var viento := Vector3(0.42 + 0.34 * lado, 0.0, 1.0).normalized()
	var fuera := 1.0 - exp(-2.4 * t)
	var p := D.CAJA + g * (D.PAPELES[k] + Vector3(0.0, 0.0, 2.6 * fuera))
	p += viento * (1.15 * pow(maxf(0.0, t - 0.35), 1.7)) + Vector3.UP * (2.6 * (1.0 - exp(-0.9 * t)) + 0.42 * t + 0.7 * sin(t * 1.5 + k) * (1.0 - exp(-t)))
	_huesos.set_bone_pose_position(b, p)
	var eje := Vector3(0.5 * lado, 1.0, 0.35 - 0.5 * fposmod(k * 0.37, 1.0)).normalized()
	_huesos.set_bone_pose_rotation(b, Quaternion(eje, (0.9 + 0.5 * fposmod(k * 0.77, 1.0)) * t * smoothstep(0.0, 1.0, t)) * g)
	_huesos.set_bone_pose_scale(b, Vector3.ONE * (1.0 + 1.5 * smoothstep(0.1, 3.0, t)) * (1.0 - smoothstep(VUELO - 1.6, VUELO, t) * 0.98))


## Una de cada dos, que siete por segundo ya son muchas: el tac de la madera, donde cae, y cada vez algo más agudo
func _suena(i: int) -> void:
	var o := D.FICHAS[i]
	Sonido.toca("golpe_madera", Vector3(o.x, o.y + 0.8, o.z), 0.4, lerpf(0.92, 1.25, float(i) / D.FICHAS.size()))
