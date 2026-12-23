class_name PliegoAviones
extends Node3D
## Los aviones de papel en el aire: salen de la mano plegandose, buscan un poco al rival y dejan una linea de puntos. Uno de cada tres riza el rizo.
## Al dar, o al acabarse el vuelo, se arrugan. Todos se dibujan en dos llamadas. El nodo se borra solo cuando no queda ninguno.

const MAXIMO := 8
const TALLA := 1.0             ## metros de largo: con 0,6 no se leia en un movil
const RAPIDEZ := 14.0
const ALCANCE := 15.0
const DANO := 4.0
const EMPUJE := 1.2
const GRUESO := 0.20           ## radio con el que toca
const PLIEGA := 0.16           ## segundos que tarda en ser avion
const GIRA := 2.3              ## radianes por segundo que puede torcer hacia el rival
const SUBE := 0.24             ## sale un poco hacia arriba y luego cae sobre el
const VE := 0.60               ## coseno del angulo hasta el que busca: unos 53 grados a cada lado
const MORRO := 0.58            ## radianes que lleva el morro por encima de su rumbo, y lo que va ladeado: asi se le ve el lomo.
const LADEO := 0.34            ## Recto y visto por detras, con su linea de puntos debajo, parecia una sombrilla
const RIZO := 0.62             ## segundos que dura el rizo
const ALTO_RIZO := 0.95        ## su radio
const CADA := 0.36             ## metros entre rayas de la linea de puntos
const RAYAS := 90
const SECA := 0.75             ## segundos que dura cada raya
const COLORES := [PliegoPapel.BERMELLON, PliegoPapel.AZUL, PliegoPapel.ESTRAZA]


class Uno:
	var t := 0.0
	var p := Vector3.ZERO
	var antes := Vector3.ZERO
	var dir := Vector3.FORWARD
	var hecho := 0.0
	var rizo := -1.0               ## segundo en que empieza el rizo; -1, no lo hace
	var alza := 0.0                ## angulo del rizo ahora
	var alza_antes := 0.0
	var ladea := 0.0
	var lado := 1.0                ## hacia que lado va ladeado
	var color := Color.WHITE
	var ficha: Choque.Ataque
	var raya := 0.0
	var numero := 0


var quien: Luchador
var vivos: Array[Uno] = []
var _lanzados := 0
var _rayas: Array[Array] = []      ## [transform, edad]
var _piezas: MultiMeshInstance3D
var _linea: MultiMeshInstance3D
static var _papel: ShaderMaterial
static var _tinta: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _papel == null:
		_papel = PliegoPapel.pintura({"usa_reves": 1.0, "grosor": 0.0066})
		_tinta = PliegoPapel.pintura()
	_piezas = PliegoPapel.copias(PliegoFiguras.avion(), MAXIMO, _papel)
	_linea = PliegoPapel.copias(PliegoFiguras.raya(), RAYAS, _tinta)
	add_child(_linea)
	add_child(_piezas)


## curva: radianes que sale desviado a un lado; luego tuerce hacia el rival y se le ve ir en arco, sin que lo tape quien lo lanza
func lanza(desde: Vector3, hacia: Vector3, rizo: bool, curva := 0.0) -> void:
	if vivos.size() >= MAXIMO:
		vivos.pop_front()
	var u := Uno.new()
	u.p = desde
	u.antes = desde
	u.dir = ((hacia - desde).normalized() + Vector3.UP * SUBE * minf(1.0, absf(curva) * 4.0)).normalized().rotated(Vector3.UP, curva)
	u.rizo = 0.20 if rizo else -1.0
	u.lado = -1.0 if curva < 0.0 else 1.0
	u.color = COLORES[_lanzados % 3]
	_lanzados += 1
	u.numero = _lanzados
	u.ficha = Choque.nuevo(quien, "avion", _anula.bind(u.numero))
	vivos.append(u)


## Otro ataque lo ha arrugado en el aire
func _anula(_punto: Vector3, _por: Choque.Ataque, numero: int) -> void:
	for u in vivos:
		if u.numero == numero:
			_arruga(u, -u.dir * 1.5)


func _arruga(u: Uno, va: Vector3) -> void:
	u.ficha.vivo = false
	vivos.erase(u)
	PliegoRestos.lanza(get_parent(), [[u.p, va + Vector3.UP * 2.2, 0.15, u.color]], 1.0)


func _physics_process(dt: float) -> void:
	for i in range(vivos.size() - 1, -1, -1):
		if i < vivos.size():
			_vuela(vivos[i], dt)
	for i in range(_rayas.size() - 1, -1, -1):
		_rayas[i][1] += dt
		if _rayas[i][1] > SECA:
			_rayas.remove_at(i)
	if vivos.is_empty() and _rayas.is_empty():
		queue_free()


func _vuela(u: Uno, dt: float) -> void:
	u.t += dt
	u.antes = u.p
	u.alza_antes = u.alza
	var a := u.p
	var va: Vector3
	if u.rizo >= 0.0 and u.t > u.rizo and u.t < u.rizo + RIZO:
		# el rizo: una vuelta entera en vertical, mientras avanza un poco
		u.alza = TAU * smoothstep(0.0, 1.0, (u.t - u.rizo) / RIZO)
		var gira := (u.alza - u.alza_antes) / dt
		var lado := u.dir.cross(Vector3.UP).normalized()
		va = u.dir.rotated(lado, u.alza) * gira * ALTO_RIZO + u.dir * 1.6
	else:
		u.alza = 0.0
		_busca(u, dt)
		var sale := smoothstep(0.0, PLIEGA, u.t)
		va = u.dir * RAPIDEZ * lerpf(0.35, 1.0, sale)
		if u.hecho > ALCANCE + 1.0 + (TAU * ALTO_RIZO if u.rizo >= 0.0 else 0.0):   # se queda sin fuerza y cabecea
			u.dir = (u.dir + Vector3.DOWN * 1.1 * dt).normalized()
	var b := a + va * dt
	if Barrera.detiene(get_tree(), a, b, 0.08, quien, 1.0, u.ficha) != null:
		_arruga(u, -u.dir * 2.0)
		return
	u.ficha.tramo(a, b, GRUESO)
	var tocado := _toca(a, b)
	if tocado != null:
		if u.ficha.ahora():
			tocado.recibe(DANO, u.dir, EMPUJE)
			Efectos.chispas(get_parent(), b, -u.dir, u.color, 7)
			if vivos.has(u):
				_arruga(u, -u.dir * 1.4)
			if quien is Jugador:
				(quien as Jugador).camara.sacude(0.010, 0.14)
		return
	u.p = b
	u.hecho += a.distance_to(b)
	u.raya += a.distance_to(b)
	if u.raya > CADA and u.t > PLIEGA * 0.7:
		u.raya = 0.0
		if _rayas.size() < RAYAS and va.length() > 0.5:
			_rayas.append([Transform3D(Basis.looking_at(-va.normalized(), Vector3.UP if absf(va.normalized().y) < 0.95 else Vector3.RIGHT).scaled_local(Vector3(0.052, 0.052, 0.22)), b - va.normalized() * 0.55), 0.0])
	if b.y < 0.10 or u.hecho > ALCANCE * 1.4 + (TAU * ALTO_RIZO if u.rizo >= 0.0 else 0.0) or u.t > 3.0:
		u.p.y = maxf(u.p.y, 0.12)
		_arruga(u, u.dir * 1.5)


## Tuerce un poco hacia el rival que tenga delante
func _busca(u: Uno, dt: float) -> void:
	var mejor: Luchador = null
	var nota := -INF
	for e in PliegoPapel.rivales(quien):
		if e.oculto or e.intocable:
			continue
		var d := e.pecho() - u.p
		var recto := d.normalized().dot(u.dir)
		# la distancia solo sirve para elegir entre varios: si contara para descartar, al que esta lejos no llegaria ninguno
		if d.length() < ALCANCE + 1.0 and recto > VE and recto - d.length() * 0.02 > nota:
			nota = recto - d.length() * 0.02
			mejor = e
	u.ladea = lerpf(u.ladea, 0.0, 1.0 - exp(-6.0 * dt))
	if mejor == null:
		return
	var quiere := (mejor.pecho() + Vector3.DOWN * 0.1 - u.p).normalized()
	var angulo := u.dir.angle_to(quiere)
	if angulo > 0.002:
		u.ladea = lerpf(u.ladea, clampf(-u.dir.cross(quiere).y * 5.0, -1.0, 1.0), 1.0 - exp(-10.0 * dt))
		u.dir = u.dir.rotated(u.dir.cross(quiere).normalized(), minf(angulo, GIRA * dt))


func _toca(a: Vector3, b: Vector3) -> Luchador:
	for e in PliegoPapel.rivales(quien):
		if e.intocable:
			continue
		var pie := e.global_position
		var par := Geometry3D.get_closest_points_between_segments(a, b, pie + Vector3.UP * 0.2, pie + Vector3.UP * (e.alto - 0.1))
		if par[0].distance_to(par[1]) < e.radio + GRUESO:
			return e
	return null


func _process(_dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var paso := get_physics_process_delta_time()
	var mm := _piezas.multimesh
	mm.visible_instance_count = vivos.size()
	for i in vivos.size():
		var u := vivos[i]
		var lado := u.dir.cross(Vector3.UP).normalized()
		var sale := clampf(u.t / PLIEGA, 0.0, 1.0)
		var hacia := u.dir.rotated(lado, lerpf(u.alza_antes, u.alza, f) + MORRO * sale)
		var arriba := lado.cross(hacia)
		var talla := TALLA * lerpf(0.75, 1.0, sale)
		mm.set_instance_transform(i, Transform3D((Basis(-lado, arriba, hacia) * Basis(Vector3.BACK, u.ladea + LADEO * u.lado * sale)).scaled_local(Vector3.ONE * talla), u.antes.lerp(u.p, f)))
		mm.set_instance_color(i, u.color)
		mm.set_instance_custom_data(i, Color(1.0 - PliegoPapel.a_golpes((u.t + f * paso) / PLIEGA, 2), 0.0, 0.0, 0.0))
	var l := _linea.multimesh
	l.visible_instance_count = _rayas.size()
	for i in _rayas.size():
		var q: Transform3D = _rayas[i][0]
		var k := 1.0 - smoothstep(0.55, 1.0, _rayas[i][1] / SECA)
		l.set_instance_transform(i, Transform3D(q.basis.scaled_local(Vector3.ONE * maxf(k, 0.001)), q.origin))
		l.set_instance_color(i, PliegoPapel.NOCHE)
		l.set_instance_custom_data(i, Color(0, 0, 0, 0))


## Copia quieta para compilar el sombreador
static func muestra(padre: Node3D) -> void:
	var a := PliegoAviones.new()
	padre.add_child(a)
	a.set_process(false)
	a.set_physics_process(false)
	for n: MultiMeshInstance3D in [a._piezas, a._linea]:
		n.multimesh.visible_instance_count = 1
		n.multimesh.set_instance_transform(0, Transform3D())
		n.multimesh.set_instance_color(0, Color.WHITE)
		n.multimesh.set_instance_custom_data(0, Color(0.3, 0.0, 0.0, 0.0))
