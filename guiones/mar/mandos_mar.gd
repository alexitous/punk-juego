class_name MandosMar
extends Control
## Lo que se ve encima del mar: a donde se va, con sus metros y su flecha, la velocidad, el boton de la carta y, junto a una isla, el de atracar.
## Cada pieza es un nodo que se mueve o se gira; solo se repinta cuando cambia lo que dice.

signal pide_carta
signal atraca

const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const FONDO := Color(0.16, 0.20, 0.30)
const LIMA := Color(0.76, 0.86, 0.36)
const NADIE := -1
const RADIO_CARTA := 48.0
const RADIO_ATRACA := 66.0

var isla := ""                 ## junto a la que se esta
var puede := false             ## y si se puede atracar en ella
var paso := ""                 ## el paso a otro mar que tiene delante
var _faltan := 0

var _letra: Font
var _panel := Node2D.new()
var _flecha := Node2D.new()
var _carta := Node2D.new()
var _boton := Node2D.new()
var _halo := Node2D.new()
var _aviso := Node2D.new()
var _nudos := Node2D.new()
var _dice := []                ## lo ultimo pintado en el panel
var _medida := 0.0
var _corre := -1
var _reloj := 0.0
var _dedo := NADIE
var _cual := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	for par: Array in [[_panel, _pinta_panel], [_flecha, _pinta_flecha], [_nudos, _pinta_nudos], [_carta, _pinta_carta], [_halo, _pinta_halo], [_boton, _pinta_boton], [_aviso, _pinta_aviso]]:
		par[0].draw.connect(par[1])
		add_child(par[0])
	for n: Node2D in [_panel, _flecha, _boton, _halo, _aviso]:
		n.visible = false
	resized.connect(_coloca)
	_coloca()


func centro_carta() -> Vector2:
	return Vector2(size.x - 24.0 - RADIO_CARTA, 24.0 + RADIO_CARTA)


func centro_atraca() -> Vector2:
	return Vector2(size.x * 0.5, size.y - 100.0)


func _coloca() -> void:
	_panel.position = Vector2(size.x * 0.5, 62.0)
	_nudos.position = Vector2(size.x * 0.5, 128.0 if _panel.visible else 72.0)
	_carta.position = centro_carta()
	_boton.position = centro_atraca()
	_halo.position = centro_atraca()
	_aviso.position = Vector2(size.x * 0.5, size.y - (232.0 if size.x < size.y else 96.0))


func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventScreenTouch:
		var p: Vector2 = make_input_local(e).position
		if e.pressed and not e.canceled:
			var que := _que_hay(p)
			if _dedo == NADIE and que != "":
				_dedo = e.index
				_cual = que
				get_viewport().set_input_as_handled()
		elif e.index == _dedo:
			_dedo = NADIE
			get_viewport().set_input_as_handled()
			if _cual == _que_hay(p) and not e.canceled:
				if _cual == "carta":
					pide_carta.emit()
				else:
					atraca.emit()
	elif e is InputEventScreenDrag and e.index == _dedo:
		get_viewport().set_input_as_handled()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if visible and k.pressed and not k.echo:
		if k.physical_keycode == KEY_M:
			pide_carta.emit()
		elif k.physical_keycode == KEY_SPACE and _boton.visible:
			atraca.emit()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_PAUSED:
		_dedo = NADIE


func _que_hay(p: Vector2) -> String:
	if p.distance_to(centro_carta()) < RADIO_CARTA + 10.0:
		return "carta"
	if _boton.visible and p.distance_to(centro_atraca()) < RADIO_ATRACA + 10.0:
		return "atraca"
	return ""


## destino: su nombre o ""; metros: los que faltan; angulo: hacia donde cae en la pantalla, 0 arriba y creciendo a la derecha; solo: lo lleva el barco
func pon(destino: String, metros: float, angulo: float, rapidez: float, solo: bool, dt: float) -> void:
	_reloj += dt
	var m := roundi(metros / 10.0) * 10 if metros > 100.0 else roundi(metros / 5.0) * 5
	var dice := [destino, m if destino != "" else 0, solo]
	if dice != _dice:
		_dice = dice
		_medida = _medio()
		_panel.queue_redraw()
		_panel.visible = destino != ""      # sin destino no hay nada que decir: queda la velocidad, y sube a su sitio
		_nudos.position.y = 128.0 if destino != "" else 72.0
	_flecha.visible = destino != ""
	_flecha.position = _panel.position + Vector2(-_medida + 34.0, 0.0)
	_flecha.rotation = angulo
	var v := roundi(rapidez)
	if v != _corre:
		_corre = v
		_nudos.queue_redraw()
	if _halo.visible:
		_halo.scale = Vector2.ONE * (1.0 + 0.05 * sin(_reloj * 5.0))


## Junto a que isla se esta y si se puede atracar. "" si a ninguna
func junto_a(id: String, se_puede: bool) -> void:
	if id == isla and se_puede == puede:
		return
	isla = id
	puede = se_puede
	_boton.visible = id != "" and se_puede
	_halo.visible = _boton.visible
	_aviso.visible = id != "" and not se_puede or paso != ""
	_boton.queue_redraw()
	_aviso.queue_redraw()


## Delante de que paso a otro mar se esta. "" si de ninguno. `llaves`: lo que se tiene (Progreso.llaves)
func junto_a_un_paso(cual: String, llaves: Array) -> void:
	if cual == paso:
		return
	paso = cual
	_faltan = Carta.paso(cual)["llaves"].filter(func(id: String) -> bool: return not llaves.has(id)).size() if cual != "" else 0
	_aviso.visible = cual != "" or isla != "" and not puede
	_aviso.queue_redraw()


func _ancho(que: String, talla: int) -> float:
	return _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x


func _metros() -> String:
	var m: int = _dice[1]
	return "%d m" % m if m < 1000 else "%s km" % String.num(m / 1000.0, 2).replace(".", ",")


func _medio() -> float:
	if _dice.is_empty() or _dice[0] == "":
		return 0.0
	return (maxf(_ancho(_dice[0], 30), 96.0) + 24.0 + _ancho("0,00 km", 24)) * 0.5 + 48.0


func _pastilla(l: CanvasItem, q: Rect2, fondo: Color, borde: Color, radio: int) -> void:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(radio)
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(4)
	l.draw_style_box(s, q)


func _pinta_panel() -> void:
	if _dice.is_empty() or _dice[0] == "":
		return
	var w := _medio()
	_pastilla(_panel, Rect2(-w, -32.0, w * 2.0, 64.0), Color(FONDO, 0.88), TINTA, 32)
	_panel.draw_string(_letra, Vector2(-w + 66.0, 11.0), _dice[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, CREMA)
	var m := _metros()
	_panel.draw_string(_letra, Vector2(w - 26.0 - _ancho(m, 24), 9.0), m, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, LIMA)


func _pinta_flecha() -> void:
	var f := PackedVector2Array([Vector2(0.0, -19.0), Vector2(13.0, 13.0), Vector2(0.0, 6.0), Vector2(-13.0, 13.0)])
	_flecha.draw_colored_polygon(f, LIMA)
	f.append(f[0])
	_flecha.draw_polyline(f, TINTA, 3.0, true)


func _pinta_nudos() -> void:
	var que := "%d m/s" % maxi(0, _corre)
	var p := Vector2(-_ancho(que, 24) * 0.5, 0.0)
	_nudos.draw_string_outline(_letra, p, que, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color(1.0, 1.0, 0.96, 0.9))
	_nudos.draw_string(_letra, p, que, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, TINTA)


## Un mapa plegado en tres, con su ruta
func _pinta_carta() -> void:
	_carta.draw_circle(Vector2.ZERO, RADIO_CARTA, Color(FONDO, 0.90))
	_carta.draw_arc(Vector2.ZERO, RADIO_CARTA, 0.0, TAU, 56, TINTA, 5.0, true)
	var borde := PackedVector2Array()
	for i in 4:
		borde.append(Vector2(-26.0 + 17.0 * i, -17.0 + (4.0 if i % 2 else -3.0)))
	for i in 4:
		borde.append(Vector2(25.0 - 17.0 * i, 19.0 + (-3.0 if i % 2 else 4.0)))
	_carta.draw_colored_polygon(borde, CREMA)
	_carta.draw_multiline(PackedVector2Array([borde[1], borde[6], borde[2], borde[5]]), Color(0.72, 0.78, 0.84), 2.5)
	_carta.draw_multiline(PackedVector2Array([Vector2(-19, 8), Vector2(-14, 4), Vector2(-10, 1), Vector2(-4, -1), Vector2(0, 1), Vector2(6, 2)]), Color(0.33, 0.50, 0.72), 4.0)
	_carta.draw_multiline(PackedVector2Array([Vector2(11, -8), Vector2(20, 2), Vector2(20, -8), Vector2(11, 2)]), Color(0.90, 0.35, 0.30), 4.5)


func _pinta_halo() -> void:
	_halo.draw_circle(Vector2.ZERO, RADIO_ATRACA + 14.0, Color(LIMA, 0.40))


## Un ancla y lo que hace
func _pinta_boton() -> void:
	_boton.draw_circle(Vector2.ZERO, RADIO_ATRACA, Color(LIMA, 0.97))
	_boton.draw_arc(Vector2.ZERO, RADIO_ATRACA, 0.0, TAU, 64, TINTA, 5.5, true)
	var c := Vector2(0.0, -14.0)
	_boton.draw_arc(c + Vector2(0.0, -21.0), 6.0, 0.0, TAU, 20, TINTA, 4.5, true)
	_boton.draw_line(c + Vector2(0.0, -15.0), c + Vector2(0.0, 22.0), TINTA, 6.0, true)
	_boton.draw_line(c + Vector2(-13.0, -7.0), c + Vector2(13.0, -7.0), TINTA, 5.5, true)
	_boton.draw_arc(c + Vector2(0.0, 2.0), 20.0, 0.25, PI - 0.25, 24, TINTA, 6.0, true)
	for s: float in [1.0, -1.0]:
		_boton.draw_colored_polygon(PackedVector2Array([c + Vector2(26.0 * s, 9.0), c + Vector2(22.0 * s, -3.0), c + Vector2(13.0 * s, 7.0)]), TINTA)
	_boton.draw_string(_letra, Vector2(-_ancho("Atracar", 25) * 0.5, 38.0), "Atracar", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, TINTA)


func _pinta_aviso() -> void:
	if isla == "" and paso == "":
		return
	var nombre: String = CartaDatos.ISLAS[isla]["nombre"] if paso == "" else Carta.paso(paso)["nombre"]
	var que := "Aún no se puede desembarcar"
	if paso != "":
		que = "Te %s para cruzar: míralo en la carta" % ("falta una cosa" if _faltan == 1 else "faltan %d cosas" % _faltan) if _faltan > 0 else "Ya puedes cruzar"
	var w := maxf(_ancho(nombre, 32), _ancho(que, 24)) * 0.5 + 28.0
	_pastilla(_aviso, Rect2(-w, -44.0, w * 2.0, 88.0), Color(FONDO, 0.88), TINTA, 26)
	_aviso.draw_string(_letra, Vector2(-_ancho(nombre, 32) * 0.5, -7.0), nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, CREMA)
	_aviso.draw_string(_letra, Vector2(-_ancho(que, 24) * 0.5, 27.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(CREMA, 0.85))
