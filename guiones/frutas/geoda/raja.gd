class_name GeodaRaja
extends MeshInstance3D
## Marca de los cristales en el suelo: una raja que corre hacia delante o un crater de rajas. Se abre, aguanta, se cierra y se borra.
## Son tiras de tramos rectos y opacas: en el movil cuestan mucho menos que un plano transparente del mismo tamano.

const CIERRA := 0.42
const VARIANTES := 3
const LARGO := 12.0            ## de la raja recta; el crater mide 1 y se escala

var velocidad := 17.0          ## a la que se abre
var tope := 12.0               ## hasta donde
var dura := 1.5                ## segundos hasta que empieza a cerrarse
var hasta := 0.0
var _t := 0.0
var _q := ShaderMaterial.new()
static var _mallas := {}


static func linea(padre: Node3D, origen: Vector3, hacia: Vector3, velocidad_: float, dura_: float) -> GeodaRaja:
	var g := _hazla("linea", velocidad_, LARGO, dura_)
	g._q.set_shader_parameter("punta", 1.1)
	g.transform = Transform3D(Basis(Vector3.UP, atan2(hacia.x, hacia.z)), padre.to_local(Vector3(origen.x, 0.0, origen.z)))
	padre.add_child(g)
	return g


## hoyo: radio del agujero del centro, en metros (0: solo rajas)
static func crater(padre: Node3D, centro: Vector3, radio: float, dura_: float, hoyo := 0.0, tarda := 0.12) -> GeodaRaja:
	var g := _hazla("crater%.2f" % (hoyo / radio), 1.0 / tarda, 1.0, dura_)
	g._q.set_shader_parameter("punta", 0.35)
	g.transform = Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(radio, 1.0, radio)), padre.to_local(Vector3(centro.x, 0.0, centro.z)))
	padre.add_child(g)
	return g


static func _hazla(clase: String, velocidad_: float, tope_: float, dura_: float) -> GeodaRaja:
	var g := GeodaRaja.new()
	var id := "%s_%d" % [clase, randi() % VARIANTES]
	if not _mallas.has(id):
		_mallas[id] = _malla(clase, id.hash())
	g.mesh = _mallas[id]
	g._q.shader = load("res://sombreadores/geoda_raja.gdshader")
	g._q.set_shader_parameter("hasta", 0.0)
	g.material_override = g._q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.velocidad = velocidad_
	g.tope = tope_
	g.dura = dura_
	return g


static func _malla(clase: String, semilla: int) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	if clase == "linea":
		var eje := PackedVector2Array()
		var ancho := PackedFloat32Array()
		var y := 0.0
		var lado := 1.0
		while y < LARGO:
			eje.append(Vector2(lado * azar.randf_range(0.03, 0.24), y))
			ancho.append(0.0 if y == 0.0 else azar.randf_range(0.10, 0.21))
			if y > 0.4 and azar.randf() < 0.62:
				# rama corta hacia delante y hacia fuera
				var p := eje[-1]
				var q := p + Vector2(lado * azar.randf_range(0.30, 0.55), azar.randf_range(0.15, 0.5))
				_tira(s, PackedVector2Array([p, q, q + Vector2(lado * azar.randf_range(0.02, 0.3), azar.randf_range(0.25, 0.5))]), PackedFloat32Array([0.085, 0.055, 0.0]), y, 0.0)
			y += azar.randf_range(0.35, 0.75)
			lado = -lado
		eje.append(Vector2(0.0, LARGO))
		ancho.append(0.0)
		_tira(s, eje, ancho, 0.0, 0.46)
	else:
		var hoyo := clase.trim_prefix("crater").to_float()
		var n := azar.randi_range(7, 9)
		for i in n:
			var a := TAU * (i + azar.randf_range(-0.28, 0.28)) / n
			var largo := azar.randf_range(0.55, 1.0)
			var eje := PackedVector2Array([Vector2.ZERO])
			var ancho := PackedFloat32Array([0.075])
			var tramos := azar.randi_range(3, 4)
			var quiebro := 1.0 if azar.randf() < 0.5 else -1.0
			for k in range(1, tramos + 1):
				var r := largo * k / tramos
				# cada tramo se tuerce hacia un lado distinto: angulos vivos, no curvas
				var p := Vector2.from_angle(a + quiebro * azar.randf_range(0.05, 0.20) / (0.5 + r)) * r
				eje.append(p)
				ancho.append(0.0 if k == tramos else 0.062 * (1.0 - 0.6 * r))
				if k == 2 and azar.randf() < 0.7:
					var g := a - quiebro * azar.randf_range(0.5, 0.9)
					_tira(s, PackedVector2Array([p, p + Vector2.from_angle(g) * azar.randf_range(0.12, 0.26)]), PackedFloat32Array([0.036, 0.0]), r, 0.0)
				quiebro = -quiebro
			_tira(s, eje, ancho, 0.0, 0.42)
		if hoyo > 0.0:
			var borde := PackedVector2Array()
			for i in 11:
				borde.append(Vector2.from_angle(TAU * i / 11.0) * hoyo * azar.randf_range(0.82, 1.12))
			for i in 11:
				for p: Vector2 in [Vector2.ZERO, borde[i], borde[(i + 1) % 11]]:
					_punto(s, p, p, 0.0, 0.0, 0.020)
	return s.commit()


## Tira por el eje dado con ese medio ancho en cada punto. dentro: parte del ancho que ocupa el fondo encendido
static func _tira(s: SurfaceTool, eje: PackedVector2Array, ancho: PackedFloat32Array, desde: float, dentro: float) -> void:
	for capa in (2 if dentro > 0.0 else 1):
		var k := 1.0 if capa == 0 else dentro
		var d := desde
		for i in eje.size() - 1:
			var o := (eje[i + 1] - eje[i]).normalized().orthogonal()
			var d2 := d + eje[i].distance_to(eje[i + 1])
			var a := o * ancho[i] * k
			var b := o * ancho[i + 1] * k
			for v: Array in [[eje[i], -a, d], [eje[i], a, d], [eje[i + 1], b, d2], [eje[i], -a, d], [eje[i + 1], b, d2], [eje[i + 1], -b, d2]]:
				_punto(s, v[0] + v[1], v[1], v[2], float(capa), 0.012 + 0.006 * capa)
			d = d2


static func _punto(s: SurfaceTool, p: Vector2, lado: Vector2, d: float, fondo: float, alto: float) -> void:
	s.set_uv(Vector2(d, 0.0))
	s.set_color(Color(fondo, 0.0, 0.0))
	s.set_custom(0, Color(lado.x, 0.0, lado.y))
	s.set_normal(Vector3.UP)
	s.add_vertex(Vector3(p.x, alto, p.y))


## Se queda donde esta
func corta() -> void:
	tope = minf(tope, hasta)


func cierrate() -> void:
	dura = minf(dura, _t)


func _process(dt: float) -> void:
	_t += dt
	hasta = minf(tope, velocidad * _t)
	_q.set_shader_parameter("hasta", hasta if hasta < tope or tope < LARGO and tope != 1.0 else tope * 2.0)
	if _t > dura:
		_q.set_shader_parameter("cierra", clampf((_t - dura) / CIERRA, 0.0, 1.0))
		if _t > dura + CIERRA:
			queue_free()
