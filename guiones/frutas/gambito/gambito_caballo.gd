class_name GambitoCaballo
extends Node3D
## Caballo gigante que salta en ele: dos casillas de frente subiendo y una de lado cayendo. Pasa por encima de todo; donde cae, hiere y aturde.
## Se queda un momento en su casilla y se hunde. Se borra solo.

enum Fase { BROTA, SUBE, CAE, QUIETO, SE_HUNDE }

const BROTA := 0.17
const SUBE := 0.33             ## segundos del lado largo de la ele
const CAE := 0.24              ## y del corto
const TARDA := BROTA + SUBE + CAE
const ALTURA := 1.9            ## con mas, la cabeza se sale de la pantalla
const RADIO := 2.2
const DANO := 24.0
const EMPUJE := 6.5
const ATURDE := 0.9            ## cualquier golpe ya para 0,55 s: con 0,6 no se notaria
const QUIETO := 0.55
const HUNDE := 0.32
const ASOMA := 0.15            ## segundos antes de caer en que ya choca con otros ataques
const CABE := 2.5              ## lado maximo de una casilla: mas lejos, la ele lleva mas casillas
const ANGULO := 0.4636476      ## atan(1/2): lo que se abre el lado largo respecto a la linea recta

var quien: Luchador
var fase := Fase.BROTA
var _t := 0.0
var _o := Vector3.ZERO         ## las tres puntas de la ele
var _c := Vector3.ZERO
var _d := Vector3.ZERO
var _larga := 0.0              ## hacia donde mira en cada lado
var _corta := 0.0
var _pieza: GambitoPieza
var _casillas: GambitoCasillas
var _ficha: Choque.Ataque


## Las tres puntas de una ele que acaba en `donde`: dos partes de frente y una de lado
static func ele(desde: Vector3, donde: Vector3, lado: float) -> PackedVector3Array:
	var d := GambitoMano.llano(donde - desde)
	if d.length() < 2.0:   # muy cerca: coge carrerilla desde mas atras
		d = (d.normalized() if d.length() > 0.05 else Vector3.FORWARD) * 2.0
		desde = donde - d
	var u := d.rotated(Vector3.UP, ANGULO * lado).normalized()
	return PackedVector3Array([Vector3(desde.x, 0.0, desde.z), GambitoMano.llano(desde) + u * d.length() * 0.8944272, Vector3(donde.x, 0.0, donde.z)])


static func lanza(quien_: Luchador, puntas: PackedVector3Array) -> GambitoCaballo:
	var g := GambitoCaballo.new()
	g.quien = quien_
	g._o = puntas[0]
	g._c = puntas[1]
	g._d = puntas[2]
	var u := g._c - g._o
	var v := g._d - g._c
	g._larga = atan2(u.x, u.z)
	g._corta = atan2(v.x, v.z)
	g.position = g._o
	g._pieza = GambitoPieza.crea("caballo", 0.0)
	g._pieza.position.y = -g._pieza.alto()
	g._pieza.rotation.y = g._larga
	g.add_child(g._pieza)
	g._ficha = Choque.nuevo(quien_, "caballo", g._anula)
	var mundo := quien_.get_parent()
	mundo.add_child(g)
	g._casillas = GambitoCasillas.crea(mundo, casillas(puntas))
	return g


## Las casillas de la ele, en orden; la ultima, granate
static func casillas(puntas: PackedVector3Array) -> Array:
	var u := puntas[1] - puntas[0]
	var v := puntas[2] - puntas[1]
	var parte := v.length()
	var m := maxi(1, ceili(parte / CABE))
	var lado := parte / m
	var giro := atan2(u.x, u.z)
	var lista := []
	var n := m * 3
	for i in n + 1:
		var p := puntas[0] + u.normalized() * lado * i if i <= m * 2 else puntas[1] + v.normalized() * lado * (i - m * 2)
		var sale := 0.0 if i == n else 0.02 + 0.40 * i / n
		lista.append([p, lado * 0.97, giro, GambitoCasillas.GRANATE if i == n else i % 2, sale, TARDA + 0.30 + 0.03 * i])
	return lista


func _physics_process(dt: float) -> void:
	_t += dt
	match fase:
		Fase.BROTA:
			var u := clampf(_t / BROTA, 0.0, 1.0)
			_pieza.position.y = -_pieza.alto() * pow(1.0 - u, 2.0)
			_pieza.rotation = Vector3(-0.30 * u, _larga, 0.0)     # se encabrita
			if u >= 1.0:
				_pasa(Fase.SUBE)
		Fase.SUBE:
			var u := clampf(_t / SUBE, 0.0, 1.0)
			position = _o.lerp(_c, lerpf(u, 1.0 - (1.0 - u) * (1.0 - u), 0.5)) + Vector3.UP * ALTURA * sin(u * PI * 0.5)
			_pieza.rotation = Vector3(-0.30 - 0.12 * sin(u * PI), lerp_angle(_larga, _corta, smoothstep(0.80, 1.0, u) * 0.5), 0.0)
			if u >= 1.0:
				_pasa(Fase.CAE)
		Fase.CAE:
			var antes := position
			var u := clampf(_t / CAE, 0.0, 1.0)
			position = _c.lerp(_d, smoothstep(0.0, 0.85, u)) + Vector3.UP * ALTURA * (1.0 - u * u)
			_pieza.rotation = Vector3(lerpf(-0.30, 0.34, u), lerp_angle(_larga, _corta, 0.5 + 0.5 * smoothstep(0.0, 0.35, u)), 0.0)
			if Barrera.detiene(get_tree(), antes + Vector3.UP, position + Vector3.UP * 0.6, 0.45, quien, 1.0, _ficha) != null:
				_anula(position, null)
				return
			if _t > CAE - ASOMA:
				_ficha.disco(_d, RADIO, 2.6)
			if u >= 1.0 and _ficha.ahora():
				_ficha.vivo = false
				_cae()
		Fase.QUIETO:
			# se aplasta al caer y se asienta
			var bota := exp(-_t * 12.0) * cos(_t * 32.0) * 0.17
			_pieza.scale = Vector3(1.0 + bota * 0.7, 1.0 - bota, 1.0 + bota * 0.7)
			_pieza.rotation = Vector3(-0.26 * sin(clampf(_t / 0.34, 0.0, 1.0) * PI), _corta, 0.0)
			if _t > QUIETO:
				_pieza.scale = Vector3.ONE
				_pasa(Fase.SE_HUNDE)
		Fase.SE_HUNDE:
			var u := clampf(_t / HUNDE, 0.0, 1.0)
			_pieza.position.y = -(_pieza.alto() + 0.1) * u * u
			if u >= 1.0:
				queue_free()


func _pasa(a: Fase) -> void:
	fase = a
	_t = 0.0


func _cae() -> void:
	_pasa(Fase.QUIETO)
	position = _d
	var mundo: Node3D = get_parent()
	for e in GambitoMano.rivales(quien):
		var d := GambitoMano.llano(e.global_position - _d)
		if d.length() > RADIO + e.radio * 0.5 or e.global_position.y > 2.4 or Barrera.detiene(get_tree(), _d + Vector3.UP, e.pecho(), 0.0, quien) != null:
			continue
		e.recibe(DANO, d if d.length() > 0.05 else _d - _c, EMPUJE)
		e.aturde(ATURDE)
	# el golpe corre por las casillas de alrededor
	var lista := []
	var lado := RADIO * 0.64
	for x in range(-1, 2):
		for z in range(-1, 2):
			var p := Vector3(x, 0.0, z).rotated(Vector3.UP, _corta) * lado
			var lejos := Vector2(x, z).length()
			lista.append([_d + p, lado * 0.97, _corta, GambitoCasillas.GRANATE if lejos == 0.0 else absi(x + z) % 2, 0.05 * lejos, 0.55 + 0.10 * lejos])
	GambitoCasillas.crea(mundo, lista)
	Efectos.aro(mundo, _d, RADIO + 0.5, GambitoPieza.COLOR_GRANATE, 0.42, 0.24)
	Efectos.humo(mundo, _d + Vector3.UP * 0.15, Color(0.86, 0.80, 0.70), 10, 0.32, 5.0, 0.7, 0.6)
	if quien is Jugador:
		(quien as Jugador).camara.sacude(clampf(0.12 - quien.global_position.distance_to(_d) * 0.005, 0.05, 0.11), 0.4)


## Una barrera o un ataque mas fuerte lo rompe en el aire
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_ficha.vivo = false
	set_physics_process(false)
	_pieza.astilla(15, 4.2)
	if is_instance_valid(_casillas):
		_casillas.recoge()
	queue_free()
