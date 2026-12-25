class_name TecnicaCentella
extends Tecnica
## Se convierte en rayo y cruza 9 m en zigzag hacia donde diga el joystick. Dos cargas. Hiere a quien pille cerca del camino.

const DISTANCIA := 9.0
const DURA := 0.20
const TRAMOS := 6
const VAIVEN := 0.62          ## metros que se sale a cada lado
const DANO := 14.0
const ANCHO := 0.9            ## a cuanto del camino alcanza
const ATURDE := 0.9           ## cualquier golpe ya para 0,55 s: con menos no se notaria
const CARGAS := 2
const VUELVE := 4.0           ## segundos en recuperar cada carga
const CUERPO := 0.5           ## hueco que deja con una barrera
const AGACHADO := 0.14        ## al llegar sale agachado este rato

var cargas := CARGAS
var estela: EstelaNimbo
var _t := 0.0
var _total := DURA
var _nudos := PackedVector3Array()
var _hasta := PackedFloat32Array()    ## metros recorridos en cada punto
var _heridos: Array[Luchador] = []
var _antes := Vector3.ZERO
var _topa := Vector3.INF             ## dentro de la pared contra la que acaba, si acaba en una
var _cabeza := -1
var _pide := false
var _agacha := 0.0
var _j: Jugador
var _ficha: Choque.Ataque


func _init() -> void:
	super("centella", "Centella")
	espera = VUELVE


## La recarga cuenta para la carga que falta: con otra en la mano se puede repetir
func puede() -> bool:
	return lista and cargas > 0


func pulsa(quien: Luchador) -> void:
	if activa:
		_pide = true
		return
	var j := quien as Jugador
	_j = j
	_pide = false
	activa = true
	cargas -= 1
	if recarga <= 0.0:
		recarga = VUELVE
	_t = 0.0
	_heridos.clear()
	_antes = j.global_position
	_ficha = Choque.nuevo(j, "centella", _anula.bind(j))
	var v := j.entrada.vector
	var dir := Vector3(v.x, 0.0, v.y).normalized().rotated(Vector3.UP, j.camara.guinada) if v.length() > 0.0 else TrazosNimbo.frente(j)
	_traza(j, dir)
	j.rumbo = atan2(dir.x, dir.z)
	j.intocable = true
	j.esconde(true)
	j.en_aire(true, "agacha")
	estela = EstelaNimbo.crea(j.get_parent(), _nudos)
	var p := j.pecho()
	var rayos := RayosNimbo.de(j.get_parent())
	rayos.rayo(p, p + Vector3.UP * 0.02, 0.0, 1.0, 0.85, 0.16, -0.034)
	_cabeza = rayos.rayo(p, p + Vector3.UP * 0.02, 0.0, 0.0, 0.62, _total + 0.12, -0.034)
	Efectos.humo(j.get_parent(), j.global_position + Vector3.UP * 0.5, Color(0.62, 0.68, 0.80), 7, 0.24, 2.4, 0.55)
	j.camara.sacude(0.03, 0.25)


## Zigzag hasta el final o hasta la primera barrera
func _traza(j: Jugador, dir: Vector3) -> void:
	_topa = Vector3.INF
	var p := j.global_position
	var lado := Vector3(dir.z, 0.0, -dir.x) * (1.0 if randf() < 0.5 else -1.0)
	_nudos = PackedVector3Array([p])
	for i in range(1, TRAMOS + 1):
		var s := 1.0 if i % 2 == 1 else -1.0
		var q := p + dir * DISTANCIA
		if i < TRAMOS:
			q = p + dir * DISTANCIA * (i + s * 0.16) / TRAMOS + lado * s * VAIVEN * randf_range(0.8, 1.2)
			if Escenario.actual and Escenario.actual.tapa(_nudos[-1] + Vector3.UP, q + Vector3.UP, CUERPO):
				q = p + dir * DISTANCIA * (i + s * 0.16) / TRAMOS      # junto a una casa, sin vaiven: si no, se acabaria en la primera esquina
		var a := _nudos[-1] + Vector3.UP
		var choca := {}
		var con: Barrera
		for n in j.get_tree().get_nodes_in_group(Barrera.GRUPO):
			var b := n as Barrera
			if b.duenno == j or not b.bloquea() or b.es_ataque():
				continue
			var c := b.corta(a, q + Vector3.UP, CUERPO)
			if not c.is_empty() and (choca.is_empty() or a.distance_to(c["punto"]) < a.distance_to(choca["punto"])):
				choca = c
				con = b
		if con != null:
			con.impacto(choca["punto"], 1.0)
			_topa = choca["punto"] - TrazosNimbo.llano(choca["normal"]).normalized() * 0.4
			q = choca["punto"] + TrazosNimbo.llano(choca["normal"]).normalized() * CUERPO
			q.y = p.y
			if q.distance_to(_nudos[-1]) > 0.05 or _nudos.size() == 1:
				_nudos.append(q)
			break
		_nudos.append(q)
	_hasta = PackedFloat32Array([0.0])
	for i in range(1, _nudos.size()):
		_hasta.append(_hasta[-1] + _nudos[i - 1].distance_to(_nudos[i]))
	# si lo corta una barrera, va igual de rapido y acaba antes
	_total = clampf(DURA * _nudos[0].distance_to(_nudos[-1]) / DISTANCIA, 0.04, DURA)


## Punto del camino al cabo de esa parte del tiempo: x, z y en w el numero de tramo con decimales
func _donde(u: float) -> Vector4:
	var m := _hasta[-1] * clampf(u, 0.0, 1.0)
	var i := 1
	while i < _hasta.size() - 1 and _hasta[i] < m:
		i += 1
	var f := clampf((m - _hasta[i - 1]) / maxf(_hasta[i] - _hasta[i - 1], 0.001), 0.0, 1.0)
	var p := _nudos[i - 1].lerp(_nudos[i], f)
	return Vector4(p.x, p.y, p.z, i - 1 + f)


func mueve(quien: Luchador, v: Vector3, dt: float) -> Vector3:
	var p := _donde((_t + dt) / _total)
	return Vector3((p.x - quien.global_position.x) / dt, minf(v.y, 0.0), (p.z - quien.global_position.z) / dt)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if cargas < CARGAS and recarga <= 0.0:
		cargas += 1
		recarga = VUELVE if cargas < CARGAS else 0.0
	if _agacha > 0.0:
		_agacha -= dt
		if _agacha <= 0.0 and not activa:
			j.en_aire(false)
	if not activa:
		return
	_t += dt
	var p := _donde(_t / _total)
	if is_instance_valid(estela):
		estela.avanza(p.w)
	var c := j.pecho()
	RayosNimbo.de(j.get_parent()).ajusta(_cabeza, c, c + Vector3.UP * 0.02)
	_ficha.tramo(_antes + Vector3.UP, j.global_position + Vector3.UP, CUERPO)
	_hiere(j, _antes, j.global_position)
	if not activa:   # la han parado
		return
	_antes = j.global_position
	if _t >= _total - 0.0001:
		if _topa != Vector3.INF:
			Destrozos.topa(j.global_position + Vector3.UP, Vector3(_topa.x, j.global_position.y + 1.0, _topa.z), j, _ficha)      # el rayo cae en la pared
		_termina(j)


func _hiere(j: Jugador, a: Vector3, b: Vector3) -> void:
	for e in TrazosNimbo.cerca(j, b, 3.0):
		if e in _heridos:
			continue
		var q := Geometry3D.get_closest_point_to_segment(TrazosNimbo.llano(e.global_position), TrazosNimbo.llano(a), TrazosNimbo.llano(b))
		if q.distance_to(TrazosNimbo.llano(e.global_position)) > ANCHO or TrazosNimbo.tapado(j, q + Vector3.UP, e.pecho()):
			continue
		if not _ficha.ahora():
			return
		_heridos.append(e)
		e.recibe(DANO, b - a, 2.0)
		e.aturde(ATURDE)
		var rayos := RayosNimbo.de(j.get_parent())
		rayos.rayo(q + Vector3.UP, e.pecho(), 0.16, 1.0, 0.5, 0.20)
		if e.en_pie():
			rayos.calambre(e, ATURDE)
		j.camara.sacude(0.05, 0.25)


## Un ataque mas fuerte la para donde se cruzan: vuelve a ser el, y ahi se queda
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	if activa:
		_pide = false
		_termina(j)
		Choque.recula(j, punto)


func _termina(j: Jugador) -> void:
	activa = false
	_ficha.vivo = false
	if is_instance_valid(estela):
		estela.llega()
	estela = null
	j.intocable = false
	j.esconde(false)
	_agacha = AGACHADO
	Efectos.chispas(j.get_parent(), j.global_position + Vector3.UP * 0.5, Vector3.UP, RayosNimbo.AMARILLO, 9)
	if _pide and cargas > 0:
		pulsa(j)


## Cambio de fruta mientras aun esta agachado
func deja() -> void:
	if _agacha > 0.0 and is_instance_valid(_j):
		_agacha = 0.0
		_j.en_aire(false)


func muestra(padre: Node3D) -> void:
	EstelaNimbo.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	TrazosNimbo.rayo(lienzo, c + Vector2(r * 0.22, -r * 0.18), r * 0.86, col, PI * 0.30)
	var g := maxf(3.0, r * 0.13)
	for q: Array in [[-0.62, -0.62, 0.42], [-0.98, -0.18, 0.40], [-0.80, 0.26, 0.40]]:
		var a := c + Vector2(r * q[0], r * q[1])
		lienzo.draw_line(a, a + Vector2(r * q[2], 0.0), col, g, true)
	# una bolita por carga
	for i in CARGAS:
		var p := c + Vector2(r * (-0.30 + 0.60 * i), r * 0.98)
		if i < cargas:
			lienzo.draw_circle(p, r * 0.20, Color(1.0, 0.83, 0.27, col.a) if not activa else col)
		lienzo.draw_arc(p, r * 0.20, 0.0, TAU, 20, col, maxf(2.0, r * 0.07), true)
	return true
