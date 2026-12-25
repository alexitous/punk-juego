extends Node3D
## Lo que se mueve en Cubilete: la rueda de la suerte, que gira a rachas con el viento, y la fila de dominó. Quien juega tira la primera ficha, la roja, de un golpe, y caen las demás una
## tras otra, de la boca del cubilete al muelle; la última da en la caja de los pagarés, se abren sus puertas y los papeles echan a volar sobre el mar. Al rato se levantan solas, en el
## mismo orden, y las deudas vuelven a su sitio. Ninguna choca. Es un solo dibujo: una malla (viva.glb) con un hueso por ficha, que hace islas/cubilete/mueve.py del generador, con el
## sombreador de la isla.

enum Fase { DE_PIE, CAE, TUMBADA, SE_LEVANTA }

const D := preload("res://islas/cubilete/vivo_datos.gd")
const CAE := 0.143            ## segundos de cada ficha a la siguiente al caer: las 56, en ocho
const DETRAS := 14            ## cuántas de las que ya han caído se siguen moviendo: acaban de tumbarse mientras cae la de delante
const PORTAZO := 0.9          ## lo que tardan en abrirse las puertas
const ABIERTA := 1.95         ## y cuánto, en radianes
const VUELO := 13.0           ## segundos que se ve volar cada puñado de papeles
const AL_RATO := 24.0         ## y los que pasan desde que se abre la caja hasta que empiezan a levantarse
const ALZA := 0.085           ## de cada ficha a la siguiente al levantarse...
const TARDA := 0.55           ## ...y lo que tarda cada una
const VUELVEN := 0.6          ## los papeles, a la caja, mientras se cierra


## La primera ficha, para lo que pega: ni se mueve, ni sale en el mapa, ni nadie la busca. Solo nota los golpes de quien juega
class Primera extends Luchador:
	var vivo: Node3D

	func _init() -> void:
		vida_maxima = 1.0e6
		vida = vida_maxima
		bando = 99
		radio = 0.5
		alto = 2.4
		aplomo = 0.0
		sin_senas = true
		de_papel = true
		collision_layer = 2
		collision_mask = 0

	func _ready() -> void:
		var forma := CollisionShape3D.new()
		var capsula := CapsuleShape3D.new()
		capsula.radius = radio
		capsula.height = alto
		forma.shape = capsula
		forma.position.y = alto * 0.5
		add_child(forma)

	## Se puede tirar, o ya está en el suelo
	func de_pie(si: bool) -> void:
		intocable = not si
		collision_layer = 2 if si else 0

	func _al_recibir(_cantidad: float) -> void:
		vida = vida_maxima
		empuje = Vector3.ZERO
		if not Autoria.busca(self) is Bot:
			vivo.tira()


var fase := Fase.DE_PIE
var primera := Primera.new()

var _reloj := 0.0
var _t := 0.0                 ## segundos en esta fase
var _huesos: Skeleton3D
var _ficha := 0               ## el primer hueso de cada cosa
var _rueda := 0
var _puerta := 0
var _papel := 0
var _toca := 0.0              ## lo que se ha inclinado una ficha cuando da en la siguiente
var _angulos := PackedFloat32Array()
var _suenan := 0              ## cuántas se han oído ya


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
	_angulos.resize(D.FICHAS.size())
	for i in D.FICHAS.size():
		_tumba(i, 0.0)
	_gira()
	_abre(0.0)
	for k in D.PAPELES.size():
		_guarda(k, 1.0)
	primera.vivo = self
	primera.name = "PrimeraFicha"
	primera.position = Vector3(D.FICHAS[0].x, 0.0, D.FICHAS[0].z) - Vector3(sin(D.FICHAS[0].w), 0.0, cos(D.FICHAS[0].w)) * D.GRUESO * 0.5
	add_child(primera)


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


## Quien juega le ha dado a la primera
func tira() -> void:
	if fase == Fase.DE_PIE:
		_pasa(Fase.CAE)


func _pasa(a: Fase) -> void:
	fase = a
	_t = 0.0
	_suenan = 0
	primera.de_pie(a == Fase.DE_PIE)


## Segundos que tarda en llegar a la caja
func llega() -> float:
	return CAE * D.FICHAS.size()


func _process(dt: float) -> void:
	_reloj += dt
	_gira()
	if fase == Fase.DE_PIE:
		return
	_t += dt
	match fase:
		Fase.CAE:
			_cae()
		Fase.TUMBADA:
			_abre(_t)
			for k in D.PAPELES.size():
				_vuela(k, _t - 0.25 - 0.16 * k)
			if _t > AL_RATO:
				_pasa(Fase.SE_LEVANTA)
		Fase.SE_LEVANTA:
			_se_levanta()


# ---------------------------------------------------------------- el dominó

## La que va cayendo, y las de detrás, que se le apoyan en la espalda: con su canto de arriba en la cara de la siguiente
func _cae() -> void:
	var n := D.FICHAS.size()
	var k := mini(floori(_t / CAE), n - 1)
	var u := _t / CAE - k
	var a := _toca * pow(clampf(u, 0.0, 1.0), 1.5)
	if k == n - 1:      # la última no tiene otra delante: se queda apoyada en la caja
		a = asin(clampf(D.APOYO / D.ALTO, 0.0, 1.0)) * smoothstep(0.0, 1.0, u)
	for i in range(k, maxi(k - DETRAS, 0) - 1, -1):
		_tumba(i, a)
		a += asin(clampf((D.PASO * cos(a) - D.GRUESO) / D.ALTO, 0.0, 1.0))
	if _suenan <= k:      # la del golpe, bien fuerte; luego, una de cada dos, que siete por segundo ya son muchas, y cada vez algo más aguda
		if k % 2 == 0:
			_suena("golpe_madera", k, 0.9 if k == 0 else 0.4, lerpf(0.92, 1.25, float(k) / n))
		_suenan = k + 1
	if _t >= llega():
		_pasa(Fase.TUMBADA)
		Sonido.toca("rompe_madera", D.CAJA + Vector3.UP * 1.6, 0.8)
		Sonido.toca("rompe_papel", D.CAJA + Vector3.UP * 1.6)


## En el mismo orden, que cada una tiene encima a la anterior: de un brinco, se pasan un poco y se asientan. Al final se cierra la caja, con los papeles dentro
func _se_levanta() -> void:
	var n := D.FICHAS.size()
	var k := mini(floori(_t / ALZA), n - 1)
	for i in range(maxi(0, floori((_t - TARDA) / ALZA) - 6), k + 1):
		var u := clampf((_t - i * ALZA) / TARDA, 0.0, 1.0)
		var de: float = _angulos[i]
		_huesos.set_bone_pose_rotation(_ficha + i, _postura(i, de * (1.0 - _brinca(u))))
	if _suenan <= k:
		if k % 4 == 0:
			_suena("golpe_madera", k, 0.22, 1.3)
		_suenan = k + 1
	var cierra := _t - (n - 1) * ALZA - TARDA
	if cierra > 0.0:
		var f := smoothstep(0.0, 1.0, cierra / PORTAZO)
		_puertas(1.0 - f)
		for q in D.PAPELES.size():
			_guarda(q, clampf(cierra / VUELVEN, 0.01, 1.0))
		if f >= 1.0:
			Sonido.toca("golpe_madera", D.CAJA + Vector3.UP * 1.6, 0.7, 0.8)
			for i in n:
				_tumba(i, 0.0)
			_pasa(Fase.DE_PIE)


## De 0 a 1, pasándose un poco
func _brinca(u: float) -> float:
	var v := u - 1.0
	return 1.0 + 2.1 * v * v * v + 1.1 * v * v


func _tumba(i: int, a: float) -> void:
	_angulos[i] = a
	_huesos.set_bone_pose_rotation(_ficha + i, _postura(i, a))


func _postura(i: int, a: float) -> Quaternion:
	return Quaternion(Vector3.UP, D.FICHAS[i].w) * Quaternion(Vector3.RIGHT, a)


func _suena(que: String, i: int, fuerza: float, tono: float) -> void:
	var o := D.FICHAS[i]
	Sonido.toca(que, Vector3(o.x, o.y + 0.8, o.z), fuerza, tono)


# ---------------------------------------------------------------- la rueda y la caja

## Con rachas: unas veces casi se para, y nunca va hacia atrás
func _gira() -> void:
	_huesos.set_bone_pose_rotation(_rueda, Quaternion(Vector3.UP, D.RUEDA_MIRA) * Quaternion(Vector3.BACK, -(_reloj * 0.62 + 0.80 * sin(_reloj * 0.37) + 0.35 * sin(_reloj * 0.71 + 1.0))))


## t: segundos desde que da la última ficha. De un portazo, y vuelven un poco
func _abre(t: float) -> void:
	_puertas(0.0 if t <= 0.0 else 1.0 - exp(-5.0 * t / PORTAZO) * cos(7.0 * t / PORTAZO))


func _puertas(f: float) -> void:
	for k in 2:
		_huesos.set_bone_pose_rotation(_puerta + k, Quaternion(Vector3.UP, D.CAJA_MIRA + (1.0 if k == 1 else -1.0) * ABIERTA * f))


## Cada puñado, en sus casillas
func _guarda(k: int, talla: float) -> void:
	var g := Quaternion(Vector3.UP, D.CAJA_MIRA)
	_huesos.set_bone_pose_position(_papel + k, D.CAJA + g * D.PAPELES[k])
	_huesos.set_bone_pose_rotation(_papel + k, g)
	_huesos.set_bone_pose_scale(_papel + k, Vector3.ONE * talla)


## Sale por delante, coge altura y se va con el viento, hacia el mar, abriéndose y dando vueltas
func _vuela(k: int, t: float) -> void:
	var b := _papel + k
	if t <= 0.0:
		return
	if t > VUELO:
		_huesos.set_bone_pose_position(b, Vector3(0.0, -8.0, 0.0))
		_huesos.set_bone_pose_scale(b, Vector3.ONE * 0.01)
		return
	var g := Quaternion(Vector3.UP, D.CAJA_MIRA)
	var lado := (fposmod(k * 0.618, 1.0) - 0.5) * 2.0
	var viento := Vector3(0.42 + 0.34 * lado, 0.0, 1.0).normalized()
	var fuera := 1.0 - exp(-2.4 * t)
	var p := D.CAJA + g * (D.PAPELES[k] + Vector3(0.0, 0.0, 2.6 * fuera))
	p += viento * (1.15 * pow(maxf(0.0, t - 0.35), 1.7)) + Vector3.UP * (2.6 * (1.0 - exp(-0.9 * t)) + 0.42 * t + 0.7 * sin(t * 1.5 + k) * (1.0 - exp(-t)))
	_huesos.set_bone_pose_position(b, p)
	var eje := Vector3(0.5 * lado, 1.0, 0.35 - 0.5 * fposmod(k * 0.37, 1.0)).normalized()
	_huesos.set_bone_pose_rotation(b, Quaternion(eje, (0.9 + 0.5 * fposmod(k * 0.77, 1.0)) * t * smoothstep(0.0, 1.0, t)) * g)
	_huesos.set_bone_pose_scale(b, Vector3.ONE * (1.0 + 1.5 * smoothstep(0.1, 3.0, t)) * (1.0 - smoothstep(VUELO - 1.6, VUELO, t) * 0.98))
