class_name DerriboCascote
extends Node3D
## El cascote que lleva pegado a la espalda y a los hombros: lo que rompe del pueblo vuela hasta el. Diez trozos como mucho, del color de lo que eran; cada uno suma un
## cinco por ciento de dano a todo lo que hace con esta fruta. Se cuentan mirandole la espalda, que es lo que se ve jugando.

const GRUPO := "cascote_derribo"
const TOPE := 10
const POR := 0.05
const VUELA := 0.42
const CASA := 8                ## Destrozos: el tipo de las casas enteras
const GORDO := 1.4             ## metros de alto desde los que un trasto da dos

## Donde va cada uno, en metros desde el pecho y en los ejes del cuerpo (+Z, al frente), y su talla. A media espalda, como una mochila: por encima de los hombros le
## tapaban la cabeza a quien juega
const SITIOS := [
	[Vector3(0.0, -0.10, -0.25), 0.31], [Vector3(-0.18, 0.0, -0.21), 0.26], [Vector3(0.19, -0.01, -0.21), 0.27], [Vector3(0.01, 0.09, -0.19), 0.24],
	[Vector3(-0.14, -0.24, -0.23), 0.27], [Vector3(0.15, -0.25, -0.23), 0.26], [Vector3(-0.29, -0.13, -0.12), 0.23], [Vector3(0.30, -0.14, -0.12), 0.24],
	[Vector3(0.0, -0.38, -0.21), 0.24], [Vector3(-0.04, -0.12, -0.40), 0.24],
]

var quien: Jugador
var cuantos := 0
var _de: Array[Vector3] = []          ## de donde salio cada uno
var _nace := PackedFloat32Array()
var _color: Array[Color] = []
var _giro: Array[Basis] = []
var _t := 0.0
var _late := 0.0
var _grupo: MultiMeshInstance3D
var _esq: Skeleton3D
var _hueso := -1
var _oye: Destrozos


static func de(j: Jugador) -> DerriboCascote:
	var c := busca(j)
	if c == null:
		c = DerriboCascote.new()
		c.quien = j
		c.add_to_group(GRUPO)
		j.add_child(c)      # es suyo mientras lleve la fruta
	return c


static func busca(j: Luchador) -> DerriboCascote:
	if is_instance_valid(j) and j.is_inside_tree():
		for n in j.get_tree().get_nodes_in_group(GRUPO):
			var c := n as DerriboCascote
			if c != null and c.quien == j and not c.is_queued_for_deletion():
				return c
	return null


## Por cuanto se multiplica lo que hace
static func factor(j: Luchador) -> float:
	var c := busca(j)
	return 1.0 + POR * (c.cuantos if c != null else 0)


static func lleva(j: Luchador) -> int:
	var c := busca(j)
	return c.cuantos if c != null else 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_grupo = ComunMalla.banco(ComunTrozos.malla("cascote"), TOPE, 0.0050)
	add_child(_grupo)


## Uno o varios, que salen de ahi
func suma(cuantos_: int, donde: Vector3, colores: Array) -> void:
	for i in mini(cuantos_, TOPE - cuantos):
		_de.append(donde + Vector3(randf_range(-0.7, 0.7), randf_range(0.0, 0.8), randf_range(-0.7, 0.7)))
		_nace.append(_t + 0.05 * i)
		_color.append(colores[(cuantos + i) % colores.size()])
		_giro.append(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0.0)))
	cuantos = _de.size()


## Los gasta todos y dice cuantos eran
func gasta() -> int:
	var eran := cuantos
	_de.clear()
	_nace.clear()
	_color.clear()
	_giro.clear()
	cuantos = 0
	return eran


## Los suelta: se le caen al suelo
func suelta() -> void:
	if cuantos > 0 and is_instance_valid(quien) and quien.is_inside_tree():
		ComunTrozos.revienta(quien.get_parent(), quien.pecho(), "cascote", _color.duplicate(), cuantos, 0.26, 1.8)
	gasta()


func _roto(o: int) -> void:
	if not is_instance_valid(quien) or not is_instance_valid(_oye) or _oye.de_quien != quien.get_instance_id():
		return
	var tipo := int(_oye._d[o * _oye._n + Destrozos.DE])
	if tipo == CASA:
		suma(TOPE, _oye.centro(o) + Vector3.UP, DerriboPiezas.DE_CASA)
		return
	var alto := _oye._d[o * _oye._n + Destrozos.ALTO] - _oye._d[o * _oye._n + Destrozos.BASE]
	suma(2 if alto > GORDO else 1, _oye.centro(o), [DerriboPiezas.DE[clampi(tipo, 0, DerriboPiezas.DE.size() - 1)]])


func _physics_process(_dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	if quien.repertorio.id_fruta != "derribo":      # ha comido otra: se le cae
		suelta()
		queue_free()
		return
	if _oye != Destrozos.actual:      # al cambiar de isla, otra
		if is_instance_valid(_oye) and _oye.roto.is_connected(_roto):
			_oye.roto.disconnect(_roto)
		_oye = Destrozos.actual
		if is_instance_valid(_oye):
			_oye.roto.connect(_roto)


func _process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien) or quien.transforma == null:
		return
	if not is_instance_valid(_esq):
		_esq = quien.transforma.get_skeleton()
		_hueso = _esq.find_bone("spine_03") if _esq != null else -1
	_grupo.visible = cuantos > 0 and _hueso >= 0 and quien._modelo.visible
	if not _grupo.visible:
		return
	# los ejes del cuerpo, con lo que se incline el tronco
	var g := _esq.get_bone_global_pose(_hueso)
	var b := (_esq.global_basis * g.basis * _esq.get_bone_global_rest(_hueso).basis.inverse()).orthonormalized()
	var o := _esq.global_transform * g.origin
	for i in TOPE:
		if i >= cuantos:
			_grupo.multimesh.set_instance_transform(i, ComunMalla.NADA)
			continue
		var u := clampf((_t - _nace[i]) / VUELA, 0.0, 1.0)
		var meta: Vector3 = o + b * (SITIOS[i][0] as Vector3)
		var p := _de[i].lerp(meta, u * u) + Vector3.UP * 1.5 * sin(u * PI)
		var talla: float = SITIOS[i][1] * (1.0 + 0.35 * sin(clampf((_t - _nace[i] - VUELA) / 0.16, 0.0, 1.0) * PI))
		_grupo.multimesh.set_instance_transform(i, Transform3D((b * _giro[i] * Basis(Vector3.RIGHT, (1.0 - u) * 9.0)).scaled_local(Vector3.ONE * talla), p))
		_grupo.multimesh.set_instance_color(i, _color[i])


func _exit_tree() -> void:
	if is_instance_valid(_oye) and _oye.roto.is_connected(_roto):
		_oye.roto.disconnect(_roto)
