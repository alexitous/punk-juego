class_name AbismoBurbuja
extends Node3D
## Burbuja de aire alrededor de su duenno: el dano se queda en ella y la hincha. Aparta a los rivales. Al reventar, devuelve la mitad en redondo.
## Los estados del duenno los pone y los quita la habilidad; este nodo solo los dibuja y empuja.

const RADIO := 1.18            ## vacia...
const RADIO_LLENA := 1.75      ## ...y a punto de reventar
const CENTRO := 0.98
const NACE := 0.22
const ENCOGE := 0.15           ## antes de reventar coge impulso
const ROMPE := 0.22
const VACIA := Color(0.24, 0.62, 0.60)
const LLENA := Color(0.02, 0.17, 0.22)

var quien: Luchador
var lleno := 0.0               ## 0..1

var _edad := 0.0
var _encoge := -1.0
var _fin := -1.0
var _golpe := 0.0
var _hincha := 0.0             ## el tamanno persigue a lo que ha guardado
var _bota := 0.0
var _gota: MeshInstance3D
var _suelo: AbismoSuelo


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_gota = _agua()
	add_child(_gota)
	_suelo = AbismoSuelo.crea(0.95, 4.4)
	add_child(_suelo)
	if quien:
		global_position = quien.global_position
	_pinta()


static func _agua() -> MeshInstance3D:
	return AbismoMalla.agua({"espesa": 0.15, "corrientes": 0.0, "tiembla": 0.035, "agua": VACIA})


func radio() -> float:
	return lerpf(RADIO, RADIO_LLENA, _hincha)


func crecida() -> float:
	return clampf(_edad / NACE, 0.0, 1.0)


## Le acaban de dar: `direccion`, hacia donde iba el golpe
func golpea(direccion: Vector3) -> void:
	_golpe = 1.0
	_bota = 1.0
	direccion.y = 0.0
	var d := -direccion.normalized() if direccion.length() > 0.05 else Vector3.UP
	var p := global_position + Vector3.UP * (CENTRO + 0.25) + d * radio()
	Efectos.chispas(get_parent(), p, d + Vector3.UP * 0.4, AbismoCorona.LUZ, 9)


func encoge() -> void:
	_encoge = 0.0


## bien: revienta con fuerza; si no, solo se deshace
func revienta(bien: bool) -> void:
	_fin = 0.0
	if bien:
		AbismoCorona.lanza(get_parent(), global_position, lerpf(2.6, 3.1, lleno), lerpf(0.95, 1.35, lleno), 0.70, 13.0, 0.16)
	AbismoCorona.gotas(get_parent(), global_position + Vector3.UP * CENTRO, 12 if bien else 7, 0.13, 6.5 if bien else 3.0, 0.55)


## Echa fuera a los rivales sin dar tirones
func _aparta(dt: float) -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == quien.bando or not e.en_pie() or e.preso or e.intocable or e.global_position.y > 2.6:
			continue
		var d := e.global_position - quien.global_position
		d.y = 0.0
		var tope := minf(radio(), 1.32) + e.radio
		if d.length() >= tope:
			continue
		var fuera := d.normalized() if d.length() > 0.02 else quien.global_basis.z
		var pasa := fuera * minf(tope - d.length(), 7.0 * dt)
		var pecho := e.global_position + Vector3.UP * 0.9
		if AbismoMalla.pared(e, pecho, pecho + pasa, e.radio + 0.05).is_empty():
			e.global_position += pasa
		e.apartado(null, fuera, false)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	if _fin < 0.0:
		_aparta(dt)


func _process(dt: float) -> void:
	_edad += dt
	_golpe = maxf(0.0, _golpe - dt * 6.0)
	_bota = maxf(0.0, _bota - dt * 2.2)
	_hincha = lerpf(_hincha, lleno, 1.0 - exp(-9.0 * dt))
	if _encoge >= 0.0:
		_encoge += dt
	if _fin >= 0.0:
		_fin += dt
		if _fin > ROMPE + 0.25:
			queue_free()
			return
	elif is_instance_valid(quien):
		global_position = quien.get_global_transform_interpolated().origin
	_pinta()


func _pinta() -> void:
	var u := clampf(_edad / NACE, 0.0, 1.0)
	var r := radio() * (1.0 - pow(1.0 - u, 3.0) + 0.12 * sin(u * PI))
	var bota := _bota * _bota * sin((1.0 - _bota) * 22.0) * 0.10
	var e := Vector3(1.0 + bota, 1.0 - bota, 1.0 + bota)
	if _encoge >= 0.0:
		r *= 1.0 - 0.30 * smoothstep(0.0, ENCOGE, _encoge)
	# casi llena, tiembla
	var nervios := smoothstep(0.60, 1.0, lleno)
	r *= 1.0 + 0.022 * nervios * sin(_edad * 46.0)
	if _fin >= 0.0:
		r *= 1.0 + 0.45 * (1.0 - pow(1.0 - clampf(_fin / ROMPE, 0.0, 1.0), 2.0))
	_gota.scale = e * maxf(r, 0.01)
	_gota.position.y = maxf(CENTRO, r * 0.86)
	_gota.visible = _fin < ROMPE
	var q := _gota.material_override as ShaderMaterial
	q.set_shader_parameter("rompe", clampf(_fin / ROMPE, 0.0, 1.0))
	q.set_shader_parameter("golpe", _golpe)
	q.set_shader_parameter("agua", VACIA.lerp(LLENA, smoothstep(0.0, 0.8, _hincha)))
	q.set_shader_parameter("espesa", lerpf(0.15, 0.52, _hincha))
	q.set_shader_parameter("corrientes", smoothstep(0.05, 0.45, _hincha))
	q.set_shader_parameter("tiembla", 0.032 + 0.035 * _bota + 0.03 * nervios)
	q.set_shader_parameter("deprisa", 1.0 + 1.3 * _hincha)
	_suelo.pon("radio", r * 0.80)
	_suelo.abre = u
	_suelo.pon("hondo", 0.45)
	_suelo.borra = clampf(_fin / 0.35, 0.0, 1.0)


static func muestra(padre: Node3D) -> void:
	padre.add_child(_agua())
	padre.add_child(AbismoSuelo.crea(1.0, 2.0, 1.0))
	AbismoCorona.muestra(padre)
