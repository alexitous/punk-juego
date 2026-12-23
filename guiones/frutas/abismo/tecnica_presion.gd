class_name TecnicaPresion
extends Tecnica
## Presion: un toque. Lanza una gota de agua negra que encierra al rival y lo aprieta tres veces: 8, 8 y 14.

const ALCANCE := 13.0
const RECARGA := 8.0
const FORMA := 0.14            ## segundos que tarda en cuajar entre las manos
const ACABA := 0.52
const ALEJA := 0.7

var gota: AbismoPresion
var _t := 0.0
var _lanzada := false
var _angulo := 0.0
var _blanco: Luchador


func _init() -> void:
	super("presion", "Presión")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_blanco = j.blanco(ALCANCE)
	if _blanco == null:
		j.avisa("SIN OBJETIVO")
		return
	activa = true
	recarga = espera
	_t = 0.0
	_lanzada = false
	var d := _blanco.global_position - j.global_position
	_angulo = atan2(d.x, d.z)
	j.apunta = _angulo
	j.postura(true, ALEJA, "empuja")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _lanzada and _t >= FORMA:
		_lanzada = true
		var frente := Vector3(sin(_angulo), 0.0, cos(_angulo))
		gota = AbismoPresion.new()
		gota.quien = j
		gota.blanco = _blanco if is_instance_valid(_blanco) else null
		gota.hacia = (frente + Vector3.UP * 0.55).normalized()   # sale por encima de la cabeza y baja hacia el: recta, la taparia quien la lanza
		gota.position = j.global_position + Vector3.UP * 2.35 + frente * 0.35
		j.get_parent().add_child(gota)
	elif _t >= ACABA:
		activa = false
		_blanco = null
		j.postura(false)
		if j.apunta == _angulo:
			j.apunta = NAN


func deja() -> void:
	_blanco = null


func paso() -> float:
	return 0.4


func muestra(padre: Node3D) -> void:
	AbismoPresion.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# alguien dentro de una esfera y cuatro flechas que la aprietan
	var g := maxf(3.0, r * 0.13)
	l.draw_arc(c, r * 0.66, 0.0, TAU, 36, col, g, true)
	l.draw_circle(c + Vector2(0.0, -r * 0.24), r * 0.15, col)
	l.draw_line(c + Vector2(0.0, -r * 0.08), c + Vector2(0.0, r * 0.34), col, r * 0.24, true)
	for i in 4:
		var d := Vector2.from_angle(PI * 0.25 + PI * 0.5 * i)
		var n := d.orthogonal()
		l.draw_colored_polygon(PackedVector2Array([c + d * r * 0.80, c + d * r * 1.16 + n * r * 0.24, c + d * r * 1.16 - n * r * 0.24]), col)
	return true
