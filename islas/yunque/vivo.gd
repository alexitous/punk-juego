extends Node3D
## Lo que se mueve en Yunque: el martinete que cae cada cuatro segundos y medio con sus chispas, el fuelle y el fuego del horno, los braseros, los humos, la polea del castillete y el metal que baja por los dos canales.
## Cada poco hay colada: suben las compuertas, el metal llena los moldes y, cuando cuaja, se vacian.
## No choca nada. Es un solo dibujo: una malla (fragua.glb) con un hueso por cosa, que hace islas/yunque/mueve.py del generador y se pinta con el sombreador de la isla.

const D := preload("res://islas/yunque/vivo_datos.gd")
const VIENTO := Vector3(0.90, 0.0, 0.43)      ## por donde se va el humo
const SUBE := 9.0                             ## segundos que vive una bocanada
const LEJANIA := Vector3(1.0, 0.80, 0.56)     ## el aire de lo que arde: de lejos se enciende en vez de apagarse
const CICLO := 4.6                            ## de un golpe del mazo al siguiente
const GOLPEA := 0.80                          ## en que parte del ciclo da
const ALZA := 3.7                             ## lo que sube
const CORRE := 0.75                           ## metros por segundo del metal
const COLADA := 50.0                          ## segundos de una colada a la siguiente
const LLENA := 6.5                            ## lo que tardan en llenarse todos los moldes...
const CUAJA := 24.0                           ## ...lo que se quedan llenos...
const VACIA := 4.0                            ## ...y lo que tardan en vaciarse

var _reloj := 0.0
var _fase := 0                                ## de la colada: 0, compuertas cerradas; 1, corre el metal; 2, moldes llenos; 3, se vacian
var _par := false
var _golpes := 0
var _e: Skeleton3D
var _h := {}                                  ## el primer hueso de cada clase


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n: Node = load("res://islas/yunque/fragua.glb").instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-62.0, -1.6, -96.0), Vector3(135.0, 80.0, 195.0))      # se mueva lo que se mueva, no sale de aqui
	_e = n.find_children("*", "Skeleton3D", true, false)[0]
	for q: String in ["mazo_", "cable0", "destello_", "chispa0", "pliegue0", "hogar_", "polea_", "fuego0", "dentro0", "humo0_0", "costra0_0", "brillo0_0", "remolino0", "burbuja0_0", "pala0", "reguero0", "lleno0_0"]:
		_h[q] = _e.find_bone(q)
	for s in 2:
		for i in D.COSTRAS:      # del reves una si y otra no, que solo hay dos dibujos
			_e.set_bone_pose_rotation(_h["costra0_0"] + s * D.COSTRAS + i, Quaternion(Vector3.UP, PI * float((i / 2 + s) % 2)))
	for i in D.CAMAS.size():
		var g := Quaternion(Vector3.UP, PI if D.CAMAS[i].w > 0.0 else 0.0)
		_e.set_bone_pose_rotation(_h["reguero0"] + i, g)
		for k in 3:
			_e.set_bone_pose_rotation(_h["lleno0_0"] + i * 3 + k, g)
	_cuela(-1.0)
	_coloca()
	_par = true
	_humea()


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
	_humea()
	_lleva_la_colada()


func _pon(h: int, donde: Vector3, escala := Vector3.ONE) -> void:
	_e.set_bone_pose_position(h, donde)
	_e.set_bone_pose_scale(h, escala)


func _coloca() -> void:
	var t := _reloj
	# el mazo: sube con la leva, se queda un momento arriba, cae y descansa sobre la pieza
	var u := fposmod(t / CICLO, 1.0)
	var alto := 0.0
	if u < 0.66:
		alto = ALZA * smoothstep(0.0, 0.66, u)
	elif u < GOLPEA - 0.075:
		alto = ALZA
	elif u < GOLPEA:
		var q := (u - GOLPEA + 0.075) / 0.075
		alto = ALZA * (1.0 - q * q)
	else:
		alto = 0.16 * maxf(0.0, sin((u - GOLPEA) * 42.0)) * exp(-(u - GOLPEA) * 30.0)
	_e.set_bone_pose_position(_h["mazo_"], D.GOLPE + Vector3.UP * alto)
	for s in 2:
		var p := D.GOLPE + Vector3(-1.6 if s == 0 else 1.6, 0.0, 0.0)
		_pon(_h["cable0"] + s, Vector3(p.x, D.VIGA, p.z), Vector3(1.0, D.VIGA - p.y - alto - D.MAZO, 1.0))
	var n := int(floorf(t / CICLO + 1.0 - GOLPEA))
	if n != _golpes:
		_golpes = n
		var donde := to_global(D.GOLPE)
		Sonido.toca("crater", donde, 0.75, 0.82)
		Sonido.toca("golpe_bronce", donde, 1.0, 0.62)
	# las chispas y el destello del golpe
	var c := fposmod(t - GOLPEA * CICLO, CICLO)
	_e.set_bone_pose_scale(_h["destello_"], Vector3.ONE * (maxf(0.001, 1.5 * (1.0 - c / 0.16)) if c < 0.16 else 0.001))
	_e.set_bone_pose_position(_h["destello_"], D.GOLPE + Vector3(0.0, 0.1, 2.15))
	var h: int = _h["chispa0"]
	for i in D.CHISPAS:
		var vida := 0.55 + 0.05 * (i % 6)
		if c < vida:
			var a := i * 2.4
			var v := Vector3(sin(a) * (2.2 + 0.5 * (i % 5)), 3.2 + 0.55 * (i % 4), 1.2 + 2.8 * absf(cos(a)))
			_pon(h + i, D.GOLPE + Vector3(v.x * c, v.y * c - 4.9 * c * c, 1.7 + v.z * c), Vector3.ONE * (1.5 * (1.0 - c / vida) + 0.001))
		else:
			_e.set_bone_pose_scale(h + i, Vector3.ONE * 0.001)
	# el fuelle se abre despacio y se cierra de un empujon; el fuego lo nota
	var f := fposmod(t / 3.1, 1.0)
	var abre := smoothstep(0.0, 0.62, f) * (1.0 - smoothstep(0.66, 0.96, f))
	var angulo := 0.16 + 0.44 * abre
	var gira := Quaternion(Vector3.UP, D.FUELLE_MIRA)
	h = _h["pliegue0"]
	for k in D.PLIEGUES:
		_e.set_bone_pose_rotation(h + k, gira * Quaternion(Vector3.RIGHT, -angulo * k / (D.PLIEGUES - 1.0)))
	var tabla := D.FUELLE + gira * Vector3(0.0, 1.45 * sin(angulo) + 0.1, 1.45 * cos(angulo))
	_pon(_h["cable0"] + 2, Vector3(tabla.x, 4.5, tabla.z), Vector3(0.55, 4.5 - tabla.y, 0.55))
	var sopla := smoothstep(0.62, 0.80, f) * (1.0 - smoothstep(0.92, 1.0, f))
	_e.set_bone_pose_rotation(_h["hogar_"], Quaternion(Vector3.UP, D.HOGAR_MIRA))
	_pon(_h["hogar_"], D.HOGAR, Vector3(1.0 + 0.05 * sin(t * 7.0), 0.74 + 0.40 * sopla + 0.07 * sin(t * 11.0), 1.0))
	_e.set_bone_pose_rotation(_h["polea_"], Quaternion(Vector3.BACK, 2.6 * sin(t * 0.35)))
	h = _h["fuego0"]
	var hd: int = _h["dentro0"]
	for i in D.FUEGOS.size():
		var o := D.FUEGOS[i]
		var p := Vector3(o.x, o.y + 0.06, o.z)
		var ladea := Quaternion(Vector3.BACK, -0.14 + 0.12 * sin(t * 2.7 + i * 1.9)) * Quaternion(Vector3.RIGHT, 0.12 * sin(t * 3.4 + i))
		var s := o.w * 0.66
		_e.set_bone_pose_rotation(h + i, ladea)
		_pon(h + i, p, Vector3(s, s * (0.86 + 0.11 * sin(t * 7.3 + i * 2.2) + 0.08 * sin(t * 12.1 + i)), s))
		_e.set_bone_pose_rotation(hd + i, ladea)
		_pon(hd + i, p, Vector3(s, s * (0.80 + 0.14 * sin(t * 8.9 + i * 1.3)), s))
	# el metal: las costras y los brillos bajan por cada canal, los brillos algo mas deprisa, y en el pozo dan vueltas
	var largo := D.A - D.DE
	h = _h["costra0_0"]
	var hb: int = _h["brillo0_0"]
	for s in 2:
		var x := D.CANAL * (-1.0 if s == 0 else 1.0)
		for i in D.COSTRAS:
			var q := fposmod(t * CORRE / largo + (i + 0.4 * s) / D.COSTRAS, 1.0)
			_e.set_bone_pose_position(h, Vector3(x, D.HONDO - 0.05 * smoothstep(0.985, 1.0, q), D.DE + largo * q))
			h += 1
		for i in D.BRILLOS:
			var q := fposmod(t * CORRE * 1.35 / largo + (i + 0.3 * s) / D.BRILLOS, 1.0)
			_e.set_bone_pose_position(hb, Vector3(x + 0.25 * sin(i * 2.1), D.HONDO - 0.012, D.DE + largo * q))
			hb += 1
		_e.set_bone_pose_position(_h["remolino0"] + s, Vector3(x, D.HONDO + 0.006, D.POZO_Z))
		_e.set_bone_pose_rotation(_h["remolino0"] + s, Quaternion(Vector3.UP, t * (0.30 if s == 0 else -0.30)))
		for i in D.BURBUJAS:
			var w := t / 1.9 + i * 0.5 + s * 0.25
			var q := fposmod(w, 1.0)
			var a := floorf(w) * 2.4 + i * 1.7
			_pon(_h["burbuja0_0"] + s * D.BURBUJAS + i, Vector3(x + sin(a) * 0.9, D.HONDO - 0.05, D.POZO_Z + cos(a) * 0.9), Vector3.ONE * (maxf(0.001, 0.9 * smoothstep(0.0, 0.8, q)) if q < 0.86 else 0.001))


## Los humos, la mitad en cada cuadro
func _humea() -> void:
	_par = not _par
	var t := _reloj
	for i in D.HUMOS.size():
		if (i % 2 == 0) != _par and t > 0.1:
			continue
		var o := D.HUMOS[i]
		var h: int = _h["humo0_0"] + i * D.BOCANADAS
		for k in D.BOCANADAS:
			var u := fposmod(t / SUBE + float(k) / D.BOCANADAS + i * 0.37, 1.0)
			var r := o.w * (0.42 + 1.30 * u) * smoothstep(0.0, 0.07, u) * (1.0 - smoothstep(0.70, 1.0, u))
			_pon(h + k, Vector3(o.x, o.y, o.z) + (VIENTO * 6.4 * pow(u, 1.5) + Vector3(0.35 * sin(u * 7.0 + k), 7.4 * u, 0.3 * cos(u * 5.0 + k))) * (0.45 + 0.55 * o.w), Vector3.ONE * maxf(r, 0.001))
			_e.set_bone_pose_rotation(h + k, Quaternion(Vector3.UP, k * 1.3 + u * 1.4))


func _lleva_la_colada() -> void:
	var t := fposmod(_reloj + COLADA * 0.75, COLADA)
	var va := 1 if t < LLENA else 2 if t < LLENA + CUAJA else 3 if t < LLENA + CUAJA + VACIA else 0
	if va == 1:
		_cuela(t)
	elif va == 3:
		_se_vacia((t - LLENA - CUAJA) / VACIA)
	elif va != _fase:      # quieto: se deja como queda y no se toca mas
		_cuela(LLENA if va == 2 else -1.0)
	if va == 1 and _fase == 0:
		Sonido.toca("forja_cadena", to_global(Vector3(0.0, 1.0, D.CAMAS[1].z)), 0.7)
	_fase = va


## De 0 a 1: bajan las compuertas, se corta el reguero y cada molde se queda sin su metal
func _se_vacia(u: float) -> void:
	for i in D.CAMAS.size():
		var o := D.CAMAS[i]
		var p := Vector3(o.x, o.y, o.z)
		_e.set_bone_pose_position(_h["pala0"] + i, p + Vector3.UP * 0.78 * (1.0 - smoothstep(0.0, 0.18, u)))
		var baja := smoothstep(0.10, 0.45, u)
		_pon(_h["reguero0"] + i, p + Vector3.DOWN * 0.30 * baja, Vector3(D.LARGO, 1.0, 1.0) if baja < 1.0 else Vector3.ONE * 0.001)
		for k in 3:
			var va := smoothstep(0.20 + 0.18 * k, 0.60 + 0.18 * k, u)
			_pon(_h["lleno0_0"] + i * 3 + k, Vector3(o.x + o.w * D.LARGO / 3.0 * k, lerpf(D.LLENO, D.FONDO - 0.02, va), o.z), Vector3.ONE if va < 1.0 else Vector3.ONE * 0.001)


## Los moldes a los t segundos de abrirse las compuertas; con -1, vacios. Sube la plancha, corre el reguero y cada molde se llena cuando le llega
func _cuela(t: float) -> void:
	for i in D.CAMAS.size():
		var o := D.CAMAS[i]
		var p := Vector3(o.x, o.y, o.z)
		var u := t - 0.7 * (i % 3) if t >= 0.0 else -1.0
		if t >= LLENA:
			u = 99.0
		var corre := clampf((u - 0.6) / 2.9, 0.0, 1.0)
		_e.set_bone_pose_position(_h["pala0"] + i, p + Vector3.UP * 0.78 * smoothstep(0.0, 0.9, u))
		_pon(_h["reguero0"] + i, p, Vector3(maxf(0.001, D.LARGO * corre), 1.0, 1.0 if corre > 0.0 else 0.001))
		for k in 3:
			var llega := clampf((u - 0.6 - 2.9 * (k + 0.35) / 3.0) / 1.2, 0.0, 1.0)
			_pon(_h["lleno0_0"] + i * 3 + k, Vector3(o.x + o.w * D.LARGO / 3.0 * k, lerpf(D.FONDO, D.LLENO, llega), o.z), Vector3.ONE if llega > 0.0 else Vector3.ONE * 0.001)
