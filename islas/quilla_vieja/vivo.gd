extends Node3D
## Lo que se mueve en Quilla Vieja: la grua, que barre despacio del acopio de madera al barco con una cuaderna colgada; el humo de los calderos de brea, de la fragua y de la caja de vapor; y las
## velas rotas del cementerio de mastiles. Cuando cae el encargado se vuelve a trabajar: la grua va mas deprisa y sube una bandera en la popa. No choca nada. Es un solo dibujo: una malla (viva.glb) con un hueso por cosa, que hace islas/quilla_vieja/mueve.py del generador y se pinta con el
## sombreador de la isla.

const D := preload("res://islas/quilla_vieja/vivo_datos.gd")
const BARRE := Vector2(0.55, 3.02)            ## entre que dos rumbos va la pluma, en radianes: el acopio y el barco
const TARDA := 19.0                           ## segundos de uno a otro
const PARA := 5.0                             ## los que se queda en cada uno
const SUBE := 7.0                             ## segundos que vive una bocanada
const VIENTO := Vector3(2.3, 5.4, 1.2)        ## por donde se va el humo, en metros
const PRISA := 1.9                            ## veces mas deprisa que va la grua cuando ya no manda nadie
const IZA := 3.6                              ## segundos que tarda la bandera en subir

var giro := 0.0
var _reloj := 0.0
var _faena := 0.0                             ## el reloj de la grua
var _libre := false
var _izada := 0.0                             ## de 0, sin bandera, a 1, arriba del todo
var _huesos: Skeleton3D
var _grua := 0                                ## el hueso de la grua; detras van la carga, los humos y las velas


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n: Node = load("res://islas/quilla_vieja/viva.glb").instantiate()
	add_child(n)
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-95.0, 0.0, -50.0), Vector3(165.0, 22.0, 110.0))      # se mueva lo que se mueva, no sale de aqui
	_huesos = n.find_children("*", "Skeleton3D", true, false)[0]
	_grua = _huesos.find_bone("grua")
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
	_faena += dt * lerpf(1.0, PRISA, _izada)
	if _libre and _izada < 1.0:
		_izada = minf(1.0, _izada + dt / IZA)
	_coloca()


## Se pone en marcha (principal.gd, al poner la isla). `ya`: desde antes de llegar, sin que se vea subir
func libre(ya: bool) -> void:
	_libre = true
	if ya:
		_izada = 1.0


## Donde esta la pluma: va, se para, vuelve y se para
func rumbo(t: float) -> float:
	var u := fposmod(t, 2.0 * (TARDA + PARA))
	var f := smoothstep(0.0, TARDA, u) if u < TARDA + PARA else 1.0 - smoothstep(0.0, TARDA, u - TARDA - PARA)
	return lerpf(BARRE.x, BARRE.y, f)


func _coloca() -> void:
	giro = rumbo(_faena)
	var antes := rumbo(_faena - 0.7)      # la carga llega un poco tarde y se mece
	var b := Basis(Vector3.UP, giro)
	_huesos.set_bone_pose_rotation(_grua, b.get_rotation_quaternion())
	_huesos.set_bone_pose_position(_grua + 1, D.GRUA + b * Vector3(D.PUNTA.x, D.PUNTA.y - 0.75, 0.0))
	_huesos.set_bone_pose_rotation(_grua + 1, Quaternion(Vector3.UP, lerpf(giro, antes, 1.6) + 0.10 * sin(_reloj * 0.5)) * Quaternion(Vector3.RIGHT, (giro - antes) * 0.55 + 0.025 * sin(_reloj * 1.3)))
	var h := _grua + 2
	for i in D.HUMOS.size():
		var q := D.HUMOS[i]
		for k in D.BOCANADAS:
			var u := fposmod(_reloj / SUBE + float(k) / D.BOCANADAS + i * 0.37, 1.0)
			var r := q.w * (0.32 + 1.0 * u) * smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.62, 1.0, u))
			_huesos.set_bone_pose_position(h, Vector3(q.x, q.y, q.z) + Vector3(VIENTO.x * pow(u, 1.5) + 0.25 * sin(u * 7.0 + k + i), VIENTO.y * u, VIENTO.z * u) * (0.45 + 0.55 * q.w))
			_huesos.set_bone_pose_scale(h, Vector3.ONE * maxf(r, 0.001))
			_huesos.set_bone_pose_rotation(h, Quaternion(Vector3.UP, k * 1.3 + u * 1.4))
			h += 1
	for i in D.VELAS.size():      # la vela se hincha hacia un lado y la onda baja por ella
		var v := D.VELAS[i]
		var fuera := Vector3(cos(D.VERGAS[i]), 0.0, -sin(D.VERGAS[i]))
		var racha := 0.75 + 0.25 * sin(_reloj * 0.43 + i * 1.9)
		for k in range(1, D.FILAS + 1):
			var f := float(k) / D.FILAS
			var s := sin(_reloj * 2.3 + i * 2.1 - f * 3.0)
			_huesos.set_bone_pose_position(h + k, Vector3(v.x, v.y - v.w * f * (1.0 - 0.06 * racha * f), v.z) + fuera * (v.w * 0.24 * racha * sin(f * 2.2) + 0.30 * s * f))
			_huesos.set_bone_pose_rotation(h + k, Quaternion(Vector3.UP, 0.13 * f * sin(_reloj * 1.7 + i - f * 2.2)))
		h += D.FILAS + 1
	h += 1      # detras del asta, la bandera: colgada mientras sube y al viento cuando llega
	var llega := smoothstep(0.55, 1.0, _izada)
	for k in D.NUDOS + 1:
		var f := float(k) / D.NUDOS
		var p := Vector3(0.10 + D.PANO * f * lerpf(0.34, 0.97, llega), 0.6 + 3.1 * smoothstep(0.0, 0.9, _izada) - f * lerpf(1.3, 0.22, llega) + 0.10 * sin(_reloj * 4.1 - f * 5.0) * f, 0.42 * sin(_reloj * 3.3 - f * 5.2) * f * llega)
		_huesos.set_bone_pose_position(h + k, D.ASTA + p)
		_huesos.set_bone_pose_scale(h + k, Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.12, _izada)))
