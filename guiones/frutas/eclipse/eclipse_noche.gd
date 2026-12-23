class_name EclipseNoche
extends MeshInstance3D
## La noche que cae mientras alguien esta en plena Totalidad: oscurece el escenario, tapa el cielo con el de un eclipse y le pone un filo
## de luz a cada luchador. Los personajes y los efectos de todas las frutas se quedan a plena luz: la pelea se ve mejor que de dia.
## Hay una sola por mundo. Dura lo que dure alguno de los que la piden y se quita sola: aunque caigan, se borren o cambien de fruta.
## No cambia ni el cielo ni la luz de la escena: al escenario solo le pone encima una capa (material_overlay), y al irse se la quita.

const ENTRA := 0.50            ## segundos que tarda la luna en cruzar la pantalla
const SALE := 0.45
const ALTURA_SOL := 0.138      ## seno de la elevacion del sol negro: con el cabeceo de siempre queda sobre la cabeza del personaje
const REPASA := 0.25           ## cada cuanto busca luchadores nuevos
const GRUESO := 0.030          ## filo de luz del que la ha traido
const GRUESO_OTROS := 0.017
const FILO_HASTA := 32.0       ## metros a los que el filo se deja de dibujar: mas lejos no se nota
const GRANDE := 6.0            ## metros a partir de los que una malla suelta en el mundo es escenario

static var _viva: EclipseNoche
static var _malla: ArrayMesh
static var _cielo: ShaderMaterial
static var _capa: ShaderMaterial         ## la que oscurece el escenario
static var _halo: ShaderMaterial         ## el filo dorado
static var _halo_otros: ShaderMaterial   ## el carmesi
static var _sirven := {}                 ## sombreador -> si se le puede poner la capa

var duennos: Array[Luchador] = []
var _pasa := 0.0
var _t := 0.0
var _repasa := 0.0
var _diamante := 0.0
var _filos := {}               ## luchador -> [copias de su malla con el filo]
var _tapadas: Array = []       ## mallas del escenario que llevan la capa


static func de(mundo: Node) -> EclipseNoche:
	if hay(mundo) == null:
		_viva = _hazla()
		mundo.add_child(_viva)
	return _viva


## La que haya, o null
static func hay(mundo: Node) -> EclipseNoche:
	return _viva if is_instance_valid(_viva) and not _viva.is_queued_for_deletion() and _viva.get_parent() == mundo else null


static func _hazla() -> EclipseNoche:
	if _malla == null:
		_malla = _teje()
		_cielo = _pinta_noche(1.0, -127)
		_capa = _pinta_noche(0.0, -128)       # lo primero de las transparencias: las marcas del suelo van encima y brillan
		_halo = _filo(EclipseComun.ORO, GRUESO, 0.45)
		_halo_otros = _filo(Color(0.96, 0.24, 0.20), GRUESO_OTROS, 0.0)
	var n := EclipseNoche.new()
	n.mesh = _malla
	n.material_override = _cielo
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)   # la talla la pone el sombreador
	return n


static func _pinta_noche(cupula: float, turno: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/eclipse_noche.gdshader")
	m.set_shader_parameter("cupula", cupula)
	m.render_priority = turno
	return m


static func _filo(color: Color, grueso: float, llama: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/eclipse_halo.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("grueso", grueso)
	m.set_shader_parameter("llama", llama)
	return m


## Cupula de radio 1, algo por debajo del horizonte
static func _teje() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alturas := [-0.10, 0.0, 0.10, 0.22, 0.38, 0.58, 0.82, 1.10, PI * 0.5]
	for i in alturas.size() - 1:
		for k in 28:
			var p := []
			for q: Vector2 in [Vector2(k, alturas[i]), Vector2(k + 1, alturas[i]), Vector2(k + 1, alturas[i + 1]), Vector2(k, alturas[i + 1])]:
				var a := TAU * q.x / 28.0
				p.append(Vector3(cos(a) * cos(q.y), sin(q.y), sin(a) * cos(q.y)))
			for n: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(p[n])
	return st.commit()


func _ready() -> void:
	var cam := get_viewport().get_camera_3d()
	var g := cam.global_rotation.y if cam else 0.0
	var h := Vector3(-sin(g), 0.0, -cos(g)) * sqrt(1.0 - ALTURA_SOL * ALTURA_SOL) + Vector3.UP * ALTURA_SOL
	for m: ShaderMaterial in [_cielo, _capa]:
		m.set_shader_parameter("hacia", h)
	_cielo.set_shader_parameter("lejos", (cam.far if cam else 260.0) * 0.77)
	_sigue_a(cam)
	_tapa_escenario()
	_pinta()


func pide(quien: Luchador) -> void:
	if quien not in duennos:
		duennos.append(quien)
	_quita_filo(quien)
	_repasa = 0.0


func suelta(quien: Luchador) -> void:
	duennos.erase(quien)


## 0..1: el ultimo rayo de sol asoma por el borde de la luna
func diamante(cuanto: float) -> void:
	_diamante = maxf(_diamante, cuanto)


func _process(dt: float) -> void:
	_t += dt
	duennos = duennos.filter(func(d: Variant) -> bool: return is_instance_valid(d) and (d as Luchador).en_pie() and (d as Luchador).has_meta(EclipseComun.EN_TOTALIDAD))
	if duennos.is_empty():
		if _pasa <= 1.0:
			_pasa = 2.0 - _pasa     # si no habia terminado de entrar, sale desde donde este
		_pasa += dt / SALE
		if _pasa >= 2.0:
			queue_free()
			return
	elif _pasa > 1.0:
		_pasa = 2.0 - _pasa         # alguien la vuelve a traer mientras se iba
	else:
		_pasa = minf(1.0, _pasa + dt / ENTRA)
	_repasa -= dt
	if _repasa <= 0.0:
		_repasa = REPASA
		_pon_filos()
	_sigue_a(get_viewport().get_camera_3d())
	_pinta()


func _sigue_a(cam: Camera3D) -> void:
	if cam != null:
		global_position = cam.global_position


func _pinta() -> void:
	for m: ShaderMaterial in [_cielo, _capa]:
		m.set_shader_parameter("pasa", _pasa)
		m.set_shader_parameter("reloj", _t)
		m.set_shader_parameter("sale", clampf(_t / 0.7, 0.0, 1.0))
		m.set_shader_parameter("diamante", _diamante)
	var cuanto := clampf((_pasa if _pasa <= 1.0 else 2.0 - _pasa) * 2.0 - 0.6, 0.0, 1.0)
	_halo.set_shader_parameter("hay", cuanto)
	_halo_otros.set_shader_parameter("hay", cuanto)


# ---------------------------------------------------------------- el escenario

## La capa oscura, a todo lo que no sea ni luchador ni efecto: el suelo y las casas
func _tapa_escenario() -> void:
	for n in get_parent().get_children():
		var g: Script = n.get_script()
		var es := g != null and g.resource_path.contains("/escenario/")
		if n == self or not n is Node3D or n is Luchador or (g != null and not es):
			continue
		var l := n.find_children("*", "GeometryInstance3D", true, false)
		if n is GeometryInstance3D:
			l.append(n)
		for m: GeometryInstance3D in l:
			if m.material_overlay == null and (es or m.get_aabb().get_longest_axis_size() > GRANDE) and _se_deja(m):
				m.material_overlay = _capa
				_tapadas.append(m)


## La capa copia la forma de la malla: no vale si su sombreador mueve los vertices, ni si es transparente (oscureceria el cuadro entero)
static func _se_deja(g: GeometryInstance3D) -> bool:
	if g.material_override != null:
		return _sirve(g.material_override)
	var m: Mesh = null
	if g is MeshInstance3D:
		m = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		m = (g as MultiMeshInstance3D).multimesh.mesh
	if m == null or m.get_surface_count() == 0:
		return false
	for i in m.get_surface_count():
		if not _sirve((g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else m.surface_get_material(i)):
			return false
	return true


static func _sirve(m: Material) -> bool:
	if m == null:
		return true
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and (m as BaseMaterial3D).billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED
	var s := (m as ShaderMaterial).shader if m is ShaderMaterial else null
	if s == null:
		return false
	if not _sirven.has(s):
		var mueve := RegEx.create_from_string("\\b(VERTEX|POSITION|MODELVIEW_MATRIX|ALPHA)\\b(\\.\\w+)?\\s*[-+*/]?=[^=]|\\bdiscard\\b|world_vertex_coords|skip_vertex_transform|blend_")
		_sirven[s] = mueve.search(s.code) == null
	return _sirven[s]


# ---------------------------------------------------------------- los luchadores

func _pon_filos() -> void:
	for e: Variant in _filos.keys():
		if not is_instance_valid(e):
			_filos.erase(e)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		if not _filos.has(n):
			_pon_filo(n)


## Copia de su malla sencilla (la que en el jugador solo proyecta la sombra), hinchada y del reves
func _pon_filo(e: Luchador) -> void:
	_filos[e] = []
	var mallas := e.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null and m.skin != null)
	var sencillas := mallas.filter(func(m: MeshInstance3D) -> bool: return m.name.begins_with("Sombra"))
	for s: MeshInstance3D in (sencillas if sencillas else mallas):
		var m := MeshInstance3D.new()
		m.name = "FiloEclipse"
		m.mesh = s.mesh
		m.skin = s.skin
		m.material_override = _halo if e in duennos else _halo_otros
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 1.0
		m.visibility_range_end = FILO_HASTA
		m.transform = s.transform
		s.get_parent().add_child(m)
		m.skeleton = s.skeleton
		_filos[e].append(m)


func _quita_filo(e: Luchador) -> void:
	for m: Variant in _filos.get(e, []):
		if is_instance_valid(m):
			(m as Node).queue_free()
	_filos.erase(e)


## Pase lo que pase, al irse no deja nada puesto en nadie
func _exit_tree() -> void:
	for e: Variant in _filos.keys():
		if is_instance_valid(e):
			_quita_filo(e)
	_filos.clear()
	for m: Variant in _tapadas:
		if is_instance_valid(m) and (m as GeometryInstance3D).material_overlay == _capa:
			(m as GeometryInstance3D).material_overlay = null
	_tapadas.clear()


## Con `pasa` a cero no pinta nada, pero se dibuja: asi se compila durante la carga
static func muestra(padre: Node3D) -> void:
	var n := _hazla()
	for m: ShaderMaterial in [_cielo, _capa]:
		m.set_shader_parameter("pasa", 0.0)
	padre.add_child(n)
	n.set_process(false)
	n._exit_tree()                    # la muestra no toca el escenario
	n.position = Vector3.ZERO
	var b := MeshInstance3D.new()
	b.mesh = BoxMesh.new()
	b.material_override = _halo
	b.material_overlay = _capa
	padre.add_child(b)
