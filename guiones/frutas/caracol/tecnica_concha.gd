class_name TecnicaConcha
extends MoldeManten
## Concha: se mete entero dentro. No le hacen nada, pero cada golpe lo manda seis metros rodando por donde venia; rebota en las paredes y atropella a quien pille.
## Si ha rodado mucho, sale mareado.

const EMPUJON := 9.4           ## metros por segundo con que sale: seis metros
const FRENA_ := 7.2
const BOTE := 0.85
const DANO := 5.0
const ATROPELLA := 2.4         ## mas despacio ya no hiere
const MAREA := 9.0             ## metros rodados desde los que se marea
const MAREADO := 0.7
const GUARDA := 0.20

var concha: CaracolConcha
var va := Vector3.ZERO
var rodado := 0.0
var _dados := {}
var _ultimo := -9.0


func _init() -> void:
	super("concha", "Concha")
	espera = 8.0
	dura = 4.0
	minimo = 0.3
	anda = 0.0


func _empieza(j: Jugador) -> void:
	va = Vector3.ZERO
	rodado = 0.0
	_ultimo = -9.0
	_dados.clear()
	j.esconde(true)
	j.encaja = 0.0
	j.aplomo = 0.0
	concha = CaracolConcha.mete(j)
	concha.al_golpe = _en_la_concha
	if not j.golpeado.is_connected(_golpeado):
		j.golpeado.connect(_golpeado)


## Un golpe que ha parado la concha: sale por el lado contrario
func _en_la_concha(punto: Vector3) -> void:
	if is_instance_valid(_j):
		_empuja(Comun.llano(_j.global_position - punto))


## Uno que no pregunta por barreras y le habria dado a el
func _golpeado(_cuanto: float, dir: Vector3) -> void:
	if is_instance_valid(concha):
		concha._bota = 1.0
		Sonido.toca("caracol_concha", concha.global_position)
	_empuja(Comun.llano(dir))


func _empuja(dir: Vector3) -> void:
	if not activa or t - _ultimo < GUARDA:
		return
	_ultimo = t
	va = (dir.normalized() if dir.length() > 0.05 else Vector3.BACK) * EMPUJON
	_dados.clear()
	if is_instance_valid(_j):
		_j.camara.sacude(0.03, 0.2)


func mueve(quien: Luchador, v: Vector3, dt: float) -> Vector3:
	if va.length() > 0.05:
		if quien.is_on_wall():
			var n := Comun.llano(quien.get_wall_normal())
			if n.length() > 0.1 and va.dot(n) < -0.5:
				Destrozos.sacude(quien.global_position - n * 0.8 + Vector3.UP * 0.6, 0.7, quien)
				va = va.bounce(n.normalized()) * BOTE
				_dados.clear()
				if is_instance_valid(concha):
					concha._bota = 1.0
				Comun.sacude(quien, quien.global_position, 0.025, 0.18)
		va = va.move_toward(Vector3.ZERO, FRENA_ * dt)
		rodado += va.length() * dt
	return va + Vector3.UP * v.y


func _mantiene(j: Jugador, _dt: float) -> void:
	if not is_instance_valid(concha):
		acaba(j, true)
		return
	concha.va = va
	if va.length() < ATROPELLA:
		return
	for e in Comun.rivales(j):
		if _dados.has(e) or e.global_position.y > 1.3 or Comun.llano(e.global_position - j.global_position).length() > CaracolConcha.GRANDE + e.radio or va.dot(e.global_position - j.global_position) < 0.0:
			continue
		if Barrera.tapado(j, j.pecho(), e.pecho()):
			continue
		_dados[e] = true
		Comun.hiere(j, "concha", e, DANO, va, 4.0)
		Comun.sacude(j, e.global_position, 0.03, 0.2)


func _suelta(j: Jugador, bien: bool) -> void:
	if j.golpeado.is_connected(_golpeado):
		j.golpeado.disconnect(_golpeado)
	if is_instance_valid(concha):
		concha.quita()
	concha = null
	va = Vector3.ZERO
	j.esconde(false)
	j.encaja = 1.0
	j.aplomo = 1.0
	if bien and rodado > MAREA:
		j.aturde(MAREADO)
		if j.marcador:
			j.marcador.texto(j.global_position + Vector3.UP * (j.alto + 0.25), "¿@?", CaracolPiezas.CARAMELO)


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(CaracolPiezas.concha(), 0.0055, CaracolPiezas.CREMA))
	padre.add_child(ComunMalla.pieza(CaracolPiezas.ojos()))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	CaracolPiezas.dibuja_espiral(l, c, r * 0.94, col, CaracolPiezas.calado(activa))
	reloj(l, c, r, col)
	return true
