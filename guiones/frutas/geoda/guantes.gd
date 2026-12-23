class_name GeodaGuantes
extends Node
## Guanteletes de cristal sobre las dos manos. Cuelgan del personaje y se rompen solos cuando pasa su tiempo.

const MANOS := ["hand_l", "hand_r"]

var quien: Jugador
var quedan := 1.5
var _piezas := {}            ## hueso -> Node3D
var _late := {"hand_l": 0.0, "hand_r": 0.0}
static var _mallas := {}
static var _q: ShaderMaterial


## Los pone, o alarga los que ya lleve
static func pon(quien_: Jugador, dura: float) -> GeodaGuantes:
	for n in quien_.get_children():
		if n is GeodaGuantes and not n.is_queued_for_deletion():
			n.quedan = maxf(n.quedan, dura)
			return n
	var g := GeodaGuantes.new()
	g.quien = quien_
	g.quedan = dura
	quien_.add_child(g)
	for h: String in MANOS:
		g._piezas[h] = pieza(h)
		quien_.transforma.pon(h, g._piezas[h], false)
		GeodaCristal.viste(g._piezas[h], _q)
	return g


static func pieza(hueso: String) -> Node3D:
	if _q == null:
		_q = GeodaCristal.pintura(0.0046)
	if not _mallas.has(hueso):
		_mallas[hueso] = _forma(1.0 if hueso.ends_with("_r") else -1.0)
	var raiz := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = _mallas[hueso]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(m)
	GeodaCristal.viste(raiz, _q)
	return raiz


## +Y hacia los dedos; el dorso de la mano mira hacia X en la derecha y hacia -X en la izquierda
static func _forma(l: float) -> ArrayMesh:
	var g := GeodaCristal.new()
	g.cristal(GeodaCristal.en(Vector3(0.012 * l, -0.05, 0.0), Vector3(0.0, 1.0, 0.0), 0.5), 0.118, 0.29, 0.30, 6, 3, GeodaCristal.AMATISTA, 1.12)
	# nudillos
	for i in 4:
		var z := -0.078 + 0.052 * i
		g.cristal(GeodaCristal.en(Vector3(0.030 * l, 0.09, z), Vector3(0.10 * l, 1.0, z * 2.6), 0.7 * i), 0.047, [0.17, 0.215, 0.20, 0.155][i], 0.42, 5, 30 + i, GeodaCristal.MAGENTA)
	# dorso
	g.cristal(GeodaCristal.en(Vector3(0.06 * l, 0.03, 0.0), Vector3(1.0 * l, -0.35, 0.05), 0.2), 0.060, 0.215, 0.48, 6, 41)
	g.cristal(GeodaCristal.en(Vector3(0.05 * l, 0.07, 0.05), Vector3(0.9 * l, 0.15, 0.75), 0.9), 0.044, 0.165, 0.5, 5, 42)
	g.cristal(GeodaCristal.en(Vector3(0.05 * l, 0.06, -0.05), Vector3(0.9 * l, 0.05, -0.8), 0.1), 0.044, 0.175, 0.5, 5, 43)
	# puno del guantelete: puas hacia atras alrededor de la muneca
	for i in 5:
		var a := TAU * (i + 0.5) / 5.0
		var o := Vector3(cos(a), 0.0, sin(a))
		g.cristal(GeodaCristal.en(o * 0.055 + Vector3(0.0, 0.0, 0.0), o + Vector3(0.0, -0.95, 0.0), a), 0.043, [0.19, 0.15, 0.21, 0.16, 0.18][i], 0.5, 5, 50 + i)
	return g.malla()


## El guantelete de esa mano se hincha un momento: al pegar
func late(hueso: String) -> void:
	_late[hueso] = 1.0


func rompe() -> void:
	set_physics_process(false)
	for h: String in _piezas:
		var p: Node3D = _piezas[h]
		if not is_instance_valid(p):
			continue
		if p.is_inside_tree() and p.visible:
			GeodaTrozos.revienta(quien.get_parent(), p.global_transform * Vector3(0.0, 0.08, 0.0), 6, 0.12, 2.2, 0.20, Vector3.ZERO, 0.45, 1.0)
		p.visible = false
		if is_instance_valid(quien):
			quien.transforma.quita(h, p)
	_piezas.clear()
	queue_free()


func _physics_process(dt: float) -> void:
	quedan -= dt
	for h: String in _piezas:
		if _late[h] > 0.0 and is_instance_valid(_piezas[h]):
			_late[h] = maxf(0.0, _late[h] - dt / 0.26)
			(_piezas[h] as Node3D).get_child(0).scale = Vector3.ONE * (1.0 + 0.42 * sin(PI * minf(1.0, _late[h])))
	if quedan <= 0.0:
		rompe()
