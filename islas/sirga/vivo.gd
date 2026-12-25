extends Node3D
## Lo que se mueve en La Sirga. Parado: las ocho mulas resoplan en el foso, los cables cuelgan flojos, la vaca se mece en su faja y detrás del labio sube vapor del otro mar.
## Al tirar de la palanca (Llave, con `marcha`), las mulas echan a andar, el tambor y las poleas giran, los cables se tensan y por encima del labio asoma un barco en su cuna, chorreando, que
## se posa en el varadero. Después, todo sigue andando despacio para siempre. Si ya se hizo en otra visita, está así desde el principio. No choca nada. Es un solo dibujo: una malla
## (marcha.glb) con un hueso por cosa, que hace islas/sirga/mueve.py del generador, con el sombreador de la isla.

const D := preload("res://islas/sirga/vivo_datos.gd")
const PASO := 0.050                           ## radianes por segundo que gira el tambor, para siempre: las mulas van a menos de un metro por segundo...
const PRISA := 0.115                          ## ...y recién puestas en marcha
const ECHAN := Vector2(0.45, 1.3)             ## cuándo echan a andar, desde que se tira de la palanca, y lo que tardan en coger el paso
const TENSA := Vector2(0.70, 0.9)             ## lo mismo, los cables al tensarse
const SUBE := Vector2(1.30, 3.9)              ## y el barco, hasta que se posa
const DURA := 6.2                             ## a partir de aquí, el paso de siempre
const FLECHA := 1.35                          ## metros que cuelgan los cables flojos
const ZANCADA := 1.45                         ## metros por cada ciclo de patas
const MECE := [0.0, 0.5, 0.75, 0.25]          ## en qué parte del ciclo va cada pata
const DE_LEJOS := 34.0                        ## metros al foso desde los que ya no se ve lo que hay dentro
const HONDO := 62.0                           ## a qué r está el barco antes de asomar
const COMBA := [0.0, 0.72, 1.0, 0.70, 0.8, 1.0]   ## cuánto de la flecha le toca a cada hueso de los cables
const MUGE := Vector2(8.0, 17.0)              ## segundos entre dos mugidos
const VUELTA := 12.0                          ## segundos en que sale todo el vapor, y vuelta a empezar
const BOCANADAS := 26                         ## las que salen en ese rato
const DURAN := 6.5                            ## y lo que dura cada una

var hecho := false            ## ya está en marcha

var _t := 0.0                 ## segundos desde que se tiró de la palanca
var _sabe := false            ## la primera vez que se llama a `marcha`, al llegar, se pone como esté y sin moverse
var _reloj := 0.0
var _gira := 0.0              ## lo que lleva girado el tambor, en radianes
var _suenan := 0
var _muge := 5.0
var _r := Vector3(sin(D.GIRO), 0.0, cos(D.GIRO))       ## hacia donde se van los cables...
var _w := Vector3(-cos(D.GIRO), 0.0, sin(D.GIRO))      ## ...y a su derecha
var _huesos: Skeleton3D
var _h := {}                  ## el primer hueso de cada cosa
var _vapor: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n: Node = load("res://islas/sirga/marcha.glb").instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-75.0, -12.0, -60.0), Vector3(160.0, 45.0, 140.0))      # se mueva lo que se mueva, no sale de aquí
	_huesos = n.find_children("*", "Skeleton3D", true, false)[0]
	for que: String in ["mula", "polea", "gota", "trapo", "cable"]:
		_h[que] = _huesos.find_bone(que + "0")
	for que: String in ["tambor", "barco", "brazo", "vaca"]:
		_h[que] = _huesos.find_bone(que)
	_h["pata"] = _huesos.find_bone("pata0_0")
	_pon_vapor()
	_mueve(true)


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


## La primera vez, al llegar, se pone como esté. Con `true` después, se tira de la palanca
func marcha(si: bool) -> void:
	_t = 999.0 if si and not _sabe else 0.0
	_suenan = 9 if si and not _sabe else 0
	_sabe = true
	hecho = si
	_mueve(true)


func _process(dt: float) -> void:
	_reloj += dt
	if hecho:
		_t += dt
		_gira = fposmod(_gira + _va() * dt, TAU)
		if _suenan < 3:
			_suena()
	_mueve(false)
	_muge -= dt
	if _muge < 0.0:
		_muge = randf_range(MUGE.x, MUGE.y)
		if _ojo().distance_to(D.VACA) < 18.0:
			Sonido.toca("voz_grave", to_global(D.VACA + Vector3.DOWN * 2.5), 0.9, 0.42)


## A cuánto gira el tambor, en radianes por segundo
func _va() -> float:
	if not hecho:
		return 0.0
	return lerpf(PRISA, PASO, smoothstep(DURA - 1.0, DURA + 2.5, _t)) * smoothstep(ECHAN.x, ECHAN.x + ECHAN.y, _t)


func _ojo() -> Vector3:
	var c := get_viewport().get_camera_3d()
	return to_local(c.global_position) if c else Vector3.ZERO


func _en_eje(r: float, w: float, y: float) -> Vector3:
	return D.CENTRO + _r * r + _w * w + Vector3.UP * y


# ---------------------------------------------------------------- todo, cada cuadro

func _mueve(entero: bool) -> void:
	_huesos.set_bone_pose_rotation(_h["tambor"], Quaternion(Vector3.UP, _gira))
	if entero or _ojo().distance_to(D.CENTRO) < DE_LEJOS + D.R_MULA:
		_mulas()
	# la palanca: hacia quien tira de ella
	var tira := smoothstep(0.0, 0.4, _t) if hecho else 0.0
	_huesos.set_bone_pose_rotation(_h["brazo"], Quaternion(_w, lerpf(-0.42, 0.50, tira)))
	# las poleas: por arriba, el cable va del borde al tambor
	for i in D.POLEAS.size():
		_huesos.set_bone_pose_rotation(_h["polea"] + i, Quaternion(_w, fposmod(_gira * D.R_MULA / D.POLEAS[i].w, TAU)))
	var floja := _floja()
	for i in range(1, COMBA.size()):
		_huesos.set_bone_pose_position(_h["cable"] + i, _huesos.get_bone_rest(_h["cable"] + i).origin + Vector3.DOWN * floja * float(COMBA[i]))
	_trapos(floja)
	_barco()
	_vapor.set_shader_parameter("reloj", fposmod(_reloj, VUELTA))
	var a := 0.045 * sin(_reloj * 1.15) + 0.02 * sin(_reloj * 2.3)
	_huesos.set_bone_pose_rotation(_h["vaca"], Quaternion(_r, a) * Quaternion(Vector3.UP, 0.12 * sin(_reloj * 0.33)))


## Los metros que cuelga el cable ahora: flojo, o tenso y temblando un poco
func _floja() -> float:
	if not hecho:
		return FLECHA + 0.05 * sin(_reloj * 0.9)
	var q := clampf((_t - TENSA.x) / TENSA.y, 0.0, 1.0)
	return FLECHA * (1.0 - q * q * (3.0 - 2.0 * q)) + 0.10 * exp(-maxf(0.0, _t - TENSA.x - TENSA.y * 0.8) * 1.6) * sin(_t * 23.0) * q + 0.025 * sin(_reloj * 3.1)


func _mulas() -> void:
	var anda := _va() / PASO
	var viva := clampf(anda, 0.0, 1.0)
	var fase := _gira * D.R_MULA / ZANCADA
	for i in D.MULAS:
		var a := D.GIRO + _gira + TAU * i / D.MULAS - 0.056
		var giro := Quaternion(Vector3.UP, a + PI * 0.5 + 0.02 * sin(_reloj * 0.6 + i * 1.7) * (1.0 - viva))
		var f := fase + i * 0.37
		var p := D.CENTRO + Vector3(sin(a) * D.R_MULA, D.FONDO + 0.03 * viva * sin(f * 2.0 * TAU), cos(a) * D.R_MULA)
		_huesos.set_bone_pose_position(_h["mula"] + i, p)
		_huesos.set_bone_pose_rotation(_h["mula"] + i, giro * Quaternion(Vector3.RIGHT, 0.022 * viva * sin(f * 2.0 * TAU + 0.8) + 0.03 * (1.0 - viva) * maxf(0.0, sin(_reloj * 0.45 + i * 2.1))))
		for k in 4:
			var h: int = _h["pata"] + i * 4 + k
			_huesos.set_bone_pose_position(h, p + giro * D.CADERAS[k])
			_huesos.set_bone_pose_rotation(h, giro * Quaternion(Vector3.RIGHT, 0.40 * viva * sin((f + MECE[k]) * TAU)))


## Trapos atados a los cables, que viajan con ellos del borde a la boca
func _trapos(floja: float) -> void:
	var largo: float = D.CABLE[-1].w
	for i in D.TRAPOS:
		var s := fposmod(largo * (i / float(D.TRAPOS) + 0.13) - _gira_total() * D.R_MULA, largo)
		var k := 1
		while k < D.CABLE.size() - 1 and D.CABLE[k].w < s:
			k += 1
		var a := D.CABLE[k - 1]
		var b := D.CABLE[k]
		var u := clampf((s - a.w) / maxf(0.01, b.w - a.w), 0.0, 1.0)
		var baja := floja * lerpf(COMBA[int(a.z)], COMBA[int(b.z)], u)
		_huesos.set_bone_pose_position(_h["trapo"] + i, _en_eje(lerpf(a.x, b.x, u), D.LINEAS[i % 3], lerpf(a.y, b.y, u) - baja))
		_huesos.set_bone_pose_scale(_h["trapo"] + i, Vector3.ONE * maxf(0.001, smoothstep(5.0, 7.5, s) * (1.0 - smoothstep(largo - 9.0, largo - 5.0, s))))


var _vueltas := 0.0
var _antes := 0.0

## Lo girado sin volver a 0 en cada vuelta, para que los trapos no den un salto
func _gira_total() -> float:
	if _gira < _antes - PI:
		_vueltas += TAU
	_antes = _gira
	return _vueltas + _gira


# ---------------------------------------------------------------- el barco

func _riel(r: float) -> float:
	for i in range(1, D.RIEL.size()):
		if r <= D.RIEL[i].x:
			return lerpf(D.RIEL[i - 1].y, D.RIEL[i].y, clampf((r - D.RIEL[i - 1].x) / (D.RIEL[i].x - D.RIEL[i - 1].x), 0.0, 1.0))
	return D.RIEL[-1].y


## Rueda por los carriles, cuesta arriba, por encima del labio y cuesta abajo: las ruedas de delante y las de atrás dicen lo alto que va y lo que se inclina
func _barco() -> void:
	var q := clampf((_t - SUBE.x) / SUBE.y, 0.0, 1.0) if hecho else 0.0
	var r := lerpf(HONDO, D.POSADA, 1.0 - pow(1.0 - q, 1.7))
	var a := _riel(r + D.RUEDAS.x)
	var b := _riel(r + D.RUEDAS.y)
	var y := lerpf(a, b, -D.RUEDAS.x / (D.RUEDAS.y - D.RUEDAS.x)) + 0.06
	if hecho and _t > SUBE.x + SUBE.y:
		var d := _t - SUBE.x - SUBE.y
		y += 0.07 * exp(-d * 5.0) * absf(sin(d * 15.0))
	var p := _en_eje(r, D.BARCO_W, y)
	_huesos.set_bone_pose_position(_h["barco"], p if q > 0.0 else Vector3(0.0, -40.0, 0.0))
	_huesos.set_bone_pose_rotation(_h["barco"], Quaternion(_w, atan2(b - a, D.RUEDAS.y - D.RUEDAS.x)))
	# lo que chorrea: mucho al salir, y luego una gota de vez en cuando
	var moja := (1.0 if _t < SUBE.x + SUBE.y + 4.0 else 0.62) if q > 0.12 else 0.0
	for i in D.GOTAS:
		var u := fposmod(_reloj * (1.25 if moja > 0.9 else 0.42) + i * 0.377, 1.0)
		var de := p + _w * (1.32 if i % 2 else -1.32) + _r * (-3.2 + 0.86 * i)
		var alto := maxf(0.4, y + 1.0 - (0.62 if r < 38.0 else 0.0))
		_huesos.set_bone_pose_position(_h["gota"] + i, de + Vector3.UP * (1.0 - alto * u * u))
		_huesos.set_bone_pose_scale(_h["gota"] + i, Vector3(1.0, 1.0 + 1.6 * u, 1.0) * maxf(0.001, moja * (1.0 - smoothstep(0.9, 1.0, u))))


## El vapor del otro mar, que sube por detrás del labio y sale rojo de abajo: las bocanadas de humo del juego, en un solo dibujo, que nacen rojas y se
## van aclarando. Las mueve su sombreador, con un reloj que da la vuelta;
## por eso va cada una dos veces, la segunda para que al empezar la vuelta ya estén en el aire las que nacieron al final de la anterior
func _pon_vapor() -> void:
	_vapor = ShaderMaterial.new()
	_vapor.shader = load("res://sombreadores/humo.gdshader")
	for que: Array in [["freno", 0.35], ["sube", 0.55], ["grosor", 0.006], ["tinta", Color(0.80, 0.42, 0.34)], ["humo", Color(1.0, 0.86, 0.75)], ["humo_sombra", Color(1.0, 0.76, 0.64)],
			["rojo", Color(1.0, 0.81, 0.69)], ["naranja", Color(1.0, 0.74, 0.62)], ["crema", Color(1.0, 0.67, 0.55)]]:
		_vapor.set_shader_parameter(que[0], que[1])
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = QuadMesh.new()
	m.instance_count = BOCANADAS * 2
	var azar := RandomNumberGenerator.new()
	azar.seed = 48
	for i in BOCANADAS:
		var o: Vector3 = D.VAPOR[(i * 7) % D.VAPOR.size()]
		var de := Vector3(o.x, 0.2, o.z) + _w * azar.randf_range(-3.0, 3.0) + _r * azar.randf_range(-0.6, 1.6)
		var va := _w * azar.randf_range(-0.25, 0.25) + _r * azar.randf_range(0.0, 0.3) + Vector3.UP * azar.randf_range(0.5, 1.0)
		for k in 2:
			m.set_instance_transform(i * 2 + k, Transform3D(Basis.IDENTITY, de))
			m.set_instance_color(i * 2 + k, Color(va.x, va.y, va.z, o.y * azar.randf_range(1.0, 1.5) if k == 0 else m.get_instance_color(i * 2).a))
			m.set_instance_custom_data(i * 2 + k, Color(VUELTA * i / BOCANADAS - VUELTA * k, DURAN, fposmod(i * 0.618, 1.0), DURAN * 1.4))
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.material_override = _vapor
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.custom_aabb = AABB(Vector3(-75.0, -12.0, -60.0), Vector3(160.0, 45.0, 140.0))
	add_child(n)


func _suena() -> void:
	if _suenan == 0:
		_suenan = 1
		Sonido.toca("forja_cadena", to_global(D.PALANCA), 1.0, 0.75)
		get_parent().gente.suelta("capitana", "¡Arre, Paca! ¡Arre, todas!", 2.6)
	elif _suenan == 1 and _t >= TENSA.x + TENSA.y * 0.7:
		_suenan = 2
		Sonido.toca("forja_cadena", to_global(_en_eje(30.0, 0.0, 6.0)), 1.0, 0.55)
	elif _suenan == 2 and _t >= SUBE.x + SUBE.y:
		_suenan = 3
		Sonido.toca("golpe_madera", to_global(_en_eje(D.POSADA, D.BARCO_W, 1.0)), 1.0, 0.55)
