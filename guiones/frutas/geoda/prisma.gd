class_name GeodaPrisma
extends Node3D
## Cristal que flota delante de la mano y lanza un rayo recto. En el primer enemigo se abre en tres rayos mas finos.
## Lo mueve y lo cierra TecnicaPrisma; cuando acaba se rompe y se borra solo.

const LARGO := 15.0
const NACE := 0.20             ## segundos en formarse antes de disparar
const CORRE := 75.0            ## metros por segundo a los que sale el rayo
const GRUESO := 0.135          ## medio ancho del rayo principal
const FINO := 0.070
const TICO := 0.2
const DANO := 3.0
const DANO_FINO := 1.5
const SALTA := 7.0             ## alcance de los rayos en que se abre
const ABANICO := 4.6           ## largo de los que no tienen a quien ir
const SIGUE := 7.0             ## lo deprisa que gira hacia el blanco
const DENTRO := 0.75           ## el rayo ya hiere desde el cuerpo, aunque se dibuje desde el cristal: nadie se libra por estar pegado

var quien: Jugador
var blanco: Luchador
var golpeados := 0             ## enemigos a los que alcanza ahora mismo
var alcance := 0.0             ## largo del rayo principal
var ficha: Choque.Ataque       ## la del rayo principal

var _t := 0.0
var _tico := 0.0
var _dir := Vector3.FORWARD
var _fin := -1.0
var _tramos: Array = []        ## [desde, hasta, medio ancho, acaba en punta]
var _cristal: MeshInstance3D
var _rayos: MultiMeshInstance3D
var _flores: MultiMeshInstance3D
var _q: ShaderMaterial
var _qc: ShaderMaterial
var _luz := 0.0
static var _cinta: ArrayMesh
static var _malla: ArrayMesh


static func crea(quien_: Jugador) -> GeodaPrisma:
	var g := GeodaPrisma.new()
	g.quien = quien_
	g._dir = quien_.global_basis.z
	g._monta()
	quien_.get_parent().add_child(g)
	return g


func _monta() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _malla == null:
		var c := GeodaCristal.new().cristal(GeodaCristal.en(Vector3(0.0, -0.25, 0.0)), 0.115, 0.50, 0.36, 6, 101, GeodaCristal.MAGENTA, 1.0, true)
		for i in 3:
			var a := TAU * i / 3.0
			c.cristal(GeodaCristal.en(Vector3(cos(a) * 0.19, -0.10 + 0.03 * i, sin(a) * 0.19), Vector3(cos(a) * 0.35, 1.0, sin(a) * 0.35), a), 0.034, 0.19, 0.4, 5, 110 + i, GeodaCristal.AMATISTA, 1.0, true)
		_malla = c.malla()
	if _cinta == null:
		_cinta = _tira(28)
	_qc = GeodaCristal.pintura(0.0046)
	_cristal = MeshInstance3D.new()
	_cristal.mesh = _malla
	_cristal.material_override = _qc
	_cristal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cristal.scale = Vector3.ONE * 0.01
	add_child(_cristal)
	_q = ShaderMaterial.new()
	_q.shader = load("res://sombreadores/geoda_rayo.gdshader")
	_rayos = _grupo(_cinta, _q)
	_flores = _grupo(GeodaCristal.flor(), GeodaCristal.pintura(0.0046))


func _grupo(malla: Mesh, q: ShaderMaterial) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true        # sin colores, en Compatibilidad COLOR llega a cero y la malla sale entera de tinta
	m.use_custom_data = true
	m.mesh = malla
	m.instance_count = 4
	for i in 4:
		m.set_instance_color(i, Color.WHITE)
		m.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	m.visible_instance_count = 0
	m.custom_aabb = AABB(Vector3(-24.0, -3.0, -24.0), Vector3(48.0, 12.0, 48.0))
	n.multimesh = m
	n.material_override = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Tira de `n` tramos: x de -0.5 a 0.5 a lo ancho, y de 0 a 1 a lo largo
static func _tira(n: int) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		for p: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var y := (i + p.y) / n
			s.set_uv(Vector2(p.x, y))
			s.set_normal(Vector3.BACK)
			s.add_vertex(Vector3(p.x - 0.5, y, 0.0))
	return s.commit()


## Donde flota: por delante de la mano extendida
func boca() -> Vector3:
	var esq := quien.transforma.get_skeleton()
	var mano := (esq.get_global_transform_interpolated() * esq.get_bone_global_pose(esq.find_bone("hand_r"))).origin
	var plano := Vector3(_dir.x, 0.0, _dir.z).normalized()
	# el largo del brazo cambia con la animacion: se fija la distancia al cuerpo para que no tiemble
	var c := quien.get_global_transform_interpolated().origin
	var lado := plano.cross(Vector3.UP)
	var d := mano - c
	# algo a la derecha: con la camara justo detras, el cuerpo taparia el rayo
	return c + plano * maxf(0.80, d.dot(plano) + 0.30) + lado * clampf(d.dot(lado) + 0.16, 0.10, 0.36) + Vector3.UP * clampf(d.y + 0.05, 1.15, 1.55)


## Primer enemigo que toca un rayo de `a` a `b`: [metros, enemigo] o []
func _choca(a: Vector3, b: Vector3, grueso: float, salvo: Luchador = null) -> Array:
	var mejor := []
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e == salvo or e.bando == quien.bando or not e.en_pie() or e.intocable:
			continue
		var pies := e.global_position
		var c := Geometry3D.get_closest_points_between_segments(a, b, pies + Vector3.UP * 0.25, pies + Vector3.UP * (e.alto - 0.15))
		if c[0].distance_to(c[1]) > e.radio + grueso:
			continue
		var u := maxf(0.05, a.distance_to(c[0]) - e.radio * 0.6)
		if mejor.is_empty() or u < mejor[0]:
			mejor = [u, e]
	return mejor


## Primera barrera ajena en ese camino: [punto, barrera] o []
func _tapa(a: Vector3, b: Vector3, grueso: float) -> Array:
	var mejor := []
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno == quien or not q.bloquea() or q.es_ataque():
			continue
		var c := q.corta(a, b, grueso)
		if not c.is_empty() and (mejor.is_empty() or a.distance_to(c["punto"]) < a.distance_to(mejor[0])):
			mejor = [c["punto"], q]
	return mejor


func _physics_process(dt: float) -> void:
	if _fin >= 0.0:
		return
	_t += dt
	var a := boca()
	blanco = quien.blanco(LARGO)
	var quiere := Vector3(-sin(quien.camara.guinada), 0.0, -cos(quien.camara.guinada))
	if blanco != null:
		quiere = blanco.pecho() - (a - _dir * DENTRO)
		quiere = quiere.normalized() if quiere.length() > 0.1 else _dir
	_dir = _dir.slerp(quiere, 1.0 - exp(-SIGUE * dt)).normalized() if _dir.dot(quiere) > -0.98 else quiere
	quien.apunta = atan2(_dir.x, _dir.z)
	if _t < NACE:
		return
	_tico -= dt
	var pega := _tico <= 0.0
	if pega:
		_tico += TICO
	_traza(a, pega)


## Busca hasta donde llega cada rayo y, si toca, hiere
func _traza(a: Vector3, pega: bool) -> void:
	alcance = minf(LARGO, CORRE * (_t - NACE))
	_tramos.clear()
	golpeados = 0
	var b := a + _dir * alcance
	var cuerpo := a - _dir * DENTRO
	var tapa := _tapa(cuerpo, b, GRUESO * 0.5)
	if not tapa.is_empty():
		b = tapa[0]
	var c := _choca(cuerpo, b, GRUESO)
	if ficha != null:
		ficha.tramo(cuerpo, b if c.is_empty() else cuerpo + _dir * maxf(DENTRO, c[0]), GRUESO)
		if pega and not ficha.ahora():
			return
	if c.is_empty():
		_tramos.append([a, b, GRUESO, tapa.is_empty()])
		if pega and not tapa.is_empty():
			(tapa[1] as Barrera).impacto(tapa[0], 0.5)
			if tapa[1] is Muralla:
				(tapa[1] as Muralla).alcanza(cuerpo, a + _dir * alcance, quien, ficha)
		return
	var e: Luchador = c[1]
	var p: Vector3 = cuerpo + _dir * maxf(DENTRO, c[0])
	_tramos.append([a, p, GRUESO, false])
	golpeados = 1
	# se abre en tres: primero hacia otros enemigos y lo que sobre, en abanico
	var otros: Array[Luchador] = []
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var o := n as Luchador
		if o != e and o.bando != quien.bando and o.en_pie() and not o.intocable and o.global_position.distance_to(e.global_position) < SALTA:
			otros.append(o)
	otros.sort_custom(func(x: Luchador, y: Luchador) -> bool: return x.global_position.distance_squared_to(e.global_position) < y.global_position.distance_squared_to(e.global_position))
	var sale := e.pecho()
	sale = sale.lerp(Vector3(sale.x, p.y, sale.z), 0.5)
	var plano := Vector3(_dir.x, 0.0, _dir.z).normalized()
	var libres := [0.0, 0.62, -0.62]
	for i in 3:
		var hasta: Vector3
		var o: Luchador = otros[i] if i < otros.size() else null
		if o != null:
			hasta = o.pecho()
			# quita del abanico el hueco mas cercano a este
			var g := plano.signed_angle_to((hasta - sale) * Vector3(1, 0, 1), Vector3.UP)
			libres.sort_custom(func(x: float, y: float) -> bool: return absf(x - g) < absf(y - g))
			libres.pop_front()
		else:
			var g: float = libres.pop_front()
			hasta = sale + plano.rotated(Vector3.UP, g) * ABANICO + Vector3.DOWN * 0.15
		var tapado := _tapa(sale, hasta, FINO * 0.5)
		if not tapado.is_empty():
			hasta = tapado[0]
			if pega:
				(tapado[1] as Barrera).impacto(hasta, 0.35)
		elif o != null:
			golpeados += 1
			hasta -= (hasta - sale).normalized() * o.radio * 0.5
			if pega:
				o.recibe(DANO_FINO, hasta - sale, 0.35)
		_tramos.append([sale, hasta, FINO, o == null and tapado.is_empty()])
	if pega:
		e.recibe(DANO, _dir, 0.6)
		quien.camara.sacude(0.012, 0.2)


func _process(dt: float) -> void:
	var cierra := 1.0
	if _fin >= 0.0:
		_fin += dt
		cierra = 1.0 - clampf(_fin / 0.12, 0.0, 1.0)
		if _fin > 0.12:
			queue_free()
			return
	_luz += dt
	_q.set_shader_parameter("reloj", _luz)
	var a := boca() if _fin < 0.0 else _cristal.position
	var k := clampf(_t / NACE, 0.0, 1.0)
	k = (1.0 - (1.0 - k) * (1.0 - k)) + 0.25 * sin(k * PI)
	_cristal.position = a + Vector3.UP * sin(_luz * 5.0) * 0.012
	_cristal.basis = Basis(Vector3.UP, _luz * (9.0 if _t > NACE else 3.0)).scaled(Vector3.ONE * maxf(0.01, k * (1.0 + 0.05 * sin(_luz * 31.0))))
	_cristal.visible = _fin < 0.0
	_qc.set_shader_parameter("encendido", 1.0 if _t > NACE else 0.0)
	# los rayos salen de la posicion que se ve, no de la del ultimo paso de fisica
	var n := _tramos.size()
	_rayos.multimesh.visible_instance_count = n
	var flores := 0
	for i in n:
		var s: Array = _tramos[i]
		var de: Vector3 = a if i == 0 else s[0]
		var v: Vector3 = s[1] - de
		var t := GeodaCristal.en(de, v if v.length() > 0.01 else Vector3.FORWARD)
		_rayos.multimesh.set_instance_transform(i, Transform3D(t.basis.scaled_local(Vector3(1.0, maxf(0.01, v.length()), 1.0)), de))
		_rayos.multimesh.set_instance_custom_data(i, Color(s[2] * cierra, i * 0.37, v.length(), 1.0 if s[3] else 0.0))
		if not s[3] and v.length() > 0.3:
			# donde pega, un ramillete que da vueltas y late
			var tam := (0.58 if i == 0 else 0.34) * (0.86 + 0.20 * absf(sin(_luz * 15.0 + i))) * cierra
			var f := GeodaCristal.en(s[1], -v, _luz * 7.0 + i)
			_flores.multimesh.set_instance_transform(flores, Transform3D(f.basis.scaled_local(Vector3.ONE * maxf(0.01, tam)), s[1] - v.normalized() * 0.05))
			flores += 1
	_flores.multimesh.visible_instance_count = flores


## Se suelta o se acaba el tiempo: el prisma se rompe y el rayo se estrecha
func cierra_ya() -> void:
	if _fin >= 0.0:
		return
	_fin = 0.0
	golpeados = 0
	GeodaTrozos.revienta(get_parent(), _cristal.position, 7, 0.12, 2.0, 0.24, _dir * 0.8, 0.7, 0.95)
