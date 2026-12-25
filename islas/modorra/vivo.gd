extends Node3D
## Lo que se mueve en Modorra. El pueblo duerme: la hamaca se mece muy despacio y salen zetas de las chimeneas; las persianas echadas, los toldos caidos y las palomas hechas una bola. Lo despierta quien
## juega, dandole un golpe a la campana que hay encima de la fuente seca: las persianas suben a tirones, una casa detras de otra, los toldos se levantan, salen las palomas de la plaza y en vez de zetas
## sale humo de cocina. Al rato el sereno canta las doce y se vuelven a dormir. Mientras estan despiertos lo dice Charlas.pasa, y los vecinos cuentan otra cosa.
## No choca nada. Dos dibujos: la hamaca es un trozo de la isla, con su luz y su sombra, y lo demas una sola malla (sueno.glb) con un hueso por cosa, que hace islas/modorra/mueve.py del generador y se
## pinta con el sombreador de la isla.

const D := preload("res://islas/modorra/vivo_datos.gd")
const ISLA := "modorra"
const VIENTO := Vector3(0.62, 0.0, -0.78)
const ENTRE_CASAS := 0.42                     ## segundos de una casa a la siguiente
const SUBE := 1.5                             ## lo que tarda una persiana, en cuatro tirones
const CAIDO := 1.38                           ## radianes de un toldo caido y de uno puesto. Caido va contra la fachada; si cambia, cambia tambien su VUELOS (modorra.py), que es lo que lo quita de delante de la camara
const PUESTO := 0.30
const AGUANTAN := 75.0                        ## segundos que siguen despiertos desde el ultimo toque
const ALCANZA := 1.3                          ## metros a los que un golpe a la fuente mueve la campana
const ENTRE_TOQUES := 0.35
const CANTA := 24.0                           ## segundos de una hora a la siguiente
const HORAS := ["¡Las tres y sereno!", "¡Las cuatro y sin novedad!", "¡Las cinco y nublado!"]
const BRONCE := Color(1.0, 0.84, 0.42)

var toques := 0                               ## los que lleva la campana (pruebas)

var _reloj := 0.0
var _en_pie := false                          ## estan despiertos
var _cuando := 99.0                           ## segundos desde que despertaron o se durmieron
var _queda := 0.0                             ## y los que les quedan despiertos
var _toque := 99.0                            ## segundos desde el ultimo toque
var _canta := 9.0
var _hora := 0
var _quietas := false                         ## persianas y toldos ya no se mueven
var _abre := PackedFloat32Array()             ## cada persiana, de echada (0) a subida (1); cada toldo, y lo que ha levantado el vuelo cada paloma
var _alza := PackedFloat32Array()
var _vuela := PackedFloat32Array()
var _ronca := 1.0
var _humea := 0.0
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
	for q: String in ["p0", "t0", "v0", "z0_0", "h0_0", "b0"]:
		_h[q] = _e.find_bone(q)
	for i in D.PERSIANAS.size():
		var p := D.PERSIANAS[i]
		_e.set_bone_pose_position(_h["p0"] + i, Vector3(p[0], p[1], p[2]))
		_e.set_bone_pose_rotation(_h["p0"] + i, Quaternion(Vector3.UP, p[3]) * Quaternion(Vector3.BACK, p[8]))
	_abre.resize(D.PERSIANAS.size())
	_alza.resize(D.TOLDOS.size())
	_vuela.resize(D.PALOMAS.size())
	_e.set_bone_pose_position(_h["b0"], Vector3(D.CAMPANA.x, 0.0, D.CAMPANA.z))
	_e.set_bone_pose_rotation(_h["b0"], Quaternion(Vector3.UP, D.CAMPANA_MIRA))
	_echa(0.0)
	_coloca(0.0)
	Destrozos.actual.alcanza.connect(_golpe)


func _exit_tree() -> void:
	Charlas.pasa.erase(ISLA)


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


# ---------------------------------------------------------------- la campana

## Un ataque pasa por ahi, en planta. Solo cuentan los de quien juega: a los demas les va bien que duerman
func _golpe(a: Vector2, b: Vector2, radio: float, de: int) -> void:
	var c := Vector2(D.CAMPANA.x, D.CAMPANA.z)
	if de == get_parent().jugador.get_instance_id() and Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < radio + ALCANZA:
		toca()


func toca() -> void:
	if _toque < ENTRE_TOQUES:
		return
	_toque = 0.0
	toques += 1
	_queda = AGUANTAN
	Sonido.toca("campana_barco", D.CAMPANA, 1.0, 0.72)
	Efectos.aro(get_parent(), Vector3(D.CAMPANA.x, 0.05, D.CAMPANA.z), 9.0, BRONCE, 0.9, 0.28)
	if not _en_pie:
		_cambia(true)
		get_parent().gente.suelta("sereno", "¡La campana! ¡Con lo que me costó dormirlos!", 3.2)


func despierto() -> bool:
	return _en_pie


func _cambia(si: bool) -> void:
	_en_pie = si
	_cuando = 0.0
	_quietas = false
	if si:
		Charlas.pasa[ISLA] = true
	else:
		Charlas.pasa.erase(ISLA)
		_canta = CANTA
		get_parent().gente.suelta("sereno", "¡Las doce y sereno! Hale, todos a la cama.", 3.2)


func _process(dt: float) -> void:
	_reloj += dt
	_cuando += dt
	_toque += dt
	if _en_pie:
		_queda -= dt
		if _queda <= 0.0 and not get_parent().jugador.de_charla:      # a media frase no se duerme nadie
			_cambia(false)
	else:
		_canta -= dt
		if _canta <= 0.0:
			_canta = CANTA
			get_parent().gente.suelta("sereno", HORAS[_hora % HORAS.size()], 2.4)
			_hora += 1
	_echa(dt)
	_coloca(dt)


## De 0 a 1 en cuatro tirones, con su parada entre uno y otro
static func _tirones(u: float) -> float:
	var k := floorf(clampf(u, 0.0, 0.9999) * 4.0)
	return (k + smoothstep(0.0, 0.5, clampf(u, 0.0, 1.0) * 4.0 - k)) * 0.25


## Persianas y toldos: solo se tocan mientras cambian. Cada uno va desde donde este: se les puede despertar a medio dormirse
func _echa(dt: float) -> void:
	if _quietas:
		return
	_quietas = true
	var va := 1.0 if _en_pie else 0.0
	for i in D.PERSIANAS.size():
		var p := D.PERSIANAS[i]
		if _cuando > 0.5 + ENTRE_CASAS * float(p[6]) + 0.16 * float(i % 4):
			_abre[i] = move_toward(_abre[i], va, dt / SUBE)
		_quietas = _quietas and _abre[i] == va
		_e.set_bone_pose_scale(_h["p0"] + i, Vector3(p[4], p[5] * lerpf(p[7], 0.09, _tirones(_abre[i])), 1.0))
	for i in D.TOLDOS.size():
		var t := D.TOLDOS[i]
		if _cuando > 1.4 + ENTRE_CASAS * float(t[4]):
			_alza[i] = move_toward(_alza[i], va, dt / 1.2)
		_quietas = _quietas and _alza[i] == va
		var u := _alza[i]
		var a := lerpf(CAIDO, PUESTO, u * u * (3.0 - 2.0 * u)) - 0.10 * sin(u * PI * 2.0)
		_e.set_bone_pose_position(_h["t0"] + i, Vector3(t[0], t[1], t[2]))
		_e.set_bone_pose_rotation(_h["t0"] + i, Quaternion(Vector3.UP, t[3]) * Quaternion(Vector3.RIGHT, a))


## La campana se va parando sola, y del brazo que tiene delante sube y baja la cuerda con su cartel
func _balancea() -> void:
	var a := 1.05 * exp(-0.55 * _toque) * sin(4.4 * _toque) if _toque < 9.0 else 0.0
	var q := Quaternion(Vector3.UP, D.CAMPANA_MIRA)
	_e.set_bone_pose_position(_h["b0"] + 1, D.CAMPANA)
	_e.set_bone_pose_rotation(_h["b0"] + 1, q * Quaternion(Vector3.RIGHT, a))
	_e.set_bone_pose_position(_h["b0"] + 2, D.CAMPANA + q * Vector3(0.0, -D.BRAZO * sin(a), D.BRAZO * cos(a)))
	_e.set_bone_pose_rotation(_h["b0"] + 2, q * Quaternion(Vector3.RIGHT, -0.16 * a) * Quaternion(Vector3.BACK, 0.03 * sin(_reloj * 0.9)))


func _coloca(dt: float) -> void:
	var t := _reloj
	if _hamaca == null and Escenario.actual:
		_hamaca = Escenario.actual.find_child(D.HAMACA, true, false)
	if _hamaca != null:
		_hamaca.rotation.x = 0.060 * sin(t * 0.55) + 0.012 * sin(t * 1.27)
	_balancea()
	_palomas(t, dt)
	_ronca = move_toward(_ronca, 0.0 if _en_pie else 1.0, dt / (0.8 if _en_pie else 5.0))
	_humea = move_toward(_humea, 1.0 if _en_pie and _cuando > 4.0 else 0.0, dt / 5.0)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	for i in D.ZETAS.size() * D.CUANTAS:
		var o := D.ZETAS[i / D.CUANTAS]
		var u := fposmod(t / 7.5 + float(i % D.CUANTAS) / D.CUANTAS + (i / D.CUANTAS) * 0.13, 1.0)
		var r := _ronca * (0.45 + 0.95 * u) * smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.78, 1.0, u))
		var p := o + Vector3.UP * 5.2 * u + VIENTO * 1.9 * u + Vector3(VIENTO.z, 0.0, -VIENTO.x) * 0.42 * sin(u * 8.0)
		var a := atan2(cam.global_position.x - p.x, cam.global_position.z - p.z) if cam != null else 0.0
		_e.set_bone_pose_position(_h["z0_0"] + i, p)
		_e.set_bone_pose_rotation(_h["z0_0"] + i, Quaternion(Vector3.UP, a) * Quaternion(Vector3.BACK, 0.30 * sin(u * 6.0 + i)))
		_e.set_bone_pose_scale(_h["z0_0"] + i, Vector3.ONE * maxf(r, 0.001))
	for i in D.HUMOS.size() * D.BOCANADAS:
		var u := fposmod(t / 6.5 + float(i % D.BOCANADAS) / D.BOCANADAS + (i / D.BOCANADAS) * 0.29, 1.0)
		var r := smoothstep(0.0, 1.0, _humea) * (0.42 + 1.15 * u) * smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.66, 1.0, u))
		_e.set_bone_pose_position(_h["h0_0"] + i, D.HUMOS[i / D.BOCANADAS] + Vector3.UP * (4.6 * u - 0.3) + VIENTO * 2.4 * u * u)
		_e.set_bone_pose_rotation(_h["h0_0"] + i, Quaternion(Vector3.UP, i * 1.7 + u))
		_e.set_bone_pose_scale(_h["h0_0"] + i, Vector3.ONE * maxf(r, 0.001))


## Dormidas, posadas y con las alas plegadas. Al despertar salen una detras de otra y se quedan dando vueltas sobre los tejados, hasta que toca volver a su sitio
func _palomas(t: float, dt: float) -> void:
	for i in D.PALOMAS.size():
		var q := D.PALOMAS[i]
		var posa := Vector3(q[0], q[1], q[2])
		if _cuando > 0.2 + 0.13 * i:
			_vuela[i] = move_toward(_vuela[i], 1.0 if _en_pie else 0.0, dt / 3.2)
		var v := smoothstep(0.0, 1.0, _vuela[i])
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
