class_name RenglonesEncargos
extends Control
## Lo siguiente del camino principal (Rumbo) y los encargos que se llevan, en un renglon cada uno, debajo del boton de la fruta. Los que valen en esta isla, mas
## vivos. El que avanza da un latido.

const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const LIMA := Color(0.76, 0.84, 0.36)
const ORO := Color(1.0, 0.80, 0.30)
const CORTO := Color(1.0, 0.62, 0.40)      ## el nivel que pide la isla, si va corto
const X := 28.0
const Y := 178.0
const ALTO := 33.0
const LETRA := 22
const LATE := 0.5

var quien: Jugador

var _letra: Font
var _van := {}                 ## por donde iba cada uno, para saber cual avanza
var _late := {}                ## corto -> segundos de latido que le quedan


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()


func pon(j: Jugador) -> void:
	quien = j
	j.progreso.encargos.avanza.connect(_cambia)
	j.progreso.sube.connect(func(_n: int) -> void: queue_redraw())
	j.progreso.premia.connect(func(_d: Array) -> void: queue_redraw())
	_cambia()


func _cambia() -> void:
	for e in quien.progreso.encargos.cogidos():
		var c := Encargos.corto(e)
		if _van.has(c) and int(e["va"]) > int(_van[c]):
			_late[c] = LATE
		_van[c] = e["va"]
	queue_redraw()


func _process(dt: float) -> void:
	if _late.is_empty():
		return
	for c: String in _late.keys():
		_late[c] -= dt
		if _late[c] <= 0.0:
			_late.erase(c)
	queue_redraw()


func caja() -> Rect2:
	var n := 0
	if quien != null and quien.progreso != null:
		n = quien.progreso.encargos.cogidos().size() + int(not Rumbo.siguiente(quien.progreso).is_empty())
	return Rect2(X - 12.0, Y - 24.0, 380.0, ALTO * n)


func _draw() -> void:
	if quien == null or quien.progreso == null:
		return
	var y := Y
	var r_ := Rumbo.siguiente(quien.progreso)
	if not r_.is_empty():
		_pinta_rumbo(r_, Vector2(X, y))
		y += ALTO
	for e in quien.progreso.encargos.cogidos():
		var c := Encargos.corto(e)
		var vale: bool = e["isla"] == "" or e["isla"] == Encargos.aqui() or e["tipo"] == "llega"
		var u: float = _late.get(c, 0.0) / LATE
		var a := 1.0 if vale else 0.62
		var p := Vector2(X, y)
		var o := p + Vector2(0.0, -7.0)
		var r := 7.0 + 4.0 * u
		draw_colored_polygon(PackedVector2Array([o + Vector2(0.0, -r - 3.0), o + Vector2(r + 3.0, 0.0), o + Vector2(0.0, r + 3.0), o + Vector2(-r - 3.0, 0.0)]), Color(TINTA, a))
		draw_colored_polygon(PackedVector2Array([o + Vector2(0.0, -r), o + Vector2(r, 0.0), o + Vector2(0.0, r), o + Vector2(-r, 0.0)]), Color(LIMA, a) if vale else Color(CREMA, a))
		p.x += 19.0
		draw_string_outline(_letra, p, c, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, 8, Color(TINTA, 0.85 * a))
		draw_string(_letra, p, c, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, Color(CREMA, a))
		if e["n"] > 1:
			p.x += _letra.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x + 10.0
			var van := "%d/%d" % [e["va"], e["n"]]
			var talla := LETRA + roundi(6.0 * u)
			draw_string_outline(_letra, p, van, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, 8, Color(TINTA, 0.85 * a))
			draw_string(_letra, p, van, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, Color(LIMA.lerp(Color.WHITE, u), a))
		y += ALTO


## Con una estrella de cuatro puntas, como la de los vientos
func _pinta_rumbo(r: Dictionary, p: Vector2) -> void:
	var a := 0.62 if r["pronto"] else 1.0
	var o := p + Vector2(0.0, -7.0)
	for par: Array in [[13.0, TINTA], [10.0, ORO]]:
		var pico := PackedVector2Array()
		for i in 8:
			var g := TAU * i / 8.0
			pico.append(o + Vector2(sin(g), -cos(g)) * float(par[0]) * (1.0 if i % 2 == 0 else 0.42))
		draw_colored_polygon(pico, Color(par[1], a))
	p.x += 19.0
	draw_string_outline(_letra, p, r["dice"], HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, 8, Color(TINTA, 0.85 * a))
	draw_string(_letra, p, r["dice"], HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, Color(ORO.lerp(CREMA, 0.35), a))
	if r["pide"] > 0:
		p.x += _letra.get_string_size(r["dice"], HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x + 10.0
		var pide := "nv %d" % r["pide"]
		draw_string_outline(_letra, p, pide, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, 8, Color(TINTA, 0.85))
		draw_string(_letra, p, pide, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, CORTO)
