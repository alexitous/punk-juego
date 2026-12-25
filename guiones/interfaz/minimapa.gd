class_name Minimapa
extends Control
## La isla vista desde arriba, en la esquina de arriba a la derecha: gira con la camara, el jugador es la flecha del centro, los rivales, puntos rojos, y los piratas
## que van a lo suyo, amarillos; los rivales que quedan lejos, en el borde. Al tocarlo se abre el mapa entero, con el norte arriba y los nombres de los barrios, y con otro toque se cierra.
## Nada se repinta al andar: el fondo es un sombreador, y la flecha y los puntos solo se mueven. El dibujo sale de /root/punk-escenario/mapa.py.

const RADIO := 86.0           ## en horizontal
const RADIO_ALTO := 78.0      ## en vertical, que hay menos sitio a lo ancho
const MARGEN := 24.0
const ALCANCE := 34.0         ## metros del centro al borde
const LLENO := 0.90           ## parte del radio que es mapa; el resto, marco
const PUNTO := 6.5
const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const RIVAL := Color(0.90, 0.24, 0.20)
const AMIGO := Color(0.30, 0.62, 0.95)
const EN_PAZ := Color(0.95, 0.72, 0.28)      ## un pirata que va a lo suyo. De lejos no sale en el borde; en el mapa abierto, todos
const MAR := Color(0.16, 0.42, 0.62)
const NADIE := -1
const BOTON := Vector2(330.0, 76.0)      ## el de la carta de navegar, con el mapa abierto

signal pide_carta

var jugador: Jugador
var camara: CamaraTercera
var abierto := false          ## se ve el mapa entero

var _mat := ShaderMaterial.new()
var _redondo := ColorRect.new()
var _hoja := Node2D.new()     ## el mapa entero, con su marco y los nombres
var _norte := Node2D.new()
var _rotulo := Node2D.new()   ## el barrio en el que se esta
var _flecha := Node2D.new()
var _puntos: Array[Node2D] = []
var _barrio := ""
var _talla := Vector2.ZERO
var _dedo := NADIE
var _letra: Font
var _mapa: Texture2D
var _datos: IslaDatos
var _ancla := Node2D.new()    ## el muelle: de lejos, en el borde
var _papel := Node2D.new()    ## y el tablon de encargos, si lo hay
var _corona := Node2D.new()   ## quien manda en la isla
var _llama := Node2D.new()    ## y el faro por encender
var tablon := Vector3.INF     ## donde esta el de los encargos; INF, no hay
var dueno: Luchador           ## el de la isla, si lo hay (Duelo); caido, no sale
var faro := Vector3.INF       ## donde se enciende (Faro); INF, no hay o ya luce
var muelle := Vector3.INF     ## donde esta; INF, no se ensena


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	_mat.shader = load("res://sombreadores/minimapa.gdshader")
	if _datos == null:
		pon_isla(IslaDatos.de(Islas.PRIMERA))
	_redondo.material = _mat
	_redondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_redondo)
	_hoja.draw.connect(_pinta_hoja)
	_hoja.visible = false
	add_child(_hoja)
	_norte.draw.connect(_pinta_norte)
	add_child(_norte)
	_rotulo.draw.connect(_pinta_rotulo)
	add_child(_rotulo)
	_ancla.draw.connect(_pinta_ancla)
	_ancla.visible = false
	add_child(_ancla)
	_papel.draw.connect(_pinta_papel)
	_papel.visible = false
	add_child(_papel)
	_llama.draw.connect(_pinta_llama)
	_llama.visible = false
	add_child(_llama)
	_corona.draw.connect(_pinta_corona)
	_corona.visible = false
	add_child(_corona)
	_flecha.draw.connect(_pinta_flecha)
	add_child(_flecha)


## Cambia de mapa al llegar a otra isla
func pon_isla(d: IslaDatos) -> void:
	_datos = d
	_mapa = load(d.carpeta + "mapa.png")
	_mat.set_shader_parameter("mapa", _mapa)
	_barrio = ""
	_talla = Vector2.ZERO      # el mapa entero de la otra no mide lo mismo
	_hoja.queue_redraw()


func radio() -> float:
	return RADIO if size.x > size.y else RADIO_ALTO


func centro() -> Vector2:
	return Vector2(size.x - MARGEN - radio(), MARGEN + radio())


## Lo que ocupa en la esquina, con el nombre del barrio
func caja() -> Rect2:
	var r := radio()
	return Rect2(centro() - Vector2.ONE * r, Vector2(2.0 * r, 2.0 * r + 30.0))


## El boton de la carta: encima del mapa o, en horizontal, arriba a su derecha, donde estaba el redondo
func caja_carta() -> Rect2:
	var q := caja_abierta()
	var c := Vector2(size.x * 0.5, q.position.y - 58.0) if size.y >= size.x else Vector2((q.end.x + size.x) * 0.5, 100.0)
	return Rect2(c - BOTON * 0.5, BOTON)


## Lo que ocupa el mapa entero cuando se abre
func caja_abierta() -> Rect2:
	var proporcion := _datos.suelo.size.aspect()
	var alto := minf(size.y - (60.0 if size.x > size.y else 240.0), (size.x - 60.0) / proporcion)      # en vertical, con sitio encima para el boton de la carta
	var talla := Vector2(alto * proporcion, alto)
	return Rect2((size - talla) * 0.5, talla)


func _input(e: InputEvent) -> void:
	var t := e as InputEventScreenTouch
	if t:
		var p: Vector2 = make_input_local(e).position
		if t.pressed and not t.canceled:
			if abierto and muelle.is_finite() and caja_carta().grow(8.0).has_point(p):
				_dedo = t.index
				get_viewport().set_input_as_handled()
				pide_carta.emit()
			elif _dedo == NADIE and visible and (caja_abierta().has_point(p) if abierto else p.distance_to(centro()) < radio() + 6.0):
				_dedo = t.index
				get_viewport().set_input_as_handled()
				abre(not abierto)
		elif t.index == _dedo:
			_dedo = NADIE
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and e.index == _dedo:
		get_viewport().set_input_as_handled()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if visible and k.pressed and not k.echo and k.physical_keycode == KEY_M:
		abre(not abierto)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_PAUSED:
		_dedo = NADIE


func abre(si: bool) -> void:
	if si != abierto:
		Sonido.toca("toque")
	abierto = si
	_hoja.visible = si
	_redondo.visible = not si
	_norte.visible = not si
	_rotulo.visible = not si


## Donde cae en la pantalla ese sitio del mundo, en el mapa que se este viendo
func sitio(p: Vector3) -> Vector2:
	if abierto:
		var q := caja_abierta()
		return q.position + _datos.parte(Vector2(p.x, p.z)) * q.size
	var d := p - jugador.global_position
	return centro() + Vector2(d.x, d.z).rotated(camara.guinada) * radio() * LLENO / ALCANCE


func _process(_dt: float) -> void:
	if jugador == null or not visible:
		return
	if _talla != size:
		_talla = size
		_redondo.position = centro() - Vector2.ONE * radio()
		_redondo.size = Vector2.ONE * radio() * 2.0
		_rotulo.position = centro() + Vector2(0.0, radio() + 22.0)
		_hoja.queue_redraw()
	var p := jugador.global_position
	var b := Escenario.barrio(p)
	if b != _barrio and b != "":
		_barrio = b
		_rotulo.queue_redraw()
	if not abierto:
		_mat.set_shader_parameter("centro", _datos.parte(Vector2(p.x, p.z)))
		_mat.set_shader_parameter("medio", Vector2.ONE * ALCANCE / LLENO / _datos.suelo.size)
		_mat.set_shader_parameter("giro", Vector2.from_angle(-camara.guinada))
		_norte.position = centro() + Vector2(0.0, -1.0).rotated(camara.guinada) * radio() * 0.95
	_flecha.position = sitio(p)
	_flecha.rotation = (0.0 if abierto else camara.guinada) + PI - jugador.rotation.y
	_senala(_ancla, muelle)
	_senala(_papel, tablon)
	_senala(_llama, faro)
	_senala(_corona, dueno.global_position if is_instance_valid(dueno) and dueno.en_pie() and not dueno.sin_senas else Vector3.INF)
	_pon_puntos()


## Pone una de esas marcas en su sitio; de lejos, en el borde. INF, no hay
func _senala(marca: Node2D, donde: Vector3) -> void:
	marca.visible = donde.is_finite()
	if marca.visible:
		var s := sitio(donde)
		marca.position = s if abierto else centro() + (s - centro()).limit_length(radio() * (LLENO - 0.10))


func _pon_puntos() -> void:
	var n := 0
	var tope := radio() * (LLENO - 0.04)
	var oye := jugador.dotes != null and jugador.dotes.t.tiene("oido")      # con Oido fino, los escondidos tambien salen, y laten los que van a por el
	var late := 1.0 + 0.45 * maxf(0.0, sin(Time.get_ticks_msec() * 0.012))
	for q in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := q as Luchador
		if e == jugador or (_corona.visible and e == dueno) or not e.en_pie() or e.sin_senas or (e.oculto and e.bando != jugador.bando and not oye):
			continue
		var en_paz := e is Bot and (e as Bot).tranquilo()
		if en_paz and not abierto and e.global_position.distance_to(jugador.global_position) > ALCANCE:
			continue
		if n == _puntos.size():
			var nuevo := Node2D.new()
			nuevo.draw.connect(_pinta_punto.bind(nuevo))
			add_child(nuevo)
			move_child(_flecha, -1)
			_puntos.append(nuevo)
		var punto := _puntos[n]
		n += 1
		var color := AMIGO if e.bando == jugador.bando else EN_PAZ if en_paz else RIVAL
		if punto.get_meta(&"color", RIVAL) != color:
			punto.set_meta(&"color", color)
			punto.queue_redraw()
		var s := sitio(e.global_position)
		var lejos := not abierto and s.distance_to(centro()) > tope
		punto.position = centro() + (s - centro()).limit_length(tope) if lejos else s
		punto.scale = Vector2.ONE * (0.72 if lejos else 1.0) * (late if oye and e is Bot and (e as Bot).presa == jugador else 1.0)
		punto.visible = true
	for i in range(n, _puntos.size()):
		_puntos[i].visible = false


func _pinta_punto(l: Node2D) -> void:
	l.draw_circle(Vector2.ZERO, PUNTO + 2.5, TINTA)
	l.draw_circle(Vector2.ZERO, PUNTO, l.get_meta(&"color", RIVAL))


func _pinta_papel() -> void:
	_papel.draw_circle(Vector2.ZERO, 14.0, TINTA)
	_papel.draw_circle(Vector2.ZERO, 11.5, Color(0.52, 0.33, 0.18))
	_papel.draw_rect(Rect2(-5.0, -7.0, 10.0, 13.0), CREMA)
	for k in 3:
		_papel.draw_line(Vector2(-3.0, -4.0 + 3.4 * k), Vector2(3.0, -4.0 + 3.4 * k), TINTA, 1.4)


func _pinta_corona() -> void:
	_corona.draw_circle(Vector2.ZERO, 16.0, TINTA)
	_corona.draw_circle(Vector2.ZERO, 13.5, Color(0.72, 0.16, 0.22))
	_corona.draw_colored_polygon(PackedVector2Array([Vector2(-7.5, 6.5), Vector2(-9.0, -5.0), Vector2(-4.0, -0.5), Vector2(0.0, -8.5), Vector2(4.0, -0.5), Vector2(9.0, -5.0), Vector2(7.5, 6.5)]), Color(1.0, 0.82, 0.30))


func _pinta_llama() -> void:
	_llama.draw_circle(Vector2.ZERO, 14.0, TINTA)
	_llama.draw_circle(Vector2.ZERO, 11.5, Color(0.70, 0.42, 0.10))
	_llama.draw_colored_polygon(PackedVector2Array([Vector2(0.0, -9.0), Vector2(4.0, -3.0), Vector2(6.0, 2.5), Vector2(3.6, 7.5), Vector2(-3.6, 7.5), Vector2(-6.0, 2.5), Vector2(-3.0, -2.0)]), CREMA)


func _pinta_ancla() -> void:
	_ancla.draw_circle(Vector2.ZERO, 14.0, TINTA)
	_ancla.draw_circle(Vector2.ZERO, 11.5, MAR)
	_ancla.draw_arc(Vector2(0.0, -5.0), 2.2, 0.0, TAU, 12, CREMA, 1.8, true)
	_ancla.draw_line(Vector2(0.0, -2.8), Vector2(0.0, 7.0), CREMA, 2.2, true)
	_ancla.draw_line(Vector2(-3.8, -0.4), Vector2(3.8, -0.4), CREMA, 2.0, true)
	_ancla.draw_arc(Vector2(0.0, 1.0), 6.0, 0.25, PI - 0.25, 14, CREMA, 2.2, true)


func _pinta_flecha() -> void:
	var f := PackedVector2Array([Vector2(0.0, -13.0), Vector2(9.5, 10.0), Vector2(0.0, 5.0), Vector2(-9.5, 10.0)])
	_flecha.draw_colored_polygon(f, Color(0.76, 0.84, 0.36))
	f.append(f[0])
	_flecha.draw_polyline(f, TINTA, 3.5, true)


func _pinta_norte() -> void:
	_norte.draw_circle(Vector2.ZERO, 11.0, TINTA)
	_norte.draw_string(_letra, Vector2(-_ancho("N", 16) * 0.5, 5.8), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, CREMA)


func _pinta_rotulo() -> void:
	_escribe(_rotulo, Vector2.ZERO, _nombre(_barrio), 20, 7)


func _pinta_hoja() -> void:
	var q := caja_abierta()
	if muelle.is_finite():
		var b := caja_carta()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(MAR, 0.96)
		s.border_color = TINTA
		s.set_border_width_all(5)
		s.set_corner_radius_all(24)
		_hoja.draw_style_box(s, b)
		var c := Vector2(b.position.x + 44.0, b.get_center().y)      # un mapa doblado en tres, con su ruta
		for i in 3:
			var x := -24.0 + 16.0 * i
			var sube := -4.0 if i % 2 else 4.0
			_hoja.draw_colored_polygon(PackedVector2Array([c + Vector2(x, -14.0 + sube), c + Vector2(x + 16.0, -14.0 - sube), c + Vector2(x + 16.0, 14.0 - sube), c + Vector2(x, 14.0 + sube)]), CREMA if i % 2 else Color(0.86, 0.84, 0.76))
		_hoja.draw_dashed_line(c + Vector2(-17.0, 8.0), c + Vector2(12.0, -7.0), RIVAL, 3.0, 5.0)
		_hoja.draw_string(_letra, Vector2(b.position.x + 80.0, c.y + 9.5), "Carta de navegar", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, CREMA)
	_hoja.draw_rect(q.grow(9.0), TINTA)
	_hoja.draw_rect(q.grow(6.0), CREMA)
	_hoja.draw_texture_rect(_mapa, q, false)
	_hoja.draw_rect(q, TINTA, false, 2.0)
	for b: String in _datos.barrios:
		var d: Array = _datos.barrios[b]
		_escribe(_hoja, sitio_en(q, Vector2(d[1] + d[3], d[2] + d[4]) * 0.5) + Vector2(0.0, 8.0), _nombre(b), 24, 9)


func sitio_en(q: Rect2, p: Vector2) -> Vector2:
	return q.position + _datos.parte(p) * q.size


func _nombre(b: String) -> String:
	return _datos.barrios[b][0] if _datos.barrios.has(b) else ""


func _ancho(que: String, talla: int) -> float:
	return _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x


func _escribe(l: CanvasItem, p: Vector2, que: String, talla: int, borde: int) -> void:
	p.x -= _ancho(que, talla) * 0.5
	l.draw_string_outline(_letra, p, que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, borde, Color(1.0, 1.0, 0.96))
	l.draw_string(_letra, p, que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, TINTA)
