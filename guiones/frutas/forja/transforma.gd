class_name Transforma
extends SkeletonModifier3D
## Convierte partes del cuerpo en armas. Encoge el hueso hasta esconderlo y pone en su sitio el arma, que nace al rojo y se enfria.
## El arma es un Node3D con el origen en la articulacion y el eje +Y a lo largo del hueso, hacia la mano.

const SALE := 0.16      ## segundos en transformarse
const VUELVE := 0.20
const ENFRIA := 0.9     ## lo que tarda el metal en pasar de rojo a acero

## hueso -> {i, arma, meta, t, calor, minimo, encoge, pinturas}
var _partes := {}


## encoge: false para armas que brotan del cuerpo sin sustituir nada (el hombro)
func pon(hueso: String, arma: Node3D, encoge := true) -> void:
	var esq := get_skeleton()
	if _partes.has(hueso):
		_partes[hueso]["arma"].queue_free()
	# se coloca en cada fotograma junto al hueso: la interpolacion de fisica la dejaria atras
	arma.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	esq.add_child(arma)
	arma.scale = Vector3.ONE * 0.01
	_partes[hueso] = {"i": esq.find_bone(hueso), "arma": arma, "meta": 1.0, "t": 0.0, "calor": 1.0, "minimo": 0.0, "encoge": encoge, "pinturas": Aspecto.forja(arma)}


## solo: si se indica, no hace nada cuando el arma puesta ya es otra
func quita(hueso: String, solo: Node3D = null) -> void:
	if _partes.has(hueso) and (solo == null or _partes[hueso]["arma"] == solo):
		_partes[hueso]["meta"] = 0.0
		_partes[hueso]["calor"] = 1.0


func arma(hueso: String) -> Node3D:
	return _partes[hueso]["arma"] if _partes.has(hueso) else null


func lista(hueso: String) -> bool:
	return _partes.has(hueso) and _partes[hueso]["t"] >= 1.0


## Mantiene el metal caliente (0..1), por ejemplo mientras dispara
func calienta(hueso: String, cuanto: float) -> void:
	if _partes.has(hueso):
		_partes[hueso]["minimo"] = clampf(cuanto, 0.0, 1.0)


func _process_modification_with_delta(dt: float) -> void:
	var esq := get_skeleton()
	for n: String in _partes.keys():
		var p: Dictionary = _partes[n]
		p["t"] = move_toward(p["t"], p["meta"], dt / (SALE if p["meta"] > 0.5 else VUELVE))
		p["calor"] = maxf(p["minimo"], p["calor"] - dt / ENFRIA)
		if p["t"] <= 0.0 and p["meta"] <= 0.0:
			p["arma"].queue_free()
			_partes.erase(n)
			continue
		var k := smoothstep(0.0, 1.0, p["t"])
		# se pasa un poco de tamano al nacer, como un golpe de martillo
		var talla := maxf(0.01, k + 0.16 * sin(k * PI))
		var g := esq.get_bone_global_pose(p["i"])
		p["arma"].transform = Transform3D(g.basis.orthonormalized().scaled_local(Vector3.ONE * talla), g.origin)
		if p["encoge"]:
			esq.set_bone_pose_scale(p["i"], Vector3.ONE * lerpf(1.0, 0.03, k))
		for m: ShaderMaterial in p["pinturas"]:
			m.set_shader_parameter("calor", p["calor"])
