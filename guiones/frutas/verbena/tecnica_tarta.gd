class_name TecnicaTarta
extends Tecnica
## Tarta: con el dedo puesto apunta con una tarta de tres pisos en la palma de la mano; al soltar la tira en parabola. Deja un charco de nata en el que se resbala cualquiera.

enum Fase { NADA, APUNTA, TIRA }

const RECARGA := 10.0
const ALCANCE := 12.0
const TIRA := 0.12               ## segundos del gesto hasta que sale de la mano
const ACABA := 0.40

var tarta: VerbenaTarta

var _fase := Fase.NADA
var _t := 0.0
var _apunte: Apunte
var _donde := Vector3.ZERO
var _quien: Jugador


func _init() -> void:
	super("tarta", "Tarta")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	_quien = quien as Jugador
	activa = true
	_fase = Fase.APUNTA
	_t = 0.0
	_apunte = Apunte.crea(_quien, VerbenaTarta.ALCANCE, VerbenaPiezas.MAGENTA, ALCANCE)
	var c := VerbenaCuerpo.de(_quien)
	c.pon(VerbenaCuerpo.BANDEJA, INF, 0.12)
	tarta = VerbenaTarta.new()
	tarta.quien = _quien
	tarta.cuerpo = c
	_quien.get_parent().add_child(tarta)
	_quien.camara.aleja = 1.5


func suelta(quien: Luchador) -> void:
	if _fase != Fase.APUNTA:
		return
	var j := quien as Jugador
	_fase = Fase.TIRA
	_t = 0.0
	_donde = _apunte.punto() + Vector3.UP * maxf(j.global_position.y if j.is_on_floor() else 0.0, 0.0)
	_apunte.set_physics_process(false)
	recarga = espera
	j.camara.aleja = 0.0
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if _fase == Fase.NADA:
		return
	var j := quien as Jugador
	var d := (_apunte.punto() if _fase == Fase.APUNTA and is_instance_valid(_apunte) else _donde) - j.global_position
	if Vector2(d.x, d.z).length() > 0.4:
		j.apunta = atan2(d.x, d.z)
	if _fase == Fase.APUNTA:
		return
	_t += dt
	if tarta != null and _t >= TIRA:
		if is_instance_valid(tarta):
			tarta.apunte = _apunte
			tarta.vuela(_donde)
		VerbenaCuerpo.de(j).quita(VerbenaCuerpo.BANDEJA, 0.12)
		tarta = null
		_apunte = null
	if _t >= ACABA:
		_fase = Fase.NADA
		activa = false
		j.apunta = NAN


func deja() -> void:
	if _fase == Fase.NADA:
		return
	_fase = Fase.NADA
	activa = false
	if is_instance_valid(tarta):
		tarta.tira_a_la_basura()
	tarta = null
	if is_instance_valid(_apunte):
		_apunte.queue_free()
	_apunte = null
	if is_instance_valid(_quien):
		_quien.apunta = NAN
		_quien.camara.aleja = 0.0
		VerbenaCuerpo.de(_quien).quita(VerbenaCuerpo.BANDEJA)


func paso() -> float:
	return 0.7


func muestra(padre: Node3D) -> void:
	VerbenaTarta.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# tres pisos con chorretones, plato y vela
	var y := 0.78
	l.draw_line(c + r * Vector2(-1.0, y + 0.08), c + r * Vector2(1.0, y + 0.08), col, r * 0.13, true)
	for q: Array in [[0.80, 0.44], [0.54, 0.40], [0.29, 0.34]]:
		var w: float = q[0]
		var h: float = q[1]
		var p := PackedVector2Array([c + r * Vector2(-w, y), c + r * Vector2(-w, y - h * 0.52)])
		l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(-w, y), c + r * Vector2(-w, y - h * 0.36), c + r * Vector2(w, y - h * 0.36), c + r * Vector2(w, y)]), col)
		l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(-w - 0.06, y - h * 0.52), c + r * Vector2(-w - 0.06, y - h * 0.88), c + r * Vector2(w + 0.06, y - h * 0.88), c + r * Vector2(w + 0.06, y - h * 0.52)]), col)
		p.clear()
		y -= h
	l.draw_line(c + r * Vector2(0.0, y + 0.06), c + r * Vector2(0.0, y - 0.24), col, r * 0.13, true)
	l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(0.0, y - 0.62), c + r * Vector2(0.12, y - 0.38), c + r * Vector2(0.0, y - 0.26), c + r * Vector2(-0.12, y - 0.38)]), col)
	return true
