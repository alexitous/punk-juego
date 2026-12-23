class_name PenduloTempo
extends RefCounted
## Cuentas del tiempo de cada personaje o proyectil. Varios efectos pueden frenar al mismo: gana el mas lento, y cuando
## se han quitado todos vuelve a 1. De paso lo tinne de celeste, mas cuanto mas parado esta.

const META := &"pendulo_tempo"
const TINTE := &"pendulo_tinte"

static var _fria: ShaderMaterial


## `clave`: identifica al efecto (su get_instance_id()); `factor`: 0 parado, 1 normal
static func pon(a: Node, clave: int, factor: float) -> void:
	var d: Dictionary = a.get_meta(META, {})
	if d.has(clave) and is_equal_approx(d[clave], factor):
		return
	d[clave] = factor
	a.set_meta(META, d)
	_aplica(a, d)


static func quita(a: Node, clave: int) -> void:
	if not a.has_meta(META):
		return
	var d: Dictionary = a.get_meta(META)
	if not d.erase(clave):
		return
	_aplica(a, d)
	if d.is_empty():
		a.remove_meta(META)


static func _aplica(a: Node, d: Dictionary) -> void:
	var t := 1.0
	for v: float in d.values():
		t = minf(t, v)
	a.set("tempo", t)
	if a is Luchador:
		_tinne(a, 0.0 if t >= 1.0 else lerpf(0.97, 0.80, clampf(t * 4.0, 0.0, 1.0)))
	else:
		_enfria(a, t < 1.0)


## A los proyectiles, que comparten pintura, se les cambia por otra mientras van despacio
static func _enfria(a: Node, si: bool) -> void:
	if _fria == null:
		_fria = Aspecto.liso(PenduloPiezas.CELESTE, 0.016)
	for n in a.find_children("*", "MeshInstance3D", true, false):
		if si and not n.has_meta(TINTE):
			n.set_meta(TINTE, n.material_override)
			n.material_override = _fria
		elif not si and n.has_meta(TINTE):
			n.material_override = n.get_meta(TINTE)
			n.remove_meta(TINTE)


static func _tinne(a: Node, cuanto: float) -> void:
	for n in a.find_children("*", "MeshInstance3D", true, false):
		var malla := n as MeshInstance3D
		for i in malla.get_surface_override_material_count():
			var m := malla.get_surface_override_material(i) as ShaderMaterial
			if m == null or not m.get_shader_parameter("tinte") is Color:
				continue
			if not m.has_meta(TINTE):
				m.set_meta(TINTE, m.get_shader_parameter("tinte"))
			var suyo: Color = m.get_meta(TINTE)
			m.set_shader_parameter("tinte", suyo.lerp(PenduloPiezas.CELESTE, cuanto))
			if cuanto <= 0.0:
				m.remove_meta(TINTE)
