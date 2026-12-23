class_name VerbenaNata
extends Node3D
## Charco de nata: quien lo pisa se resbala, se va de culo al suelo y sigue deslizandose. Vale para todos, tambien para quien tiro la tarta.

const RADIO := 2.4
const DURA := 3.0                ## segundos resbalando
const NACE := 0.16
const SECA := 0.7
const EMPUJA := 6.6              ## m/s con que sale despedido
const TUMBA := 1.15              ## segundos hasta que se levanta
const TUMBA_A_EL := 0.8          ## y si es quien la tiro
const OTRA := 1.9                ## segundos hasta que el mismo puede volver a resbalar
const CULADA := 2.0              ## dano al dar con el culo en el suelo
const ANDA := 0.9                ## m/s: mas despacio no se resbala, salvo cuando le acaba de caer encima

var quien: Luchador
var resbalones := 0

var _t := 0.0
var _caidos := {}                ## personaje -> segundo en que resbalo
var _cayendo := {}               ## y los que todavia no han llegado al suelo
var _suelo: VerbenaSuelo
var _tarta: MeshInstance3D       ## lo que queda de ella, aplastada en medio
var _va := -7.0
var _alto := 1.0


static func abre(j: Luchador, donde: Vector3) -> VerbenaNata:
	var n := VerbenaNata.new()
	n.quien = j
	n.position = Vector3(donde.x, maxf(donde.y, 0.0), donde.z)
	n.rotation.y = randf() * TAU
	j.get_parent().add_child(n)
	return n


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_suelo = VerbenaSuelo.crea(VerbenaSuelo.NATA, RADIO, 0.0)
	add_child(_suelo)
	_tarta = VerbenaPiezas.pieza("tarta")
	add_child(_tarta)


func _physics_process(dt: float) -> void:
	_t += dt
	if _t >= DURA + SECA or not is_instance_valid(quien):
		queue_free()
		return
	for e: Variant in _cayendo.keys():
		if not is_instance_valid(e):
			_cayendo.erase(e)
		elif _t >= _cayendo[e]:
			_cayendo.erase(e)
			_da_en_el_suelo(e)
	if _t > DURA:
		return
	var r := RADIO * 0.88 * clampf(_t / NACE, 0.3, 1.0)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if not e.en_pie() or e.intocable or e.preso or e.aplomo <= 0.0 or absf(e.global_position.y - global_position.y) > 0.25 or _t - float(_caidos.get(e, -9.0)) < OTRA:
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		if d.length() > r or tapado(quien, global_position + Vector3.UP * 0.3, e.global_position + Vector3.UP * 0.3):
			continue
		var v := Vector3(e.velocity.x, 0.0, e.velocity.z)
		if v.length() < ANDA and _t > 0.30:
			continue
		_caidos[e] = _t
		_resbala(e, v.normalized() if v.length() >= ANDA else (d.normalized() if d.length() > 0.1 else Vector3.RIGHT))


func _resbala(e: Luchador, hacia: Vector3) -> void:
	resbalones += 1
	var dura := TUMBA_A_EL if e == quien else TUMBA
	if e == quien and e is Jugador:
		e.aturde(dura / (e as Jugador).aguante)
	else:
		e.aturde(dura)
		if e is Jugador:
			dura *= (e as Jugador).aguante
	e.empuje = hacia * EMPUJA * e.aplomo
	var c := VerbenaCuerpo.de(e)
	if c != null:
		c.resbala(maxf(dura, 0.6))
	_cayendo[e] = _t + VerbenaCuerpo.CAE + 0.03


func _da_en_el_suelo(e: Luchador) -> void:
	if not e.en_pie() or e.intocable:
		return
	e.recibe(CULADA, Vector3.ZERO, 0.0)
	Efectos.humo(get_parent(), e.global_position + Vector3.UP * 0.1, VerbenaPiezas.NATA, 6, 0.19, 3.0, 0.5, -3.0)
	if e is Jugador:
		(e as Jugador).camara.sacude(0.04, 0.2)


## Hay una barrera de otro entre los dos puntos: solo mira
static func tapado(de: Luchador, a: Vector3, b: Vector3) -> bool:
	for n in de.get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno != de and q.bloquea() and not q.es_ataque() and not q.corta(a, b, 0.0).is_empty():
			return true
	return false


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_suelo.abre = 1.0 - pow(1.0 - clampf(_t / NACE, 0.0, 1.0), 2.0) + 0.08 * sin(clampf((_t - NACE) / 0.25, 0.0, 1.0) * PI)
	_suelo.borra = clampf((_t - DURA) / SECA, 0.0, 1.0)
	# la tarta se aplasta, se pasa y se queda hecha una torta
	for paso in 2:
		_va += ((0.24 - _alto) * 700.0 - _va * 15.0) * dt * 0.5
		_alto += _va * dt * 0.5
	var hunde := smoothstep(DURA - 0.4, DURA + SECA * 0.7, _t)
	var alto := maxf(0.08, _alto)
	_tarta.transform = Transform3D(Basis.from_scale(Vector3(1.0 + (1.0 - alto) * 0.9, alto, 1.0 + (1.0 - alto) * 0.9) * lerpf(1.15, 0.5, hunde)), Vector3.UP * (0.04 - 0.35 * hunde))
