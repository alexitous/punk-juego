class_name EclipseNoche
extends MeshInstance3D
## La noche que cae sobre todo mientras alguien esta en plena Totalidad: velo, cielo de eclipse y un filo de luz alrededor de cada luchador.
## Hay una sola por mundo. Dura lo que dure alguno de los que la piden y se quita sola: aunque caigan, se borren o cambien de fruta.
## No toca ni el cielo ni la luz de la escena.

const ENTRA := 0.50            ## segundos que tarda la luna en cruzar la pantalla
const SALE := 0.45
const ALTURA_SOL := 0.150      ## seno de la elevacion del sol negro: con el cabeceo de siempre queda sobre la cabeza del personaje
const REPASA := 0.20           ## cada cuanto busca luchadores nuevos y piezas que se hayan puesto
const GRUESO := 0.030          ## filo de luz del que la ha traido
const GRUESO_OTROS := 0.017

static var _viva: EclipseNoche
static var _malla: ArrayMesh
static var _pintura: ShaderMaterial
static var _halo: ShaderMaterial         ## el dorado
static var _halo_otros: ShaderMaterial   ## el carmesi
static var _hueco: ShaderMaterial        ## solo evita que se oscurezca
static var _sirven := {}                 ## sombreador -> si se le puede poner el hueco

var duennos: Array[Luchador] = []
var _pasa := 0.0
var _t := 0.0
var _repasa := 0.0
var _diamante := 0.0
var _capas := {}               ## luchador -> [copias de su malla con el filo]
var _tocadas: Array = []       ## piezas ajenas a las que se les ha puesto el hueco


static func de(mundo: Node) -> EclipseNoche:
	if not is_instance_valid(_viva) or _viva.is_queued_for_deletion() or _viva.get_parent() != mundo:
		_viva = _hazla()
		mundo.add_child(_viva)
	return _viva


## La que haya, o null
static func hay(mundo: Node) -> EclipseNoche:
	return _viva if is_instance_valid(_viva) and not _viva.is_queued_for_deletion() and _viva.get_parent() == mundo else null


static func _hazla() -> EclipseNoche:
	if _malla == null:
		_malla = _teje()
		_pintura = ShaderMaterial.new()
		_pintura.shader = load("res://sombreadores/eclipse_noche.gdshader")
		_pintura.render_priority = -127       # lo primero de las transparencias: lo que viene detras brilla
		_halo = _capa(EclipseComun.ORO, GRUESO, 0.45)
		_halo_otros = _capa(Color(0.96, 0.24, 0.20), GRUESO_OTROS, 0.0)
		_hueco = _capa(Color.WHITE, 0.0, 0.0)
	var n := EclipseNoche.new()
	n.mesh = _malla
	n.material_override = _pintura
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)   # la coloca el sombreador
	return n


static func _capa(color: Color, grueso: float, llama: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/eclipse_halo.gdshader")
	m.render_priority = -128                  # antes que la noche: le deja el hueco marcado
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("grueso", grueso)
	m.set_shader_parameter("llama", llama)
	return m


## Un rectangulo que tapa la pantalla (UV2.x = 0) y despues una cupula de radio 1 (UV2.x = 1)
static func _teje() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv2(Vector2.ZERO)
	for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.add_vertex(Vector3(v.x, v.y, 0.0) * 0.5)
	st.set_uv2(Vector2(1.0, 0.0))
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
	_pintura.set_shader_parameter("hacia", h)
	_pintura.set_shader_parameter("diamante", 0.0)
	_pinta()


func pide(quien: Luchador) -> void:
	if quien not in duennos:
		duennos.append(quien)
	_quita_capa(quien)
	_repasa = 0.0


func suelta(quien: Luchador) -> void:
	duennos.erase(quien)


## 0..1: el ultimo rayo de sol asoma por el borde de la luna
func diamante(cuanto: float) -> void:
	_diamante = maxf(_diamante, cuanto)


func es_de_noche() -> bool:
	return _pasa >= 1.0 and not duennos.is_empty()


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
		_repasa_a_todos()
	_a_los_disparos()
	_pinta()


func _pinta() -> void:
	_pintura.set_shader_parameter("pasa", _pasa)
	_pintura.set_shader_parameter("reloj", _t)
	_pintura.set_shader_parameter("sale", clampf(_t / 0.7, 0.0, 1.0))
	_pintura.set_shader_parameter("diamante", _diamante)
	var hay_ := clampf(_pasa * 2.0 - 0.6, 0.0, 1.0) if _pasa <= 1.0 else clampf((2.0 - _pasa) * 2.0 - 0.6, 0.0, 1.0)
	_halo.set_shader_parameter("hay", hay_)
	_halo_otros.set_shader_parameter("hay", hay_)


# ---------------------------------------------------------------- lo que se salva de la oscuridad

func _repasa_a_todos() -> void:
	for e: Variant in _capas.keys():
		if not is_instance_valid(e):
			_capas.erase(e)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if not _capas.has(e):
			_pon_capa(e)
		_salva(e)            # armas y corazas que se pongan encima
	# los efectos de todas las frutas, los disparos y las chispas. El escenario no lleva guiones de estas carpetas
	for n in get_parent().get_children():
		var g: Script = n.get_script()
		if (g == null and n is CPUParticles3D) or (g != null and not n is Luchador and n != self and (g.resource_path.contains("/frutas/") or g.resource_path.contains("/combate/"))):
			_salva(n)


## Les pone el hueco a las mallas opacas de ese nodo para que no se oscurezcan. Las transparentes ya brillan: se dibujan despues que la noche
func _salva(raiz: Node) -> void:
	var l := raiz.find_children("*", "GeometryInstance3D", true, false)
	if raiz is GeometryInstance3D:
		l.append(raiz)
	for g: GeometryInstance3D in l:
		if g.material_overlay == null and not g.name.begins_with("FiloEclipse") and _se_deja(g):
			g.material_overlay = _hueco
			_tocadas.append(g)


## El hueco copia la forma de la malla: no vale si su sombreador mueve los vertices, ni si es transparente (dejaria un cuadro claro)
static func _se_deja(g: GeometryInstance3D) -> bool:
	if g.material_override != null:
		return _sirve(g.material_override)
	var m: Mesh = null
	if g is MeshInstance3D:
		m = (g as MeshInstance3D).mesh
		if (g as MeshInstance3D).skin != null:   # el cuerpo de un luchador ya lleva su filo
			return false
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		m = (g as MultiMeshInstance3D).multimesh.mesh
	elif g is CPUParticles3D:
		m = (g as CPUParticles3D).mesh
	if m == null or m.get_surface_count() == 0:
		return false
	for i in m.get_surface_count():
		var q := (g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else m.surface_get_material(i)
		if not _sirve(q):
			return false
	return true


static func _sirve(m: Material) -> bool:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and (m as BaseMaterial3D).billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED
	var s := (m as ShaderMaterial).shader if m is ShaderMaterial else null
	if s == null:
		return false
	if not _sirven.has(s):
		var mueve := RegEx.create_from_string("\\b(VERTEX|POSITION|MODELVIEW_MATRIX|ALPHA)\\b(\\.\\w+)?\\s*[-+*/]?=[^=]|\\bdiscard\\b|world_vertex_coords|skip_vertex_transform|blend_|\\b(?!vec[234]\\b|length\\b|normalize\\b|dot\\b)\\w+\\(\\s*VERTEX\\b")
		var codigo := s.code
		for q in RegEx.create_from_string("#include\\s+\"([^\"]+)\"").search_all(s.code):
			var trozo := load(q.get_string(1)) as ShaderInclude
			codigo += trozo.code if trozo != null else " discard "
		_sirven[s] = mueve.search(codigo) == null
	return _sirven[s]


## Copia de su malla sencilla (la que en el jugador solo proyecta la sombra) con el filo de luz
func _pon_capa(e: Luchador) -> void:
	_capas[e] = []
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
		m.transform = s.transform
		s.get_parent().add_child(m)
		m.skeleton = s.skeleton
		_capas[e].append(m)


func _quita_capa(e: Luchador) -> void:
	for m: Variant in _capas.get(e, []):
		if is_instance_valid(m):
			(m as Node).queue_free()
	_capas.erase(e)


## Entre repaso y repaso salen disparos nuevos: van deprisa y no pueden esperar
func _a_los_disparos() -> void:
	for n in get_tree().get_nodes_in_group(Proyectil.GRUPO):
		if not n.has_meta(&"eclipse_visto"):
			n.set_meta(&"eclipse_visto", true)
			_salva(n)


## Pase lo que pase, al irse no deja nada puesto en nadie
func _exit_tree() -> void:
	for e: Variant in _capas.keys():
		if is_instance_valid(e):
			_quita_capa(e)
	_capas.clear()
	for m: Variant in _tocadas:
		if is_instance_valid(m) and (m as GeometryInstance3D).material_overlay == _hueco:
			(m as GeometryInstance3D).material_overlay = null
	_tocadas.clear()


## Con `pasa` a cero no pinta nada, pero se dibuja: asi se compila durante la carga
static func muestra(padre: Node3D) -> void:
	var n := _hazla()
	padre.add_child(n)
	n.set_process(false)
	var b := MeshInstance3D.new()
	b.mesh = BoxMesh.new()
	b.material_override = _halo
	padre.add_child(b)
