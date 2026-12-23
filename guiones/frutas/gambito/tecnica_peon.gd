class_name TecnicaPeon
extends Tecnica
## Peon: cada toque adelanta un peon hacia el blanco; seguidos, uno negro y uno blanco.

const RITMO := 0.42            ## segundos entre uno y otro
const SALE := 0.13             ## desde el toque hasta que brota
const DELANTE := 0.7           ## metros por delante y a un lado: si saliera de frente, lo taparia su espalda
const AL_LADO := 0.95
const ALCANCE := GambitoPeon.CASILLAS * GambitoPeon.LADO + 2.0
const RAPIDEZ := GambitoPeon.LADO / GambitoPeon.PASO

var _t := 0.0
var _dado := false
var _otro := false
var _claro := 1.0              ## el negro sale por la derecha y el blanco por la izquierda
var _d := Vector3.FORWARD
var _j: Jugador


func _init() -> void:
	super("peon", "Peón")


func puede() -> bool:
	return lista   # pulsar mientras sale uno encadena el siguiente


func pulsa(quien: Luchador) -> void:
	if activa:
		_otro = true
	else:
		_empieza(quien as Jugador)


func _empieza(j: Jugador) -> void:
	_j = j
	activa = true
	_t = 0.0
	_dado = false
	_otro = false
	_claro = 1.0 - _claro
	_apunta(j)
	j.gesto("lanza")


func _apunta(j: Jugador) -> void:
	_d = GambitoMano.hacia(j, ALCANCE, RAPIDEZ)
	j.apunta = atan2(_d.x, _d.z)


## De donde brota al blanco, en linea recta; sin blanco, al frente
func _rumbo(j: Jugador, donde: Vector3) -> Vector3:
	var e := j.blanco(ALCANCE)
	if e == null:
		return _d
	var d := GambitoMano.llano(e.global_position - donde)
	d += GambitoMano.llano(e.velocity) * clampf(d.length() / RAPIDEZ, 0.0, 0.6) * 0.8
	return d.normalized() if d.length() > 0.3 else _d


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _dado:
		_apunta(j)
		if _t >= SALE:
			_dado = true
			var donde := j.global_position + _d * DELANTE + _d.cross(Vector3.UP) * AL_LADO * (1.0 - 2.0 * _claro)
			GambitoPeon.lanza(j, donde, _rumbo(j, donde), _claro)
	if _t >= RITMO:
		if _otro and j.puede_actuar():
			_empieza(j)
		else:
			activa = false
			j.apunta = NAN


func paso() -> float:
	return 0.55


func deja() -> void:
	if activa and is_instance_valid(_j):
		_j.apunta = NAN
	activa = false


func muestra(padre: Node3D) -> void:
	var p := GambitoPieza.crea("peon")
	padre.add_child(p)
	var c := GambitoCasillas.crea(padre, [[padre.global_position, 1.0, 0.0, 1, -1.0, 99.0]])
	c.set_process(false)
	c._q.set_shader_parameter("reloj", 1.0)
	c.position = Vector3.ZERO
	var t := GambitoTrozos.lanza(padre, [[padre.global_position, Vector3.ZERO, 0.5, 1.0, false], [padre.global_position, Vector3.ZERO, 0.5, 0.0, true]])
	t.set_process(false)
	t.position = Vector3.ZERO


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	GambitoTalla.dibuja(lienzo, "peon", c + Vector2(r * 0.16, -r * 0.04), r * 1.0, col, GambitoMano.calado(activa))
	# lineas de avance
	for i in 3:
		var y := r * (0.62 - 0.52 * i)
		lienzo.draw_line(c + Vector2(-r * (1.02 - 0.10 * i), y), c + Vector2(-r * (0.52 + 0.02 * i), y), col, maxf(3.0, r * 0.12), true)
	return true
