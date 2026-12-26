class_name CaracolCorredor
extends MoldeCorre
## Un caracol de carreras. Cada uno a su paso, y alguno se para a pensarselo; el que llega se le sube encima al rival.

const PASOS := [1.35, 1.95, 2.7]
const LARGO := 9.0
const DANO := 2.0
const GIRA := 1.5
const CADA := 0.42
const CHARCO := 0.34
const SECA := 7.0
const TALLA := 0.74

var dorsal := 1
var paso := 2.0
var _siesta := 9.0             ## cuando se para
var _ultimo := 0.0
var _malla: MeshInstance3D
var _fin := -1.0


static func suelta(j: Jugador, dorsal_: int, paso_: float, donde: Vector3, hacia: Vector3) -> CaracolCorredor:
	var c := CaracolCorredor.new()
	c.dorsal = dorsal_
	c.paso = paso_
	c.rapidez = paso_
	c.largo = LARGO
	c.radio = 0.34
	c.alto = 0.75
	c.aire = 0.8
	c.dano = DANO
	c.empuje = 0.3
	if randf() < 0.45:
		c._siesta = randf_range(0.7, 1.6)
	c.sale(j, "carrera", donde, hacia)
	return c


func _forma() -> void:
	_malla = ComunMalla.pieza(CaracolPiezas.corredor(dorsal), 0.0052)
	_malla.scale = Vector3.ONE * 0.01
	add_child(_malla)


func _anda(dt: float) -> void:
	# el que se para a dormir la siesta, y luego aprieta
	rapidez = 0.05 if t > _siesta and t < _siesta + 0.8 else paso * (1.25 if t > _siesta + 0.8 else 1.0) * (0.55 + 0.9 * absf(sin(t * 5.0)))
	var e := Comun.cercano(quien, global_position, 8.0)
	if e != null:
		var falta := va.signed_angle_to(Comun.llano(e.global_position - global_position).normalized(), Vector3.UP)
		gira(va.rotated(Vector3.UP, clampf(falta, -GIRA * dt, GIRA * dt)))
	if andado - _ultimo > CADA:
		_ultimo = andado
		CaracolBaba.suya(quien).vierte(global_position - va * 0.3, CHARCO, SECA)


func _da(e: Luchador) -> void:
	CaracolEncima.sube(quien, e, dorsal)


func _process(dt: float) -> void:
	if _fin >= 0.0:      # se mete en la concha y se va
		_fin += dt
		_malla.scale = Vector3.ONE * TALLA * maxf(0.001, 1.0 - _fin / 0.25)
		if _fin >= 0.25:
			queue_free()
		return
	var nace := Comun.brinca(t / 0.18, 0.25)
	var s := sin(t * 10.0) if rapidez > 0.2 else 0.25 * sin(t * 3.0)
	_malla.scale = Vector3(1.0 - 0.06 * s, 1.0 - 0.10 * s, 1.0 + 0.17 * s) * TALLA * maxf(0.01, nace)


func _llega() -> void:
	_fin = 0.0


func _rompe() -> void:
	if not dados.is_empty():      # se ha subido encima de alguien
		queue_free()
		return
	if is_inside_tree():
		ComunTrozos.revienta(get_parent(), global_position + Vector3.UP * 0.35, "cascara", [CaracolPiezas.CARAMELO, CaracolPiezas.CREMA], 7, 0.16, 3.0)
	queue_free()
