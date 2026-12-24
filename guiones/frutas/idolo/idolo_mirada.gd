class_name IdoloMirada
extends Node3D
## La mascara asoma por detras de quien la llama, se le pone por encima del hombro izquierdo, abre los ojos y echa dos chorros de lava
## que cruzan en diagonal, se juntan en el suelo y lo barren hacia donde se mira. La mueve y la cierra TecnicaMirada; despues se deshace y se borra sola.

const NACE := 0.34             ## segundos en subir y armarse
const ABRE := 0.14             ## y en abrir los ojos, antes del chorro
const ALCANCE := 14.0
const CERCA := 2.6             ## lo mas cerca que apunta
const TICO := 0.2
const DANO := 6.0
const TOPE := 60.0             ## lo mas que hace a cada uno
const RADIO := 1.35            ## de lo que quema donde cae
const GIRA := 6.5              ## lo deprisa que sigue la mirada
const CORRE := 15.0            ## metros por segundo a los que se acerca o se aleja la mancha
const TALLA := 0.90            ## tres metros y siete: lo mas que cabe entera en la pantalla sin tapar al rival
const ALTURA := 3.72           ## de los ojos
const NACE_EN := -1.5          ## metros por delante del personaje: nace detras...
const DELANTE := 2.8           ## ...y se pone aqui, o mas cerca si apunta cerca
const APARTA := 2.1            ## metros a la izquierda: justo encima, la barbilla y los chorros taparian al rival
const APARTA_VERTICAL := 1.2   ## con la pantalla en vertical no cabe tan lejos
const SE_VUELVE := 0.6         ## lo que gira la cara hacia donde quema
const FOGONAZO := 0.45         ## con mas, la piedra parece oro
const GRUESO := 0.23           ## medio ancho de cada chorro
const COMBA := Vector2(0.24, 0.20)    ## lo que se aparta cada chorro de la recta, hacia su lado y hacia arriba: es liquido
const RASTRO := 26             ## manchas que quedan a la vez
const VIVE := 1.5              ## segundos que arde cada una
const DESHACE := 0.55

var quien: Jugador
var blanco: Luchador
var golpeados := 0
var ficha: Choque.Ataque
var punto := Vector3.ZERO      ## donde caen los chorros
var hecho := {}                ## enemigo -> dano que lleva
var _t := 0.0
var _tico := 0.0
var _angulo := 0.0
var _lejos := CERCA
var _quiere := 8.0             ## a que distancia quiere mirar
var _delante := NACE_EN
var _fin := -1.0
var _mascara: IdoloMascara
var _chorros: MultiMeshInstance3D
var _corona: MeshInstance3D
var _manchas: MultiMeshInstance3D
var _sitios: Array = []        ## [donde, segundo en que nacio, tamanno, giro]
var _luz := 0.0
var _q: ShaderMaterial
static var _cinta: ArrayMesh
static var _malla_corona: ArrayMesh
static var _malla_mancha: ArrayMesh


static func crea(quien_: Jugador) -> IdoloMirada:
	var g := IdoloMirada.new()
	g.quien = quien_
	g._angulo = quien_.camara.guinada + PI
	g._monta()
	quien_.get_parent().add_child(g)
	g._apunta(0.0)
	g._coloca()
	return g


func _monta() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _cinta == null:
		_cinta = _tira(22)
		_malla_corona = _forma_corona()
		_malla_mancha = _forma_mancha()
	_mascara = IdoloMascara.crea(TALLA)
	_mascara.suelta = 1.0
	add_child(_mascara)
	_q = ShaderMaterial.new()
	_q.shader = load("res://sombreadores/idolo_chorro.gdshader")
	_chorros = _grupo(_cinta, _q, 2)
	_manchas = _grupo(_malla_mancha, IdoloMano.pintura(), RASTRO)
	_corona = MeshInstance3D.new()
	_corona.mesh = _malla_corona
	_corona.material_override = IdoloMano.pintura(0.0060)
	(_corona.material_override as ShaderMaterial).set_shader_parameter("calor", 0.75)
	_corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corona.visible = false
	add_child(_corona)


func _grupo(malla: Mesh, q: ShaderMaterial, cuantas: int) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = malla
	m.instance_count = cuantas
	for i in cuantas:
		m.set_instance_color(i, Color.WHITE)
		m.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	m.visible_instance_count = 0
	m.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	n.multimesh = m
	n.material_override = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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


## Salpicadura: lenguas de lava alrededor de un bulto. Radio 1
static func _forma_corona() -> ArrayMesh:
	var t := IdoloTalla.new(1.0, 31)
	t.bloque([IdoloTalla.seis(0.78, 0.0), IdoloTalla.seis(0.62, 0.22, 0.0, 0.0, 0.2), IdoloTalla.seis(0.26, 0.40, 0.0, 0.0, 0.4)], IdoloTalla.LAVA, true, 0.05, 2)
	for i in 8:
		var a := TAU * i / 8.0
		var k: float = [1.0, 0.68, 0.88, 0.58, 1.05, 0.72, 0.92, 0.62][i]
		t.donde = Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.62), Vector3(cos(a) * 0.62, 0.0, sin(a) * 0.62))
		t.bloque([IdoloTalla.cuadro(0.30, 0.34, -0.05), IdoloTalla.cuadro(0.22, 0.24, 0.42 * k), IdoloTalla.cuadro(0.03, 0.03, 0.98 * k)], IdoloTalla.LAVA, true, 0.0, 0)
	return t.malla()


## Charco pequenno con su borde quemado. Radio 1
static func _forma_mancha() -> ArrayMesh:
	var t := IdoloTalla.new(1.0, 37)
	for capa in 2:
		var c := PackedVector3Array()
		for i in 9:
			var a := TAU * i / 9.0
			var r: float = [1.0, 0.82, 0.96, 0.74, 1.02, 0.86, 0.92, 0.78, 0.98][i]
			c.append(Vector3(cos(a), 0.0, sin(a)) * (r if capa == 0 else r * 0.74) + Vector3.UP * 0.008 * capa)
		t._cara(c, Vector3.UP, IdoloTalla.HONDO if capa == 0 else IdoloTalla.LAVA)
	return t.malla()


func _pies() -> Vector3:
	return Vector3(quien.global_position.x, 0.0, quien.global_position.z)


func _hacia() -> Vector3:
	return Vector3(sin(_angulo), 0.0, cos(_angulo))


## Donde quiere mirar: al blanco o, si no hay, al punto del suelo que queda en mitad de la pantalla
func _apunta(dt: float) -> void:
	blanco = quien.blanco(ALCANCE)
	var angulo := quien.camara.guinada + PI
	var lejos := 0.0
	if blanco != null:
		var d := blanco.global_position - quien.global_position
		angulo = atan2(d.x, d.z)
		lejos = Vector2(d.x, d.z).length()
	else:
		var c := maxf(0.03, quien.camara.cabeceo)
		var retira := quien.camara.distancia + quien.camara.aleja
		lejos = (CamaraTercera.ALTURA + sin(c) * retira) / tan(c) - cos(c) * retira
	lejos = clampf(lejos, CERCA, ALCANCE)
	_quiere = lejos
	_angulo = lerp_angle(_angulo, angulo, 1.0 - exp(-GIRA * dt))
	if _t > NACE + ABRE:
		_lejos = move_toward(_lejos, lejos, CORRE * dt)
	quien.apunta = _angulo
	punto = _pies() + _hacia() * _lejos


func _physics_process(dt: float) -> void:
	if _fin >= 0.0:
		return
	if not is_instance_valid(quien):
		queue_free()
		return
	_t += dt
	_apunta(dt)
	if _t < NACE + ABRE:
		return
	_tico -= dt
	var pega := _tico <= 0.0
	if pega:
		_tico += TICO
	_quema(pega)


## Hasta donde llegan los chorros y a quien queman
func _quema(pega: bool) -> void:
	golpeados = 0
	var pecho := quien.pecho()
	var tapa := _tapa(pecho, punto + Vector3.UP * 0.5)
	if tapa != null:
		if pega:
			tapa.impacto(tapa.corta(pecho, punto + Vector3.UP * 0.5, 0.2).get("punto", punto), 0.6)
			if tapa is Muralla:
				(tapa as Muralla).alcanza(pecho, punto + Vector3.UP * 0.5, quien, ficha)
		var c := tapa.corta(pecho, punto + Vector3.UP * 0.5, 0.2)
		if not c.is_empty():
			punto = Vector3(c["punto"].x, 0.0, c["punto"].z)
			_lejos = maxf(0.8, Vector2(punto.x - pecho.x, punto.z - pecho.z).length())
	else:   # una pared tambien los para
		var r := PhysicsRayQueryParameters3D.create(pecho, punto + Vector3.UP * 0.5, 1)
		var p := get_world_3d().direct_space_state.intersect_ray(r)
		if not p.is_empty():
			punto = Vector3(p["position"].x, 0.0, p["position"].z) - _hacia() * 0.1
	if ficha != null:
		ficha.tramo(Vector3(pecho.x, 0.6, pecho.z), Vector3(punto.x, 0.6, punto.z), 0.45)
		ficha.bajo = 0.0
		ficha.alto = 2.4
		if pega and not ficha.ahora():
			return
	_mancha()
	if tapa != null:
		return
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable or e.global_position.y > 1.8:
			continue
		var d := e.global_position - punto
		d.y = 0.0
		if d.length() > RADIO + e.radio * 0.5:
			continue
		golpeados += 1
		var lleva: float = hecho.get(e, 0.0)
		if pega and lleva < TOPE:
			hecho[e] = lleva + DANO
			e.recibe(DANO, _hacia(), 0.7)
			e.frena(0.45, 0.35)
	if pega:
		Efectos.chispas(get_parent(), punto + Vector3.UP * 0.3, Vector3.UP, IdoloCascotes.LAVA, 9)
		quien.camara.sacude(0.022, 0.22)


func _tapa(a: Vector3, b: Vector3) -> Barrera:
	var mejor: Barrera = null
	var cuanto := INF
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno == quien or not q.bloquea() or q.es_ataque():
			continue
		var c := q.corta(a, b, 0.2)
		if not c.is_empty() and a.distance_to(c["punto"]) < cuanto:
			cuanto = a.distance_to(c["punto"])
			mejor = q
	return mejor


## Va dejando el suelo encendido por donde pasa
func _mancha() -> void:
	if _sitios.is_empty() or (_sitios[-1][0] as Vector3).distance_to(punto) > 0.55:
		_sitios.append([punto, _luz, randf_range(0.80, 1.10), randf() * TAU])
		if _sitios.size() > RASTRO:
			_sitios.pop_front()


## Se suelta o se acaba el tiempo: se cortan los chorros, cierra los ojos y se deshace
func cierra_ya() -> void:
	if _fin < 0.0:
		_fin = 0.0
		golpeados = 0


func _process(dt: float) -> void:
	_luz += dt
	if _fin >= 0.0:
		_fin += dt
		if _fin > maxf(DESHACE, VIVE):
			queue_free()
			return
	_coloca()


func _coloca() -> void:
	_q.set_shader_parameter("reloj", _luz)
	var cierra := clampf(_fin / 0.14, 0.0, 1.0) if _fin >= 0.0 else 0.0
	if is_instance_valid(quien) and _fin < 0.0:
		var p := quien.get_global_transform_interpolated().origin
		var u := clampf(_t / NACE, 0.0, 1.0)
		var sube := 1.0 - pow(1.0 - u, 3.0)
		var flota := sin(_luz * 2.2) * 0.05
		var tiembla := sin(_luz * 61.0) * 0.018 if _t > NACE + ABRE else 0.0
		_delante = lerpf(NACE_EN, clampf(_quiere - 2.4, -0.4, DELANTE), sube)
		var pantalla := get_viewport().get_visible_rect().size
		var aparta := (APARTA if pantalla.x >= pantalla.y else APARTA_VERTICAL) * sube
		_mascara.position = Vector3(p.x, lerpf(-1.2, ALTURA + p.y, sube) + flota, p.z) + _hacia() * _delante + _hacia().cross(Vector3.UP) * (tiembla - aparta)
		var alla := _pies() + _hacia() * _quiere - _mascara.position
		var giro := lerp_angle(_angulo, atan2(alla.x, alla.z), SE_VUELVE * sube)
		_mascara.basis = (Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, lerpf(-0.30, 0.10, sube))).scaled(Vector3.ONE * TALLA)
		_mascara.suelta = 1.0 - clampf(_t / (NACE * 0.8), 0.0, 1.0)
		var abre := clampf((_t - NACE) / ABRE, 0.0, 1.0)
		_mascara.parpado = abre
		_mascara.destello = FOGONAZO * maxf(0.0, 1.0 - absf(_t - NACE - ABRE) * 9.0)
		_mascara.boca = 0.55 * smoothstep(0.0, 1.0, abre)
		_mascara.calor = lerpf(0.4, 0.95, abre)
	else:
		_mascara.parpado = 1.0 - cierra
		_mascara.boca = 0.55 * (1.0 - cierra)
		_mascara.suelta = clampf((_fin - 0.10) / DESHACE, 0.0, 1.0)
	var chorrea := _t > NACE + ABRE and cierra < 1.0
	_chorros.multimesh.visible_instance_count = 2 if chorrea else 0
	_corona.visible = chorrea
	if chorrea:
		var ancho := GRUESO * (1.0 - cierra) * minf(1.0, (_t - NACE - ABRE) / 0.10 + 0.2)
		# salen de los ojos de la cara que se este viendo: la mascara tiene dos
		var cam := get_viewport().get_camera_3d()
		var cara := 1.0 if cam == null or (cam.global_position - _mascara.position).dot(_mascara.basis.z) > 0.0 else -1.0
		for i in 2:
			var s := 1.0 if i == 0 else -1.0
			var ojo := _mascara.transform * Vector3(IdoloMascara.OJO.x * s, IdoloMascara.OJO.y, IdoloMascara.OJO.z * cara)
			var v := punto + Vector3.UP * 0.12 - ojo
			var fuera := _mascara.basis.x.normalized() * s * COMBA.x + Vector3.UP * COMBA.y
			_chorros.multimesh.set_instance_transform(i, Transform3D(Basis(fuera, v, Vector3.BACK), ojo))
			_chorros.multimesh.set_instance_custom_data(i, Color(ancho, i * 0.43, v.length(), 0.0))
		var late := 0.92 + 0.13 * sin(_luz * 31.0)
		_corona.transform = Transform3D(Basis(Vector3.UP, floorf(_luz * 14.0) * 0.9).scaled(Vector3(1.25, 1.05 + 0.24 * sin(_luz * 43.0), 1.25) * late * (1.0 - cierra)), punto)
	# el suelo encendido: nace deprisa y se seca encogiendo
	var n := 0
	for i in _sitios.size():
		var s: Array = _sitios[i]
		var edad: float = _luz - s[1]
		if edad > VIVE:
			continue
		var k := minf(1.0, edad / 0.10 + 0.3) * (1.0 - smoothstep(VIVE * 0.45, VIVE, edad)) * float(s[2])
		_manchas.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, s[3]).scaled(Vector3(maxf(0.01, k), 1.0, maxf(0.01, k))), (s[0] as Vector3) + Vector3.UP * (0.014 + 0.0011 * i)))
		n += 1
	_manchas.multimesh.visible_instance_count = n
