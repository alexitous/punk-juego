class_name TecnicaReptar
extends MoldeManten
## Reptar: se echa al suelo con la concha a cuestas y patina a toda prisa sobre la baba que va dejando. No hiere: es su manera de ir a los sitios.

const RAPIDEZ := 9.0
const COGE := 0.22             ## segundos en coger esa rapidez
const GIRA := 4.6              ## radianes por segundo
const CADA := 0.55             ## metros entre charco y charco
const ANCHO := 0.78
const SECA := 9.0
const TUMBA := 1.28            ## radianes que se echa hacia delante
const LADEA := 68.0            ## grados que lleva girada la concha: de canto, por detras, era una judia

var _dir := Vector3.FORWARD
var _ultimo := Vector3.INF
var _concha: ComunPegada
var _cuernos: ComunPegada


func _init() -> void:
	super("reptar", "Reptar")
	espera = 5.0
	dura = 2.5
	minimo = 0.3
	aleja = 0.0


func _empieza(j: Jugador) -> void:
	_dir = _quiere(j)
	_ultimo = Vector3.INF
	j.en_aire(true, "vuela")
	_concha = ComunPegada.pon(j, "spine_03", CaracolPiezas.concha(), ComunMalla.en(Vector3(0, 0.62, -0.10), Vector3(0, LADEA, 0), Vector3.ONE * 0.62), 1.0, 0.0056)
	_cuernos = ComunPegada.pon(j, "Head", CaracolPiezas.cuernos(), ComunMalla.en(Vector3(0, 0.06, 0.06)), 1.0, 0.0050)


## Hacia donde diga el joystick; si no dice nada, de frente
func _quiere(j: Jugador) -> Vector3:
	if j.entrada != null and j.entrada.vector.length() > 0.25:
		var v := j.entrada.vector
		return Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, j.camara.guinada).normalized()
	return Vector3(sin(j.rumbo), 0.0, cos(j.rumbo)) if activa else Comun.frente(j)


func mueve(quien: Luchador, v: Vector3, dt: float) -> Vector3:
	var j := quien as Jugador
	var falta := _dir.signed_angle_to(_quiere(j), Vector3.UP)
	_dir = _dir.rotated(Vector3.UP, clampf(falta, -GIRA * dt, GIRA * dt)).normalized()
	j.rumbo = atan2(_dir.x, _dir.z)
	return _dir * RAPIDEZ * smoothstep(0.0, COGE, t) + Vector3.UP * v.y + Comun.llano(j.empuje) * 0.5


func _mantiene(j: Jugador, _dt: float) -> void:
	j.vuelco = TUMBA * smoothstep(0.0, 0.16, t)
	if _ultimo == Vector3.INF or Comun.llano(j.global_position - _ultimo).length() >= CADA:
		_ultimo = j.global_position
		CaracolBaba.suya(j).vierte(j.global_position, ANCHO, SECA)


func _suelta(j: Jugador, _bien: bool) -> void:
	j.en_aire(false)
	j.vuelco = 0.0
	if is_instance_valid(_concha):
		_concha.quita()
	if is_instance_valid(_cuernos):
		_cuernos.quita()
	_concha = null
	_cuernos = null


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(CaracolPiezas.concha(), 0.0055))
	padre.add_child(ComunMalla.pieza(CaracolPiezas.cuernos()))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var hueco := CaracolPiezas.calado(activa)
	var p := PackedVector2Array()
	for q: Vector2 in SiestaMalla.curva([Vector2(-1.06, 0.66), Vector2(-0.30, 0.44), Vector2(0.40, 0.40), Vector2(0.56, -0.06), Vector2(0.86, -0.12), Vector2(0.98, 0.18), Vector2(0.80, 0.62), Vector2(0.40, 0.74), Vector2(-0.40, 0.74)], 3):
		p.append(c + r * q)
	l.draw_colored_polygon(p, col)
	CaracolPiezas.dibuja_espiral(l, c + r * Vector2(-0.10, -0.02), r * 0.56, col, hueco)
	for x: float in [0.72, 0.98]:
		l.draw_line(c + r * Vector2(0.78, 0.0), c + r * Vector2(x, -0.52), col, r * 0.09, true)
		l.draw_circle(c + r * Vector2(x, -0.58), r * 0.12, col)
	for i in 2:
		l.draw_line(c + r * Vector2(-1.06 + 0.10 * i, 0.10 + 0.26 * i), c + r * Vector2(-0.80 + 0.06 * i, 0.10 + 0.26 * i), col, r * 0.09, true)
	reloj(l, c, r, col)
	return true
