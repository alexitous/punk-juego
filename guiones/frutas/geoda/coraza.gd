class_name GeodaCoraza
extends Node
## Placas de cristal que crecen sobre el cuerpo: encaja mejor los golpes y nada lo mueve. Lleva la cuenta de lo que para, se enciende
## con cada golpe y revienta hacia fuera. Es un nodo del personaje: los estados vuelven a su valor aunque se cambie de fruta.

const DURA := 6.0
const ENCAJA := 0.3
const PASO := 0.8
const DANO := 12.0
const DEVUELVE := 0.6          ## parte de lo parado que se suma al dano
const TOPE := 45.0
const RADIO := 3.5
const EMPUJE := 9.0
const LLENA := 55.0            ## dano parado con el que ya estan encendidos todos los cristales (el del tope)
const AVISA := 1.0             ## segundos finales en que tiembla

## hueso -> segundo en que brota: de los pies a los hombros
const PARTES := {"calf_l": 0.0, "calf_r": 0.03, "lowerarm_l": 0.09, "lowerarm_r": 0.12, "spine_03": 0.17, "upperarm_l": 0.23, "upperarm_r": 0.26}

signal reventada

var quien: Jugador
var queda := DURA
var parado := 0.0              ## dano que se ha quedado en los cristales
var _t := 0.0
var _luz := 0.0
var _fogonazo := 0.0
var _antes := {}               ## estados del personaje antes de ponersela
var _piezas := {}
var _q: ShaderMaterial
static var _mallas := {}


static func pon(quien_: Jugador) -> GeodaCoraza:
	var g := GeodaCoraza.new()
	g.quien = quien_
	g._antes = {"encaja": quien_.encaja, "aplomo": quien_.aplomo}
	g._q = GeodaCristal.pintura(0.0044)
	quien_.encaja = ENCAJA
	quien_.aplomo = 0.0
	quien_.golpeado.connect(g._al_golpe)
	quien_.fruta_cambiada.connect(g.deshace)
	quien_.add_child(g)
	return g


static func malla(hueso: String) -> ArrayMesh:
	if not _mallas.has(hueso):
		_mallas[hueso] = _forma(hueso, 1.0 if hueso.ends_with("_r") else -1.0)
	return _mallas[hueso]


## Ejes de los huesos: +Y hacia la mano o el pie, +Z al frente del cuerpo y hacia fuera +X en la derecha y -X en la izquierda.
## El ultimo numero de cada cristal es a partir de que carga se enciende
static func _forma(hueso: String, l: float) -> ArrayMesh:
	var g := GeodaCristal.new()
	var c := func(b: float, m := 0.0) -> Color: return Color(m, 0.0, b)
	match hueso.substr(0, 5):
		"calf_":
			# espinilla: tres laminas que suben por delante y una rodillera
			g.cristal(GeodaCristal.en(Vector3(0.0, 0.36, 0.055), Vector3(0.0, -1.0, 0.20), 0.2), 0.066, 0.36, 0.34, 6, 61, c.call(0.55))
			g.cristal(GeodaCristal.en(Vector3(0.045 * l, 0.33, 0.035), Vector3(0.24 * l, -1.0, 0.16), 0.5), 0.048, 0.27, 0.4, 5, 62, c.call(0.25, 0.7))
			g.cristal(GeodaCristal.en(Vector3(-0.045 * l, 0.33, 0.035), Vector3(-0.20 * l, -1.0, 0.18), 0.1), 0.044, 0.23, 0.4, 5, 63, c.call(0.80))
		"lower":
			# antebrazo: escudo de tres cristales por fuera, con las puntas hacia el codo
			g.cristal(GeodaCristal.en(Vector3(0.035 * l, 0.21, 0.015), Vector3(0.26 * l, -1.0, 0.04), 0.3), 0.062, 0.34, 0.38, 6, 71, c.call(0.15))
			g.cristal(GeodaCristal.en(Vector3(0.030 * l, 0.19, 0.050), Vector3(0.18 * l, -0.8, 0.42), 0.8), 0.044, 0.23, 0.42, 5, 72, c.call(0.45, 0.8))
			g.cristal(GeodaCristal.en(Vector3(0.030 * l, 0.19, -0.040), Vector3(0.22 * l, -0.8, -0.38), 0.6), 0.044, 0.25, 0.42, 5, 73, c.call(0.70))
		"spine":
			# pecho: dos placas grandes, una gema en medio y dos cristales que suben hacia el cuello
			g.bloque(_placa(Vector3(0.082, 0.085, 0.130), Vector3(0.34, 0.10, 1.0), -0.10), Vector3(0.165, 0.055, 0.215), 81, c.call(0.35))
			g.bloque(_placa(Vector3(-0.082, 0.085, 0.130), Vector3(-0.34, 0.10, 1.0), 0.10), Vector3(0.165, 0.055, 0.215), 82, c.call(0.60))
			g.cristal(GeodaCristal.en(Vector3(0.0, -0.05, 0.150), Vector3(0.0, 1.0, 0.16), 0.0), 0.043, 0.23, 0.42, 6, 83, c.call(0.05, 1.0))
			g.bloque(_placa(Vector3(0.0, -0.075, 0.110), Vector3(0.0, -0.12, 1.0), 0.0), Vector3(0.21, 0.045, 0.115), 84, c.call(0.75))
		"upper":
			# hombro: racimo grande hacia fuera y arriba
			g.cristal(GeodaCristal.en(Vector3(0.010 * l, 0.02, 0.0), Vector3(0.80 * l, -0.80, 0.02), 0.2), 0.088, 0.32, 0.42, 6, 91, c.call(0.10))
			g.cristal(GeodaCristal.en(Vector3(0.015 * l, 0.03, 0.045), Vector3(0.90 * l, -0.28, 0.55), 0.7), 0.062, 0.24, 0.45, 5, 92, c.call(0.40, 0.8))
			g.cristal(GeodaCristal.en(Vector3(0.015 * l, 0.03, -0.045), Vector3(0.90 * l, -0.42, -0.60), 0.4), 0.062, 0.25, 0.45, 5, 93, c.call(0.65))
			g.cristal(GeodaCristal.en(Vector3(0.020 * l, 0.07, 0.0), Vector3(1.0 * l, 0.30, 0.05), 0.9), 0.056, 0.19, 0.45, 5, 94, c.call(0.85))
	return g.malla()


## Colocacion de una placa: el centro de su base, hacia donde mira y cuanto se ladea
static func _placa(donde: Vector3, mira: Vector3, ladea: float) -> Transform3D:
	var y := mira.normalized()
	var x := Vector3.UP.cross(y).normalized()
	return Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, ladea), donde)


static func pieza(hueso: String, q: ShaderMaterial) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla(hueso)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_surface_override_material(0, q)
	return m


func dano() -> float:
	return minf(TOPE, DANO + parado * DEVUELVE)


func _al_golpe(cantidad: float, direccion: Vector3) -> void:
	# llega ya con `encaja` puesto: lo que falta hasta el golpe entero es lo que han parado los cristales
	parado += cantidad * (1.0 - ENCAJA) / ENCAJA
	_fogonazo = 1.0
	var d := direccion
	d.y = 0.0
	Efectos.chispas(quien.get_parent(), quien.pecho() - d.normalized() * 0.36, -d.normalized(), GeodaCristal.COLOR_MAGENTA, 7)


func _physics_process(dt: float) -> void:
	_t += dt
	queda -= dt
	for h: String in PARTES:
		if _t >= PARTES[h] and not _piezas.has(h):
			var p := pieza(h, _q)
			_piezas[h] = p
			quien.transforma.pon(h, p, false)
			GeodaCristal.viste(p, _q)
	quien.frena(PASO, 0.1)
	_luz = move_toward(_luz, clampf(parado / LLENA, 0.0, 1.0), dt * 2.5)
	_fogonazo = maxf(0.0, _fogonazo - dt * 5.0)
	_q.set_shader_parameter("encendido", _luz)
	# al final parpadea para avisar
	var avisa := 0.0
	if queda < AVISA:
		avisa = 0.55 * absf(sin((AVISA - queda) * (AVISA - queda) * 14.0))
	_q.set_shader_parameter("destello", maxf(_fogonazo, avisa))
	if queda <= 0.0:
		revienta()


## Los cristales salen despedidos y hieren alrededor
func revienta() -> void:
	if is_queued_for_deletion():
		return
	Sonido.toca("geoda_rompe", quien.pecho())
	var mundo: Node3D = quien.get_parent()
	var centro := quien.global_position
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie():
			continue
		var d := e.global_position - centro
		d.y = 0.0
		if d.length() > RADIO or Barrera.detiene(quien.get_tree(), quien.pecho(), e.pecho(), 0.0, quien) != null:
			continue
		e.recibe(dano(), d if d.length() > 0.05 else quien.global_basis.z, EMPUJE)
	var fuerza := clampf(parado / LLENA, 0.0, 1.0)
	Destrozos.sacude(centro, RADIO, quien, "punos", 0.8 * fuerza)
	var lista := []
	for i in 26:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / 13.0
		var d := Vector3(cos(a), randf_range(-0.05, 0.75), sin(a)).normalized()
		var alto := randf_range(0.35, 1.5)
		var k := randf_range(0.75, 1.35)
		lista.append([centro + Vector3(d.x * 0.35, alto, d.z * 0.35), d * randf_range(6.0, 9.5) + Vector3.UP * 1.6, 0.085 * k, 0.34 * k, GeodaCristal.MAGENTA if randf() < 0.3 + fuerza * 0.5 else GeodaCristal.AMATISTA])
	GeodaTrozos.lanza(mundo, lista, 1.15, fuerza)
	Efectos.aro(mundo, centro, RADIO, GeodaCristal.COLOR_MAGENTA if fuerza > 0.5 else GeodaCristal.COLOR_AMATISTA, 0.42, 0.17)
	GeodaRaja.crater(mundo, centro, 2.4, 0.8)
	quien.camara.sacude(0.09 + 0.05 * fuerza, 0.45)
	_acaba(false)


## Sin estallido: los cristales encogen (cambio de fruta)
func deshace() -> void:
	if not is_queued_for_deletion():
		_acaba(true)


func _acaba(suave: bool) -> void:
	set_physics_process(false)
	_devuelve()
	for h: String in _piezas:
		if is_instance_valid(_piezas[h]):
			(_piezas[h] as Node3D).visible = suave
			quien.transforma.quita(h, _piezas[h])
	reventada.emit()
	queue_free()


func _devuelve() -> void:
	if _antes.is_empty() or not is_instance_valid(quien):
		return
	quien.encaja = _antes["encaja"]
	quien.aplomo = _antes["aplomo"]
	_antes.clear()


func _exit_tree() -> void:
	_devuelve()
