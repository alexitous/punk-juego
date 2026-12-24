class_name MediaLuna
extends Proyectil
## Un corte que se suelta del sable y vuela a ras del suelo: atraviesa a todos los que pilla, una vez a cada uno, y choca con otros ataques. Con mas talla
## es tambien el ultimo tajo.

const RAPIDEZ := 17.0
const ALTO := 0.95             ## a que altura va
const ACERO := Color(0.66, 0.79, 0.95)

static var _luna: ArrayMesh
static var _tinte: ShaderMaterial

var lejos := 9.0
var ancho := 0.8               ## metros a cada lado del centro
var nombre := "medialuna"
var poder := 5
var empuje := 3.0

var _lleva := 0.0
var _dados: Array[Luchador] = []
var _hacia := Vector3.BACK


## Una luna tumbada: las puntas hacia atras y el filo hacia +Z
static func malla() -> ArrayMesh:
	if _luna == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 14
		var filo := []
		var lomo := []
		for i in n + 1:
			var g := lerpf(-1.25, 1.25, float(i) / n)
			var grueso := 0.34 * pow(cos(g / 1.25 * PI * 0.5), 0.8)
			var p := Vector3(sin(g), 0.0, cos(g) - 0.45)
			filo.append(p)
			lomo.append(p - Vector3(sin(g) * 0.35, 0.0, cos(g)).normalized() * grueso)
		for i in n:
			for cara: float in [1.0, -1.0]:
				var h := Vector3.UP * 0.05 * cara
				var q := [filo[i], filo[i + 1], (lomo[i + 1] as Vector3) + h, filo[i], (lomo[i + 1] as Vector3) + h, (lomo[i] as Vector3) + h]
				if cara < 0.0:
					q.reverse()
				for v: Vector3 in q:
					st.set_normal(Vector3.UP * cara)
					st.set_uv(Vector2.ZERO)
					st.add_vertex(v)
		_luna = st.commit()
		_tinte = Aspecto.liso(ACERO, 0.022)
	return _luna


static func lanza(quien: Jugador, dano_: float, lejos_: float, ancho_: float, poder_: int, nombre_: String, empuje_ := 3.0) -> MediaLuna:
	var m := MediaLuna.new()
	m.de = quien
	m.dano = dano_
	m.lejos = lejos_
	m.ancho = ancho_
	m.poder = poder_
	m.nombre = nombre_
	m.empuje = empuje_
	m._hacia = quien.global_basis.z
	m.velocidad = m._hacia * RAPIDEZ
	m.position = quien.global_position + Vector3.UP * ALTO + m._hacia * 0.5
	quien.get_parent().add_child(m)
	m.reset_physics_interpolation()
	return m


func _ready() -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla()
	m.material_override = _tinte
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	basis = Basis(Vector3.UP, atan2(_hacia.x, _hacia.z)).scaled_local(Vector3.ONE * ancho)


func rompe() -> void:
	Efectos.chispas(get_parent(), global_position, Vector3.UP, ACERO, 10)
	queue_free()


func devuelve(nuevo: Luchador, hacia: Vector3) -> void:
	super(nuevo, hacia)
	_hacia = Vector3(velocidad.x, 0.0, velocidad.z).normalized()
	velocidad = _hacia * RAPIDEZ
	_lleva = 0.0
	_dados.clear()
	basis = Basis(Vector3.UP, atan2(_hacia.x, _hacia.z)).scaled_local(Vector3.ONE * ancho)


func _hace_ficha() -> Choque.Ataque:
	return Choque.suelto(de, nombre, poder, _anula)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(de):
		queue_free()
		return
	dt *= tempo
	var a := global_position
	var b := a + velocidad * dt
	_lleva += a.distance_to(b)
	if ficha == null:
		ficha = _hace_ficha()
	if Barrera.detiene(get_tree(), a, b, 0.1, de, 1.0, ficha) != null:
		rompe()
		return
	var lado := _hacia.cross(Vector3.UP) * ancho * 0.8
	ficha.frente(a, b, lado, 0.25, 0.6)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == de or e.bando == de.bando or not e.en_pie() or e in _dados or absf(e.global_position.y + 0.9 - b.y) > 1.3:
			continue
		var cerca := Geometry2D.get_closest_point_to_segment(Vector2(e.global_position.x, e.global_position.z), Vector2(b.x - lado.x, b.z - lado.z), Vector2(b.x + lado.x, b.z + lado.z))
		if cerca.distance_to(Vector2(e.global_position.x, e.global_position.z)) > e.radio + 0.35:
			continue
		if not ficha.ahora():
			return
		_dados.append(e)
		e.recibe(dano, _hacia, empuje)
		Efectos.chispas(get_parent(), e.pecho(), _hacia, ACERO, 10)
	global_position = b
	if _lleva > lejos:
		rompe()


static func muestra(padre: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla()
	m.material_override = _tinte
	padre.add_child(m)
