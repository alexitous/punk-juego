class_name TecnicaAvion
extends Tecnica
## Avion: cada toque lanza un avion de papel sin dejar de andar. El tercero de cada tres riza el rizo antes de llegar.

const CADA := 0.34
const SALE := 0.09             ## del toque a que lo suelta la mano
const ABRE := 0.075            ## radianes que sale desviado por cada metro que haya hasta el rival
const MIRA := 0.42             ## segundos que sigue vuelto hacia el blanco

var aviones: PliegoAviones
var _t := -1.0
var _mira := 0.0
var _otro := false
var _n := 0
var _lado := -1.0
var _angulo := NAN
var _j: Jugador


func _init() -> void:
	super("avion", "Avión")
	espera = CADA


func puede() -> bool:
	return lista   # un toque durante la recarga deja preparado el siguiente


func pulsa(quien: Luchador) -> void:
	if _t >= 0.0 or recarga > 0.0:
		_otro = true
	else:
		_empieza(quien as Jugador)


func _empieza(j: Jugador) -> void:
	_j = j
	activa = true
	recarga = espera
	_t = 0.0
	_otro = false
	var d := PliegoPapel.frente(j, PliegoAviones.ALCANCE)
	_angulo = atan2(d.x, d.z)
	j.apunta = _angulo
	_mira = MIRA
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if _mira > 0.0:
		_mira -= dt
		if _mira <= 0.0:
			_suelta_la_vista()
	if _t >= 0.0:
		_t += dt
		if _t >= SALE:
			_t = -1.0
			activa = false
			_lanza(j)
	elif _otro and recarga <= 0.0:
		_otro = false
		if j.repertorio.en_marcha() == null and j.puede_actuar():
			_empieza(j)


func _suelta_la_vista() -> void:
	_mira = 0.0
	if is_instance_valid(_j) and _j.apunta == _angulo:   # si otra habilidad mira a otro lado, manda ella
		_j.apunta = NAN


func _lanza(j: Jugador) -> void:
	if not is_instance_valid(aviones) or aviones.is_queued_for_deletion():
		aviones = PliegoAviones.new()
		aviones.quien = j
		j.get_parent().add_child(aviones)
	var b := j.blanco(PliegoAviones.ALCANCE)
	var d := PliegoPapel.frente(j, PliegoAviones.ALCANCE)
	# uno por cada lado, abiertos segun lo lejos que este el rival
	_lado = -_lado
	var mano := j.global_position + Vector3.UP * 1.46 + d * 0.65 + Vector3.UP.cross(d) * (0.12 + 0.24 * _lado)
	var meta := j.global_position + d * PliegoAviones.ALCANCE + Vector3.UP * 1.1
	if b != null:
		meta = b.pecho() + PliegoPapel.llano(b.velocity) * mano.distance_to(b.pecho()) / PliegoAviones.RAPIDEZ * 0.7
	_n += 1
	aviones.lanza(mano, meta, _n % 3 == 0, _lado * (clampf(mano.distance_to(b.pecho()) * ABRE, 0.05, 0.60) if b != null else 0.10))


func deja() -> void:
	_suelta_la_vista()


func muestra(padre: Node3D) -> void:
	PliegoAviones.muestra(padre)
	PliegoRestos.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# avion de papel de tres cuartos, con el ala de atras en sombra y su linea de puntos
	var pico := c + Vector2(1.02, -0.72) * r
	l.draw_colored_polygon(PackedVector2Array([pico, c + Vector2(-0.98, -0.26) * r, c + Vector2(-0.34, 0.02) * r]), col)
	l.draw_colored_polygon(PackedVector2Array([pico, c + Vector2(-0.16, 0.12) * r, c + Vector2(0.16, 0.76) * r]), col)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.34, 0.08) * r, c + Vector2(0.62, -0.42) * r, c + Vector2(-0.16, 0.14) * r, c + Vector2(-0.24, 0.52) * r]), Color(col, col.a * 0.55))
	for p: Vector2 in [Vector2(-0.48, 0.62), Vector2(-0.80, 0.84)]:
		l.draw_line(c + p * r, c + (p + Vector2(0.16, -0.13)) * r, col, maxf(2.5, r * 0.10), true)
	return true
