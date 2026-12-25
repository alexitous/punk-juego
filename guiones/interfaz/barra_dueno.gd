class_name BarraDueno
extends Control
## Lo que se ve de la pelea con un dueno: arriba, su nombre y su vida, con una marca donde cambia de fase; y el bocadillo con lo que canta, pegado a su cabeza o, si
## no cabe en la pantalla, al borde por el que esta. El bocadillo va entero del color del ataque: se tiene que leer sin mirarlo.

const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(1.0, 1.0, 0.96)
const ROJA := Color(0.88, 0.33, 0.26)
const LENTA := Color(0.96, 0.93, 0.85)      ## la vida que acaba de perder
const GRUESO := 16.0
const SALTA := 0.16            ## segundos que tarda el bocadillo en abrirse
const DIBUJO := 29.0           ## radio del dibujo de los que no cantan con palabras
const LEE := 5.0               ## los que se queda el consejo

var dueno: Dueno
var abierta := false

var _barra := Node2D.new()     ## el nombre y el marco
var _resto := Node2D.new()     ## la vida que pierde, que baja despacio
var _vida := Node2D.new()
var _marcas := Node2D.new()    ## donde cambia de fase
var _dice := Node2D.new()      ## el consejo
var _globo := Node2D.new()     ## el bocadillo
var _letra: Font
var _ficha := StyleBoxFlat.new()
var _asoma := 0.0
var _vista := 1.0
var _que := ""
var _figura: Tecnica           ## si no lo dice con palabras, lo que dibuja
var _tinte := Color.WHITE
var _edad := 99.0
var _dura := 0.0
var _pico := 0                 ## hacia donde senala el bocadillo: 0, abajo; -1, a la izquierda; 1, a la derecha
var _consejo := ""
var _consejo_t := 0.0
var _talla := Vector2.ZERO     ## la del bocadillo


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	_ficha.set_corner_radius_all(22)
	_ficha.set_border_width_all(4)
	_ficha.border_color = CREMA
	_ficha.anti_aliasing_size = 0.8
	for par: Array in [[_barra, _pinta_barra], [_resto, _pinta_vida.bind(_resto, LENTA)], [_vida, _pinta_vida.bind(_vida, ROJA)], [_marcas, _pinta_marcas], [_dice, _pinta_consejo], [_globo, _pinta_globo]]:
		par[0].draw.connect(par[1])
		par[0].visible = false
		add_child(par[0])
	resized.connect(_repinta)


func _repinta() -> void:
	for n: Node2D in [_barra, _resto, _vida, _marcas, _dice, _globo]:
		n.queue_redraw()


func _vertical() -> bool:
	return size.y > size.x


func ancho() -> float:
	return size.x * 0.66 if _vertical() else 520.0


## Donde va la barra: en vertical, debajo de la fruta y del mapa
func caja() -> Rect2:
	return Rect2((size.x - ancho()) * 0.5, 262.0 if _vertical() else 54.0, ancho(), GRUESO)


# ---------------------------------------------------------------- lo que le mandan

## A partir de ahora, lo que diga ese
func escucha(d: Dueno) -> void:
	_suelta()
	dueno = d
	d.canta.connect(_canta)
	d.se_calla.connect(calla)
	d.aconseja.connect(_aconseja)
	d.cambia_de_fase.connect(func(cual: int) -> void: _aconseja(d.consejo(cual)))


func _aconseja(que: String) -> void:
	_consejo = que
	_consejo_t = LEE if que != "" else 0.0
	_dice.queue_redraw()


func abre() -> void:
	abierta = true
	_vista = 1.0
	_repinta()


func cierra() -> void:
	abierta = false
	_consejo_t = 0.0


func calla() -> void:
	_dura = minf(_dura, _edad + 0.10)


func _suelta() -> void:
	dueno = null
	_edad = 99.0
	_dura = 0.0
	cierra()


func _canta(que: String, tinte: Color, dura: float) -> void:
	_que = que
	_figura = dueno.figura if tinte != Dueno.NEUTRO else null
	_tinte = tinte
	_dura = dura
	_edad = 0.0
	_talla = Vector2(_letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, _cuerpo()).x + 52.0, _cuerpo() + 32.0) if _figura == null else Vector2(DIBUJO * 2.0 + 48.0, DIBUJO * 2.0 + 26.0)
	_globo.queue_redraw()


func _cuerpo() -> int:
	return 36 if _tinte != Dueno.NEUTRO else 30


# ---------------------------------------------------------------- cada cuadro

func _process(dt: float) -> void:
	if (abierta or _edad < _dura) and not is_instance_valid(dueno):      # se lo han llevado
		_suelta()
	_asoma = move_toward(_asoma, 1.0 if abierta else 0.0, dt * 4.0)
	for n: Node2D in [_barra, _resto, _vida, _marcas]:
		n.visible = _asoma > 0.0
		n.modulate.a = _asoma
	if _asoma > 0.0:
		var parte := dueno.vida / dueno.vida_maxima if is_instance_valid(dueno) else 0.0
		_vista = lerpf(_vista, parte, 1.0 - exp(-4.0 * dt))
		var c := caja()
		_barra.position = c.position
		_marcas.position = c.position
		for par: Array in [[_vida, parte], [_resto, _vista]]:
			par[0].position = c.position
			par[0].scale.x = maxf(0.001, par[1])
	_consejo_t -= dt
	_dice.visible = _consejo_t > 0.0
	if _dice.visible:
		_dice.position = Vector2(size.x * 0.5, caja().end.y + 40.0)
		_dice.modulate.a = minf(1.0, minf(_consejo_t / 0.4, (LEE - _consejo_t) / 0.25))
	_edad += dt
	_globo.visible = _edad < _dura and is_instance_valid(dueno)
	if _globo.visible:
		_coloca_el_globo()
		var u := minf(1.0, _edad / SALTA)
		_globo.scale = Vector2.ONE * (0.55 + 0.45 * u + 0.22 * sin(u * PI))
		_globo.modulate.a = clampf((_dura - _edad) / 0.12, 0.0, 1.0)


func _coloca_el_globo() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cabeza := dueno.global_position + Vector3.UP * (dueno.alto + 0.30)
	var detras := cam.is_position_behind(cabeza)
	var p := cam.unproject_position(cabeza)
	var medio := _talla * 0.5
	var pico := 0
	if detras or p.x < 0.0 or p.x > size.x:      # no se la ve: al borde de su lado
		pico = 1 if (cabeza - cam.global_position).dot(cam.global_basis.x) >= 0.0 else -1
		p = Vector2(size.x if pico > 0 else 0.0, size.y * 0.36)
	else:
		p.y -= 24.0 + medio.y
	var arriba := caja().end.y + 30.0 + medio.y
	p = Vector2(clampf(p.x, medio.x + 26.0, size.x - medio.x - 26.0), clampf(p.y, arriba, size.y * 0.6))
	_globo.position = p
	if pico != _pico:
		_pico = pico
		_globo.queue_redraw()


# ---------------------------------------------------------------- pintar

func _pinta_barra() -> void:
	if not is_instance_valid(dueno):
		return
	var w := ancho()
	_barra.draw_rect(Rect2(-4.0, -4.0, w + 8.0, GRUESO + 8.0), Color(TINTA, 0.88))
	_barra.draw_rect(Rect2(0.0, 0.0, w, GRUESO), Color(0.25, 0.22, 0.24, 0.95))
	_escribe(_barra, Vector2(w * 0.5, -14.0), dueno.nombre, 27, CREMA, 9)


func _pinta_vida(l: Node2D, color: Color) -> void:
	l.draw_rect(Rect2(0.0, 0.0, ancho(), GRUESO), color)


func _pinta_marcas() -> void:
	for f: float in (dueno.fases() if is_instance_valid(dueno) else Dueno.FASES):
		_marcas.draw_rect(Rect2(ancho() * f - 1.5, 0.0, 3.0, GRUESO), Color(TINTA, 0.7))


func _pinta_consejo() -> void:
	_escribe(_dice, Vector2.ZERO, _consejo, 24 if _vertical() else 26, CREMA, 9)


func _pinta_globo() -> void:
	var r := Rect2(-_talla * 0.5, _talla)
	var charla := _tinte == Dueno.NEUTRO      # en blanco y con la letra oscura: no viene nada
	var canto := TINTA if charla else CREMA
	_ficha.bg_color = _tinte
	_ficha.border_color = canto
	var punta: PackedVector2Array
	match _pico:
		0:
			punta = PackedVector2Array([Vector2(-15.0, r.end.y - 5.0), Vector2(15.0, r.end.y - 5.0), Vector2(0.0, r.end.y + 21.0)])
		_:
			var x := r.end.x if _pico > 0 else r.position.x
			punta = PackedVector2Array([Vector2(x - 5.0 * _pico, -14.0), Vector2(x - 5.0 * _pico, 14.0), Vector2(x + 21.0 * _pico, 0.0)])
	var borde := punta.duplicate()
	borde.append(punta[0])
	_globo.draw_polyline(borde, canto, 8.0)
	_globo.draw_style_box(_ficha, r)
	_globo.draw_colored_polygon(punta, _tinte)
	if _figura == null or not _figura.icono(_globo, Vector2.ZERO, DIBUJO, canto):
		_escribe(_globo, Vector2(0.0, _cuerpo() * 0.36), _que, _cuerpo(), canto, 0 if charla else 7)


func _escribe(l: Node2D, p: Vector2, que: String, talla: int, color: Color, borde: int) -> void:
	var w := _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
	if borde > 0:
		l.draw_string_outline(_letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, borde, TINTA)
	l.draw_string(_letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, color)


## Lo leen las pruebas
func estado() -> Dictionary:
	return {"abierta": abierta, "dice": _que if _globo.visible else "", "tinte": _tinte.to_html(false) if _globo.visible else ""}
