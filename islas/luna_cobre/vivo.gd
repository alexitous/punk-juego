extends Node3D
## Lo que se mueve en Luna Cobre: las vagonetas, que dan la vuelta de la mina al lavadero; los dos cubos del andamio, con su rueda; los que pican, las lumbres, los humos, las ondas del lavadero
## y los pajaros. No choca nada. Es un solo dibujo: una malla (viva.glb) con un hueso por cosa, que hace islas/luna_cobre/mueve.py del generador y se pinta con el sombreador de la isla.
## saca(si) la llama Llave: al llegar, con lo que haya (y entonces se pone sin mas), y con true cuando se corta la rama de cobre de la veta: tres mazazos, se vence, cae, bota y se deshace.
## Los faroles del andamio se encienden solos cada poco, uno tras otro, de abajo arriba, hasta el borde de la luna; al rato se apagan igual.

const D := preload("res://islas/luna_cobre/vivo_datos.gd")
const VIENTO := Vector3(2.6, 6.0, 1.3)        ## por donde se va el humo, en metros
const SUBE := 7.5                             ## segundos que vive una bocanada
const VA := 3.4                               ## metros por segundo de las vagonetas
const TARDA := 11.0                           ## segundos que tarda un cubo en subir...
const PARA := 3.5                             ## ...y los que espera
const BAJO := 2.85                            ## a que altura se queda el asa del cubo de abajo, y la del de arriba
const ALTO := 23.6
const RATO := 60.0                            ## segundos de una ronda de los faroles a la siguiente
const LUCEN := 46.0                           ## los que lleva cada uno encendido
const ENCIENDE := 6.0                         ## y los que van desde el primero hasta el ultimo
const PRENDE := 0.45                          ## los que tarda cada uno
const DURA := 3.6                             ## lo que dura la caida de la rama, dentro de los 4 s que se mira
const GOLPES := [0.25, 0.70, 1.15]            ## cuando da el mazo
const VENCE := 1.25                           ## cuando se suelta...
const SUELO := 2.05                           ## ...cuando da en el suelo...
const SE_VA := 2.75                           ## ...y cuando empieza a deshacerse
const NADA := Vector3(0.001, 0.001, 0.001)

var cortada := false
var encendidos := 0                           ## cuantos faroles hay ya encendidos (pruebas)

var _e: Skeleton3D
var _h := {}                                  ## el primer hueso de cada clase
var _reloj := 0.0
var _hecha := false                           ## ya se ha dicho una vez si la rama esta
var _t := 0.0                                 ## segundos desde que se empieza a cortar; DURA, ya no esta
var _golpes := 0
var _luz := -1.0                              ## por donde iba la ronda la ultima vez que se tocaron


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n: Node = load("res://islas/luna_cobre/viva.glb").instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-112.0, -1.0, -60.0), Vector3(168.0, 66.0, 190.0))      # se mueva lo que se mueva, no sale de aqui
	_e = n.find_children("*", "Skeleton3D", true, false)[0]
	for q: String in ["rama", "chispa0", "vag0", "rueda", "cuerda0", "cubo0", "farol0", "pica0_", "lengua0_0", "humo0_0", "onda0_0", "v0_0"]:
		_h[q] = _e.find_bone(q)
	for i in D.PICADORES.size():
		_e.set_bone_pose_rotation(int(_h["pica0_"]) + i * 2, Quaternion(Vector3.UP, D.PICADORES[i].w))
	_pon_rama()
	_pon_faroles()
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


## La rama de la veta: con false, esta; con true, la cortan, y si ya se corto en otra visita, el hueco sin mas
func saca(si: bool) -> void:
	if not _hecha or not si:
		_t = DURA if si else 0.0
		_golpes = GOLPES.size() if si else 0
	_hecha = true
	cortada = si
	_pon_rama()


func _process(dt: float) -> void:
	_reloj += dt
	if cortada and _t < DURA:
		_t = minf(DURA, _t + dt)
		_pon_rama()
	_pon_faroles()
	_coloca()


func _pon_rama() -> void:
	var h: int = _h["rama"]
	var golpe := 0.0      # lo que tiembla con el ultimo mazazo
	for g: float in GOLPES:
		if _t >= g:
			golpe = exp(-(_t - g) * 9.0) * sin((_t - g) * 55.0)
	while cortada and _golpes < GOLPES.size() and _t >= float(GOLPES[_golpes]):
		_golpes += 1
		Sonido.toca("golpe_bronce", D.CORTE, 0.8 + 0.1 * _golpes, 0.9 + 0.08 * _golpes)
	# se vence hacia fuera, cae a plomo, bota una vez y se deshace
	var c := clampf((_t - VENCE) / (SUELO - VENCE), 0.0, 1.0)
	var baja := (D.CORTE.y - 1.15) * c * c
	if _t > SUELO:
		var u := clampf((_t - SUELO) / 0.42, 0.0, 1.0)
		baja -= 0.42 * 4.0 * u * (1.0 - u)
	var se_va := smoothstep(SE_VA, DURA - 0.05, _t)
	_e.set_bone_pose_position(h, D.CORTE + Vector3(0.35 * c, -baja, 0.75 * c))
	_e.set_bone_pose_rotation(h, Quaternion(Vector3(0.25, 0.0, 1.0).normalized(), -0.62 * c * c + 0.030 * golpe) * Quaternion(Vector3.RIGHT, 0.28 * c))
	_e.set_bone_pose_scale(h, Vector3.ONE * maxf(0.001, 1.0 - se_va))
	h = _h["chispa0"]
	for i in D.CHISPAS:      # tres por golpe; al deshacerse, todas a la vez y hacia arriba
		var nace: float = GOLPES[i % GOLPES.size()]
		var u := (_t - nace) / 0.55
		var a := i * 2.4
		var o := D.CORTE
		var va := Vector3(cos(a) * 1.5, 1.3 + 0.5 * sin(i * 1.7), 0.9 + 0.7 * sin(a))
		if _t >= SE_VA:
			u = (_t - SE_VA - 0.035 * i) / 0.62
			o = D.CORTE + Vector3(0.9 + 0.32 * i, 1.5 - D.CORTE.y + 0.2 * sin(a), 1.2 + 0.4 * cos(a))
			va = Vector3(0.5 * cos(a), 2.6 + 0.6 * sin(i * 2.1), 0.4 * sin(a))
		var r := 1.5 * sin(clampf(u, 0.0, 1.0) * PI)
		_e.set_bone_pose_position(h + i, o + va * maxf(u, 0.0) + Vector3.DOWN * 1.4 * u * absf(u))
		_e.set_bone_pose_scale(h + i, Vector3.ONE * maxf(r, 0.001) if u > 0.0 and u < 1.0 else NADA)


## Solo se tocan mientras alguno cambia: lo demas de la ronda se quedan como estan
func _pon_faroles() -> void:
	var t := fposmod(_reloj + RATO * 0.8, RATO)
	var tardan := ENCIENDE + PRENDE
	var quietos := t > tardan and t < LUCEN or t > LUCEN + tardan
	var a := tardan if t < LUCEN else LUCEN + tardan      # si estan quietos, el final de lo ultimo que hicieron
	if quietos and is_equal_approx(_luz, a):
		return
	_luz = a if quietos else t
	var h: int = _h["farol0"]
	var n := D.FAROLES.size()
	encendidos = 0
	for i in n:
		var tras := _luz - ENCIENDE * i / maxf(1.0, n - 1.0)
		var u := clampf(tras / PRENDE, 0.0, 1.0)
		var va := 1.0 - clampf((tras - LUCEN) / PRENDE, 0.0, 1.0)
		encendidos += 1 if u > 0.0 and va > 0.0 else 0
		_e.set_bone_pose_scale(h + i, Vector3.ONE * maxf(u * (1.0 + 1.1 * sin(u * PI)) * va, 0.001))      # se enciende de un fogonazo


## Un punto de la via, a s metros del principio
func _de_via(s: float) -> Vector3:
	var n := D.VIA.size()
	var u := fposmod(s / D.PASO, float(n))
	var k := int(u)
	var p := D.VIA[k].lerp(D.VIA[(k + 1) % n], u - k)
	return Vector3(p.x, D.RAIL, p.y)


## A que altura esta el cubo i: uno sube mientras el otro baja, y esperan arriba y abajo
func _cubo(i: int) -> float:
	var u := fposmod(_reloj + i * (TARDA + PARA), 2.0 * (TARDA + PARA))
	return lerpf(BAJO, ALTO, smoothstep(0.0, TARDA, u) if u < TARDA + PARA else 1.0 - smoothstep(0.0, TARDA, u - TARDA - PARA))


func _coloca() -> void:
	var t := _reloj
	var h: int = _h["vag0"]
	var largo := D.PASO * D.VIA.size()
	for i in D.VAGONETAS:
		var s := t * VA + largo * i / D.VAGONETAS
		var a := _de_via(s - 0.65)
		var b := _de_via(s + 0.65)
		_e.set_bone_pose_position(h + i, (a + b) * 0.5 + Vector3.UP * 0.018 * absf(sin(s * 2.6)))
		_e.set_bone_pose_rotation(h + i, Quaternion(Vector3.UP, atan2(b.x - a.x, b.z - a.z)) * Quaternion(Vector3.BACK, 0.012 * sin(s * 1.9)))
	# los cubos y su rueda: lo que gira es lo que sube la cuerda
	var y0 := _cubo(0)
	_e.set_bone_pose_rotation(_h["rueda"], Quaternion(Vector3.BACK, y0 / D.RADIO))
	for i in 2:
		var y := _cubo(i)
		var x := D.RADIO * (1.0 if i == 0 else -1.0)
		var m := 0.035 * sin(t * 1.4 + i * 2.0) * (D.GARRUCHA.y - y) / 24.0      # se mece mas cuanto mas cuelga
		_e.set_bone_pose_rotation(int(_h["cuerda0"]) + i, Quaternion(Vector3.RIGHT, -m))
		_e.set_bone_pose_scale(int(_h["cuerda0"]) + i, Vector3(1.0, D.GARRUCHA.y - y, 1.0))
		_e.set_bone_pose_position(int(_h["cubo0"]) + i, Vector3(D.GARRUCHA.x + x, y, D.GARRUCHA.z + m * (D.GARRUCHA.y - y)))
		_e.set_bone_pose_rotation(int(_h["cubo0"]) + i, Quaternion(Vector3.UP, 0.5 * sin(t * 0.7 + i)))
	h = _h["pica0_"]
	for i in D.PICADORES.size():      # suben el pico despacio y lo dejan caer
		var p := D.PICADORES[i]
		var u := fposmod(t / (1.55 + 0.13 * i) + i * 0.37, 1.0)
		var a := lerpf(0.42, -1.25, smoothstep(0.0, 0.62, u)) if u < 0.74 else lerpf(-1.25, 0.42, pow((u - 0.74) / 0.26, 2.0))
		_e.set_bone_pose_position(h + i * 2, Vector3(p.x, p.y, p.z))
		_e.set_bone_pose_position(h + i * 2 + 1, Vector3(p.x, p.y + D.HOMBRO, p.z))
		_e.set_bone_pose_rotation(h + i * 2 + 1, Quaternion(Vector3.UP, p.w) * Quaternion(Vector3.RIGHT, a))
	h = _h["lengua0_0"]
	for i in D.LUMBRES.size():
		for k in 3:
			var q := D.LUMBRES[i].w
			_e.set_bone_pose_rotation(h, Quaternion(Vector3.BACK, 0.16 * sin(t * 2.7 + k * 1.9)) * Quaternion(Vector3.RIGHT, 0.14 * sin(t * 3.4 + k + i)))
			_e.set_bone_pose_scale(h, Vector3(q * 0.9, q * (0.72 + 0.16 * sin(t * 7.3 + k * 2.2) + 0.10 * sin(t * 12.1 + k)), q * 0.9))
			h += 1
	h = _h["humo0_0"]
	for i in D.HUMOS.size():
		var o := D.HUMOS[i]
		for k in D.BOCANADAS:
			var u := fposmod(t / SUBE + float(k) / D.BOCANADAS + i * 0.37, 1.0)
			var r := o.w * (0.42 + 1.25 * u) * smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.66, 1.0, u))
			_e.set_bone_pose_position(h, Vector3(o.x, o.y, o.z) + Vector3(VIENTO.x * pow(u, 1.5) + 0.25 * sin(u * 7.0 + k + i), VIENTO.y * u, VIENTO.z * u) * (0.45 + 0.55 * o.w))
			_e.set_bone_pose_scale(h, Vector3.ONE * maxf(r, 0.001))
			_e.set_bone_pose_rotation(h, Quaternion(Vector3.UP, k * 1.3 + u * 1.4))
			h += 1
	h = _h["onda0_0"]
	for i in D.ONDAS.size():
		for k in D.POR_ONDA:
			var u := fposmod(t / 1.7 + float(k) / D.POR_ONDA + i * 0.23, 1.0)
			_e.set_bone_pose_position(h, D.ONDAS[i] + Vector3.DOWN * (0.0 if u < 0.92 else 0.4))
			_e.set_bone_pose_scale(h, Vector3(0.15 + 0.75 * u, 1.0, 0.25 + 1.5 * u))
			h += 1
	h = _h["v0_0"]
	for i in D.PAJAROS:      # vueltas alrededor de la luna, cada uno a su aire; aletean a rachas
		var a := t * (0.17 + 0.025 * i) * (1.0 if i % 2 else -1.0) + i * 1.7
		var r := 24.0 + 5.0 * i + 3.0 * sin(t * 0.21 + i)
		var p := D.LUNA + Vector3(sin(a) * r, 31.0 + 3.0 * i + 2.0 * sin(t * 0.4 + i * 2.0), cos(a) * r)
		var va := Quaternion(Vector3.UP, a + PI * 0.5 * (1.0 if i % 2 else -1.0)) * Quaternion(Vector3.BACK, -0.30 if i % 2 else 0.30)
		var ala := 0.10 + 0.50 * sin(t * 9.0 + i) * smoothstep(-0.1, 0.4, sin(t * 0.8 + i * 2.3))
		for s in 2:
			_e.set_bone_pose_position(h + i * 2 + s, p)
			_e.set_bone_pose_rotation(h + i * 2 + s, va * Quaternion(Vector3.BACK, ala if s else -ala))
