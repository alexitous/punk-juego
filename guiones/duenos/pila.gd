class_name Pila
extends Node3D
## Una pila de templar, a ras de suelo: un aro de hierro y agua. La herrera va a ella cuando esta al rojo; al meterse, el agua se hace vapor, y tarda en volver a llenarse.

const RADIO := 1.35
const SE_LLENA := 9.0          ## segundos
const BASTA := 0.6             ## parte de agua con la que ya vale para templarse
const LATE := 0.5              ## segundos entre dos ondas, si va hacia ella

static var _cerco: ArrayMesh
static var _disco: CylinderMesh
static var _azul: ShaderMaterial

var agua := 1.0                ## 0..1
var llama := false             ## es a la que va: se nota

var _charco: MeshInstance3D
var _espera := 0.0
var _echa := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _cerco == null:
		var f := Forjado.new()
		f.torno("pavon", PackedVector2Array([Vector2(RADIO, 0.0), Vector2(1.28, 0.13), Vector2(1.18, 0.13), Vector2(1.12, 0.10), Vector2(1.10, 0.0)]), Transform3D(), 20)
		for k in 5:      # los remaches
			var a := TAU * k / 5.0
			f.caja("laton", Vector3(0.10, 0.05, 0.10), Forjado.en(Vector3(cos(a) * 1.23, 0.135, sin(a) * 1.23), Vector3(0.0, -rad_to_deg(a), 0.0)), 0.02)
		_cerco = Armeria._una(f)
		_disco = CylinderMesh.new()
		_disco.top_radius = 1.12
		_disco.bottom_radius = 1.12
		_disco.height = 0.01
		_disco.radial_segments = 20
		_disco.rings = 0
		_disco.cap_bottom = false
		_azul = ShaderMaterial.new()
		_azul.shader = load("res://sombreadores/villa_agua.gdshader")
		_azul.set_shader_parameter("hondo", Vector3(0.10, 0.46, 0.80))
		_azul.set_shader_parameter("bajo", Vector3(0.36, 0.80, 0.95))
	add_child(Armeria._nodo(_cerco, Armeria.pintura()))
	_charco = Armeria._nodo(_disco, _azul)
	add_child(_charco)
	_process(0.0)


func llena() -> bool:
	return agua >= BASTA


## Se ha metido al rojo: no queda ni gota
func hierve() -> void:
	agua = 0.0
	llama = false


func _process(dt: float) -> void:
	agua = minf(1.0, agua + dt / SE_LLENA)
	_charco.visible = agua > 0.08
	_charco.position.y = lerpf(0.012, 0.085, agua)
	var ancho := lerpf(0.45, 1.0, smoothstep(0.0, BASTA, agua))
	_charco.scale = Vector3(ancho, 1.0, ancho)
	if not is_visible_in_tree():
		return
	_espera -= dt
	_echa -= dt
	if llama and _espera <= 0.0:
		_espera = LATE
		Efectos.aro(get_parent().get_parent(), global_position + Vector3.UP * 0.05, 2.1, Herrera.AZUL, 0.55, 0.26)
	elif agua < BASTA and _echa <= 0.0:
		_echa = 0.7
		Efectos.humo(get_parent().get_parent(), global_position + Vector3.UP * 0.2, Color(0.93, 0.95, 0.98), 3, 0.24, 0.9, 0.9, 1.8)
