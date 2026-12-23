class_name PliegoAbanico
extends MeshInstance3D
## El abanico gigante: sale cerrado a la derecha de quien lo lleva, se abre de golpe por delante hasta la izquierda y se cierra alli. Lo mueve la tecnica.

const ALTURA := 1.20
const SESGO := 0.40            ## radianes: cruza de abajo a la derecha a arriba a la izquierda. Tendido, visto por detras parecia un par de alas
const CAIDA := 0.20            ## y se inclina hacia delante, para que se le vea la cara

static var _pintura: ShaderMaterial

var quien: Jugador
var rumbo := 0.0
var primera := -PI * 0.5       ## angulo de la primera varilla y de la ultima, respecto al frente. Negativo: a su derecha
var ultima := -PI * 0.5
var largo := 1.0               ## 0..1: lo que ha salido
var _roto := -1.0


static func _hazlo() -> PliegoAbanico:
	if _pintura == null:
		_pintura = PliegoPapel.pintura({"usa_reves": 1.0, "grosor": 0.0066})
	var a := PliegoAbanico.new()
	a.mesh = PliegoFiguras.abanico()
	a.material_override = _pintura
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return a


static func saca(j: Jugador, rumbo_: float) -> PliegoAbanico:
	var a := _hazlo()
	a.quien = j
	a.rumbo = rumbo_
	a.material_override = PliegoPapel.pintura({"usa_reves": 1.0, "grosor": 0.0066})
	j.get_parent().add_child(a)
	a._coloca()
	return a


static func muestra(padre: Node3D) -> void:
	var a := _hazlo()
	_pintura.set_shader_parameter("abre", Vector2(-1.5, 1.5))
	padre.add_child(a)
	a.set_process(false)


## Se arruga donde este: ha perdido contra otro ataque
func rompe() -> void:
	if _roto < 0.0:
		_roto = 0.0


func _coloca() -> void:
	var q := material_override as ShaderMaterial
	q.set_shader_parameter("abre", Vector2(primera, ultima))
	if is_instance_valid(quien):
		var t := quien.get_global_transform_interpolated().origin
		var k := maxf(largo, 0.02)
		var vuelta := Basis(Vector3.UP, rumbo) * Basis(Vector3.BACK, SESGO) * Basis(Vector3.RIGHT, CAIDA)
		global_transform = Transform3D(vuelta.scaled_local(Vector3(k, 1.0, k)), t + Vector3.UP * ALTURA)


func _process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	if _roto >= 0.0:
		_roto += dt / 0.22
		(material_override as ShaderMaterial).set_shader_parameter("centro", Vector3(0.0, -0.2, 1.0))
		(material_override as ShaderMaterial).set_shader_parameter("arruga", minf(_roto, 1.0))
		scale = Vector3.ONE * maxf(0.02, 1.0 - _roto * 0.6)
		if _roto >= 1.0:
			var p := to_global(Vector3(0.0, 0.0, 1.0))
			PliegoRestos.revienta(get_parent(), p, 4, 2.0, 0.16, [PliegoPapel.BERMELLON, PliegoPapel.AZUL, PliegoPapel.CREMA])
			queue_free()
		return
	_coloca()
