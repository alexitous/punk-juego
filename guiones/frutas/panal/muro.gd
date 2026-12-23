class_name Muro
extends Barrera
## Muro curvo de celdas de vidrio, clavado donde nace: ni personajes ni ataques lo cruzan, en ningun sentido, salvo su duenno.
## Las cuentas van en coordenadas del muro: el pie en el origen, +Z hacia fuera y el arco con centro en (0, -CURVA).

const ANCHO := 4.6                 ## metros a lo largo del arco
const ALTO := 2.9
const CURVA := 5.0                 ## radio del arco: los extremos se cierran un poco hacia quien lo levanta
const ABRE := ANCHO * 0.5 / CURVA  ## medio angulo del arco
const GROSOR := 0.16
const LEJOS := 1.7                 ## metros por delante de su duenno
const NACE := 0.24                 ## segundos que tarda en formarse
const MUERE := 0.60
const FILAS := [11, 10, 11, 10, 11, 10, 9, 8]   ## celdas de cada fila, de abajo arriba
const LADO := 0.25                 ## lado de cada celda, como las del domo
const ESQUIRLA := Color(0.05, 0.42, 0.40)   ## vidrio oscuro: sobre fondo claro lo lima no se ve
const ALEJA := 1.9                 ## metros que se retira la camara para que se vea entero
const ALEJA_VERTICAL := 2.7

static var _malla: ArrayMesh

var sitio := Transform3D.IDENTITY  ## donde esta en este paso de fisica; lo que se ve va interpolado

var _antes := Transform3D.IDENTITY ## donde estaba en el paso anterior
var _caras: Array[ShaderMaterial] = []
var _piso: ShaderMaterial
var _edad := 0.0
var _fin := -1.0
var _golpes: Array[Vector4] = []   ## punto del impacto en coordenadas del muro y segundos desde entonces
var _fuerzas: Array[float] = []    ## negativa si el golpe viene del lado de su duenno
var _vistos := {}                  ## personaje -> donde quedo en el paso anterior, en coordenadas del muro


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _malla == null:
		_malla = Celdas.muro(PackedInt32Array(FILAS), LADO, 0.02, CURVA, GROSOR)
	var m := MeshInstance3D.new()
	m.mesh = _malla
	m.extra_cull_margin = 2.5      # las losas se alejan al romperse
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# primero la cara del fondo y encima la de delante
	for s in ["res://sombreadores/muro_fondo.gdshader", "res://sombreadores/muro.gdshader"]:
		var q := ShaderMaterial.new()
		q.shader = load(s)
		q.render_priority = _caras.size()
		q.set_shader_parameter("curva", CURVA)
		q.set_shader_parameter("alto", ALTO)
		_caras.append(q)
	_caras[0].next_pass = _caras[1]
	m.material_override = _caras[0]
	add_child(m)
	_piso = _en_suelo(Vector2(ANCHO + 3.4, 4.6), 0.0, "res://sombreadores/muro_suelo.gdshader").material_override
	_piso.set_shader_parameter("curva", CURVA)
	_piso.set_shader_parameter("abre", ABRE)
	_piso.set_shader_parameter("grosor", GROSOR)
	if duenno:
		sitio = _delante(LEJOS)
		_antes = sitio
		global_transform = sitio
		aparta()   # protege ya, sin esperar al primer paso de fisica
	else:
		_edad = 1.0   # la muestra se dibuja ya formada
	_pinta()


## Plano pegado al suelo, por debajo del vidrio, con su sombreador
func _en_suelo(talla: Vector2, delante: float, sombreador: String) -> MeshInstance3D:
	var plano := PlaneMesh.new()
	plano.size = talla
	plano.center_offset = Vector3(0.0, 0.012, delante)
	var m := MeshInstance3D.new()
	m.mesh = plano
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := ShaderMaterial.new()
	q.shader = load(sombreador)
	q.render_priority = -1
	m.material_override = q
	add_child(m)
	return m


## Metros que hay que retirar la camara para que el muro quepa en esa pantalla
static func lejania(vista: Viewport) -> float:
	var v := vista.get_visible_rect().size
	return ALEJA if v.x >= v.y else ALEJA_VERTICAL


## Sitio que le toca ahora: delante de su duenno, hacia donde mira, con el pie en el suelo
func _delante(lejos: float) -> Transform3D:
	var giro := Basis(Vector3.UP, duenno.rotation.y)
	var p := duenno.global_position + giro.z * lejos
	var rayo := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 60.0, 1)
	var suelo := get_world_3d().direct_space_state.intersect_ray(rayo)
	if suelo:
		p.y = suelo["position"].y
	return Transform3D(giro, p)


func bloquea() -> bool:
	return _fin < 0.0


## Distancia al arco vista desde arriba: positiva por fuera, negativa del lado de su duenno
func _hondo(p: Vector3) -> float:
	return Vector2(p.x, p.z + CURVA).length() - CURVA


## Punto del muro mas cercano a `p`
func _cerca(p: Vector3) -> Vector3:
	var a := clampf(atan2(p.x, p.z + CURVA), -ABRE, ABRE)
	return Vector3(sin(a) * CURVA, clampf(p.y, 0.0, ALTO), cos(a) * CURVA - CURVA)


## Si queda enfrente del muro, por un lado o por otro, y no mas alla de sus extremos
func _abarca(p: Vector3, margen := 0.0) -> bool:
	return absf(atan2(p.x, p.z + CURVA)) < ABRE + margen


## Hacia fuera en ese punto del muro
func _fuera(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z + CURVA).normalized()


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	var p := sitio.affine_inverse() * pos
	if p.y > ALTO:
		return pos
	var c := _cerca(p)
	var d := Vector3(p.x - c.x, 0.0, p.z - c.z)
	var tope := GROSOR * 0.5 + radio_
	if d.length_squared() >= tope * tope:
		return pos
	d = d.normalized() if d.length() > 0.001 else _fuera(c)
	return sitio * Vector3(c.x + d.x * tope, p.y, c.z + d.z * tope)


## Avanza por el recorrido, visto desde el muro (que tambien puede moverse), a saltos de lo que falta para tocarlo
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
			var n := (u - c).normalized() if u.distance_to(c) > 0.001 else _fuera(c) * (1.0 if _hondo(p) >= 0.0 else -1.0)
			return {"punto": sitio * (c + n * GROSOR * 0.5), "normal": sitio.basis * n}
		s += maxf(falta, 0.02)
	return {}


## Antes de apartar a quien lo toca, devuelve a su lado a quien lo haya cruzado de un salto en un solo paso
## (un empujon muy fuerte, o el propio muro al girar con su duenno)
func aparta(salvo: Array[Luchador] = []) -> void:
	var dentro := sitio.affine_inverse()
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == duenno or e in salvo:
			continue
		var p := dentro * e.global_position
		var lado := 0.0
		if _primero:
			# al nacer barre hacia fuera a quien estaba entre los dos: no se queda encerrado con su duenno
			if p.z > 0.2 - LEJOS and _hondo(p) < 0.0 and _abarca(p):
				lado = 1.0
		elif _vistos.has(e):
			var h0 := _hondo(_vistos[e])
			var h1 := _hondo(p)
			if h0 * h1 < 0.0:
				var m: Vector3 = (_vistos[e] as Vector3).lerp(p, h0 / (h0 - h1))
				if m.y < ALTO and _abarca(m, e.radio / CURVA):
					p = m
					lado = signf(h0)
		if lado != 0.0:
			var c := _cerca(p)
			e.global_position = sitio * (Vector3(c.x, p.y, c.z) + _fuera(c) * lado * 0.01)
	super(salvo)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		_vistos[n] = dentro * (n as Luchador).global_position


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	var p := sitio.affine_inverse() * punto
	var lado := 1.0 if _hondo(p) >= 0.0 else -1.0
	var n := sitio.basis * _fuera(p) * lado
	_onda(p, fuerza * lado)
	_esquirlas(p, ESQUIRLA, 14)
	if duenno and duenno.marcador:
		duenno.marcador.texto(punto + n * 0.25, "BLOQUEADO", Color(0.12, 0.52, 0.47))


## Saltan por la cara que ve la camara: las celdas encendidas taparian las de la otra
func _esquirlas(p: Vector3, color: Color, cuantas: int) -> void:
	var ojo := get_viewport().get_camera_3d()
	var hacia := _fuera(p) * (1.0 if ojo == null or _hondo(sitio.affine_inverse() * ojo.global_position) >= 0.0 else -1.0)
	Efectos.chispas(get_parent(), sitio * (_cerca(p) + hacia * (GROSOR * 0.5 + 0.05)), sitio.basis * hacia, color, cuantas)


func _onda(p: Vector3, fuerza: float) -> void:
	_golpes.push_front(Vector4(p.x, p.y, p.z, 0.0))
	_fuerzas.push_front(fuerza)
	if _golpes.size() > 6:
		_golpes.pop_back()
		_fuerzas.pop_back()


func al_rozar(e: Luchador, _hacia: Vector3) -> void:
	var p := sitio.affine_inverse() * e.global_position
	_onda(_cerca(p + Vector3.UP * 0.95), 0.45 if _hondo(p) >= 0.0 else -0.45)


func deshace() -> void:
	_fin = 0.0


func _physics_process(dt: float) -> void:
	_antes = sitio
	if bloquea():
		_avanza(dt)
		aparta()


## El muro lanzado se mueve aqui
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
	var g := PackedVector4Array()
	var f := PackedFloat32Array()
	for i in 6:
		g.append(_golpes[i] if i < _golpes.size() else Vector4(0.0, 0.0, 0.0, 9.0))
		f.append(_fuerzas[i] if i < _fuerzas.size() else 0.0)
	for q in _caras:
		q.set_shader_parameter("forma", clampf(_edad / NACE, 0.0, 1.0))
		q.set_shader_parameter("rompe", rompe)
		q.set_shader_parameter("golpes", g)
		q.set_shader_parameter("fuerzas", f)
	_piso.set_shader_parameter("edad", _edad)
	_piso.set_shader_parameter("rompe", rompe)
