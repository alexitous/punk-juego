class_name TintaRastro
extends MeshInstance3D
## Brochazo en el suelo. Cada trozo se seca `vive` segundos despues de pintarse, por donde empezo. Si tiene duenno, frena y mancha a los enemigos que lo pisan.

const CARRILES := 8
const FRENO := 0.5

var quien: Luchador           ## null: es solo un dibujo
var vive := 3.0
var sujeto := false           ## quien lo pinta lo sigue usando: aunque se seque, no se borra hasta que avise con `acaba`
var avance := 0.0:            ## metros pintados; los pone quien lo pinta
	set(v):
		if v != avance:
			_ultimo = _edad
		avance = v
var topes := PackedFloat32Array()
var ancho := 1.0
var largo := 3.0
var comba := 0.0:             ## metros que se retrasa el frente en los lados
	set(v):
		comba = v
		_q.set_shader_parameter("comba", v)
var _q: ShaderMaterial
var _cuando: Array[Vector2] = []   ## (metros pintados, segundo): para saber hasta donde esta seco
var _seco := 0.0
var _edad := 0.0
var _ultimo := 0.0            ## cuando se pinto por ultima vez
var _acabado := false


static func crea(padre: Node, desde: Vector3, dir: Vector3, ancho_: float, largo_: float, vive_ := 3.0, cubre := 1.0) -> TintaRastro:
	var r := _hazlo(ancho_, largo_, cubre)
	r.vive = vive_
	r.position = (padre as Node3D).to_local(Vector3(desde.x, 0.008, desde.z) + dir * largo_ * 0.5)
	r.rotation.y = atan2(dir.x, dir.z)
	padre.add_child(r)
	return r


static func _hazlo(ancho_: float, largo_: float, cubre: float) -> TintaRastro:
	var r := TintaRastro.new()
	r.ancho = ancho_
	r.largo = largo_
	r.mesh = Tintero.plano()
	r.scale = Vector3(ancho_ * 0.5, 1.0, largo_ * 0.5)
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	r.topes.resize(CARRILES)
	r.topes.fill(999.0)
	r._q = Tintero.pintura("rastro")
	r._q.render_priority = -1
	r._q.set_shader_parameter("ancho", ancho_)
	r._q.set_shader_parameter("largo", largo_)
	r._q.set_shader_parameter("cerdas", clampf(3.2 / ancho_, 0.7, 3.5))
	r._q.set_shader_parameter("cubre", cubre)
	r._q.set_shader_parameter("semilla", randf())
	r._q.set_shader_parameter("topes", r.topes)
	r.material_override = r._q
	return r


static func muestra(padre: Node3D) -> void:
	var r := _hazlo(1.0, 1.0, 1.0)
	r._q.set_shader_parameter("avance", 1.0)
	padre.add_child(r)
	r.set_process(false)
	r.set_physics_process(false)


## Ya no se pinta mas: cuando se seque lo que hay, se borra
func acaba() -> void:
	_acabado = true


func corta(carril: int, metros: float) -> void:
	topes[carril] = metros
	_q.set_shader_parameter("topes", topes)


## Metros a lo largo y a lo ancho de un punto del suelo
func _dentro(p: Vector3) -> bool:
	var d := p - global_position
	var x := d.dot(global_basis.x.normalized())
	var z := d.dot(global_basis.z.normalized()) + largo * 0.5
	var lado := 2.0 * x / ancho
	if absf(lado) > 0.92 or z < _seco or z > avance - comba * lado * lado:
		return false
	return z < topes[clampi(int((x / ancho + 0.5) * CARRILES), 0, CARRILES - 1)]


func _physics_process(dt: float) -> void:
	_edad += dt
	_cuando.append(Vector2(avance, _edad))
	while not _cuando.is_empty() and _edad - _cuando[0].y > vive:
		_seco = _cuando.pop_front().x
	if (_acabado or (not sujeto and _edad - _ultimo > 1.0)) and _seco >= avance - 0.01:   # si quien lo pintaba desaparece, se seca igual
		queue_free()
		return
	if quien == null:
		return
	for e in Tintero.enemigos(quien):
		if not e.intocable and not e.preso and e.global_position.y < 0.25 and _dentro(e.global_position):
			e.frena(FRENO, 0.12)
			Tintero.mancha(e)


func _process(_dt: float) -> void:
	_q.set_shader_parameter("avance", avance)
	_q.set_shader_parameter("seco", _seco)
