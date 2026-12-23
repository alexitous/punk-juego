class_name TecnicaPlegaria
extends Tecnica
## Plegaria: dos manos gigantes se cierran a su alrededor mientras se mantiene pulsado y no entra nada. Al abrirse, una onda aparta a todos.

const DURA := 3.0
const MINIMO := 0.30           ## aunque se suelte enseguida, las manos llegan a cerrarse
const ESPERA := 10.0           ## recarga si se gasta entera; si no, en proporcion
const MINIMA := 4.0
const REMATE := 0.30           ## segundos con los brazos abiertos tras la onda
const ALEJA := 3.0

var capilla: IdoloCapilla
var _t := 0.0
var _suelta := false
var _abre := -1.0              ## segundos desde que se abre


func _init() -> void:
	super("plegaria", "Plegaria")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_suelta = false
	_abre = -1.0
	capilla = IdoloCapilla.crea(j)
	j.en_aire(true, "agacha")
	j.camara.aleja = ALEJA


func suelta(_quien: Luchador) -> void:
	_suelta = true


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if _abre < 0.0:
		if (_suelta and _t >= MINIMO) or _t >= DURA:
			_abre = 0.0
			recarga = maxf(MINIMA, ESPERA * minf(1.0, _t / DURA))
			if is_instance_valid(capilla):
				capilla.abre()
			j.en_aire(false)
			j.postura(true, ALEJA, "cruz")   # abre los brazos con ellas
		return
	_abre += dt
	if _abre >= IdoloCapilla.ABRE + REMATE:
		activa = false
		capilla = null
		j.postura(false)


func paso() -> float:
	return 0.0


func muestra(padre: Node3D) -> void:
	for derecha: bool in [true, false]:
		var m := IdoloMano.crea(derecha)
		m.pon(IdoloMano.CUENCO)
		padre.add_child(m)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# dos manos que se juntan por las puntas, con alguien dentro
	for s: float in [-1.0, 1.0]:
		var p := func(x: float, y: float) -> Vector2: return c + Vector2(s * x, y) * r
		lienzo.draw_colored_polygon(PackedVector2Array([p.call(0.62, 0.78), p.call(1.02, 0.78), p.call(1.06, 0.06), p.call(0.70, 0.02)]), col)
		lienzo.draw_colored_polygon(PackedVector2Array([p.call(0.70, -0.04), p.call(1.06, 0.0), p.call(0.86, -0.52), p.call(0.54, -0.40)]), col)
		lienzo.draw_colored_polygon(PackedVector2Array([p.call(0.52, -0.46), p.call(0.82, -0.58), p.call(0.04, -1.08), p.call(0.04, -0.78)]), col)
		lienzo.draw_colored_polygon(PackedVector2Array([p.call(0.58, 0.86), p.call(1.06, 0.86), p.call(1.02, 1.04), p.call(0.62, 1.04)]), col)
	lienzo.draw_circle(c + Vector2(0.0, r * 0.16), r * 0.20, col)
	lienzo.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.22, r * 0.42), c + Vector2(r * 0.22, r * 0.42), c + Vector2(r * 0.34, r * 1.0), c + Vector2(-r * 0.34, r * 1.0)]), col)
	return true
