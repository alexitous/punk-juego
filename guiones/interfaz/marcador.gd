class_name Marcador
extends Control
## Barras de vida y textos flotantes, dibujados sobre el mundo.

var jugador: Luchador

var fuera := 0        ## rivales que no caben en la pantalla y se avisan en el borde

var _textos: Array[Dictionary] = []
var _vista := {}      ## vida que se ve en la barra (baja con retraso)
var _letra: Font
var _ficha := StyleBoxFlat.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	_ficha.set_corner_radius_all(20)
	_ficha.set_border_width_all(3)
	_ficha.border_color = Color(0.06, 0.05, 0.06)
	_ficha.anti_aliasing_size = 0.8


func texto(donde: Vector3, que: String, color: Color) -> void:
	# no apila el mismo aviso en el mismo sitio
	for t in _textos:
		if t["que"] == que and t["edad"] < 0.35 and que == "BLOQUEADO":
			return
	_textos.append({"donde": donde + Vector3(randf_range(-0.12, 0.12), 0.0, 0.0), "que": que, "color": color, "edad": 0.0})


func _process(dt: float) -> void:
	for t in _textos:
		t["edad"] += dt
	_textos = _textos.filter(func(t: Dictionary) -> bool: return t["edad"] < 0.9)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		_vista[e] = lerpf(_vista.get(e, e.vida), e.vida, 1.0 - exp(-5.0 * dt))
	queue_redraw()


func _barra(p: Vector2, talla: Vector2, e: Luchador, color: Color) -> void:
	draw_rect(Rect2(p - Vector2.ONE * 3.0, talla + Vector2.ONE * 6.0), Color(0.06, 0.05, 0.06, 0.85))
	draw_rect(Rect2(p, talla), Color(0.25, 0.22, 0.24, 0.9))
	draw_rect(Rect2(p, Vector2(talla.x * clampf(_vista.get(e, e.vida) / e.vida_maxima, 0.0, 1.0), talla.y)), Color(0.96, 0.93, 0.85))
	draw_rect(Rect2(p, Vector2(talla.x * clampf(e.vida / e.vida_maxima, 0.0, 1.0), talla.y)), color)


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or jugador == null:
		return
	_barra(Vector2(28.0, 26.0), Vector2(minf(330.0, size.x * 0.42), 20.0), jugador, Color(0.62, 0.80, 0.25))
	var puestos := [0, 0]
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == jugador or not e.en_pie() or (e.oculto and e.bando != jugador.bando):
			continue
		if e is Bot and not _se_ve(cam, e.pecho()):
			_avisa_fuera(cam, e as Bot, puestos)
			continue
		var alto := e.global_position + Vector3.UP * (e.alto + 0.28)
		if cam.is_position_behind(alto):
			continue
		var p := cam.unproject_position(alto)
		var k := clampf(7.0 / cam.global_position.distance_to(alto), 0.45, 1.2)
		_barra(p - Vector2(46.0 * k, 4.0), Vector2(92.0 * k, 9.0 * k), e, Color(0.62, 0.80, 0.25) if e.bando == jugador.bando else Color(0.88, 0.33, 0.26))
		if e is Bot:   # el nombre de su fruta, con su color
			var talla := roundi(maxf(15.0, 21.0 * k))
			var ancho := _centrado(p + Vector2(talla * 0.62, -9.0 * k), (e as Bot).repertorio.nombre_fruta, talla, (e as Bot).color().darkened(0.25), 6)
			Botonera.chapa(self, _letra, p + Vector2(-ancho * 0.5 - talla * 0.24, -9.0 * k - talla * 0.36), talla * 0.66, (e as Bot).repertorio.id_fruta)
	fuera = puestos[0] + puestos[1]
	for t in _textos:
		if cam.is_position_behind(t["donde"]):
			continue
		var u: float = t["edad"] / 0.9
		var p := cam.unproject_position(t["donde"]) + Vector2(0.0, -58.0 * (1.0 - pow(1.0 - u, 2.0)))
		# los de las peleas lejanas, mas pequenos
		var talla := roundi((30 if t["que"] != "BLOQUEADO" else 24) * clampf(11.0 / cam.global_position.distance_to(t["donde"]), 0.5, 1.0))
		var c: Color = t["color"]
		c.a = 1.0 - smoothstep(0.6, 1.0, u)
		_centrado(p, t["que"], talla, c, 8)


func _se_ve(cam: Camera3D, p: Vector3) -> bool:
	if cam.is_position_behind(p):
		return false
	var q := cam.unproject_position(p)
	return q.x > 6.0 and q.x < size.x - 6.0 and q.y > 0.0 and q.y < size.y


## Ficha pegada al borde del lado hacia el que hay que girar, con la fruta, los metros y la vida. puestos: cuantas hay ya a cada lado
func _avisa_fuera(cam: Camera3D, b: Bot, puestos: Array) -> void:
	var d := b.global_position - jugador.global_position
	var der := (b.global_position - cam.global_position).dot(cam.global_basis.x) >= 0.0
	var que := "%s  %d m" % [b.repertorio.nombre_fruta, roundi(Vector2(d.x, d.z).length())]
	var talla := Vector2(_letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 54.0, 42.0)
	# en vertical, a la altura del horizonte; en horizontal, entre los botones de arriba y los de abajo
	var y: float = (size.y * 0.26 if size.y > size.x else (108.0 if der else 146.0)) + 50.0 * puestos[int(der)]
	puestos[int(der)] += 1
	var x := size.x - talla.x - 10.0 if der else 10.0
	_ficha.bg_color = b.color().darkened(0.32)
	draw_style_box(_ficha, Rect2(Vector2(x, y), talla))
	var punta := Vector2(x + talla.x - 12.0, y + 19.0) if der else Vector2(x + 12.0, y + 19.0)
	var atras := -11.0 if der else 11.0
	draw_colored_polygon(PackedVector2Array([punta, punta + Vector2(atras, -8.0), punta + Vector2(atras, 8.0)]), Color(1.0, 1.0, 0.96))
	var a := Vector2(x + (18.0 if der else 34.0), y + 25.0)
	draw_string(_letra, a, que, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 1.0, 0.96))
	var largo := talla.x - 54.0
	draw_rect(Rect2(a.x, y + 31.0, largo, 4.0), Color(0.06, 0.05, 0.06, 0.6))
	draw_rect(Rect2(a.x, y + 31.0, largo * clampf(b.vida / b.vida_maxima, 0.0, 1.0), 4.0), Color(1.0, 0.62, 0.52))


## Devuelve lo que ocupa
func _centrado(p: Vector2, que: String, talla: int, c: Color, borde: int) -> float:
	var w := _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
	draw_string_outline(_letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, borde, Color(1.0, 1.0, 0.96, c.a))
	draw_string(_letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, c)
	return w
