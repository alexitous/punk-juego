class_name EntradaTactil
extends Control
## Joystick flotante en la parte izquierda y arrastre de camara en el resto. Admite los dos pulgares a la vez.

signal camara_arrastrada(delta: Vector2)
signal pellizco(factor: float)
signal toque(p: Vector2)      ## toque corto y sin arrastrar en la zona de la camara

const RADIO := 100.0          ## radio del anillo
const RADIO_POMO := 44.0
const MUERTA := 0.14          ## zona muerta, en radios
const A_TOPE := 1.25          ## a partir de aqui se corre a toda velocidad
const ARRASTRA_BASE := 1.75   ## si el dedo se aleja mas, el anillo lo sigue

## Direccion por intensidad: 1.0 es el borde del anillo; puede pasar de 1. Manda el dedo; sin el, lo que diga el boton Auto
var vector: Vector2:
	get:
		return solo if mano == Vector2.ZERO else (mano if giro == 0.0 else mano.rotated(giro))
	set(v):
		mano = v
var mano := Vector2.ZERO      ## lo que dice el dedo, o el teclado
var solo := Vector2.ZERO      ## lo que anda solo con el boton Auto puesto (Piloto)
var giro := 0.0               ## y lo que tiene girada la camara en ese momento, para que el dedo siga yendo hacia donde se ve
var usado := false

var _dedo := -1
var _base := Vector2.ZERO
var _punta := Vector2.ZERO
var _camara := {}
var _toques := {}             ## dedo -> [donde empezo, cuando]
var _brillo := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _reposo() -> Vector2:
	var margen := 0.0
	if OS.has_feature("mobile"):
		var util := DisplayServer.get_display_safe_area()
		var escala := size.x / maxf(1.0, float(DisplayServer.window_get_size().x))
		margen = float(util.position.x) * escala
	return Vector2(maxf(70.0, margen + 30.0) + RADIO * 1.35, size.y - RADIO * (1.75 if size.x >= size.y else 2.5))


func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		var p: Vector2 = make_input_local(evento).position
		if evento.pressed and not evento.canceled:
			if _dedo < 0 and p.x < size.x * 0.45:
				_dedo = evento.index
				_base = Vector2(maxf(p.x, RADIO * 0.8), clampf(p.y, RADIO * 0.8, size.y - RADIO * 0.8))
				_punta = p
				_calcula()
				usado = true
			else:
				_camara[evento.index] = p
				_toques[evento.index] = [p, Time.get_ticks_msec()]
		elif evento.index == _dedo:
			_dedo = -1
			vector = Vector2.ZERO
			queue_redraw()
		else:
			_camara.erase(evento.index)
			if _toques.has(evento.index):
				var t: Array = _toques[evento.index]
				_toques.erase(evento.index)
				if p.distance_to(t[0]) < 14.0 and Time.get_ticks_msec() - int(t[1]) < 320:
					toque.emit(p)
	elif evento is InputEventScreenDrag:
		var p: Vector2 = make_input_local(evento).position
		if evento.index == _dedo:
			_punta = p
			_calcula()
		elif _camara.has(evento.index):
			var antes: Vector2 = _camara[evento.index]
			if _camara.size() >= 2:
				var otro := Vector2.ZERO
				for i: int in _camara:
					if i != evento.index:
						otro = _camara[i]
						break
				var d0 := antes.distance_to(otro)
				var d1 := p.distance_to(otro)
				if d0 > 20.0 and d1 > 20.0:
					pellizco.emit(d0 / d1)
			else:
				camara_arrastrada.emit(p - antes)
			_camara[evento.index] = p


func _notification(que: int) -> void:
	# al perder el foco (llamada, cambio de aplicacion) se sueltan todos los dedos
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_PAUSED:
		_dedo = -1
		_camara.clear()
		vector = Vector2.ZERO


func toca_camara() -> bool:
	return not _camara.is_empty()


func _calcula() -> void:
	var d := _punta - _base
	if d.length() > RADIO * ARRASTRA_BASE:
		_base = _punta - d.normalized() * RADIO * ARRASTRA_BASE
		d = _punta - _base
	vector = d / RADIO
	if vector.length() < MUERTA:
		vector = Vector2.ZERO
	queue_redraw()


func _process(dt: float) -> void:
	# teclado, solo para probar en un ordenador
	if _dedo < 0:
		var t := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		vector = t.limit_length(1.0) * (1.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	var meta := 1.0 if _dedo >= 0 else 0.0
	if not is_equal_approx(_brillo, meta):
		_brillo = move_toward(_brillo, meta, dt * 6.0)
		queue_redraw()


func _draw() -> void:
	var activo := _dedo >= 0
	var c := _base if activo else _reposo()
	var pomo := c
	if activo:
		pomo = c + (_punta - c).limit_length(RADIO * 1.15)
	var a := lerpf(0.34, 0.78, _brillo)
	var tinta := Color(0.06, 0.05, 0.06, a)
	var lima := Color(0.76, 0.84, 0.36, a)
	draw_circle(c, RADIO, Color(0.06, 0.05, 0.06, 0.10 + 0.08 * _brillo))
	draw_arc(c, RADIO, 0.0, TAU, 72, tinta, 5.0, true)
	if activo and mano.length() >= A_TOPE:
		var ang := mano.angle()
		draw_arc(c, RADIO + 12.0, ang - 0.55, ang + 0.55, 24, lima, 9.0, true)
	draw_circle(pomo, RADIO_POMO, Color(0.96, 0.95, 0.92, a))
	draw_circle(pomo, RADIO_POMO * 0.62, lima)
	draw_arc(pomo, RADIO_POMO, 0.0, TAU, 48, tinta, 5.0, true)
