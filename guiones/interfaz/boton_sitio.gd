class_name BotonSitio
extends Control
## El boton que sale al llegar a un sitio donde se puede hacer algo: embarcar en el muelle, mirar el tablon de encargos. Quien lo pone dice en cada cuadro si toca
## que salga (`toca`) y lo que lee (`dice`); el se encarga de salir, del dedo y de la tecla F.

signal pulsado

const TALLA := Vector2(300.0, 80.0)
const MARGEN := 10.0           ## lo que se perdona al dedo
const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const NADIE := -1
const GRUPO := &"botones_de_sitio"      ## todos salen en el mismo hueco de la pantalla

var toca := false
var dice := ""
var chapa := 0                 ## numero en un circulo rojo, si hay algo esperando
var color := Color(0.16, 0.42, 0.62)
var icono: Callable            ## (lienzo: CanvasItem, centro: Vector2), en un hueco de 44 x 44

var _lienzo := Node2D.new()
var _letra: Font
var _dedo := NADIE
var _salto := 0.0
var _cara := []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	add_to_group(GRUPO)
	_lienzo.draw.connect(_pinta)
	pulsado.connect(Sonido.toca.bind("toque"))
	add_child(_lienzo)
	visible = false


func centro() -> Vector2:
	# en vertical, encima del joystick y a la izquierda del selector de posturas; en horizontal, al lado de Auto
	return Vector2(TALLA.x * 0.5 + 24.0, size.y - 462.0) if size.y >= size.x else Vector2(size.x * 0.5 + 216.0, size.y - 84.0)


func caja() -> Rect2:
	return Rect2(centro() - TALLA * 0.5, TALLA)


func _process(dt: float) -> void:
	if toca != visible:
		visible = toca
		_salto = 1.0
		_dedo = NADIE
	if not toca:
		return
	_lienzo.position = centro()
	_salto = maxf(0.0, _salto - dt * 5.0)
	_lienzo.scale = Vector2.ONE * (1.0 + 0.16 * sin(_salto * PI)) * lerpf(1.0, 0.6, _salto * _salto)
	if _cara != [dice, chapa]:
		_cara = [dice, chapa]
		_lienzo.queue_redraw()


func _input(e: InputEvent) -> void:
	var t := e as InputEventScreenTouch
	if t != null:
		var p: Vector2 = make_input_local(e).position
		if t.pressed and not t.canceled:
			if _dedo == NADIE and visible and caja().grow(MARGEN).has_point(p):
				_dedo = t.index
				get_viewport().set_input_as_handled()
		elif t.index == _dedo:
			_dedo = NADIE
			get_viewport().set_input_as_handled()
			if not t.canceled and visible and caja().grow(MARGEN * 3.0).has_point(p):
				pulsado.emit()
	elif e is InputEventScreenDrag and e.index == _dedo:
		get_viewport().set_input_as_handled()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if visible and k.pressed and not k.echo and k.physical_keycode == KEY_F:
		pulsado.emit()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_PAUSED:
		_dedo = NADIE


func _pinta() -> void:
	var q := Rect2(-TALLA * 0.5, TALLA)
	var g := StyleBoxFlat.new()
	g.bg_color = Color(color, 0.94)
	g.border_color = TINTA
	g.set_border_width_all(5)
	g.set_corner_radius_all(26)
	g.anti_aliasing = true
	_lienzo.draw_style_box(g, q)
	icono.call(_lienzo, Vector2(q.position.x + 46.0, 2.0))
	var sitio := TALLA.x - 92.0
	var talla := 32
	while talla > 18 and _letra.get_string_size(dice, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x > sitio:
		talla -= 1
	_lienzo.draw_string(_letra, Vector2(q.position.x + 78.0, talla * 0.36), dice, HORIZONTAL_ALIGNMENT_CENTER, sitio, talla, CREMA)
	if chapa > 0:
		var c := Vector2(q.end.x - 8.0, q.position.y + 8.0)
		_lienzo.draw_circle(c, 20.0, TINTA)
		_lienzo.draw_circle(c, 17.0, Color(0.88, 0.24, 0.20))
		var w := _letra.get_string_size(str(chapa), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		_lienzo.draw_string(_letra, c + Vector2(-w * 0.5, 7.5), str(chapa), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, CREMA)
