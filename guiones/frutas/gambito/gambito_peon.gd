class_name GambitoPeon
extends Node3D
## Peon que brota y avanza en linea recta de casilla en casilla. Se rompe contra el primero que pilla; si llega a la ultima fila, corona:
## sale de el una dama que revienta. Se borra solo.

enum Fase { BROTA, ANDA, CORONA }

const CASILLAS := 7
const LADO := 1.0
const PASO := 0.082            ## segundos por casilla
const BROTA := 0.10
const RADIO := 0.42
const DANO := 8.0
const EMPUJE := 3.4
const CORONA := 0.32           ## segundos desde que llega hasta que la dama revienta
const CORONA_DANO := 14.0
const CORONA_RADIO := 2.5
const CORONA_EMPUJE := 6.0
const TALLA_DAMA := 0.80
const ASOMA := 0.15            ## segundos antes de reventar en que ya choca con otros ataques

var quien: Luchador
var hacia := Vector3.FORWARD
var fase := Fase.BROTA
var _t := 0.0
var _x := 0.0                  ## metros andados
var _pieza: GambitoPieza
var _dama: GambitoPieza
var _casillas: GambitoCasillas
var _ficha: Choque.Ataque


static func lanza(quien_: Luchador, origen: Vector3, hacia_: Vector3, claro: float) -> GambitoPeon:
	var g := GambitoPeon.new()
	g.quien = quien_
	g.hacia = hacia_
	g.position = Vector3(origen.x, 0.0, origen.z)
	g.rotation.y = atan2(hacia_.x, hacia_.z)
	g._pieza = GambitoPieza.crea("peon", claro)
	g._pieza.position.y = -GambitoTalla.ALTO["peon"]
	g.add_child(g._pieza)
	g._ficha = Choque.nuevo(quien_, "peon", g._anula)
	quien_.get_parent().add_child(g)
	var lista := []
	for i in CASILLAS + 1:
		var sale := maxf(0.0, BROTA + (i - 1.35) * PASO)
		lista.append([g.position + hacia_ * LADO * i, LADO, g.rotation.y, GambitoCasillas.GRANATE if i == CASILLAS else i % 2, sale, sale + 0.62])
	g._casillas = GambitoCasillas.crea(quien_.get_parent(), lista)
	return g


func _physics_process(dt: float) -> void:
	_t += dt
	match fase:
		Fase.BROTA:
			var u := clampf(_t / BROTA, 0.0, 1.0)
			_pieza.position.y = -GambitoTalla.ALTO["peon"] * (1.0 - u) * (1.0 - u)
			_mira(global_position, global_position + hacia * 0.05)
			if u >= 1.0 and fase == Fase.BROTA:
				fase = Fase.ANDA
				_t = 0.0
		Fase.ANDA:
			var antes := position
			var pasos := _t / PASO
			var i := floorf(pasos)
			var u := pasos - i
			_x = minf(CASILLAS, i + lerpf(u, smoothstep(0.0, 1.0, u), 0.8)) * LADO
			var ahora := position + hacia * (_x - _andado())
			# da un saltito en cada casilla y se vence hacia delante
			_pieza.position.y = 0.09 * sin(u * PI)
			_pieza.rotation.x = 0.16 * sin(u * PI)
			if not _mira(antes, ahora):
				return
			position = ahora
			if _x >= CASILLAS * LADO - 0.001:
				_corona()
		Fase.CORONA:
			_hazte_dama()


var _origen := Vector3.INF

func _andado() -> float:
	if _origen == Vector3.INF:
		_origen = position
	return (position - _origen).dot(hacia)


## Hiere al primero que toque entre esos dos puntos. false: se ha acabado
func _mira(a: Vector3, b: Vector3) -> bool:
	var alto := Vector3.UP * 0.65
	if Barrera.detiene(get_tree(), a + alto, b + alto, RADIO * 0.8, quien, 1.0, _ficha) != null:
		_rompe(-hacia * 1.6)
		return false
	if GambitoMano.libre(quien, a, hacia, a.distance_to(b), RADIO) < a.distance_to(b) - 0.001:   # una pared
		_rompe(-hacia * 1.6)
		return false
	_ficha.tramo(a + alto, b + alto, RADIO)
	for e in GambitoMano.rivales(quien):
		if e.global_position.y > 1.3 or GambitoMano.lejos(e, a, b) > RADIO + e.radio:
			continue
		if not _ficha.ahora():
			return false
		_ficha.vivo = false
		e.recibe(DANO, hacia, EMPUJE)
		Efectos.chispas(get_parent(), e.global_position + Vector3.UP * 0.8 - hacia * 0.3, -hacia + Vector3.UP * 0.5, GambitoPieza.COLOR_GRANATE, 9)
		if quien is Jugador:
			(quien as Jugador).camara.sacude(0.022, 0.2)
		position = b
		_rompe(hacia * 1.4)
		return false
	return true


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_rompe(-hacia * 1.8)


func _rompe(va: Vector3) -> void:
	_ficha.vivo = false
	set_physics_process(false)
	if is_instance_valid(_dama) and _dama.visible:
		_dama.astilla(10, 3.0, va)
	else:
		_pieza.astilla(7, 2.6, va)
	if is_instance_valid(_casillas):
		_casillas.recoge()
	queue_free()


## Ha llegado a la ultima fila
func _corona() -> void:
	fase = Fase.CORONA
	_t = 0.0
	_pieza.position.y = 0.0
	_pieza.rotation.x = 0.0
	_dama = GambitoPieza.crea("dama", _pieza.claro)
	_dama.scale = Vector3.ONE * 0.3
	add_child(_dama)
	Efectos.aro(get_parent(), global_position + Vector3.UP * GambitoCasillas.ENCIMA, 1.5, GambitoPieza.COLOR_GRANATE, 0.34, 0.18)


func _hazte_dama() -> void:
	var u := clampf(_t / CORONA, 0.0, 1.0)
	var k := clampf(u / 0.55, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0) + 0.16 * sin(k * PI)
	_pieza.visible = k < 0.5
	var tiembla := 1.0 + 0.06 * sin(_t * 90.0) * smoothstep(0.6, 1.0, u)
	_dama.scale = Vector3(tiembla, 1.0, tiembla) * TALLA_DAMA * maxf(0.3, k)
	_dama.destella(smoothstep(0.62, 1.0, u))
	if _t > CORONA - ASOMA:
		_ficha.disco(global_position, CORONA_RADIO, 2.2)
	if u < 1.0 or not _ficha.ahora():
		return
	_ficha.vivo = false
	for e in GambitoMano.rivales(quien):
		var d := GambitoMano.llano(e.global_position - global_position)
		if d.length() > CORONA_RADIO + e.radio * 0.5 or e.global_position.y > 2.4 or Barrera.detiene(get_tree(), global_position + Vector3.UP, e.pecho(), 0.0, quien) != null:
			continue
		e.recibe(CORONA_DANO, d if d.length() > 0.05 else hacia, CORONA_EMPUJE)
	GambitoCasillas.onda(get_parent(), global_position, CORONA_RADIO, rotation.y)
	Efectos.aro(get_parent(), global_position + Vector3.UP * GambitoCasillas.ENCIMA, CORONA_RADIO, GambitoPieza.COLOR_GRANATE, 0.42, 0.26)
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.4, Color(0.86, 0.80, 0.70), 8, 0.28, 4.2, 0.6, 0.6)
	if quien is Jugador:
		(quien as Jugador).camara.sacude(0.05, 0.3)
	_dama.destella(0.0)
	_dama.astilla(16, 5.4, Vector3.ZERO, 1.4)
	set_physics_process(false)
	queue_free()
