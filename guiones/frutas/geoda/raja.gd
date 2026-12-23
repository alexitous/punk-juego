class_name GeodaRaja
extends MeshInstance3D
## Marca de los cristales en el suelo: una raja que corre hacia delante o un crater de rajas. Se abre, aguanta, se cierra y se borra.

const CIERRA := 0.42

var velocidad := 17.0        ## metros por segundo a los que se abre
var tope := 12.0             ## metros que llega a abrirse
var dura := 1.5              ## segundos hasta que empieza a cerrarse
var hasta := 0.0
var _t := 0.0
var _q := ShaderMaterial.new()
static var _planos := {}


static func linea(padre: Node3D, origen: Vector3, hacia: Vector3, largo: float, velocidad_: float, dura_: float) -> GeodaRaja:
	var g := _hazla(Vector2(1.9, largo))
	g.velocidad = velocidad_
	g.tope = largo
	g.dura = dura_
	g.transform = Transform3D(Basis(Vector3.UP, atan2(hacia.x, hacia.z)), padre.to_local(origen + hacia * largo * 0.5 + Vector3.UP * 0.014))
	padre.add_child(g)
	return g


static func crater(padre: Node3D, centro: Vector3, radio: float, hoyo: float, dura_: float, tarda := 0.14, rajas := 9.0, ancho := 0.15) -> GeodaRaja:
	var g := _hazla(Vector2.ONE * radio * 2.0)
	g.velocidad = radio / tarda
	g.tope = radio
	g.dura = dura_
	g._q.set_shader_parameter("redonda", true)
	g._q.set_shader_parameter("rajas", rajas)
	g._q.set_shader_parameter("hoyo", hoyo)
	g._q.set_shader_parameter("ancho", ancho)
	g.transform = Transform3D(Basis(Vector3.UP, randf() * TAU), padre.to_local(Vector3(centro.x, 0.013, centro.z)))
	padre.add_child(g)
	return g


static func _hazla(medida: Vector2) -> GeodaRaja:
	var g := GeodaRaja.new()
	if not _planos.has(medida):
		var p := PlaneMesh.new()
		p.size = medida
		_planos[medida] = p
	g.mesh = _planos[medida]
	g._q.shader = load("res://sombreadores/geoda_raja.gdshader")
	g._q.set_shader_parameter("medida", medida)
	g._q.set_shader_parameter("semilla", floorf(randf() * 50.0))
	g.material_override = g._q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return g


## Se queda donde esta
func corta() -> void:
	tope = minf(tope, hasta)


func cierrate() -> void:
	dura = minf(dura, _t)


func _process(dt: float) -> void:
	_t += dt
	hasta = minf(tope, velocidad * _t)
	_q.set_shader_parameter("hasta", hasta)
	if _t > dura:
		_q.set_shader_parameter("cierra", clampf((_t - dura) / CIERRA, 0.0, 1.0))
		if _t > dura + CIERRA:
			queue_free()
