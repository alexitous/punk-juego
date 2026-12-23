class_name Cuchillas
extends Node3D
## La hoja en que se convierte un antebrazo, y lo que comparten Filo y Torbellino: a quien alcanza un corte, como hiere y como parte los proyectiles.
## Es el arma que recibe Transforma: origen en el codo y +Y hacia la punta. En la malla el filo mira a +X; `giro` la vuelve sobre su eje
## para que el filo vaya siempre por delante.

const LARGO := 0.94            ## metros del codo a la punta
const VOLTEA := 26.0           ## rapidez con que la hoja se vuelve hacia el lado del siguiente corte
const SIN_NADIE := 0.3         ## segundos que sigue puesta si su tecnica deja de renovarla (por ejemplo, al cambiar de fruta)
const BRASA := Color(0.96, 0.42, 0.10)
const CARBON := Color(0.16, 0.09, 0.09)
const TINTA := 0.0042          ## grosor del contorno: el filo es tan fino que con el de serie se pierde sobre el fondo claro
const ACERO := {"tinte": Color(0.35, 0.39, 0.49), "metal": 0.45}   ## la cara ancha: si brilla entera se vuelve blanca y no se ve

static var _malla: ArrayMesh

var giro := 0.0

var _hoja := MeshInstance3D.new()
var _transforma: Transforma
var _hueso := ""
var _queda := SIN_NADIE


## Cambia el antebrazo por una hoja nueva
static func saca(j: Jugador, hueso: String, giro_: float) -> Cuchillas:
	var c := Cuchillas.new()
	c.giro = giro_
	c._transforma = j.transforma
	c._hueso = hueso
	j.transforma.pon(hueso, c)
	c._repasa()
	return c


func _init() -> void:
	_hoja.mesh = malla()
	_hoja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hoja)


func _ready() -> void:
	_hoja.rotation.y = giro


func _process(dt: float) -> void:
	_hoja.rotation.y = lerp_angle(_hoja.rotation.y, giro, 1.0 - exp(-VOLTEA * dt))
	_queda -= dt
	if _queda < 0.0:
		guarda()


## Retoca los metales que le ha puesto Transforma
func _repasa() -> void:
	for i in _hoja.mesh.get_surface_count():
		var m := _hoja.get_surface_override_material(i) as ShaderMaterial
		(m.next_pass as ShaderMaterial).set_shader_parameter("grosor", TINTA)
		if _hoja.mesh.surface_get_material(i).resource_name == "acero":
			for k: String in ACERO:
				m.set_shader_parameter(k, ACERO[k])


## La tecnica la llama en cada paso mientras la quiere puesta. calor: 0 acero frio, 1 al rojo vivo
func renueva(calor := 0.0) -> void:
	_queda = SIN_NADIE
	if puesta():
		_transforma.calienta(_hueso, calor)


## false si otra habilidad ha puesto su arma en el mismo brazo
func puesta() -> bool:
	return _transforma != null and _transforma.arma(_hueso) == self


## El brazo vuelve a su forma
func guarda() -> void:
	set_process(false)
	if puesta():
		_transforma.quita(_hueso, self)


## Hoja ancha de un solo filo, lomo escalonado de acero oscuro con remaches y collar de laton en el codo. Se construye una vez
static func malla() -> ArrayMesh:
	if _malla == null:
		var hoja := PackedVector2Array([Vector2(-0.036, 0.10), Vector2(0.044, 0.10), Vector2(0.050, 0.180), Vector2(0.106, 0.25), Vector2(0.142, 0.38), Vector2(0.156, 0.54),
			Vector2(0.144, 0.70), Vector2(0.104, 0.83), Vector2(0.022, LARGO), Vector2(-0.024, 0.80), Vector2(-0.042, 0.62), Vector2(-0.044, 0.36)])
		var lomo := PackedVector2Array([Vector2(-0.030, 0.07), Vector2(0.022, 0.07), Vector2(0.026, 0.20), Vector2(0.004, 0.27), Vector2(-0.004, 0.66), Vector2(-0.050, 0.60),
			Vector2(-0.052, 0.47), Vector2(-0.068, 0.45), Vector2(-0.066, 0.31), Vector2(-0.052, 0.29), Vector2(-0.050, 0.12)])
		var f := Forjado.new()
		f.torno("laton", PackedVector2Array([Vector2(0.0, -0.045), Vector2(0.052, -0.040), Vector2(0.066, -0.022), Vector2(0.066, 0.012), Vector2(0.056, 0.022), Vector2(0.0, 0.022)]))
		f.torno("acero_osc", PackedVector2Array([Vector2(0.0, 0.015), Vector2(0.058, 0.015), Vector2(0.061, 0.050), Vector2(0.046, 0.115), Vector2(0.030, 0.155), Vector2(0.0, 0.155)]), Transform3D(), 8)
		f.torno("laton", PackedVector2Array([Vector2(0.0, 0.108), Vector2(0.050, 0.108), Vector2(0.054, 0.116), Vector2(0.050, 0.132), Vector2(0.0, 0.132)]))
		f.placa("acero", hoja, 0.022, Transform3D(), 0.030, 0.0008, "filo")
		f.placa("acero_osc", lomo, 0.038, Transform3D(), 0.006)
		for y: float in [0.22, 0.38, 0.54]:
			f.torno("laton", PackedVector2Array([Vector2(0.0, -0.025), Vector2(0.0125, -0.022), Vector2(0.0125, 0.022), Vector2(0.0, 0.025)]), Forjado.en(Vector3(-0.026, y, 0.0), Vector3(90.0, 0.0, 0.0)), 8)
		_malla = f.malla()
	return _malla


## Enemigos en pie a menos de `alcance` metros y dentro del arco de delante. coseno: el de medio arco; -1, todo alrededor
static func al_alcance(quien: Luchador, alcance: float, coseno := -1.0) -> Array[Luchador]:
	var hay: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != quien and e.bando != quien.bando and e.en_pie() and _dentro(quien, e.global_position, alcance, coseno):
			hay.append(e)
	return hay


static func _dentro(quien: Luchador, p: Vector3, alcance: float, coseno: float) -> bool:
	var d := p - quien.global_position
	d.y = 0.0
	return d.length() < alcance and (coseno <= -1.0 or d.length() < 0.05 or d.normalized().dot(quien.global_basis.z) > coseno)


## Un corte a un enemigo. empuja: hacia donde sale; tajo: direccion en que pasa la hoja. false: lo ha parado una barrera
static func corta(quien: Luchador, e: Luchador, dano: float, empuja: Vector3, fuerza: float, tajo: Vector3, talla := 1.0, ficha: Choque.Ataque = null) -> bool:
	if Barrera.detiene(quien.get_tree(), quien.pecho(), e.pecho(), 0.0, quien, 1.0, ficha) != null:
		return false
	if ficha != null and not ficha.ahora():
		return false
	e.recibe(dano, empuja, fuerza)
	var hacia := e.pecho() - quien.pecho()
	var punto := e.pecho() - Vector3(hacia.x, 0.0, hacia.z).normalized() * e.radio * 0.8
	Efectos.chispas(quien.get_parent(), punto, (tajo.normalized() + Vector3.UP * 0.35).normalized(), BRASA, roundi(9.0 * talla))
	Raja.abre(quien.get_parent(), punto, tajo, talla)
	return true


## Parte en el aire los proyectiles enemigos que esten al alcance. Devuelve cuantos
static func parte_proyectiles(quien: Luchador, alcance: float, coseno := -1.0) -> int:
	var cuantos := 0
	for n in quien.get_parent().get_children():
		var p := n as Proyectil
		if p == null or p.is_queued_for_deletion() or not is_instance_valid(p.de) or p.de.bando == quien.bando:
			continue
		var alto := p.global_position.y - quien.global_position.y
		if alto > quien.alto + 0.5 or not _dentro(quien, p.global_position, alcance, coseno) or Barrera.detiene(quien.get_tree(), quien.pecho(), p.global_position, 0.0, quien) != null:
			continue
		cuantos += 1
		Efectos.chispas(quien.get_parent(), p.global_position, -p.velocidad.normalized(), BRASA, 12)
		Efectos.chispas(quien.get_parent(), p.global_position, Vector3.UP, CARBON, 6)
		Raja.abre(quien.get_parent(), p.global_position, p.velocidad.cross(Vector3.UP), 0.55)
		p.queue_free()
	return cuantos


## La hoja ha podido con otro ataque: si era algo que venia por el aire, se ve partido
static func parte(otro: Choque.Ataque, punto: Vector3, quien: Luchador) -> bool:
	if otro.clase == Choque.VUELA:
		Efectos.chispas(quien.get_parent(), punto, Vector3.UP, CARBON, 6)
		Raja.abre(quien.get_parent(), punto, (punto - quien.pecho()).cross(Vector3.UP), 0.55)
	return false


## Mientras corta no se encoge al recibir un golpe: el gesto de dolor le bajaria los brazos
static func aguanta(j: Jugador, dt: float) -> void:
	if j._sin_dano <= dt:
		j._arbol.set("parameters/toma_dano/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)


## Copia quieta para compilar los sombreadores durante la carga
static func ensena(padre: Node3D) -> void:
	var c := Cuchillas.new()
	padre.add_child(c)
	c.set_process(false)
	Aspecto.forja(c)
	var r := Raja.new()
	padre.add_child(r)
	r.set_process(false)


## La raja que deja el corte sobre lo que toca: de cara a la camara y cruzada en el sentido del tajo. Se abre de golpe y se cierra sola
class Raja:
	extends MeshInstance3D

	const DURA := 0.20
	const TALLA := Vector2(0.95, 0.13)

	static var _cuadro: QuadMesh

	var _edad := 0.0
	var _pintura := ShaderMaterial.new()

	static func abre(padre: Node, punto: Vector3, tajo: Vector3, talla: float) -> void:
		var r := Raja.new()
		r._pintura.set_shader_parameter("hacia", tajo.normalized() if tajo.length() > 0.01 else Vector3.RIGHT)
		r._pintura.set_shader_parameter("talla", TALLA * talla)
		r.position = (padre as Node3D).to_local(punto)
		padre.add_child(r)

	func _init() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if _cuadro == null:
			_cuadro = QuadMesh.new()
		mesh = _cuadro
		extra_cull_margin = 1.0
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pintura.shader = load("res://sombreadores/tajo_raja.gdshader")
		_pintura.render_priority = 3
		material_override = _pintura

	func _process(dt: float) -> void:
		_edad += dt
		if _edad >= DURA:
			queue_free()
		_pintura.set_shader_parameter("edad", minf(1.0, _edad / DURA))
