class_name ZarzaEspina
extends Proyectil
## Espina que escupe la Vaina: va recta y la para cualquier barrera.

const RAPIDEZ := 16.0
const GRUESA := 0.10             ## radio con el que choca
const VIVE := 1.1

static var _pua: ArrayMesh
static var _tinte: ShaderMaterial


static func malla() -> ArrayMesh:
	if _pua == null:
		_pua = ZarzaMalla.new(2).espina(Vector3(0, 0, -0.22), Vector3.BACK, 0.62, Vector3.ZERO, 0.0, ZarzaMalla.ESPINA, 0.15) \
			.hoja(Vector3(0, 0, -0.20), Vector3(0.5, 0, -0.9), 0.26, 0.13, 0.0).hoja(Vector3(0, 0, -0.20), Vector3(-0.5, 0, -0.9), 0.26, 0.13, 0.0).malla()
		var p := ZarzaPlanta.crea(_pua)
		_tinte = p.material_override
		p.free()
	return _pua


func _ready() -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla()
	m.material_override = _tinte
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_endereza()


func _endereza() -> void:
	if velocidad.length_squared() > 0.01:
		basis = Basis.looking_at(-velocidad.normalized(), Vector3.UP if absf(velocidad.normalized().y) < 0.95 else Vector3.RIGHT)


func rompe() -> void:
	Efectos.chispas(get_parent(), global_position, Vector3.UP, ZarzaMalla.ESPINA.darkened(0.2), 7)
	queue_free()


func devuelve(nuevo: Luchador, hacia: Vector3) -> void:
	super(nuevo, hacia)
	_endereza()


func _hace_ficha() -> Choque.Ataque:
	return Choque.nuevo(de, "vaina", _anula)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(de):
		queue_free()
		return
	dt *= tempo
	_edad += dt
	var a := global_position
	var b := a + velocidad * dt
	if ficha == null:
		ficha = _hace_ficha()
	if Barrera.detiene(get_tree(), a, b, GRUESA, de, 1.0, ficha) != null:
		rompe()
		return
	ficha.tramo(a, b, GRUESA)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == de or e.bando == de.bando or not e.en_pie():
			continue
		var eje := Vector3(e.global_position.x, clampf(b.y, e.global_position.y + 0.2, e.global_position.y + e.alto - 0.1), e.global_position.z)
		if eje.distance_to(b) < e.radio + GRUESA:
			if not ficha.ahora():
				return
			ficha.vivo = false
			e.recibe(dano, velocidad, 0.9)
			Efectos.chispas(get_parent(), b, -velocidad.normalized(), ZarzaMalla.FLOR, 7)
			queue_free()
			return
	global_position = b
	if b.y < 0.04 or _edad > VIVE:
		rompe()
