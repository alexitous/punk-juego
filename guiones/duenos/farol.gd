class_name Farol
extends Node3D
## La luz del farol del sereno cuando hace la ronda: un abanico en el suelo, desde sus pies, que gira. Al que se mueve dentro lo acaba viendo; el que se esta quieto
## es un bulto mas. Una pared tapa la luz. Con dos, alumbra tambien por detras.

signal ve(e: Luchador)

const LARGO := 9.5
const MEDIO := 0.52            ## radianes a cada lado
const LENTO := 0.9             ## m/s hasta los que se esta quieto
const AGUANTA := 0.42          ## segundos moviendose a la luz hasta que lo ve
const OLVIDA := 1.4            ## y lo que tarda en olvidarlo del todo si se para

static var encendidos: Array[Farol] = []
static var _abanico: ArrayMesh
static var _sombra: Shader

var de: Luchador
var cuantos := 1:
	set(v):
		cuantos = v
		_pon_luces()

var _q: ShaderMaterial
var _t := 0.0
var _visto := {}               ## a quien -> 0..1
var _avisado := {}


static func enciende(de_: Luchador, cuantos_: int, rumbo: float) -> Farol:
	var f := Farol.new()
	f.de = de_
	f.rotation.y = rumbo
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	f._q = _pintura()
	f.cuantos = cuantos_
	de_.get_parent().add_child(f)
	f._sigue()
	encendidos.append(f)
	return f


func _exit_tree() -> void:
	encendidos.erase(self)


static func _pintura() -> ShaderMaterial:
	if _sombra == null:
		_sombra = load("res://sombreadores/farol.gdshader")
	var q := ShaderMaterial.new()
	q.shader = _sombra
	q.set_shader_parameter("largo", LARGO)
	q.set_shader_parameter("medio", MEDIO)
	return q


## Hacia +Z. UV: de lado a lado, de -1 a 1, y de cerca a lejos, de 0 a 1
static func _malla() -> ArrayMesh:
	if _abanico == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 12
		for i in n:
			var a := -1.0 + 2.0 * i / n
			var b := -1.0 + 2.0 * (i + 1) / n
			for v: Vector2 in [Vector2(a, 0.0), Vector2(a, 1.0), Vector2(b, 1.0), Vector2(a, 0.0), Vector2(b, 1.0), Vector2(b, 0.0)]:
				st.set_uv(v)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(sin(v.x * MEDIO), 0.0, cos(v.x * MEDIO)) * LARGO * v.y)
		_abanico = st.commit()
	return _abanico


func _pon_luces() -> void:
	for n in get_children():
		n.queue_free()
	for k in cuantos:
		var m := MeshInstance3D.new()
		m.mesh = _malla()
		m.material_override = _q
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.rotation.y = PI * k
		add_child(m)


func _sigue() -> void:
	var p := de.global_position
	position = Vector3(p.x, maxf(0.0, p.y) + 0.045, p.z)


func alumbra(e: Luchador) -> bool:
	var d := e.global_position - de.global_position
	d.y = 0.0
	if d.length() > LARGO + e.radio or d.length() < 0.05:
		return false
	var g := absf(angle_difference(rotation.y, atan2(d.x, d.z)))
	if cuantos > 1:
		g = minf(g, PI - g)
	return g * d.length() < MEDIO * d.length() + e.radio * 0.5 and not Barrera.tapado(de, de.global_position + Vector3.UP * 1.3, e.pecho())


## Lo alumbra alguno: mejor no moverse. Lo pregunta Auto (Piloto)
static func da_en(e: Luchador) -> bool:
	return encendidos.any(func(f: Farol) -> bool: return f._t > 0.0 and f.de.bando != e.bando and f.alumbra(e))


static func se_mueve(e: Luchador) -> bool:
	var v := (e as Jugador).velocity if e is Jugador else Vector3.ZERO
	return Vector2(v.x, v.z).length() > LENTO or e is Jugador and (e as Jugador).repertorio.en_marcha() != null


func sospecha() -> float:
	var s := 0.0
	for e: Variant in _visto:
		s = maxf(s, _visto[e])
	return s


func _physics_process(dt: float) -> void:
	if not is_instance_valid(de) or not de.en_pie():
		queue_free()
		return
	dt *= de.tempo
	_t += dt
	_sigue()
	_q.set_shader_parameter("sale", clampf(_t / 0.22, 0.0, 1.0))
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == de.bando or not e.en_pie() or e.oculto:
			continue
		var luz := _t > 0.22 and alumbra(e)
		if luz and not _avisado.has(e):
			_avisado[e] = true
			if de.marcador != null and e is Jugador and not e is Bot:
				de.marcador.texto(e.global_position + Vector3.UP * (e.alto + 0.5), "¡Quieto!", Color(0.80, 0.52, 0.08))
		_visto[e] = clampf(_visto.get(e, 0.0) + (dt / AGUANTA if luz and se_mueve(e) else -dt / OLVIDA), 0.0, 1.0)
		if _visto[e] >= 1.0 and not e.intocable:
			ve.emit(e)
			return
	_q.set_shader_parameter("sospecha", sospecha())


static func muestra(padre: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _malla()
	m.material_override = _pintura()
	m.scale = Vector3.ONE * 0.1
	padre.add_child(m)
