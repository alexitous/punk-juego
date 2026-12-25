class_name PantallaEncargos
extends CanvasLayer
## El tablon de encargos por dentro: tres papeles clavados en una tabla, uno debajo de otro en vertical y uno al lado de otro en horizontal. Se cogen y se dejan con
## el dedo. Mientras esta abierta el juego se para. Se dibuja con lineas y solo cuando cambia algo.

const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const PAPEL := Color(0.97, 0.93, 0.82)
const TABLA := Color(0.46, 0.30, 0.18)
const VETA := Color(0.36, 0.22, 0.13)
const AGUA := Color(0.16, 0.42, 0.62)
const VERDE := Color(0.17, 0.42, 0.15)
const LIMA := Color(0.76, 0.84, 0.36)
const GIROS := [-0.016, 0.012, -0.009]      ## cada papel, un poco torcido
const BOTON := Vector2(212.0, 70.0)
const DENTRO := 16.0           ## del borde del papel a sus botones
const NADA := -1
const CIERRA := 100
const FUERA := 101

var quien: Jugador
var sueltan: Array[Node] = []  ## los mandos: al abrirla, sueltan los dedos que tuvieran puestos
var abierta := false

var _hoja: Hoja
var _letra: Font


## El lienzo: pinta lo que diga la pantalla y le pasa los toques
class Hoja:
	extends Control

	var p: PantallaEncargos
	var _dedo := -1
	var _toco := PantallaEncargos.NADA

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		resized.connect(queue_redraw)

	func _draw() -> void:
		p._pinta(self)

	func _input(e: InputEvent) -> void:
		if not p.abierta:
			return
		if e is InputEventKey:
			if e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_F]:
				p.cierra()
			get_viewport().set_input_as_handled()
			return
		var t := e as InputEventScreenTouch
		if t == null:
			if e is InputEventScreenDrag:
				get_viewport().set_input_as_handled()
			return
		get_viewport().set_input_as_handled()
		var donde: Vector2 = make_input_local(e).position
		if t.pressed and not t.canceled:
			if _dedo < 0:
				_dedo = t.index
				_toco = p.que_hay(donde)
		elif t.index == _dedo:
			_dedo = -1
			if not t.canceled and _toco != PantallaEncargos.NADA and p.que_hay(donde) == _toco:      # vale si lo suelta donde lo ha puesto
				p._toca(_toco)


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_hoja = Hoja.new()
	_hoja.p = self
	add_child(_hoja)
	_letra = _hoja.get_theme_default_font()


func abre() -> void:
	if abierta or quien == null or quien.progreso == null:
		return
	abierta = true
	visible = true
	for n in sueltan:
		n.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	get_tree().paused = true
	_hoja.queue_redraw()


func cierra() -> void:
	if not abierta:
		return
	abierta = false
	visible = false
	get_tree().paused = false
	quien.progreso.escribe()


# ---------------------------------------------------------------- donde va cada cosa

func _alta() -> bool:
	return _hoja.size.y >= _hoja.size.x


func caja_tabla() -> Rect2:
	var s := _hoja.size
	if _alta():
		var alto := minf(s.y - 36.0, 1180.0)
		return Rect2(22.0, (s.y - alto) * 0.5, s.x - 44.0, alto)
	var ancho := minf(s.x - 60.0, 1500.0)
	return Rect2((s.x - ancho) * 0.5, 24.0, ancho, s.y - 48.0)


func caja_cierra() -> Rect2:
	var q := caja_tabla()
	return Rect2(q.end.x - 88.0, q.position.y + 14.0, 74.0, 74.0)


func caja_papel(i: int) -> Rect2:
	var q := caja_tabla()
	var arriba := 108.0
	if _alta():
		var alto := (q.size.y - arriba - 10.0) / Encargos.PAPELES
		return Rect2(q.position.x + 26.0, q.position.y + arriba + alto * i, q.size.x - 52.0, alto - 18.0)
	var ancho := (q.size.x - 40.0) / Encargos.PAPELES
	return Rect2(q.position.x + 20.0 + ancho * i + 12.0, q.position.y + arriba, ancho - 24.0, q.size.y - arriba - 32.0)


func caja_boton(i: int) -> Rect2:
	var q := caja_papel(i)
	return Rect2(q.end - BOTON - Vector2.ONE * DENTRO, BOTON)


func que_hay(p: Vector2) -> int:
	if caja_cierra().grow(10.0).has_point(p):
		return CIERRA
	for i in Encargos.PAPELES:
		if caja_boton(i).grow(8.0).has_point(p):
			return i
	return FUERA if not caja_tabla().has_point(p) else NADA


func _toca(que: int) -> void:
	Sonido.toca("toque")
	if que == CIERRA or que == FUERA:
		cierra()
		return
	var e := quien.progreso.encargos
	if e.papeles[que]["cogido"]:
		e.deja(que)
	else:
		e.coge(que)
	_hoja.queue_redraw()


# ---------------------------------------------------------------- dibujo

func _pon(l: CanvasItem, p: Vector2, que: String, talla: int, color: Color, ancho := -1.0, donde := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	l.draw_string(_letra, p, que, donde, ancho, talla, color)


func _cuadro(l: CanvasItem, q: Rect2, fondo: Color, borde: Color, radio: int, grueso := 4) -> void:
	var g := StyleBoxFlat.new()
	g.bg_color = fondo
	g.border_color = borde
	g.set_border_width_all(grueso)
	g.set_corner_radius_all(radio)
	g.anti_aliasing = true
	l.draw_style_box(g, q)


func _pinta(l: Hoja) -> void:
	if quien == null or quien.progreso == null:
		return
	l.draw_rect(Rect2(Vector2.ZERO, l.size), Color(0.03, 0.03, 0.05, 0.66))
	var q := caja_tabla()
	_cuadro(l, q, TABLA, TINTA, 22, 6)
	var tablas := 9 if _alta() else 6
	for k in range(1, tablas):      # las juntas de las tablas y unas vetas
		var y := q.position.y + q.size.y * k / tablas
		l.draw_line(Vector2(q.position.x + 8.0, y), Vector2(q.end.x - 8.0, y), Color(VETA, 0.9), 4.0)
		l.draw_line(Vector2(q.position.x + q.size.x * fmod(0.13 * k, 0.5), y - 34.0), Vector2(q.position.x + q.size.x * (0.42 + fmod(0.13 * k, 0.5)), y - 34.0), Color(VETA, 0.4), 3.0)
	_pon(l, q.position + Vector2(32.0, 60.0), "Encargos", 46, CREMA)
	_pon(l, q.position + Vector2(34.0, 94.0), "Se cobran solos al cumplirlos", 24, Color(CREMA, 0.8))
	var c := caja_cierra()
	_cuadro(l, c, TINTA, Color(CREMA, 0.25), 20, 3)
	for s: float in [-1.0, 1.0]:
		l.draw_line(c.get_center() + Vector2(-15.0, -15.0 * s), c.get_center() + Vector2(15.0, 15.0 * s), CREMA, 6.0, true)
	for i in Encargos.PAPELES:
		_pinta_papel(l, i)


func _pinta_papel(l: Hoja, i: int) -> void:
	var e: Dictionary = quien.progreso.encargos.papeles[i]
	var en := caja_papel(i)
	l.draw_set_transform(en.get_center(), GIROS[i])
	var q := Rect2(-en.size * 0.5, en.size)
	l.draw_rect(Rect2(q.position + Vector2(5.0, 8.0), q.size), Color(0.0, 0.0, 0.0, 0.28))
	_cuadro(l, q, PAPEL, TINTA, 5, 4)
	l.draw_circle(Vector2(0.0, q.position.y + 16.0), 11.0, TINTA)
	l.draw_circle(Vector2(0.0, q.position.y + 16.0), 7.5, Color(0.75, 0.24, 0.20) if e["cogido"] else Color(0.62, 0.62, 0.66))
	var centro := q.position + Vector2(60.0, 68.0)
	l.draw_circle(centro, 39.0, TINTA)
	l.draw_circle(centro, 35.0, AGUA if e["cogido"] else Color(0.30, 0.27, 0.33))
	icono(l, e, centro, 24.0)
	var x := q.position.x + 116.0
	var ancho := q.end.x - x - 20.0
	var talla := 34
	while talla > 24 and _letra.get_string_size(Encargos.titulo(e), HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x > ancho:
		talla -= 1
	_pon(l, Vector2(x, q.position.y + 64.0), Encargos.titulo(e), talla, TINTA)
	var abajo := q.end.y - DENTRO - BOTON.y
	var renglones := maxi(1, floori((abajo - (q.position.y + 78.0)) / 31.0))
	l.draw_multiline_string(_letra, Vector2(x, q.position.y + 100.0), Encargos.texto(e), HORIZONTAL_ALIGNMENT_LEFT, ancho, 25, renglones, Color(TINTA, 0.82))
	var b := Rect2(q.end - BOTON - Vector2.ONE * DENTRO, BOTON)
	var izquierda := q.position.x + 24.0
	var sitio := b.position.x - izquierda - 16.0
	if e["cogido"]:
		_cuadro(l, b, Color(PAPEL.darkened(0.12), 1.0), TINTA, 20, 4)
		_pon(l, b.position + Vector2(0.0, 47.0), "Dejar", 30, TINTA, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var lleva := "%d de %d" % [e["va"], e["n"]] if e["n"] > 1 else "Lo llevas"
		_pon(l, Vector2(izquierda, b.position.y + 28.0), lleva, 27, AGUA, sitio)
		var barra := Rect2(izquierda, b.position.y + 44.0, sitio, 14.0)
		l.draw_rect(barra.grow(3.0), TINTA)
		l.draw_rect(barra, Color(PAPEL.darkened(0.22), 1.0))
		l.draw_rect(Rect2(barra.position, Vector2(barra.size.x * float(e["va"]) / float(e["n"]), barra.size.y)), AGUA)
	else:
		_cuadro(l, b, AGUA, TINTA, 20, 4)
		_pon(l, b.position + Vector2(0.0, 47.0), "Coger", 32, CREMA, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var t := quien.progreso.talentos
		var da := roundi(float(e["parte"]) * Experiencia.pide(t.nivel)) if t.nivel < Talentos.NIVEL_MAXIMO else 0
		_pon(l, Vector2(izquierda, b.position.y + 34.0), "+%d" % da, 32, VERDE, sitio)
		_pon(l, Vector2(izquierda, b.position.y + 62.0), "de experiencia", 22, VERDE, sitio)
	l.draw_set_transform(Vector2.ZERO, 0.0)


## El dibujo de cada clase de encargo, en un circulo de ese radio
static func icono(l: CanvasItem, e: Dictionary, c: Vector2, r: float) -> void:
	match e["tipo"]:
		"llega":
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, 0.45) * r, c + Vector2(0.9, 0.45) * r, c + Vector2(0.55, 0.95) * r, c + Vector2(-0.6, 0.95) * r]), CREMA)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.05, -1.0) * r, c + Vector2(0.85, 0.28) * r, c + Vector2(0.05, 0.28) * r]), CREMA)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.12, -0.7) * r, c + Vector2(-0.12, 0.28) * r, c + Vector2(-0.75, 0.28) * r]), Color(CREMA, 0.75))
		"cofre":
			l.draw_rect(Rect2(c + Vector2(-0.9, -0.05) * r, Vector2(1.8, 0.85) * r), CREMA)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, -0.18) * r, c + Vector2(-0.9, -0.5) * r, c + Vector2(-0.6, -0.8) * r, c + Vector2(0.6, -0.8) * r, c + Vector2(0.9, -0.5) * r, c + Vector2(0.9, -0.18) * r]), CREMA)
			l.draw_circle(c + Vector2(0.0, 0.06) * r, 0.24 * r, AGUA if e["cogido"] else Color(0.30, 0.27, 0.33))
		"mando":
			var p := PackedVector2Array()
			for k in 10:
				p.append(c + Vector2.from_angle(-PI * 0.5 + TAU * k / 10.0) * r * (1.05 if k % 2 == 0 else 0.45))
			l.draw_colored_polygon(p, Color(0.98, 0.80, 0.30))
		"dueno":      # una corona
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.85, 0.75) * r, c + Vector2(-1.0, -0.55) * r, c + Vector2(-0.45, -0.05) * r, c + Vector2(0.0, -0.95) * r, c + Vector2(0.45, -0.05) * r,
				c + Vector2(1.0, -0.55) * r, c + Vector2(0.85, 0.75) * r]), Color(0.98, 0.80, 0.30))
			for x: float in [-0.45, 0.0, 0.45]:
				l.draw_circle(c + Vector2(x, 0.45) * r, 0.13 * r, Color(0.80, 0.26, 0.22))
		"faro":      # la torre y sus dos haces
			for lado: float in [-1.0, 1.0]:
				l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.12 * lado, -0.55) * r, c + Vector2(1.05 * lado, -1.0) * r, c + Vector2(1.05 * lado, -0.15) * r]), Color(1.0, 0.86, 0.36))
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.26, -0.30) * r, c + Vector2(0.26, -0.30) * r, c + Vector2(0.44, 0.95) * r, c + Vector2(-0.44, 0.95) * r]), CREMA)
			l.draw_rect(Rect2(c + Vector2(-0.24, -0.80) * r, Vector2(0.48, 0.42) * r), CREMA)
			l.draw_rect(Rect2(c + Vector2(-0.33, 0.12) * r, Vector2(0.66, 0.24) * r), Color(0.80, 0.26, 0.22))
		_:
			var que: String = {"tumba": "diana", "seguidos": "corazon", "deprisa": "reloj", "rompe": "mazo", "manera": {"cuerpo": "puno", "fruta": "fruta", "espadas": "sable", "fuego": "fusil"}.get(e["rama"], "puno")}[e["tipo"]]
			IconosTalentos.pinta(l, [que], c, r, CREMA)
