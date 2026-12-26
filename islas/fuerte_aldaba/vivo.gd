extends Node3D
## Lo que se mueve en Fuerte Aldaba: la mano de bronce del portón, que el viento separa un palmo de la hoja; las cestas que suben el pan a la batería y el humo de las cocinas.
## Al llamar (Llave, con `llama`), la mano da tres aldabonazos, cada uno con su polvo, las hojas se entreabren y dejan ver la luz de dentro, y en lo alto se encienden las ventanas, una a una y
## del centro hacia fuera. Si ya se llamó en otra visita, está todo así desde el principio. No choca nada. Es un solo dibujo: una malla (puerta.glb) con un hueso por cosa, que hace
## islas/fuerte_aldaba/mueve.py del generador, con el sombreador de la isla.

const D := preload("res://islas/fuerte_aldaba/vivo_datos.gd")
const GOLPES := [0.80, 1.65, 2.50]            ## cuándo da cada uno, desde que se llama
const SUBE := 0.56                            ## lo que tarda la mano en alzarse...
const CAE := 0.26                             ## ...y en caer
const ALZA := 0.50                            ## lo que se alza, en radianes: la bola se va casi seis metros
const PALMO := 0.020                          ## y lo que la mueve el viento
const ABRE := 2.75                            ## cuándo empiezan a abrirse las hojas...
const TARDA := 1.7                            ## ...lo que tardan...
const ABIERTA := 0.45                         ## ...y cuánto, en radianes: entre las dos, un hueco de dos metros
const LUCES := 2.9                            ## cuándo se enciende la primera ventana...
const UNA_A_UNA := 0.105                      ## ...y lo que pasa hasta la siguiente
const POLVAREDA := 0.90                       ## lo que dura el polvo de un golpe
const VIENTO := Vector3(0.90, 0.0, 0.43)      ## por donde se va el humo
const VIVE := 8.0                             ## segundos que vive una bocanada
const VIAJE := 11.0                           ## lo que tarda una cesta en subir o bajar...
const PARADA := 5.0                           ## ...y lo que se queda quieta

var hecho := false            ## ya se ha llamado

var _t := 0.0                 ## segundos desde que se llamó
var _sabe := false            ## la primera vez que se llama a `llama`, al llegar, se pone como esté y sin moverse
var _quieto := false          ## ya no queda nada del portón por mover, salvo el viento
var _reloj := 0.0
var _suenan := 0
var _huesos: Skeleton3D
var _hoja := 0                ## el primer hueso de cada cosa
var _mano := 0
var _ventana := 0
var _polvo := 0
var _cesta := 0
var _cuerda := 0
var _humo := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n: Node = load("res://islas/fuerte_aldaba/puerta.glb").instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-40.0, -6.0, -54.0), Vector3(80.0, 60.0, 110.0))      # se mueva lo que se mueva, no sale de aquí
	_huesos = n.find_children("*", "Skeleton3D", true, false)[0]
	_hoja = _huesos.find_bone("hoja0")
	_mano = _huesos.find_bone("mano")
	_ventana = _huesos.find_bone("ventana0")
	_polvo = _huesos.find_bone("polvo0")
	_cesta = _huesos.find_bone("cesta0")
	_cuerda = _huesos.find_bone("cuerda0")
	_humo = _huesos.find_bone("humo0_0")
	for i in D.VENTANAS.size():
		_huesos.set_bone_pose_rotation(_ventana + i, Quaternion(Vector3.UP, D.VENTANAS[i].w))
	_porton()
	_cestas()
	_humea()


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


## La primera vez, al llegar, se pone como esté. Con `true` después, se llama a la puerta
func llama(ya: bool) -> void:
	_t = 999.0 if ya and not _sabe else 0.0
	_suenan = GOLPES.size() + 1 if ya and not _sabe else 0
	_sabe = true
	hecho = ya
	_quieto = false
	_porton()


## Segundos que dura todo, hasta la última ventana
func dura() -> float:
	return maxf(ABRE + TARDA, LUCES + UNA_A_UNA * D.VENTANAS.size() + 0.32)


func _process(dt: float) -> void:
	_reloj += dt
	if hecho and not _quieto:
		_t += dt
		_suena()
	_porton()
	_cestas()
	_humea()


# ---------------------------------------------------------------- el portón

func _porton() -> void:
	var a := 0.5 * PALMO * (1.0 + sin(_reloj * 0.83) * cos(_reloj * 0.31))
	var abre := 0.0
	if hecho:
		var q := clampf((_t - ABRE) / TARDA, 0.0, 1.0)
		abre = ABIERTA * (1.0 - pow(1.0 - q, 3.0))
		a = maxf(a * smoothstep(0.0, 1.0, _t - GOLPES[-1] - 0.4), _alzada(_t))
	var tiembla := 0.0
	for g: float in GOLPES:
		if hecho and _t >= g and _t < g + 0.5:
			tiembla = 0.007 * exp(-(_t - g) * 11.0) * cos((_t - g) * 60.0)
	for k in 2:
		_huesos.set_bone_pose_rotation(_hoja + k, Quaternion(Vector3.UP, (1.0 if k == 0 else -1.0) * (abre + absf(tiembla) * (0.4 if k == 0 else 1.0))))
	# la mano cuelga de su hoja y va con ella
	var g := Quaternion(Vector3.UP, -abre - absf(tiembla))
	_huesos.set_bone_pose_position(_mano, D.GOZNES[1] + g * D.MANO)
	_huesos.set_bone_pose_rotation(_mano, g * Quaternion(Vector3.RIGHT, -a))
	if _quieto:
		return
	for i in D.VENTANAS.size():
		var u := clampf((_t - LUCES - UNA_A_UNA * i) / 0.32, 0.0, 1.0) if hecho else 0.0
		_huesos.set_bone_pose_scale(_ventana + i, Vector3.ONE * maxf(0.001, _brinca(u) if u > 0.0 else 0.0))
	_polvareda()
	_quieto = hecho and _t > dura() or not hecho and _sabe


## Lo que va alzada la mano a los t segundos de llamar: sube, se queda un instante, cae de golpe y rebota un poco
func _alzada(t: float) -> float:
	for g: float in GOLPES:
		if t < g:
			var q := (g - t) / CAE
			if q < 1.0:
				return ALZA * (1.0 - (1.0 - q) * (1.0 - q))
			return ALZA * smoothstep(0.0, 1.0, (t - (g - CAE - SUBE)) / SUBE)
	return 0.05 * exp(-(t - GOLPES[-1]) * 7.0) * absf(sin((t - GOLPES[-1]) * 13.0))


## De 0 a 1, pasándose un poco
func _brinca(u: float) -> float:
	var v := u - 1.0
	return 1.0 + 2.4 * v * v * v + 1.4 * v * v


## El polvo salta en corro alrededor de donde da la bola, y cae
func _polvareda() -> void:
	var c := 99.0
	for g: float in GOLPES:
		if hecho and _t >= g:
			c = _t - g
	for i in D.POLVO:
		var u := c / (POLVAREDA * (0.75 + 0.05 * (i % 6)))
		if u >= 1.0:
			_huesos.set_bone_pose_scale(_polvo + i, Vector3.ONE * 0.001)
			continue
		var a := TAU * i / D.POLVO + 0.3 * (i % 3)
		var r := 1.7 + 2.9 * (1.0 - pow(1.0 - u, 2.6)) * (0.8 + 0.1 * (i % 4))
		_huesos.set_bone_pose_position(_polvo + i, D.PLACA + Vector3(cos(a) * r, sin(a) * r - 1.9 * u * u, 0.35 + 0.9 * u))
		_huesos.set_bone_pose_scale(_polvo + i, Vector3.ONE * maxf(0.001, (0.42 + 0.10 * (i % 3)) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.35, 1.0, u))))


func _suena() -> void:
	var donde := to_global(D.PLACA)
	if _suenan < GOLPES.size():
		if _t >= GOLPES[_suenan]:
			_suenan += 1
			Sonido.toca("golpe_bronce", donde, 1.0, 0.50)
			Sonido.toca("crater", donde, 0.9, 0.80)
	elif _suenan == GOLPES.size() and _t >= ABRE:
		_suenan += 1
		Sonido.toca("forja_cadena", donde, 1.0, 0.70)
		get_parent().gente.suelta("capitan", "Tres. Ni una más. Así se llama.", 3.0)


# ---------------------------------------------------------------- las cestas y el humo

## Cada una sube, espera a que la vacíen y baja a por más
func _cestas() -> void:
	for i in D.CESTAS.size():
		var o := D.CESTAS[i]
		var u := fposmod(_reloj + i * (VIAJE + PARADA) * 0.9, 2.0 * (VIAJE + PARADA))
		var sube := smoothstep(0.0, VIAJE, u) - smoothstep(VIAJE + PARADA, 2.0 * VIAJE + PARADA, u)
		var y := lerpf(o.w, o.y - 1.4, sube)
		var vaiven := 0.035 * sin(_reloj * 1.3 + i * 2.0)
		var largo := o.y - y
		_huesos.set_bone_pose_position(_cuerda + i, Vector3(o.x, o.y, o.z))
		_huesos.set_bone_pose_rotation(_cuerda + i, Quaternion(Vector3.BACK, vaiven))
		_huesos.set_bone_pose_scale(_cuerda + i, Vector3(1.0, largo, 1.0))
		_huesos.set_bone_pose_position(_cesta + i, Vector3(o.x + sin(vaiven) * largo, o.y - cos(vaiven) * largo, o.z))
		_huesos.set_bone_pose_rotation(_cesta + i, Quaternion(Vector3.BACK, vaiven * 1.6) * Quaternion(Vector3.UP, 0.5 * sin(_reloj * 0.4 + i)))


func _humea() -> void:
	for i in D.HUMOS.size():
		var o := D.HUMOS[i]
		for k in D.BOCANADAS:
			var u := fposmod(_reloj / VIVE + float(k) / D.BOCANADAS + i * 0.37, 1.0)
			var r := o.w * (0.30 + 0.95 * u) * smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.62, 1.0, u))
			var h := _humo + i * D.BOCANADAS + k
			_huesos.set_bone_pose_position(h, Vector3(o.x, o.y, o.z) + VIENTO * 3.4 * pow(u, 1.5) + Vector3(0.22 * sin(u * 7.0 + k), 4.6 * u, 0.2 * cos(u * 5.0 + k)))
			_huesos.set_bone_pose_scale(h, Vector3.ONE * maxf(r, 0.001))
			_huesos.set_bone_pose_rotation(h, Quaternion(Vector3.UP, k * 1.3 + u * 1.4))
