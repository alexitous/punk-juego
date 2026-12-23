class_name Remaches
extends MultiMeshInstance3D
## Remaches al rojo en vuelo, con sus chispas y sus casquillos: una sola llamada de dibujo y ningun nodo por disparo.
## Los remaches los mueve este guion, que mira contra que dan. Lo demas lo mueve el sombreador desde su velocidad de salida.

const RADIO := 0.05
const TOPA := 0.13           ## radio con que choca con otros ataques
const GRUESO := 0.034
const LARGO := 0.85          ## lo que mide el trazo en vuelo
const RAPIDEZ := 34.0
const ALCANCE := 27.0        ## metros que recorre antes de perderse
const SUMA := 0.4            ## segundos de dano que junta cada numero

enum { REMACHE, CHISPA, CASQUILLO, TROZO }

var de: Luchador
var dano := 2.5
var empuja := 0.6
var salidas := 0             ## remaches disparados
var dados := 0               ## remaches que han dado en alguien
var parados := 0             ## remaches que ha parado una barrera

var _balas := 0              ## remaches que puede haber en el aire a la vez
var _sueltas := 0            ## chispas, casquillos y trozos
var _estado := PackedByteArray()          ## 0 libre, 1 vuela, 2 acaba de dar: se dibuja hasta el punto del golpe
var _antes := PackedVector3Array()
var _ahora := PackedVector3Array()
var _rumbo := PackedVector3Array()
var _lleva := PackedFloat32Array()
var _i := 0
var _reloj := 0.0
var _hasta := 0.0
var _cierra := false
var _pintura := ShaderMaterial.new()
var _suma := {}              ## luchador -> [dano sin escribir, segundos hasta escribirlo]
var _fichas: Array[Choque.Ataque] = []    ## una por remache, que se reutiliza: cada uno choca por su cuenta


static func crea(padre: Node, cerca: Vector3, balas := 14, sueltas := 48) -> Remaches:
	var r := Remaches.new(balas, sueltas)
	r.position = Vector3(cerca.x, 0.0, cerca.z)
	padre.add_child(r)
	return r


func _init(balas := 14, sueltas := 48) -> void:
	_balas = balas
	_sueltas = sueltas
	_estado.resize(balas)
	_antes.resize(balas)
	_ahora.resize(balas)
	_rumbo.resize(balas)
	_lleva.resize(balas)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = Explosion.bola(6, 5)
	multimesh.instance_count = balas + sueltas
	multimesh.visible_instance_count = balas
	for i in balas:
		_esconde(i)
	_pintura.shader = load("res://sombreadores/remache.gdshader")
	material_override = _pintura
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)


## desde: el hombro, para que nadie quede a salvo por estar mas cerca que la boca del canon
func dispara(desde: Vector3, boca: Vector3, rumbo: Vector3) -> void:
	var i := _estado.find(0)
	if i < 0:
		return
	salidas += 1
	while _fichas.size() < _balas:
		_fichas.append(Choque.nuevo(de, "rafaga", _anula.bind(_fichas.size())))
	_fichas[i].vivo = true
	_estado[i] = 1
	_antes[i] = boca
	_ahora[i] = boca
	_rumbo[i] = rumbo
	_lleva[i] = 0.0
	_avanza(i, desde, boca)


func vivos() -> int:
	return _balas - _estado.count(0)


func chispa(punto: Vector3, velocidad: Vector3, talla: float, dura: float) -> void:
	_suelta(CHISPA, punto, velocidad, talla, dura)


func casquillo(punto: Vector3, velocidad: Vector3) -> void:
	_suelta(CASQUILLO, punto, velocidad, 0.029, 0.75)


func trozo(punto: Vector3, velocidad: Vector3, talla: float, dura: float) -> void:
	_suelta(TROZO, punto, velocidad, talla, dura)


## No va a haber mas disparos: se borra cuando caiga lo que queda en el aire
func acaba() -> void:
	_cierra = true


func _suelta(tipo: int, punto: Vector3, v: Vector3, talla: float, dura: float) -> void:
	var i := _balas + _i
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, i + 1)
	multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, punto - position))
	multimesh.set_instance_color(i, Color(v.x, v.y, v.z, talla))
	multimesh.set_instance_custom_data(i, Color(_reloj, dura, randf(), tipo))
	_hasta = maxf(_hasta, _reloj + dura)
	_i = (_i + 1) % _sueltas


func _physics_process(dt: float) -> void:
	_escribe(dt)
	for i in _balas:
		if _estado[i] == 2:
			_estado[i] = 0
			_esconde(i)
		elif _estado[i] == 1:
			_antes[i] = _ahora[i]
			_avanza(i, _ahora[i], _ahora[i] + _rumbo[i] * RAPIDEZ * dt)
			_lleva[i] += RAPIDEZ * dt
			if _estado[i] == 1 and _lleva[i] > ALCANCE:
				_estado[i] = 2


## Mueve un remache de `a` a `b` y mira que hay por medio: barreras, luchadores y el suelo
func _avanza(i: int, a: Vector3, b: Vector3) -> void:
	var u := 1.0             # parte del camino hasta lo primero que toca
	var quien: Luchador = null
	var ab := b - a
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == de or e.bando == de.bando or not e.en_pie():
			continue
		var k := _toca(a, ab, e)
		if k < u:
			u = k
			quien = e
	if b.y < 0.0 and a.y > 0.0 and a.y / (a.y - b.y) < u:
		u = a.y / (a.y - b.y)
		quien = null
	var fin := a + ab * u
	var q := Barrera.detiene(get_tree(), a, fin, RADIO, de, 1.0, _fichas[i])
	if q == null:
		_fichas[i].tramo(a, fin, TOPA)
		if quien != null and not _fichas[i].ahora():
			return
	if q != null:
		var c := q.corta(a, fin, RADIO)
		parados += 1
		_golpe(i, c.get("punto", a), c.get("normal", -_rumbo[i]))
	elif quien != null:
		dados += 1
		_hiere(quien, _rumbo[i])
		_golpe(i, fin, -_rumbo[i])
	elif u < 1.0:
		_golpe(i, fin, Vector3.UP)
	else:
		_ahora[i] = b


## Diez numeros por segundo no se leen: el dano entra de uno en uno, pero se escribe sumado cada poco
func _hiere(e: Luchador, hacia: Vector3) -> void:
	var m := e.marcador
	e.marcador = null
	e.recibe(dano, hacia, empuja)
	e.marcador = m
	if not _suma.has(e):
		_suma[e] = [0.0, SUMA]
	_suma[e][0] += dano


func _escribe(dt: float) -> void:
	for e: Luchador in _suma.keys():
		_suma[e][1] -= dt
		if _suma[e][1] <= 0.0 or not e.en_pie():
			if e.marcador:
				e.marcador.texto(e.global_position + Vector3.UP * (e.alto + 0.15), "-%d" % roundi(_suma[e][0]), Color(0.93, 0.27, 0.2))
			_suma.erase(e)


## Parte del camino en que un remache entra en el cilindro de un luchador; 2 si no lo toca
func _toca(a: Vector3, ab: Vector3, e: Luchador) -> float:
	var r := e.radio + RADIO
	var o := Vector2(a.x - e.global_position.x, a.z - e.global_position.z)
	var d := Vector2(ab.x, ab.z)
	var largo := d.length_squared()
	var c := o.length_squared() - r * r
	var u := 0.0
	if c > 0.0:
		var m := o.dot(d)
		var det := m * m - largo * c
		if largo < 1e-9 or det < 0.0:
			return 2.0
		u = (-m - sqrt(det)) / largo
	var y := a.y + ab.y * u - e.global_position.y
	return u if u >= 0.0 and u <= 1.0 and y > 0.0 and y < e.alto else 2.0


## Se ha roto contra otro ataque
func _anula(punto: Vector3, _por: Choque.Ataque, i: int) -> void:
	_golpe(i, punto, -_rumbo[i])


func _golpe(i: int, punto: Vector3, normal: Vector3) -> void:
	_fichas[i].vivo = false
	_estado[i] = 2
	_ahora[i] = punto
	for k in 5:
		var d := (normal * 0.9 + Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 1.2), randf_range(-1.0, 1.0))).normalized()
		chispa(punto + d * 0.05, d * randf_range(2.6, 6.0), randf_range(0.09, 0.17), randf_range(0.14, 0.26))


## La pintura es solo suya: hay que soltarla antes que el nodo, o el motor protesta
func _exit_tree() -> void:
	material_override = null


func _esconde(i: int) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _process(dt: float) -> void:
	_reloj += dt
	_pintura.set_shader_parameter("reloj", _reloj)
	var f := Engine.get_physics_interpolation_fraction()
	for i in _balas:
		if _estado[i] > 0:
			var lado := _rumbo[i].cross(Vector3.UP).normalized()
			var p := _antes[i].lerp(_ahora[i], f)
			multimesh.set_instance_transform(i, Transform3D(Basis(lado, _rumbo[i], lado.cross(_rumbo[i])), p - position))
			# al salir, el trazo no puede asomar por detras de la boca
			multimesh.set_instance_color(i, Color(GRUESO, clampf(_lleva[i], GRUESO * 3.0, LARGO), 0.0, 0.0))
	if _cierra and _reloj > _hasta and vivos() == 0 and _suma.is_empty():
		queue_free()
