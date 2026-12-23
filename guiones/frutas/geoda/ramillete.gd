class_name GeodaRamillete
extends MeshInstance3D
## Cristales que se abren de golpe donde pega algo y se recogen: la marca del impacto. Se borra solo.

var tam := 0.6
var dura := 0.24
var _t := 0.0
static var _q: ShaderMaterial


static func abre(padre: Node3D, punto: Vector3, hacia: Vector3, tam_ := 0.6, dura_ := 0.24) -> GeodaRamillete:
	var g := GeodaRamillete.new()
	if _q == null:
		_q = GeodaCristal.pintura(0.0048)
	g.mesh = GeodaCristal.flor()
	g.material_override = _q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.tam = tam_
	g.dura = dura_
	var t := GeodaCristal.en(padre.to_local(punto), hacia, randf() * TAU)
	g.transform = Transform3D(t.basis.scaled_local(Vector3.ONE * 0.05 * tam_), t.origin)
	padre.add_child(g)
	return g


func _process(dt: float) -> void:
	_t += dt
	if _t > dura:
		queue_free()
		return
	var u := _t / dura
	# se abre en un tercio del tiempo, aguanta y se recoge
	var k := minf(1.0, u / 0.28)
	k = (1.0 - (1.0 - k) * (1.0 - k)) * (1.0 - smoothstep(0.62, 1.0, u))
	scale = Vector3.ONE * maxf(0.02, k) * tam
