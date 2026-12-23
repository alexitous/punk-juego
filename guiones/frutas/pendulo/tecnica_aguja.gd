class_name TecnicaAguja
extends Tecnica
## Aguja: cada toque lanza una manecilla que se clava y, un momento despues, repite el golpe. Se lanza andando.

const CADA := 0.3
const SALE := 0.06           ## del toque a que la suelta la mano
const MIRA := 0.45           ## segundos que sigue vuelto hacia el blanco

var agujas: PenduloAgujas
var _t := -1.0
var _mira := 0.0
var _angulo := NAN
var _otra := false


func _init() -> void:
	super("aguja", "Aguja")
	espera = CADA


func puede() -> bool:
	return lista   # un toque durante la recarga deja preparada la siguiente


func pulsa(quien: Luchador) -> void:
	if _t >= 0.0 or recarga > 0.0:
		_otra = true
	else:
		_empieza(quien as Jugador)


func _empieza(j: Jugador) -> void:
	activa = true
	recarga = espera
	_t = 0.0
	_otra = false
	_encara(j)
	j.gesto("lanza")


func _encara(j: Jugador) -> void:
	var b := j.blanco(PenduloAgujas.ALCANCE)
	var d := b.global_position - j.global_position if b != null else Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	_angulo = PenduloPiezas.mira(j, atan2(d.x, d.z))
	_mira = MIRA


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if _mira > 0.0:
		_mira -= dt
		if _mira <= 0.0:
			PenduloPiezas.deja_de_mirar(j, _angulo)
	if _t >= 0.0:
		_t += dt
		if _t >= SALE:
			_t = -1.0
			activa = false
			_lanza(j)
	elif _otra and recarga <= 0.0:
		_otra = false
		if j.repertorio.en_marcha() == null:   # si ya hay otra en marcha, el toque guardado se olvida
			_empieza(j)


func _lanza(j: Jugador) -> void:
	if not is_instance_valid(agujas) or agujas.is_queued_for_deletion():
		agujas = PenduloAgujas.new()
		agujas.quien = j
		j.get_parent().add_child(agujas)
	var b := j.blanco(PenduloAgujas.ALCANCE)
	var frente := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	if b != null:
		frente = b.global_position - j.global_position
		frente.y = 0.0
		frente = frente.normalized() if frente.length() > 0.01 else j.global_basis.z
	# el gesto extiende el brazo izquierdo
	var mano := j.global_position + Vector3.UP * 1.42 + frente * 0.75 + Vector3.UP.cross(frente) * 0.15
	var meta := j.global_position + frente * PenduloAgujas.ALCANCE
	if b != null:
		meta = b.pecho() + b.velocity * (mano.distance_to(b.pecho()) / PenduloAgujas.RAPIDEZ)
		meta += Vector3(randf_range(-0.12, 0.12), randf_range(-0.34, 0.14), randf_range(-0.12, 0.12))   # que no caigan todas en el mismo punto
	agujas.lanza(mano, meta)


func muestra(padre: Node3D) -> void:
	PenduloAgujas.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	var d := Vector2(1.0, -1.0).normalized()
	var n := d.orthogonal()
	lienzo.draw_line(c - d * r * 0.95, c + d * r * 0.12, col, g * 1.3, true)
	lienzo.draw_circle(c - d * r * 0.72, g * 1.5, col)
	lienzo.draw_arc(c + d * r * 0.32, r * 0.20, 0.0, TAU, 20, col, g, true)
	lienzo.draw_colored_polygon(PackedVector2Array([c + d * r * 0.50, c + d * r * 0.66 + n * r * 0.24, c + d * r * 1.15, c + d * r * 0.66 - n * r * 0.24]), col)
	for k: float in [-1.0, 1.0]:
		lienzo.draw_line(c - d * r * 0.80 + n * r * 0.42 * k, c - d * r * 0.20 + n * r * 0.42 * k, Color(col, col.a * 0.7), g * 0.8, true)
	return true
