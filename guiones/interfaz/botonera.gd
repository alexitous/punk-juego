class_name Botonera
extends Control
## Botones de ataque: selector fisico / fruta (solo si el personaje tiene fruta) y los huecos del modo elegido.
## Mantener pulsado mantiene la habilidad; arrastrar el dedo sin soltar gira la camara.

signal arrastra_camara(delta: Vector2)

const NADA := -2
const SELECTOR := -1
const CAMBIA_FRUTA := -3
const OPCION := -10       ## -10, -11...: cada fruta de la lista desplegada
const GRANDE := 66.0
const CHICO := 47.0
const ARCO := 200.0
const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)

var quien: Jugador
var prepara := Callable()  ## (fruta) -> true si ya se puede comer; si no, quien la puso la prepara y se la da

var _dedos := {}          ## dedo -> hueco
var _antes := {}          ## dedo -> ultima posicion
var lanzadas := 0         ## habilidades lanzadas, para las pruebas
var _aviso := ""
var _aviso_t := 0.0
var _salto := 0.0         ## animacion al cambiar de modo
var _abierta := false     ## lista de frutas desplegada


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _rep() -> Repertorio:
	return quien.repertorio


func centro(i: int) -> Vector2:
	var alto := size.y >= size.x
	var c := Vector2(size.x - (96.0 if alto else 128.0), size.y - (190.0 if alto else 104.0))
	if i == 0:
		return c
	var a := deg_to_rad(180.0 + (i - 1) * 30.0)
	return c + Vector2(cos(a), sin(a)) * ARCO


func radio(i: int) -> float:
	return GRANDE if i == 0 else CHICO


func caja_selector() -> Rect2:
	var c := centro(0)
	return Rect2(minf(c.x - 178.0, size.x - 268.0), c.y - ARCO - CHICO - 104.0, 248.0, 78.0)


## Solo en el entrenamiento: para probar todas las frutas con el mismo personaje
func caja_fruta() -> Rect2:
	return Rect2(24.0, 88.0, 246.0, 46.0)


## Lugar de cada fruta en la lista, debajo del boton: en dos columnas en vertical y en tres en horizontal
func caja_opcion(i: int) -> Rect2:
	var q := caja_fruta()
	var n := 3 if size.x > 1000.0 else 2
	return Rect2(q.position + Vector2((i % n) * 258.0, 58.0 + floorf(i / float(n)) * 56.0), q.size)


func _que_hay(p: Vector2) -> int:
	if _abierta:
		for i in Frutas.TODAS.size():
			if caja_opcion(i).grow(4.0).has_point(p):
				return OPCION - i
	if _rep().tiene_fruta() and caja_fruta().grow(8.0).has_point(p):
		return CAMBIA_FRUTA
	if _rep().tiene_fruta() and caja_selector().grow(8.0).has_point(p):
		return SELECTOR
	for i in _rep().actuales().size():
		if p.distance_to(centro(i)) < radio(i) + 8.0:
			return i
	return NADA


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var p: Vector2 = make_input_local(e).position
		if e.pressed and not e.canceled:
			var h := _que_hay(p)
			if h != CAMBIA_FRUTA:
				_abierta = false
			if h == NADA:
				return
			get_viewport().set_input_as_handled()
			_dedos[e.index] = h
			_antes[e.index] = p
			if h <= OPCION:
				_come(Frutas.TODAS[OPCION - h])
			elif h == CAMBIA_FRUTA:
				_abierta = not _abierta and _rep().en_marcha() == null
			elif h == SELECTOR:
				_elige(Repertorio.Modo.FRUTA if p.x > caja_selector().get_center().x else Repertorio.Modo.FISICO)
			else:
				_pulsa(h)
		elif _dedos.has(e.index):
			get_viewport().set_input_as_handled()
			var h: int = _dedos[e.index]
			_dedos.erase(e.index)
			if h >= 0:
				_suelta(h)
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		get_viewport().set_input_as_handled()
		var p: Vector2 = make_input_local(e).position
		if _dedos[e.index] >= 0:
			arrastra_camara.emit(p - _antes[e.index])
		_antes[e.index] = p


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k.echo:
		return
	if k.pressed and k.physical_keycode in [KEY_Q, KEY_TAB]:
		_elige(Repertorio.Modo.FISICO if _rep().modo == Repertorio.Modo.FRUTA else Repertorio.Modo.FRUTA)
	if k.pressed and k.physical_keycode == KEY_E:
		_otra_fruta()
	var i := int(k.physical_keycode) - KEY_1
	if i >= 0 and i < _rep().actuales().size():
		if k.pressed:
			_pulsa(i)
		else:
			_suelta(i)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_PAUSED or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_dedos.clear()
		if quien:
			for t in _rep().todas():
				t.suelta(quien)


func _otra_fruta() -> void:
	_come(Frutas.TODAS[(Frutas.TODAS.find(_rep().id_fruta) + 1) % Frutas.TODAS.size()])


func _come(id: String) -> void:
	if id == _rep().id_fruta or (prepara.is_valid() and not prepara.call(id)):
		return
	if quien.come(id):
		avisa("Fruta %s" % _rep().nombre_fruta)


func avisa(que: String) -> void:
	_salto = 1.0
	_aviso = que
	_aviso_t = 1.6


func _elige(m: Repertorio.Modo) -> void:
	if _rep().cambia(m):
		_salto = 1.0


func _pulsa(i: int) -> void:
	var t := _rep().actuales()[i]
	if not t.lista:
		_aviso = "%s: todavía no disponible" % t.nombre
		_aviso_t = 1.6
		return
	if quien.puede_actuar() and _rep().lanza(t, quien):
		lanzadas += 1


func _suelta(i: int) -> void:
	if i < _rep().actuales().size():
		_rep().actuales()[i].suelta(quien)


func _process(dt: float) -> void:
	_aviso_t = maxf(0.0, _aviso_t - dt)
	_salto = maxf(0.0, _salto - dt * 5.0)
	queue_redraw()


func _draw() -> void:
	if quien == null:
		return
	var letra := get_theme_default_font()
	var marcha := _rep().en_marcha()
	var lista := _rep().actuales()
	var fruta := _rep().modo == Repertorio.Modo.FRUTA
	for i in lista.size():
		var t := lista[i]
		var c := centro(i)
		var r := radio(i) * (1.0 - 0.18 * _salto)
		var apagada := not t.lista or (marcha != null and marcha != t)
		var a := 0.62 if apagada else 0.94
		var fondo := (_rep().color_fruta if fruta else Color(0.62, 0.27, 0.20)) if not t.activa else _rep().color_activa
		if apagada:
			fondo = fondo.lerp(Color(0.38, 0.37, 0.38), 0.72)
		if t.activa:
			draw_circle(c, r + 11.0, Color(_rep().color_activa, 0.35))
		draw_circle(c, r, Color(fondo, a * 0.86))
		draw_arc(c, r, 0.0, TAU, 56, Color(TINTA, a), 5.0, true)
		var tono := Color(TINTA if t.activa else CREMA, a)
		if not t.icono(self, c, r * 0.62, tono):
			_icono(t.id, c, r * 0.62, tono)
		if t.recarga > 0.0 and t.espera > 0.0:
			draw_arc(c, r - 6.0, -PI / 2.0, -PI / 2.0 + TAU * t.recarga / t.espera, 40, Color(CREMA, 0.8), 6.0, true)
		if not t.lista:
			_candado(c + Vector2(r, r) * 0.66, 13.0)
		elif i == 0:
			_escribe(letra, c + Vector2(0.0, r + 25.0), t.nombre, 21, Color(TINTA, 0.9))
	if _rep().tiene_fruta():
		_dibuja_selector(letra, fruta, marcha != null)
		_dibuja_fruta(letra, marcha != null)
	if _aviso_t > 0.0:
		_escribe(letra, Vector2(size.x * 0.5, size.y * 0.30), _aviso, 26, Color(TINTA, minf(1.0, _aviso_t * 2.5)))


## Ranking de una fruta: su numero del 1 al 10 en una chapa redonda. Tambien va encima de los bots
static func chapa(lienzo: CanvasItem, letra: Font, c: Vector2, r: float, id: String, a := 1.0) -> void:
	lienzo.draw_circle(c, r, Color(TINTA, a))
	lienzo.draw_circle(c, r * 0.84, Color(CREMA, a))
	var n := str(int(Frutas.PODER[id]))
	var talla := maxi(8, roundi(r * 1.35))
	var w := letra.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
	lienzo.draw_string(letra, c + Vector2(-w * 0.5, talla * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, Color(TINTA, a))


func _escribe(letra: Font, p: Vector2, que: String, talla: int, c: Color) -> void:
	var w := letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
	draw_string_outline(letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, 7, Color(CREMA, c.a * 0.9))
	draw_string(letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, c)


func _dibuja_selector(letra: Font, fruta: bool, quieto: bool) -> void:
	var q := caja_selector()
	var a := 0.5 if quieto else 0.95
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(39)
	s.bg_color = Color(TINTA, 0.55 * a)
	s.border_color = Color(TINTA, a)
	s.set_border_width_all(5)
	draw_style_box(s, q)
	var mitad := Rect2(q.position + Vector2(q.size.x * 0.5 if fruta else 0.0, 0.0), Vector2(q.size.x * 0.5, q.size.y))
	var m := StyleBoxFlat.new()
	m.set_corner_radius_all(32)
	m.bg_color = Color(_rep().color_fruta if fruta else Color(0.62, 0.27, 0.20), a)
	draw_style_box(m, mitad.grow(-8.0))
	for i in 2:
		var c := Vector2(q.position.x + q.size.x * (0.25 + 0.5 * i), q.get_center().y + 8.0)
		var t: String = ["Físico", "Fruta"][i]
		var w := letra.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(letra, c - Vector2(w * 0.5, 0.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(CREMA, a if (i == 1) == fruta else a * 0.7))


func _dibuja_fruta(letra: Font, quieto: bool) -> void:
	if _abierta:
		var fondo := StyleBoxFlat.new()
		fondo.set_corner_radius_all(30)
		fondo.bg_color = Color(CREMA, 0.88)
		fondo.border_color = Color(TINTA, 0.9)
		fondo.set_border_width_all(4)
		draw_style_box(fondo, caja_opcion(0).merge(caja_opcion(Frutas.TODAS.size() - 1)).merge(caja_opcion(1)).merge(caja_opcion(2)).grow(12.0))
		for i in Frutas.TODAS.size():
			var f: Array = Frutas.FICHAS[Frutas.TODAS[i]]
			var o := caja_opcion(i)
			var p := StyleBoxFlat.new()
			p.set_corner_radius_all(23)
			p.bg_color = f[1]
			p.border_color = f[2] if Frutas.TODAS[i] == _rep().id_fruta else TINTA
			p.set_border_width_all(6 if Frutas.TODAS[i] == _rep().id_fruta else 4)
			draw_style_box(p, o)
			var w := letra.get_string_size(f[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			draw_string(letra, o.get_center() + Vector2(-w * 0.5 + 12.0, 8.0), f[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, CREMA)
			chapa(self, letra, Vector2(o.position.x + o.size.y * 0.5, o.get_center().y), o.size.y * 0.31, Frutas.TODAS[i])
	var q := caja_fruta()
	var a := 0.45 if quieto else 0.95
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(23)
	s.bg_color = Color(_rep().color_fruta, a)
	s.border_color = Color(TINTA, a)
	s.set_border_width_all(4)
	draw_style_box(s, q)
	chapa(self, letra, q.position + Vector2(q.size.y * 0.5, q.size.y * 0.5), q.size.y * 0.33, _rep().id_fruta, a)
	draw_string(letra, q.position + Vector2(q.size.y * 0.5 + 22.0, 31.0), "Fruta: %s" % _rep().nombre_fruta, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(CREMA, a))
	# dos flechas en circulo: cambiar
	var c := q.position + Vector2(q.size.x - 28.0, q.size.y * 0.5)
	for i in 2:
		var g := PI * i
		draw_arc(c, 9.0, g + 0.35, g + 2.6, 12, Color(CREMA, a), 3.0, true)
		var p := c + Vector2.from_angle(g + 2.75) * 9.0
		var t := Vector2.from_angle(g + 2.75 + PI / 2.0)
		draw_colored_polygon(PackedVector2Array([p + t * 6.0, p + t.orthogonal() * 5.0, p - t.orthogonal() * 5.0]), Color(CREMA, a))


func _candado(c: Vector2, r: float) -> void:
	draw_circle(c, r + 6.0, Color(TINTA, 0.85))
	draw_arc(c + Vector2(0.0, -r * 0.25), r * 0.45, PI, TAU, 14, CREMA, 3.0, true)
	draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.2), Vector2(r * 1.24, r * 0.9)), CREMA)


func _icono(id: String, c: Vector2, r: float, col: Color) -> void:
	var g := maxf(3.0, r * 0.11)
	match id:
		"golpe":
			for i in 4:
				var x := c.x + r * (-0.62 + 0.34 * i)
				draw_rect(Rect2(x, c.y - r * 0.55, r * 0.29, r * 0.62), col)
			draw_rect(Rect2(c.x - r * 0.62, c.y + r * 0.14, r * 1.31, r * 0.44), col)
			draw_line(c + Vector2(-r * 0.80, -r * 0.02), c + Vector2(r * 0.10, r * 0.08), col, g * 1.8, true)
		"domo":
			_persona(c + Vector2(0.0, r * 0.62), r * 0.80, col)
			draw_arc(c + Vector2(0.0, r * 0.60), r * 1.02, PI, TAU, 36, col, g, true)
			draw_line(c + Vector2(-r * 1.12, r * 0.62), c + Vector2(r * 1.12, r * 0.62), col, g, true)
		"muro", "ariete":
			var talla := r * (1.36 if id == "muro" else 1.10)
			_losa(Rect2(c + Vector2(-talla * 0.5 if id == "muro" else -r * 0.24, -talla * 0.5), Vector2.ONE * talla), col, g)
			if id == "ariete":
				for i in 3:
					draw_line(c + Vector2(-r * (0.98 - 0.14 * (i % 2)), r * (-0.36 + 0.36 * i)), c + Vector2(-r * 0.40, r * (-0.36 + 0.36 * i)), col, g, true)
		"tenaza":
			_persona(c + Vector2(0.0, r * 0.52), r * 0.92, col)
			for i: float in [-1.0, 1.0]:
				draw_rect(Rect2(c + Vector2(r * (0.86 * i - 0.10), -r * 0.62), Vector2(r * 0.20, r * 1.24)), col)
				var p := c + Vector2(r * 0.34 * i, 0.0)
				draw_colored_polygon(PackedVector2Array([p, p + Vector2(r * 0.30 * i, -r * 0.20), p + Vector2(r * 0.30 * i, r * 0.20)]), col)
		"prensa":
			_persona(c + Vector2(0.0, r * 0.38), r * 0.55, col)
			draw_arc(c, r * 0.62, 0.0, TAU, 36, col, g * 0.8, true)
			for i in 4:
				var d := Vector2.from_angle(PI / 4.0 + PI / 2.0 * i)
				var p := c + d * r * 0.74
				draw_colored_polygon(PackedVector2Array([p, p + d * r * 0.36 + d.orthogonal() * r * 0.2, p + d * r * 0.36 - d.orthogonal() * r * 0.2]), col)
		_:
			var letra := get_theme_default_font()
			var w := letra.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.7)).x
			draw_string(letra, c + Vector2(-w * 0.5, r * 0.62), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.7), col)


## Cuadrado de vidrio con su reflejo
func _losa(q: Rect2, col: Color, g: float) -> void:
	draw_rect(q, col, false, g)
	for i: float in [0.42, 0.62]:
		draw_line(q.position + Vector2(q.size.x * 0.18, q.size.y * (i + 0.18)), q.position + Vector2(q.size.x * (i + 0.18), q.size.y * 0.18), col, g * 0.7, true)


func _persona(pie: Vector2, h: float, col: Color) -> void:
	draw_circle(pie + Vector2(0.0, -h * 0.80), h * 0.20, col)
	draw_rect(Rect2(pie + Vector2(-h * 0.19, -h * 0.55), Vector2(h * 0.38, h * 0.55)), col)
