class_name BotonAuto
extends Control
## El boton Auto, abajo en el centro, al alcance de los dos pulgares: mientras se mantiene pulsado, el personaje anda y pelea solo (Piloto). Arrastrar el dedo
## sin soltarlo gira la camara, como en los de ataque. En un ordenador, la barra espaciadora.

signal arrastra_camara(delta: Vector2)

const RADIO := 52.0
const ABAJO := 84.0            ## del centro al borde de abajo
const MARGEN := 8.0            ## lo que se perdona al dedo alrededor
const TIEMBLA := 26.0          ## lo que se puede mover el pulgar sin que eso sea arrastrar la camara
const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const FONDO := Color(0.20, 0.17, 0.24)
const LIMA := Color(0.76, 0.86, 0.36)
const NADIE := -1

var quien: Jugador

var _letra: Font
var _halo := Node2D.new()      ## solo se ve encendido, y late
var _disco := Node2D.new()
var _flechas := Node2D.new()   ## dan vueltas mientras esta puesto
var _dedo := NADIE
var _tecla := false
var _empezo := Vector2.ZERO
var _antes := Vector2.ZERO
var _arrastra := false
var _encendido := false
var _late := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	for par: Array in [[_halo, _pinta_halo], [_disco, _pinta_disco], [_flechas, _pinta_flechas]]:
		par[0].draw.connect(par[1])
		add_child(par[0])
	_halo.visible = false
	visible = false
	set_process(false)


## Desde ahora hay boton. En las pruebas y en el entrenamiento no se llama, y es como si no existiera
func pon(j: Jugador) -> void:
	quien = j
	j.piloto = Piloto.new(j)
	visible = true
	set_process(true)


func centro() -> Vector2:
	return Vector2(size.x * 0.5, size.y - ABAJO)


func caja() -> Rect2:
	return Rect2(centro() - Vector2.ONE * RADIO, Vector2.ONE * RADIO * 2.0)


func _input(e: InputEvent) -> void:
	if quien == null:
		return
	if e is InputEventScreenTouch:
		var p: Vector2 = make_input_local(e).position
		if e.pressed and not e.canceled:
			if _dedo == NADIE and p.distance_to(centro()) < RADIO + MARGEN:
				get_viewport().set_input_as_handled()
				_dedo = e.index
				_empezo = p
				_antes = p
				_arrastra = false
				_enciende()
		elif e.index == _dedo:
			get_viewport().set_input_as_handled()
			_suelta()
	elif e is InputEventScreenDrag and e.index == _dedo:
		get_viewport().set_input_as_handled()
		var p: Vector2 = make_input_local(e).position
		if _arrastra:
			arrastra_camara.emit(p - _antes)
		elif p.distance_to(_empezo) > TIEMBLA:
			_arrastra = true
		_antes = p


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if quien == null or k.echo or k.physical_keycode != KEY_SPACE:
		return
	_tecla = k.pressed
	if _tecla:
		_enciende()
	elif _dedo == NADIE:
		_suelta()


func _enciende() -> void:
	quien.entrada.usado = true      # los rivales esperan a que se toque algo
	quien.piloto.pulsa()


func _suelta() -> void:
	_dedo = NADIE
	_tecla = false
	if quien != null:
		quien.piloto.suelta()


## Una llamada, otra aplicacion o la pantalla de los talentos: se suelta, y para seguir hay que volver a pulsarlo
func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_PAUSED or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_suelta()


func _process(dt: float) -> void:
	var c := centro()
	if _disco.position != c:
		_halo.position = c
		_disco.position = c
		_flechas.position = c + Vector2(0.0, -13.0)
	if quien.piloto.puesto != _encendido:
		_encendido = quien.piloto.puesto
		_halo.visible = _encendido
		_late = 0.0
		_flechas.rotation = 0.0
		_disco.queue_redraw()
		_flechas.queue_redraw()
	if _encendido:      # se mueven sin repintarse
		_late += dt
		_halo.scale = Vector2.ONE * (1.0 + 0.045 * sin(_late * 6.0))
		_flechas.rotation = _late * 3.2


func _pinta_halo() -> void:
	_halo.draw_circle(Vector2.ZERO, RADIO + 13.0, Color(LIMA, 0.40))


func _pinta_disco() -> void:
	_disco.draw_circle(Vector2.ZERO, RADIO, Color(LIMA if _encendido else FONDO, 0.96 if _encendido else 0.80))
	_disco.draw_arc(Vector2.ZERO, RADIO, 0.0, TAU, 56, Color(TINTA, 0.94), 5.0, true)
	var que := "Auto"
	var w := _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	_disco.draw_string(_letra, Vector2(-w * 0.5, 32.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, TINTA if _encendido else CREMA)


## Dos flechas que se persiguen
func _pinta_flechas() -> void:
	var col := TINTA if _encendido else CREMA
	for i in 2:
		var g := PI * i
		_flechas.draw_arc(Vector2.ZERO, 16.0, g + 0.30, g + 2.45, 18, col, 5.5, true)
		var p := Vector2.from_angle(g + 2.45) * 16.0
		var t := Vector2.from_angle(g + 2.45 + PI * 0.5)
		_flechas.draw_colored_polygon(PackedVector2Array([p + t * 11.0, p + t.orthogonal() * 8.5, p - t.orthogonal() * 8.5]), col)
