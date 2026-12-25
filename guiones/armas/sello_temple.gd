class_name SelloTemple
extends Node3D
## El sello de lacre que la voluntad deja en el suelo. Crece a los pies de quien carga el Mandato, se abre en una onda al soltarlo y, con la cumbre de
## Conquistador, se queda marcado. Tambien es el frente de aire de los punnetazos que no tocan. Todo sale de un solo sombreador (temple.gdshader).

enum { CARGA, ONDA, QUEDA, GOLPE }
const RAPIDEZ := 19.0          ## m/s a los que se abre la onda
const APAGA := 0.35
const T := RamaTemple.N
## `modo` del sombreador
const SELLO := 0.0
const FRENTE := 1.0
const AIRE := 3.0

static var _cuadro: PlaneMesh
static var _sombra: Shader

var quien: Jugador
var que := CARGA
var radio := 1.0
var fuerza := 1.0
var tarda := 0.0               ## segundos que espera antes de salir
var a_quien := Callable()      ## (rival, a_cubierto): lo que le hace a cada uno cuando le llega el frente, si no es un Mandato (TecnicaDeRodillas)

var _t := 0.0
var _mira := 0.0
var _q: ShaderMaterial
var _dados: Array[Luchador] = []


static func _pintura(modo: float) -> ShaderMaterial:
	if _sombra == null:
		_sombra = load("res://sombreadores/temple.gdshader")
	var q := ShaderMaterial.new()
	q.shader = _sombra
	q.set_shader_parameter("modo", modo)
	q.set_shader_parameter("color", RamaTemple.LACRE)
	q.set_shader_parameter("azar", randf())
	return q


static func cuadro() -> PlaneMesh:
	if _cuadro == null:
		_cuadro = PlaneMesh.new()
		_cuadro.size = Vector2(2.0, 2.0)
	return _cuadro


static func _nuevo(j: Jugador, que_: int, modo: float) -> SelloTemple:
	var s := SelloTemple.new()
	s.quien = j
	s.que = que_
	s._q = _pintura(modo)
	s.position = Vector3(j.global_position.x, maxf(0.0, j.global_position.y) + 0.035, j.global_position.z)
	var m := MeshInstance3D.new()
	m.mesh = cuadro()
	m.material_override = s._q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(m)
	return s


static func carga(j: Jugador) -> SelloTemple:
	var s := _nuevo(j, CARGA, SELLO)
	s._q.set_shader_parameter("denso", 0.74)
	s.crece(0.0)
	j.get_parent().add_child(s)
	s.reset_physics_interpolation()
	return s


## Cuanto va cargado: de un metro a dos
func crece(c: float) -> void:
	scale = Vector3(lerpf(0.7, 1.9, c), 1.0, lerpf(0.7, 1.9, c))
	_q.set_shader_parameter("t", c)
	_q.set_shader_parameter("vivo", 0.55 + 0.45 * c)


static func onda(j: Jugador, lejos: float, fuerza_: float, tarda_ := 0.0) -> SelloTemple:
	var s := _nuevo(j, ONDA, FRENTE)
	s.radio = lejos
	s.fuerza = fuerza_
	s.tarda = tarda_
	s.scale = Vector3(lejos, 1.0, lejos)
	s._q.set_shader_parameter("t", 0.0)
	s.visible = tarda_ <= 0.0
	if tarda_ <= 0.0:
		Sonido.toca("mandato", j.pecho(), 0.6 + 0.4 * fuerza_)
	j.get_parent().add_child(s)
	s.reset_physics_interpolation()
	return s


static func queda(j: Jugador) -> SelloTemple:
	var s := _nuevo(j, QUEDA, SELLO)
	s.radio = T["sello_radio"]
	s._q.set_shader_parameter("trazo", 0.020)
	s.scale = Vector3(s.radio, 1.0, s.radio)
	s._q.set_shader_parameter("t", 1.0)
	s._q.set_shader_parameter("vivo", 0.0)
	j.get_parent().add_child(s)
	s.reset_physics_interpolation()
	return s


## El aire que empuja un punnetazo, a la altura del pecho
static func golpe(j: Jugador, desde: Vector3, hacia: Vector3, lejos: float) -> void:
	var s := _nuevo(j, GOLPE, AIRE)
	s.position = desde + hacia * lejos * 0.5 + Vector3.UP * 1.2
	s.basis = Basis(Vector3.UP, atan2(hacia.x, hacia.z)).scaled_local(Vector3(0.75, 1.0, lejos * 0.5))
	j.get_parent().add_child(s)
	s.reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	_t += dt
	match que:
		CARGA:
			if not is_instance_valid(quien):
				queue_free()
				return
			position = Vector3(quien.global_position.x, maxf(0.0, quien.global_position.y) + 0.035, quien.global_position.z)
		ONDA:
			_abre_onda()
		QUEDA:
			_manda(dt)
		GOLPE:
			_q.set_shader_parameter("t", clampf(_t / 0.20, 0.0, 1.0))
			if _t >= 0.20:
				queue_free()


func _abre_onda() -> void:
	if _t < tarda:
		return
	visible = true
	var r := minf(radio, RAPIDEZ * (_t - tarda))
	_q.set_shader_parameter("t", r / radio)
	var sobra := (_t - tarda) - radio / RAPIDEZ
	_q.set_shader_parameter("vivo", clampf(1.0 - sobra / APAGA, 0.0, 1.0))
	if sobra >= APAGA:
		queue_free()
		return
	if sobra > 0.05 or not is_instance_valid(quien) or quien.dotes == null:
		return
	if a_quien.is_valid():
		_pasa_el_frente(r)
		return
	for e in _dentro(r):
		if not e in _dados:
			_dados.append(e)
			quien.dotes.voluntad.manda(e, fuerza)


## Una sola vez a cada uno, segun este cuando le pasa por encima: quien se ha puesto a cubierto ya no la recibe, aunque salga despues
func _pasa_el_frente(r: float) -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == quien.bando or not e.en_pie() or e in _dados:
			continue
		if Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() < r:
			_dados.append(e)
			if not e.intocable and absf(e.global_position.y - global_position.y) <= 3.0:
				a_quien.call(e, Barrera.tapado(quien, global_position + Vector3.UP * 1.1, e.pecho()))


## Los rivales a los que alcanza desde su centro, sin paredes ni barreras por medio
func _dentro(r: float) -> Array[Luchador]:
	var hay: Array[Luchador] = []
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == quien.bando or not e.en_pie() or e.intocable or absf(e.global_position.y - global_position.y) > 3.0:
			continue
		if Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() < r + e.radio and not Barrera.tapado(quien, global_position + Vector3.UP * 1.1, e.pecho()):
			hay.append(e)
	return hay


## El sello que se queda: dentro manda el
func _manda(dt: float) -> void:
	var dura: float = T["sello_dura"]
	_q.set_shader_parameter("vivo", minf(1.0, minf(_t * 4.0, (dura - _t) * 1.6)))
	if _t >= dura or not is_instance_valid(quien) or quien.dotes == null or not quien.en_pie():
		queue_free()
		return
	var v := quien.dotes.voluntad
	if Vector2(quien.global_position.x - global_position.x, quien.global_position.z - global_position.z).length() < radio:
		v.en_sello = 0.12
	_mira -= dt
	if _mira > 0.0:
		return
	_mira = Voluntad.CADA
	for e in _dentro(radio):
		v.dobla(e, Voluntad.pesa(quien.poderio(), v.cuenta(e)), Voluntad.CADA * 1.8)


## Copia quieta de cada forma, para compilar el sombreador durante la carga
static func muestra(padre: Node3D) -> void:
	for modo: float in [SELLO, FRENTE, 2.0, AIRE]:
		var m := MeshInstance3D.new()
		m.mesh = cuadro()
		m.material_override = _pintura(modo)
		m.material_override.set_shader_parameter("t", 0.5)
		padre.add_child(m)
