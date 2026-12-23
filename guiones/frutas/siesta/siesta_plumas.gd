class_name SiestaPlumas
extends MultiMeshInstance3D
## Las plumas que suelta el almohadon: pocas y grandes. Salen despedidas, se frenan y caen meciendose. Un solo nodo para todas; se borra
## cuando lleva un rato sin ninguna.

const GRUPO := "siesta_plumas"
const CABEN := 16
const VIVE := 1.7
const OCIOSO := 2.0

var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _t := PackedFloat32Array()
var _fase := PackedFloat32Array()
var _turno := 0
var _ocio := 0.0


static func suelta(mundo: Node, donde: Vector3, hacia: Vector3, cuantas := 4) -> void:
	var s := mundo.get_tree().get_first_node_in_group(GRUPO) as SiestaPlumas
	if s == null or s.is_queued_for_deletion():
		s = SiestaPlumas.new()
		var g := SiestaMalla.grupo(SiestaPiezas.pluma(), CABEN)
		s.multimesh = g.multimesh
		s.material_override = g.material_override
		g.free()
		s.multimesh.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for i in CABEN:
			s._p.append(Vector3.ZERO)
			s._v.append(Vector3.ZERO)
			s._t.append(-1.0)
			s._fase.append(0.0)
		s.add_to_group(GRUPO)
		mundo.add_child(s)
	s._ocio = 0.0
	var lado := hacia.cross(Vector3.UP).normalized()
	for k in cuantas:
		var i := s._turno
		s._turno = (i + 1) % CABEN
		var abre := lerpf(-1.0, 1.0, (k + 0.5) / cuantas)
		s._p[i] = donde + lado * abre * 0.18
		s._v[i] = hacia.normalized() * randf_range(1.6, 3.4) + lado * abre * randf_range(2.6, 4.2) + Vector3.UP * randf_range(2.4, 4.6)
		s._t[i] = 0.0
		s._fase[i] = randf() * TAU


func vivas() -> int:
	var n := 0
	for t in _t:
		n += int(t >= 0.0)
	return n


func _process(dt: float) -> void:
	var hay := false
	for i in CABEN:
		if _t[i] < 0.0:
			continue
		_t[i] += dt
		if _t[i] > VIVE:
			_t[i] = -1.0
			multimesh.set_instance_transform(i, SiestaMalla.NADA)
			continue
		hay = true
		var v := _v[i] * exp(-3.4 * dt)
		v.y = maxf(v.y - 5.0 * dt, -0.75)
		_v[i] = v
		var mece := sin(_t[i] * 4.6 + _fase[i])
		var p := _p[i] + (v + Vector3(cos(_fase[i]), 0.0, sin(_fase[i])) * mece * 1.1) * dt
		p.y = maxf(p.y, 0.05)
		_p[i] = p
		var k := 1.35 * (1.0 - smoothstep(VIVE - 0.3, VIVE, _t[i])) * smoothstep(0.0, 0.06, _t[i])
		multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(-0.75 + 0.35 * mece, _fase[i] + _t[i] * 0.8, 0.75 * mece)).scaled(Vector3.ONE * maxf(k, 0.0001)), p))
	_ocio = 0.0 if hay else _ocio + dt
	if _ocio > OCIOSO:
		queue_free()
