class_name Losa
extends Barrera
## Barrera cuadrada de vidrio liso, de pie en `sitio`: ni personajes ni ataques la cruzan, en ningun sentido, salvo su duenno.
## Las cuentas van en coordenadas de la losa: el pie en el origen y +Z hacia fuera.

const GROSOR := 0.12
const MUERE := 0.60                ## segundos que tarda en deshacerse
const ESQUIRLA := Color(0.05, 0.42, 0.40)   ## vidrio oscuro: sobre fondo claro lo lima no se ve

static var _malla: ArrayMesh

var lado := 3.4                    ## metros de ancho y de alto
var canto := Vidrio.LIMA
var nace := 0.10                   ## segundos que tarda en abrirse; protege desde el primero
var barre := 0.0                   ## al nacer saca hacia fuera a quien este por detras a menos de estos metros
var salvo: Array[Luchador] = []    ## a estos no los aparta
var arrastre := Vector3.ZERO       ## hacia donde salen los trozos al romperse
var sitio := Transform3D.IDENTITY  ## donde esta en este paso de fisica; lo que se ve va interpolado

var _antes := Transform3D.IDENTITY ## donde estaba en el paso anterior
var _pintura: ShaderMaterial
var _piso: ShaderMaterial
var _edad := 0.0
var _fin := -1.0
var _golpes: Array[Vector4] = []   ## punto del impacto en coordenadas de la losa y segundos desde entonces
var _fuerzas: Array[float] = []
var _vistos := {}                  ## personaje -> donde quedo en el paso anterior, en coordenadas de la losa


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _malla == null:
		_malla = Vidrio.losa()
	var m := MeshInstance3D.new()
	m.mesh = _malla
	# la talla la pone el sombreador y los trozos salen volando: Godot no lo sabe
	m.custom_aabb = AABB(Vector3(-lado * 0.5 - 2.5, -0.5, -4.0), Vector3(lado + 5.0, lado + 2.0, 8.0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pintura = ShaderMaterial.new()
	_pintura.shader = load("res://sombreadores/losa.gdshader")
	_pintura.set_shader_parameter("lado", lado)
	_pintura.set_shader_parameter("grosor", GROSOR)
	_pintura.set_shader_parameter("canto", canto)
	m.material_override = _pintura
	add_child(m)
	var plano := PlaneMesh.new()
	plano.size = Vector2(lado + 2.6, 2.6)
	plano.center_offset = Vector3(0.0, 0.012, 0.0)
	var h := MeshInstance3D.new()
	h.mesh = plano
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_piso = ShaderMaterial.new()
	_piso.shader = load("res://sombreadores/losa_suelo.gdshader")
	_piso.render_priority = -1
	_piso.set_shader_parameter("lado", lado)
	h.material_override = _piso
	add_child(h)
	if duenno:
		_antes = sitio
		global_transform = sitio
		aparta(salvo)   # protege ya, sin esperar al primer paso de fisica
	else:
		_edad = 1.0     # la muestra se dibuja ya formada
	_pinta()


## Ese punto, bajado hasta el suelo
static func al_suelo(quien: Node3D, p: Vector3) -> Vector3:
	var rayo := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 60.0, 1)
	var suelo := quien.get_world_3d().direct_space_state.intersect_ray(rayo)
	return Vector3(p.x, suelo["position"].y, p.z) if suelo else p


func bloquea() -> bool:
	return _fin < 0.0


## Punto de la losa mas cercano a `p`
func _cerca(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -lado * 0.5, lado * 0.5), clampf(p.y, 0.0, lado), 0.0)


## Si queda enfrente de la losa, por un lado o por otro
func _abarca(p: Vector3, margen := 0.0) -> bool:
	return absf(p.x) < lado * 0.5 + margen


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	var p := sitio.affine_inverse() * pos
	if p.y > lado:
		return pos
	var c := _cerca(p)
	var d := Vector3(p.x - c.x, 0.0, p.z - c.z)
	var tope := GROSOR * 0.5 + radio_
	if d.length_squared() >= tope * tope:
		return pos
	d = d.normalized() if d.length() > 0.001 else Vector3.BACK
	return sitio * Vector3(c.x + d.x * tope, p.y, c.z + d.z * tope)


## Avanza por el recorrido, visto desde la losa (que tambien puede moverse), a saltos de lo que falta para tocarla
func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	var p := _antes.affine_inverse() * a
	var q := sitio.affine_inverse() * b
	var largo := p.distance_to(q)
	var tope := GROSOR * 0.5 + radio_
	var s := 0.0
	while s <= largo:
		var u := p.move_toward(q, s)
		var c := _cerca(u)
		var falta := u.distance_to(c) - tope
		if falta < 0.005:
			var n := (u - c).normalized() if u.distance_to(c) > 0.001 else Vector3(0.0, 0.0, 1.0 if p.z >= 0.0 else -1.0)
			return {"punto": sitio * (c + n * GROSOR * 0.5), "normal": sitio.basis * n}
		s += maxf(falta, 0.02)
	return {}


## Antes de apartar a quien la toca, devuelve a su lado a quien la haya cruzado de un salto en un solo paso
## (un empujon muy fuerte, o la propia losa al moverse)
func aparta(salvo_: Array[Luchador] = []) -> void:
	var dentro := sitio.affine_inverse()
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == duenno or e in salvo_:
			continue
		var p := dentro * e.global_position
		var hacia := 0.0
		if _primero:
			# al nacer barre hacia fuera a quien estaba entre los dos: no se queda encerrado con su duenno
			if p.z > -barre and p.z < 0.0 and _abarca(p):
				hacia = 1.0
		elif _vistos.has(e) and _vistos[e].z * p.z < 0.0:
			var v: Vector3 = _vistos[e]
			var m := v.lerp(p, v.z / (v.z - p.z))
			if m.y < lado and _abarca(m, e.radio):
				p = m
				hacia = signf(v.z)
		if hacia != 0.0:
			var c := _cerca(p)
			e.global_position = sitio * Vector3(c.x, p.y, hacia * 0.01)
	super(salvo_)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		_vistos[n] = dentro * (n as Luchador).global_position


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	var p := sitio.affine_inverse() * punto
	_onda(p, fuerza)
	_esquirlas(p, ESQUIRLA, 14)
	if duenno and duenno.marcador:
		duenno.marcador.texto(punto + sitio.basis.z * 0.25 * signf(p.z), "BLOQUEADO", Color(0.12, 0.52, 0.47))


## Saltan por la cara que ve la camara
func _esquirlas(p: Vector3, color: Color, cuantas: int) -> void:
	var ojo := get_viewport().get_camera_3d()
	var hacia := 1.0 if ojo == null or (sitio.affine_inverse() * ojo.global_position).z >= 0.0 else -1.0
	Efectos.chispas(get_parent(), sitio * (_cerca(p) + Vector3(0.0, 0.0, hacia * (GROSOR * 0.5 + 0.05))), sitio.basis.z * hacia, color, cuantas)


func _onda(p: Vector3, fuerza: float) -> void:
	_golpes.push_front(Vector4(p.x, p.y, p.z, 0.0))
	_fuerzas.push_front(fuerza)
	if _golpes.size() > 4:
		_golpes.pop_back()
		_fuerzas.pop_back()


func al_rozar(e: Luchador, _hacia: Vector3) -> void:
	_onda(_cerca(sitio.affine_inverse() * (e.global_position + Vector3.UP * 0.95)), 0.45)


func deshace() -> void:
	if _fin < 0.0:
		_fin = 0.0


func _physics_process(dt: float) -> void:
	_antes = sitio
	if bloquea():
		_avanza(dt)
		aparta(salvo)


## Las que se mueven, lo hacen aqui
func _avanza(_dt: float) -> void:
	pass


func _process(dt: float) -> void:
	_edad += dt
	global_transform = sitio if _antes == sitio else _antes.interpolate_with(sitio, Engine.get_physics_interpolation_fraction())
	for i in range(_golpes.size() - 1, -1, -1):
		_golpes[i].w += dt
		if _golpes[i].w > 0.8:
			_golpes.remove_at(i)
			_fuerzas.remove_at(i)
	if _fin >= 0.0:
		_fin += dt
		if _fin > MUERE:
			queue_free()
			return
	_pinta()


func _pinta() -> void:
	var rompe := clampf(_fin / MUERE, 0.0, 1.0)
	_pintura.set_shader_parameter("nace", 1.0 - pow(1.0 - clampf(_edad / nace, 0.0, 1.0), 2.0))
	_pintura.set_shader_parameter("rompe", rompe)
	_pintura.set_shader_parameter("arrastre", arrastre)
	Vidrio.impactos(_golpes, _fuerzas, [_pintura])
	_piso.set_shader_parameter("edad", _edad)
	_piso.set_shader_parameter("rompe", rompe)
