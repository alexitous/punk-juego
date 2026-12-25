class_name TecnicaTensa
extends Tecnica
## Los cables que la capitana tiene tendidos por el suelo de su pista: se marcan unas cuantas rayas a la misma distancia y, de repente, se tensan todas y saltan. Entre raya y raya se cabe.
## En la segunda fase, otra tanda cruzada con la primera; en la tercera, dos mas.

const TANDAS: Array[int] = [1, 2, 3]
const RAYAS := 5
const ENTRE := 2.9             ## metros de una a la siguiente
const ANCHO := 1.0
const LARGO := 21.0
const MARCA := 0.25            ## segundos que siguen marcadas las primeras despues de cantarlo
const OTRA: Array[float] = [1.0, 0.95, 0.82]        ## y los que se marcan las demas
const SE_FIJA := 0.22          ## los ultimos, encendidas
const SALTA := 0.34            ## lo que se ven los cables en el aire
const DANO := 11.0
const EMPUJE := 3.5
const RECARGA := 5.0

static var _losa: BoxMesh
static var _cable: ArrayMesh

var _de: Capitana
var _t := 0.0
var _dura := 0.0
var _van := 0
var _salto := INF              ## segundos desde que se tensaron
var _centro := Vector3.ZERO
var _eje := Vector3.RIGHT      ## a lo largo de las rayas
var _rayas: MultiMeshInstance3D
var _cables: MultiMeshInstance3D
var _pinta: ShaderMaterial


func _init() -> void:
	super("tensa", "Tensa")
	rama = Autoria.ESPADAS
	espera = RECARGA


## Pinta la tanda: la del medio pasa por donde esta quien pelea con ella
func marca(quien: Capitana, dura: float) -> void:
	_de = quien
	_t = 0.0
	_dura = dura
	_eje = (_eje.rotated(Vector3.UP, PI * randf_range(0.36, 0.64)) if _van > 0 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU))
	_centro = GambitoMano.llano(_de.presa.global_position if _de.presa != null else _de.global_position)
	if not is_instance_valid(_rayas):
		var n := dibujo()
		_rayas = n.get_child(0)
		_cables = n.get_child(1)
		_pinta = _rayas.material_override
		_de.get_parent().add_child(n)
	var lado := _eje.cross(Vector3.UP)
	for k in RAYAS:
		var p := _centro + lado * ENTRE * (k - RAYAS / 2)
		_rayas.multimesh.set_instance_transform(k, Transform3D(Basis.looking_at(_eje, Vector3.UP).scaled_local(Vector3(ANCHO, 0.01, LARGO)), p + Vector3.UP * 0.03))
	_rayas.visible = true
	_cables.visible = false
	_salto = INF


func pulsa(quien: Luchador) -> void:
	_de = quien as Capitana
	activa = true
	_van = 0
	if not is_instance_valid(_rayas) or not _rayas.visible:
		marca(_de, MARCA)
	_de.postura(true, 0.0, "cruz")


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		deja()


## Las rayas corren tambien mientras lo canta
func avanza(dt: float) -> void:
	if not is_instance_valid(_rayas):
		return
	_t += dt
	_pinta.set_shader_parameter("sale", clampf(_t / minf(0.45, _dura * 0.6), 0.0, 1.0))
	_pinta.set_shader_parameter("fija", 1.0 if _t > _dura - SE_FIJA else 0.0)
	if _salto < SALTA:
		_salto += dt
		_vibra()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	if _salto == INF and _t >= _dura:
		_se_tensan()
	elif _salto != INF and _salto >= SALTA:
		var tandas := TANDAS[mini(_de.fase, TANDAS.size() - 1)]
		if _van < tandas and _de.presa != null and _de.presa.en_pie():
			marca(_de, OTRA[mini(_de.fase, OTRA.size() - 1)])
			_de.canta.emit("¡Tensa!", _de.tinte(self), _dura)
		else:
			_fin()


func _se_tensan() -> void:
	_van += 1
	_salto = 0.0
	_rayas.visible = false
	_cables.visible = true
	_vibra()
	Sonido.toca("hilvan_corta", _centro)
	Sonido.toca("golpe_bronce", _centro)
	var lado := _eje.cross(Vector3.UP)
	for e in GambitoMano.rivales(_de):
		var d := GambitoMano.llano(e.global_position - _centro)
		if e.intocable or e.global_position.y > 1.4 or absf(d.dot(_eje)) > LARGO * 0.5:
			continue
		var a := d.dot(lado)
		var k := clampi(roundi(a / ENTRE), -(RAYAS / 2), RAYAS / 2)
		var lejos := a - k * ENTRE
		if absf(lejos) < ANCHO * 0.5 + e.radio * 0.6:
			_de.azotes += 1
			Autoria.pon(_de, rama, id)
			e.recibe(DANO, lado * (1.0 if lejos >= 0.0 else -1.0), EMPUJE)
			Autoria.quita()
			Efectos.chispas(_de.get_parent(), e.pecho(), Vector3.UP, Capitana.AMBAR, 8)


func _vibra() -> void:
	var u := clampf(_salto / SALTA, 0.0, 1.0)
	var lado := _eje.cross(Vector3.UP)
	for k in RAYAS:
		var p := _centro + lado * (ENTRE * (k - RAYAS / 2) + sin(_salto * 90.0 + k) * 0.10 * (1.0 - u)) + Vector3.UP * (0.05 + 0.62 * sin(PI * pow(u, 0.45)))
		_cables.multimesh.set_instance_transform(k, Transform3D(Basis.looking_at(_eje, Vector3.UP).scaled_local(Vector3(1.0 - 0.6 * u, 1.0 - 0.6 * u, LARGO)), p))


## Las rayas y los cables, cada cosa en un solo dibujo
static func dibujo() -> Node3D:
	if _losa == null:
		_losa = BoxMesh.new()
		_losa.size = Vector3.ONE
		_cable = Armeria._una(Forjado.new().caja("pavon", Vector3(0.09, 0.09, 1.0), Transform3D(), 0.01))
	var n := Node3D.new()
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/mira_marine.gdshader")
	q.set_shader_parameter("largo", LARGO)
	for par: Array in [[_losa, q], [_cable, Armeria.pintura()]]:
		var m := MultiMeshInstance3D.new()
		m.multimesh = MultiMesh.new()
		m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		m.multimesh.mesh = par[0]
		m.multimesh.instance_count = RAYAS
		m.multimesh.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
		m.material_override = par[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for k in RAYAS:
			m.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(0.1, 0.01, 0.4)), Vector3(k * 0.2, 0.0, 0.0)))
		n.add_child(m)
	return n


## Lo que canto y no llego a hacer
func borra() -> void:
	if is_instance_valid(_rayas):
		_rayas.get_parent().queue_free()
	_rayas = null
	_cables = null
	_salto = INF
	_van = 0


func _fin() -> void:
	borra()
	activa = false
	recarga = RECARGA
	_de.postura(false)


func deja() -> void:
	borra()
	if activa:
		recarga = RECARGA
		_de.postura(false)
	activa = false


func paso() -> float:
	return 0.0


func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0)


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["medialuna"], p, r, col)
