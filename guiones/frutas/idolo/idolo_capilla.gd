class_name IdoloCapilla
extends Barrera
## Dos manos que se plantan a los lados de su duenno y se cierran sobre el como una capilla: por ahi no entra nada, venga de donde venga.
## Al abrirse apartan todo de golpe con una onda. Se deshacen en bloques y se borran solas.

enum Fase { CIERRA, CERRADA, ABRE, ROTA }

const CIERRA := 0.17           ## segundos en cerrarse; protege desde el primero
const ABRE := 0.15             ## desde que se abre hasta que sale la onda
const DESHACE := 0.50
const RADIO := 1.80            ## lo que no deja entrar, en planta
const ALTO := 3.5
const TALLA := 1.42            ## tres metros y medio de mano
const ONDA := 5.0
const DANO := 18.0
const EMPUJE := 10.0

var fase := Fase.CIERRA
var _t := 0.0
var _giro := 0.0               ## hacia donde mira la capilla: con una mano a cada lado de la pantalla, se ve a quien esta dentro
var _manos: Array[IdoloMano] = []
var _golpe := 0.0              ## 1 acaba de parar algo
var _lado := 1.0               ## por que lado
var _ficha: Choque.Ataque


static func crea(quien: Jugador) -> IdoloCapilla:
	var g := IdoloCapilla.new()
	g.duenno = quien
	g._giro = quien.camara.guinada + PI
	g.position = Vector3(quien.global_position.x, 0.0, quien.global_position.z)
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for derecha: bool in [true, false]:
		var m := IdoloMano.crea(derecha, TALLA)
		m.suelta = 1.0
		g._manos.append(m)
		g.add_child(m)
	quien.get_parent().add_child(g)
	g._coloca()
	return g


func bloquea() -> bool:
	return fase != Fase.ROTA


func _semi() -> Vector3:
	return Vector3(RADIO, ALTO, RADIO)


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	var d := Vector2(pos.x - global_position.x, pos.z - global_position.z)
	var tope := RADIO + radio_
	if d.length_squared() >= tope * tope or pos.y > ALTO:
		return pos
	d = d.normalized() if d.length() > 0.01 else Vector2(0.0, -1.0)
	return Vector3(global_position.x + d.x * tope, pos.y, global_position.z + d.y * tope)


## Media cascara de huevo: tambien para lo que cae del cielo
func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	var c := global_position
	var s := _semi()
	var e := s + Vector3.ONE * radio_
	var o := (a - c) / e
	var d := (b - a) / e
	var t := 0.0
	if o.length_squared() > 1.0:
		var aa := d.length_squared()
		var bb := o.dot(d)
		var det := bb * bb - aa * (o.length_squared() - 1.0)
		if aa < 1e-9 or det < 0.0:
			return {}
		t = (-bb - sqrt(det)) / aa
		if t < 0.0 or t > 1.0:
			return {}
	var n := (o + d * t).normalized() if o.length() > 0.01 else Vector3.UP
	return {"punto": c + n * s, "normal": (n / s).normalized()}


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	var n := (punto - global_position) * Vector3(1.0, 0.0, 1.0)
	n = n.normalized() if n.length() > 0.05 else Vector3.UP
	_golpe = 1.0
	_lado = signf(n.dot(_derecha()) + 0.001)
	_manos[0 if _lado > 0.0 else 1].destello = 1.0
	Efectos.chispas(get_parent(), punto + n * 0.1, n, IdoloCascotes.LAVA, 10)
	if duenno and duenno.marcador:
		duenno.marcador.texto(punto + n * 0.25 + Vector3.UP * 0.2, "BLOQUEADO", Color(0.62, 0.28, 0.08))


func _derecha() -> Vector3:
	return Vector3(sin(_giro), 0.0, cos(_giro)).cross(Vector3.UP)


## Se abre. Dentro de ABRE segundos sale la onda
func abre() -> void:
	if fase == Fase.CIERRA or fase == Fase.CERRADA:
		fase = Fase.ABRE
		_t = 0.0
		_ficha = Choque.nuevo(duenno, "plegaria", _anula, Choque.GOLPE)


## La onda ha topado con algo mas fuerte: las manos se rompen sin herir a nadie
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_rompe()


func _rompe() -> void:
	fase = Fase.ROTA
	_t = 0.0


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(duenno):
		queue_free()
		return
	if fase == Fase.ROTA:
		return
	global_position = Vector3(duenno.global_position.x, 0.0, duenno.global_position.z)
	aparta()
	if fase == Fase.CIERRA and _t >= CIERRA:
		fase = Fase.CERRADA
		_t = 0.0
		for s: float in [-1.0, 1.0]:
			Efectos.humo(get_parent(), global_position + _derecha() * s * 1.35 + Vector3.UP * 0.1, IdoloCascotes.POLVO, 5, 0.20, 2.6, 0.55, 0.3)
		(duenno as Jugador).camara.sacude(0.045, 0.25)
	elif fase == Fase.ABRE:
		_ficha.disco(global_position, ONDA, 2.4)
		if _t >= ABRE and _ficha.ahora():
			_ficha.vivo = false
			_onda()


func _onda() -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == duenno.bando or not e.en_pie() or e.intocable:
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		if d.length() > ONDA + e.radio * 0.5 or Barrera.detiene(get_tree(), global_position + Vector3.UP, e.pecho(), 0.0, duenno) != null:
			continue
		e.recibe(DANO, d if d.length() > 0.05 else Vector3.BACK, EMPUJE)
	IdoloCascotes.machaca(get_parent(), global_position, ONDA * 0.72, 1.6, 0.7)
	Efectos.aro(get_parent(), global_position, ONDA, IdoloCascotes.PIEDRA, 0.55, 0.12)
	(duenno as Jugador).camara.sacude(0.11, 0.45)
	_rompe()


func _process(dt: float) -> void:
	_golpe = maxf(0.0, _golpe - dt * 6.0)
	if fase == Fase.ROTA and _t > DESHACE:
		queue_free()
		return
	_coloca()


func _coloca() -> void:
	if is_instance_valid(duenno) and fase != Fase.ROTA:
		var p := duenno.get_global_transform_interpolated().origin
		global_position = Vector3(p.x, 0.0, p.z)
	# cuanto: 0 tumbadas y abiertas, 1 cerradas
	var cuanto := 1.0
	var lejos := 0.0
	match fase:
		Fase.CIERRA:
			var u := clampf(_t / CIERRA, 0.0, 1.0)
			cuanto = u * u
		Fase.CERRADA:
			lejos = -0.10 * exp(-_t * 16.0) * absf(sin(_t * 34.0))   # el choque de una palma con la otra
		Fase.ABRE:
			# aprieta un instante y se abre de golpe
			var u := clampf(_t / ABRE, 0.0, 1.0)
			cuanto = 1.0 + 0.10 * sin(minf(1.0, u / 0.35) * PI) - smoothstep(0.30, 1.0, u) * 0.86
		Fase.ROTA:
			cuanto = 0.14 - 0.10 * (1.0 - exp(-_t * 7.0))
	var derecha := _derecha()
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var m := _manos[i]
		var tiembla := derecha * s * _golpe * 0.10 * sin(_golpe * 40.0) if s == _lado else Vector3.ZERO
		var inclina := lerpf(-0.95, 0.17, cuanto)
		var dedos := Vector3.UP * cos(inclina) - derecha * s * sin(inclina)
		m.transform = IdoloMano.en(derecha * s * (lerpf(3.3, 1.12, cuanto) + lejos) + Vector3.UP * lerpf(0.9, 1.04, cuanto) + tiembla, dedos, -derecha * s, TALLA)
		m.pon(IdoloMano.ABIERTA)
		m.pon(IdoloMano.CUENCO, clampf(cuanto, 0.0, 1.0))
		m.destello = maxf(0.0, m.destello - 0.09)
		if fase == Fase.ROTA:
			m.suelta = clampf(_t / DESHACE, 0.0, 1.0)
		elif fase == Fase.CIERRA:
			m.suelta = 1.0 - clampf(_t / 0.12, 0.0, 1.0)
		else:
			m.suelta = 0.0
