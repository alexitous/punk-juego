class_name BotonSonido
extends Control
## El altavoz: al tocarlo salen al lado cuatro mandos (callarlo todo, efectos, musica y vibracion) y con otro toque se cambia el que sea. Va junto al minimapa, lejos de
## los dedos con los que se pelea; se cierra solo. Lo que se elija se guarda con la partida (Progreso.a_datos). Con ?sonido=0 no sale.

const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const VERDE := Color(0.24, 0.50, 0.36)
const GRIS := Color(0.42, 0.40, 0.42)
const LADO := 56.0
const FILA := Vector2(196.0, 58.0)
const SE_CIERRA := 6.0
const NADIE := -99
const MANDOS := ["Silencio", "Efectos", "Música", "Vibración"]

var juego: Node3D
var abierto := false

var _letra: Font
var _altavoz := Node2D.new()
var _panel := Node2D.new()
var _dedo := NADIE
var _t := 0.0
var _cara := []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	_altavoz.draw.connect(_pinta_altavoz)
	_panel.draw.connect(_pinta_panel)
	add_child(_panel)
	add_child(_altavoz)
	_panel.visible = false
	visible = Sonido.uno != null and (Sonido.uno.salida != Sonido.NADIE or not OS.has_feature("web"))


func caja() -> Rect2:
	var m: Rect2 = juego.minimapa.caja()
	return Rect2(m.position.x - 14.0 - LADO, 24.0, LADO, LADO) if size.x > size.y else Rect2(size.x - 24.0 - LADO, m.end.y + 12.0, LADO, LADO)


func caja_mando(i: int) -> Rect2:
	return Rect2(caja().position + Vector2(-FILA.x - 12.0, (FILA.y + 6.0) * i), FILA)


static func callado() -> bool:
	return not Sonido.efectos and not Sonido.con_musica


func _process(dt: float) -> void:
	if abierto:
		_t -= dt
		if _t <= 0.0:
			_abre(false)
	if _altavoz.visible == juego.minimapa.abierto:      # con el mapa entero abierto, no esta
		_altavoz.visible = not juego.minimapa.abierto
		_abre(false)
	var cara := [callado(), Sonido.efectos, Sonido.con_musica, Sonido.vibra, abierto, size]
	if cara != _cara:
		_cara = cara
		_altavoz.queue_redraw()
		_panel.queue_redraw()


func _abre(si: bool) -> void:
	abierto = si
	_t = SE_CIERRA
	_panel.visible = si


func _input(e: InputEvent) -> void:
	var t := e as InputEventScreenTouch
	if t == null or not visible or not _altavoz.visible:
		return
	var p: Vector2 = make_input_local(e).position
	if t.pressed and not t.canceled and _dedo == NADIE:
		var cual := _que_hay(p)
		if cual == NADIE:
			if abierto:
				_abre(false)
			return
		_dedo = t.index
		get_viewport().set_input_as_handled()
		if cual < 0:
			_abre(not abierto)
			Sonido.toca("toque")
		else:
			_t = SE_CIERRA
			cambia(cual)
	elif not t.pressed and t.index == _dedo:
		_dedo = NADIE
		get_viewport().set_input_as_handled()


## -1, el altavoz; de 0 en adelante, los mandos
func _que_hay(p: Vector2) -> int:
	if caja().grow(10.0).has_point(p):
		return -1
	if abierto:
		for i in MANDOS.size():
			if caja_mando(i).grow(3.0).has_point(p):
				return i
	return NADIE


func cambia(cual: int) -> void:
	match cual:
		0:
			var calla := not callado()
			Sonido.efectos = not calla
			Sonido.con_musica = not calla
			Sonido.vibra = not calla
		1:
			Sonido.efectos = not Sonido.efectos
		2:
			Sonido.con_musica = not Sonido.con_musica
		3:
			Sonido.vibra = not Sonido.vibra
	Sonido.volumenes()
	Sonido.toca("toque")
	var j: Jugador = juego.jugador
	if j.progreso != null:
		j.progreso.apunta_sonido()


func _pinta_altavoz() -> void:
	var c := caja().get_center()
	var mudo := callado()
	var t := DibujoUnico.new()      # suelto salia por once dibujos, y va siempre en la pantalla
	t.circulo(c, LADO * 0.5, Color(GRIS if mudo else VERDE, 0.86))
	t.arco(c, LADO * 0.5, 0.0, TAU, 4.0, Color(TINTA, 0.94))
	t.poligono(PackedVector2Array([c + Vector2(-17, -6), c + Vector2(-9, -6), c + Vector2(1, -15), c + Vector2(1, 15), c + Vector2(-9, 6), c + Vector2(-17, 6)]), CREMA)
	if mudo:
		t.linea(PackedVector2Array([c + Vector2(7, -7), c + Vector2(19, 7)]), 4.0, CREMA)
		t.linea(PackedVector2Array([c + Vector2(19, -7), c + Vector2(7, 7)]), 4.0, CREMA)
	else:
		t.arco(c + Vector2(1, 0), 9.0, -0.8, 0.8, 3.5, CREMA)
		t.arco(c + Vector2(1, 0), 16.0, -0.8, 0.8, 3.5, CREMA)
	t.pinta(_altavoz)


func _pinta_panel() -> void:
	var de := [callado(), Sonido.efectos, Sonido.con_musica, Sonido.vibra]
	for i in MANDOS.size():
		var q := caja_mando(i)
		var g := StyleBoxFlat.new()
		g.bg_color = Color((Color(0.72, 0.24, 0.20) if i == 0 else VERDE) if de[i] else GRIS, 0.95)
		g.border_color = TINTA
		g.set_border_width_all(4)
		g.set_corner_radius_all(20)
		_panel.draw_style_box(g, q)
		_panel.draw_string(_letra, q.position + Vector2(18.0, 38.0), MANDOS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, CREMA)
		var c := Vector2(q.end.x - 28.0, q.get_center().y)
		_panel.draw_circle(c, 11.0, TINTA)
		if de[i]:
			_panel.draw_circle(c, 7.0, CREMA)


## Lo leen las pruebas del navegador
func estado() -> Dictionary:
	if size.x <= 0.0 or not visible:
		return {}
	var donde := func(r: Rect2) -> Array: return [snappedf(r.get_center().x / size.x, 0.0001), snappedf(r.get_center().y / size.y, 0.0001)]
	return {"abierto": abierto, "boton": donde.call(caja()), "mandos": range(MANDOS.size()).map(func(i: int) -> Array: return donde.call(caja_mando(i)))}
