class_name ZarzaVaina
extends Tecnica
## Vaina: lanza una semilla que se vuelve una planta con cabeza de bulbo y dispara sola. Como mucho dos: la mas vieja se marchita.

const LEJOS := 4.0               ## metros a los que cae, hacia donde mira la camara
const LADEA := 17.0              ## grados hacia un lado, uno cada vez: justo delante la taparia el personaje
const MAXIMO := 2
const RECARGA := 4.0
const DESDE := 0.17              ## la toma "tira" empieza ya con el brazo subiendo...
const SUELTA := 0.17             ## ...y suelta la semilla a los tantos segundos
const ACABA := 0.42

var plantas: Array[ZarzaTorreta] = []

var _t := 0.0
var _lanzada := false
var _lado := 1.0


func _init() -> void:
	super("vaina", "Vaina")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_lanzada = false
	recarga = espera
	j._encarar = j.camara.guinada + PI
	ZarzaGesto.lanza(j, "tira", DESDE)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	var j := quien as Jugador
	if not _lanzada and _t >= SUELTA:
		_lanzada = true
		_siembra(j)
	if _t >= ACABA:
		activa = false
		ZarzaGesto.deja(j, "tira")


func _siembra(j: Jugador) -> void:
	plantas = plantas.filter(func(p: Variant) -> bool: return is_instance_valid(p) and p.viva())
	while plantas.size() >= MAXIMO:
		plantas.pop_front().marchita()
	_lado = -_lado if not plantas.is_empty() else -1.0
	var frente := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada)).rotated(Vector3.UP, deg_to_rad(LADEA) * _lado)
	var a := j.global_position + Vector3.UP * 0.6
	var lejos := LEJOS
	for n in j.get_tree().get_nodes_in_group(Barrera.GRUPO):   # con un muro delante cae a sus pies
		var q := n as Barrera
		var c := q.corta(a, a + frente * LEJOS, 0.35) if q.bloquea() and q.duenno != j else {}
		if not c.is_empty():
			lejos = clampf(a.distance_to(c["punto"]) - 0.2, 0.6, lejos)
	var p := ZarzaTorreta.new()
	p.quien = j
	p.position = Vector3(j.global_position.x, 0.0, j.global_position.z) + frente * lejos
	var esq := j.transforma.get_skeleton()
	p.sale = esq.global_transform * esq.get_bone_global_pose(esq.find_bone("hand_r")).origin
	p._mira = j.camara.guinada + PI
	j.get_parent().add_child(p)
	plantas.append(p)


func paso() -> float:
	return 0.7


func muestra(padre: Node3D) -> void:
	ZarzaTorreta.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# tallo en S, bulbo de lado y la espina que sale
	var p := PackedVector2Array()
	for i in 11:
		var u := i / 10.0
		p.append(c + r * Vector2(-0.38 - 0.22 * sin(u * PI), 1.0 - 1.05 * u))
	l.draw_polyline(p, col, r * 0.20, true)
	for s: float in [-1.0, 1.0]:
		l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(-0.38, 0.98), c + r * Vector2(-0.38 + s * 0.40, 0.56), c + r * Vector2(-0.38 + s * 0.66, 0.70)]), col)
	var bulbo_ := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		bulbo_.append(c + r * Vector2(-0.30 + 0.50 * cos(a), -0.36 + 0.40 * sin(a) * (1.0 - 0.35 * cos(a))))
	l.draw_colored_polygon(bulbo_, col)
	for i in 3:
		var o := Vector2(-0.62 + i * 0.26, -0.66 - 0.06 * (i % 2))
		l.draw_colored_polygon(PackedVector2Array([c + r * (o + Vector2(-0.10, 0.10)), c + r * (o + Vector2(-0.16, -0.30)), c + r * (o + Vector2(0.12, 0.06))]), col)
	l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(0.44, -0.50), c + r * Vector2(1.08, -0.36), c + r * Vector2(0.44, -0.22)]), col)
	return true
