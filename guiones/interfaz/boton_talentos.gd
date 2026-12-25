class_name BotonTalentos
extends Control
## El boton que abre los talentos: la puntuacion de poder de quien juega, su grado, el nivel y la experiencia, con una chapa roja si le quedan puntos por
## gastar. Va a la derecha del de la fruta, lejos del minimapa y de los mandos. Tambien da el aviso de subir de nivel, sin parar la pelea.

const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const FONDO := Color(0.20, 0.17, 0.24)
const LIMA := Color(0.76, 0.84, 0.36)
const ROJO := Color(0.88, 0.24, 0.20)
const DURA := 3.0              ## segundos que se ve el aviso de nivel
const NADIE := -1
const LETRA := 22

var quien: Jugador
var pantalla: PantallaTalentos

var _letra: Font
var _aviso := Node2D.new()
var _aviso_t := 0.0
var _dice := ["", "", ""]
var _cola: Array[Array] = []   ## avisos que esperan a que acabe el de ahora: un encargo cumplido puede ademas subir de nivel
var _tenia := {}               ## las estadisticas que llevaba, para decir cuanto sube cada una
var _cara := []
var _dedo := NADIE
var _late := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	_aviso.draw.connect(_pinta_aviso)
	_aviso.visible = false
	add_child(_aviso)
	visible = false


func pon(j: Jugador, p: PantallaTalentos) -> void:
	quien = j
	pantalla = p
	p.juego_boton = self
	visible = true
	j.progreso.sube.connect(_sube)
	j.progreso.premia.connect(_anuncia)
	j.progreso.avisa.connect(_anuncia)
	_tenia = _cuerpo()


func caja() -> Rect2:
	return Rect2(284.0, 72.0, 220.0, 84.0)


## Se abre la pantalla: con el juego parado, el aviso de nivel se quedaria quieto detras
func calla() -> void:
	_cola.clear()
	_aviso_t = 0.0
	_aviso.visible = false


func _cuerpo() -> Dictionary:
	var c := quien.progreso.talentos.cuerpo
	return {Estadisticas.VIDA: roundi(quien.vida_maxima), Estadisticas.FUERZA: c.ensena(Estadisticas.FUERZA), Estadisticas.VELOCIDAD: c.ensena(Estadisticas.VELOCIDAD)}


## Tres renglones grandes en medio de la pantalla
func _anuncia(que: Array) -> void:
	if _aviso_t > 0.0:
		if que == _dice or que in _cola:      # ha pulsado otra vez donde se lo acaban de decir
			return
		if _cola.size() < 3:
			_cola.append(que)
		_aviso_t = minf(_aviso_t, DURA * 0.4)
		return
	_dice = que
	_aviso_t = DURA
	_aviso.queue_redraw()


func _sube(nivel: int) -> void:
	var tiene := _cuerpo()
	var suben := []
	for cual in Estadisticas.CUALES:
		if tiene[cual] > int(_tenia.get(cual, tiene[cual])):
			suben.append("%s +%d" % [Estadisticas.NOMBRES[cual], tiene[cual] - int(_tenia[cual])])
	_tenia = tiene
	_anuncia(["¡Nivel %d!" % nivel, "+1 punto de talento", " · ".join(suben)])
	Efectos.aro(quien.get_parent(), quien.global_position + Vector3.UP * 0.03, 2.4, LIMA, 0.7, 0.3)
	Efectos.chispas(quien.get_parent(), quien.pecho(), Vector3.UP, LIMA, 16)


func _input(e: InputEvent) -> void:
	var t := e as InputEventScreenTouch
	if t == null or not visible:
		return
	var p: Vector2 = make_input_local(e).position
	if t.pressed and not t.canceled:
		if _dedo == NADIE and caja().grow(6.0).has_point(p):
			_dedo = t.index
			get_viewport().set_input_as_handled()
	elif t.index == _dedo:
		_dedo = NADIE
		get_viewport().set_input_as_handled()
		if caja().grow(12.0).has_point(p):
			pantalla.abre()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if visible and k.pressed and not k.echo and k.physical_keycode == KEY_T:
		pantalla.abre()


func _process(dt: float) -> void:
	if quien == null or quien.progreso == null:
		return
	_aviso_t = maxf(0.0, _aviso_t - dt)
	if _aviso_t <= 0.0 and not _cola.is_empty():
		_anuncia(_cola.pop_front())
	_aviso.visible = _aviso_t > 0.0
	if _aviso.visible:
		var u := 1.0 - _aviso_t / DURA
		_aviso.position = Vector2(size.x * 0.5, size.y * (0.21 if size.y > size.x else 0.24) - 14.0 * smoothstep(0.0, 0.3, u))
		_aviso.modulate.a = smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.75, 1.0, u))
		_aviso.scale = Vector2.ONE * (1.0 + 0.25 * (1.0 - smoothstep(0.0, 0.12, u)))
	var pr := quien.progreso
	var sobran := pr.talentos.libres() if not pr.talentos.libre else 0
	_late = fmod(_late + dt, 1.2) if sobran > 0 else 0.0
	var hasta := pr.hasta_subir()
	var cara := [quien.poderio(), pr.talentos.nivel, floori(60.0 * pr.xp / hasta) if hasta > 0.0 else 60, sobran, floori(_late * 6.0)]
	if cara != _cara:
		_cara = cara
		queue_redraw()


func _draw() -> void:
	if _cara.is_empty():
		return
	var q := caja()
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(20)
	s.bg_color = Color(FONDO, 0.92)
	s.border_color = TINTA
	s.set_border_width_all(4)
	draw_style_box(s, q)
	var puntos: int = _cara[0]
	draw_string(_letra, q.position + Vector2(16.0, 37.0), str(puntos), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, CREMA)
	var nivel := "Nv %d" % _cara[1]
	draw_string(_letra, q.position + Vector2(q.size.x - 26.0 - _letra.get_string_size(nivel, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x, 34.0), nivel, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, Color(CREMA, 0.85))
	draw_string(_letra, q.position + Vector2(16.0, 62.0), FichaPoder.grado(puntos), HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, LIMA)
	var barra := Rect2(q.position + Vector2(18.0, 70.0), Vector2(q.size.x - 36.0, 6.0))
	draw_rect(barra.grow(2.0), TINTA)
	draw_rect(barra, Color(1, 1, 1, 0.16))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * _cara[2] / 60.0, barra.size.y)), LIMA)
	if _cara[3] > 0:
		var c := q.position + Vector2(q.size.x - 6.0, 6.0)
		var r := 17.0 + 2.5 * sin(_late / 1.2 * TAU)
		draw_circle(c, r + 3.0, TINTA)
		draw_circle(c, r, ROJO)
		var n := str(_cara[3])
		var wn := _letra.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		draw_string(_letra, c + Vector2(-wn * 0.5, 7.5), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, CREMA)


func _pinta_aviso() -> void:
	for i in _dice.size():
		var que: String = _dice[i]
		var talla := 46 if i == 0 else 26
		var w := _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
		var cabe := get_viewport_rect().size.x * 0.92      # en vertical, los nombres largos se salian por los dos lados
		if w > cabe:
			talla = floori(talla * cabe / w)
			w = _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
		var p := Vector2(-w * 0.5, 36.0 * i)
		_aviso.draw_string_outline(_letra, p, que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, 12, TINTA)
		_aviso.draw_string(_letra, p, que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, LIMA if i == 0 else CREMA)
