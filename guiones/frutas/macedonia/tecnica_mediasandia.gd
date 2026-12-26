class_name TecnicaMediasandia
extends MoldeManten
## Media sandia: se la pone de sombrero y se la va comiendo por dentro. Al soltar, o cuando se la rompen, escupe las pepitas.

const CURA := 4.0              ## por segundo
const CADA := 0.5
const PEPITAS := 18
const RADIO := 3.4
const DANO := Vector2(6.0, 3.0)      ## de cerca y de lejos: las pepitas que le tocan
const EMPUJE := 3.0
const COGE := 0.14             ## segundos que tarda en escupir: ahi ya choca

var casco: MacedoniaCasco
var _come_t := 0.0
var _escupe := -1.0
var _ficha: Choque.Ataque


func _init() -> void:
	super("mediasandia", "Media sandía")
	espera = 9.0
	dura = 4.0
	minimo = 0.25
	anda = 0.4


func _empieza(j: Jugador) -> void:
	_come_t = 0.0
	casco = MacedoniaCasco.new()
	casco.pon(j)


func _mantiene(j: Jugador, dt: float) -> void:
	if not is_instance_valid(casco) or not casco.vivo:
		acaba(j, true)
		return
	_come_t += dt
	if _come_t >= CADA:
		_come_t -= CADA
		j.cura(CURA * CADA)
		ComunTrozos.revienta(j.get_parent(), j.global_position + Vector3.UP * 0.62, "gota", [MacedoniaPiezas.PULPA, MacedoniaPiezas.PEPITA], 3, 0.09, 2.6, Vector3.ZERO, 1.0)


func _suelta(j: Jugador, bien: bool) -> void:
	if is_instance_valid(casco):
		casco.quita()
	casco = null
	if bien:
		_escupe = 0.0
		_ficha = Choque.nuevo(j, "mediasandia", func(_p: Vector3, _x: Choque.Ataque) -> void: _escupe = -1.0)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if _escupe < 0.0:
		return
	_escupe += dt
	var j := quien as Jugador
	_ficha.disco(j.global_position, RADIO, 1.8)
	if _escupe >= COGE:
		_escupe = -1.0
		if _ficha.ahora():
			_ficha.vivo = false
			_pepitas(j)


func _pepitas(j: Jugador) -> void:
	var l := []
	for i in PEPITAS:
		var a := TAU * (i + randf_range(-0.2, 0.2)) / PEPITAS
		l.append([j.global_position + Vector3(cos(a) * 0.5, 1.1, sin(a) * 0.5), Vector3(cos(a) * 8.5, randf_range(1.0, 3.2), sin(a) * 8.5), 0.19, MacedoniaPiezas.PEPITA])
	ComunTrozos.lanza(j.get_parent(), "pepita", l, 0.8)
	Efectos.aro(j.get_parent(), j.global_position + Vector3.UP * 0.02, RADIO, MacedoniaPiezas.PULPA, 0.36, 0.16)
	Efectos.humo(j.get_parent(), j.global_position + Vector3.UP * 0.8, MacedoniaPiezas.PULPA, 8, 0.24, 4.4, 0.45, 0.3)
	j.camara.sacude(0.03, 0.25)
	for e in Comun.rivales(j):
		var d := Comun.llano(e.global_position - j.global_position)
		if d.length() > RADIO + e.radio or e.global_position.y > 1.8 or Barrera.detiene(j.get_tree(), j.pecho(), e.pecho(), 0.05, j, 0.8) != null:
			continue
		e.recibe(roundf(lerpf(DANO.x, DANO.y, clampf(d.length() / RADIO, 0.0, 1.0))), d, EMPUJE)


func deja() -> void:
	super()
	_escupe = -1.0
	if _ficha != null:
		_ficha.vivo = false
	_ficha = null


func muestra(padre: Node3D) -> void:
	for i in 3:
		padre.add_child(ComunMalla.pieza(MacedoniaPiezas.casco(i)))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# media sandia boca abajo, con sus rayas, y dos pies
	var hueco := MacedoniaPiezas.calado(activa)
	var p := PackedVector2Array()
	for i in 21:
		var a := PI + PI * i / 20.0
		p.append(c + r * Vector2(cos(a) * 0.98, 0.42 + sin(a) * 1.22))
	l.draw_colored_polygon(p, col)
	for x: float in [-0.50, 0.0, 0.50]:
		var q := PackedVector2Array()
		for i in 7:
			var v := i / 6.0
			q.append(c + r * Vector2(x * sqrt(maxf(0.0, 1.0 - v * v * 0.9)) + 0.05 * sin(v * 9.0), 0.36 - 1.02 * v))
		l.draw_polyline(q, hueco, r * 0.13, true)
	for x: float in [-0.34, 0.34]:
		l.draw_line(c + r * Vector2(x, 0.46), c + r * Vector2(x, 0.86), col, r * 0.20, true)
		l.draw_line(c + r * Vector2(x, 0.86), c + r * Vector2(x + 0.22, 0.86), col, r * 0.18, true)
	reloj(l, c, r, col)
	return true
