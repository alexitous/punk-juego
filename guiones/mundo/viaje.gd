class_name Viaje
extends Control
## De isla en isla sin recargar el juego. Al acercarse al muelle sale el boton de embarcar; al pulsarlo se cierra el telon, se quita la isla con todo lo que haya
## encima y se sale al mar (Mar). Al atracar, al reves: se pone la otra isla y se desembarca en su muelle. Los talentos y la partida viajan con quien juega.

signal desembarca(isla: String)

const CERCA := 4.5             ## metros al muelle a los que sale el boton
const SE_ALEJA := 9.0          ## y los que hay que alejarse de el, recien llegado, para que aparezcan los enemigos
const TALLA := Vector2(300.0, 80.0)
const MARGEN := 10.0           ## lo que se perdona al dedo
const FUNDE := 0.35            ## segundos que tarda el telon
const ESPERA := 600            ## cuadros que se le dan como mucho a la isla para acabar de cargar
const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const AGUA := Color(0.16, 0.42, 0.62)
const PAPEL := Color(0.97, 0.95, 0.90)
const NADIE := -1

var juego: Node3D              ## principal.gd
var donde := ""                ## la isla en la que se esta, o de la que se ha salido
var rumbo := ""                ## la que se ha elegido en la carta; "", ninguna
var mar: Mar                   ## solo mientras se navega
var carta: Carta               ## la que se mira en tierra; en el mar cada viaje trae la suya
var ocupado := false           ## con el telon echado o moviendose: nadie toca nada
var esperan := false           ## los enemigos salen cuando se aleje del muelle
var prisa := 1.0               ## en la web, ?barco=5: en el mar el tiempo pasa esas veces mas deprisa

var _letra: Font
var _boton := Node2D.new()
var _dice := ""
var _dedo := NADIE
var _salto := 0.0
var _telon := CanvasLayer.new()
var _papel := ColorRect.new()
var _titulo := Label.new()
var _debajo := Label.new()     ## lo que falta por bajar de la isla


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	_boton.draw.connect(_pinta_boton)
	_boton.visible = false
	add_child(_boton)
	_telon.layer = 20
	_telon.visible = false
	add_child(_telon)
	_papel.color = PAPEL
	_papel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telon.add_child(_papel)
	_titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.add_theme_font_size_override("font_size", 58)
	_titulo.add_theme_color_override("font_color", AGUA)
	_papel.add_child(_titulo)
	_debajo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_debajo.offset_top = 130.0
	_debajo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_debajo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_debajo.add_theme_font_size_override("font_size", 26)
	_debajo.add_theme_color_override("font_color", Color(AGUA, 0.8))
	_papel.add_child(_debajo)


# ---------------------------------------------------------------- el boton del muelle

func muelle() -> Vector3:
	return Islas.ficha(donde)["muelle"]


func centro() -> Vector2:
	# en vertical, encima del joystick y a la izquierda del selector de posturas; en horizontal, al lado de Auto
	return Vector2(TALLA.x * 0.5 + 24.0, size.y - 462.0) if size.y >= size.x else Vector2(size.x * 0.5 + 216.0, size.y - 84.0)


func caja() -> Rect2:
	return Rect2(centro() - TALLA * 0.5, TALLA)


func _lejos() -> float:
	var d: Vector3 = juego.jugador.global_position - muelle()
	return Vector2(d.x, d.z).length()


func _process(dt: float) -> void:
	if donde == "" or ocupado or mar != null:
		_boton.visible = false
		if mar != null and mar.mandos != null:      # lo que quede por bajar de la isla a la que se va, o junto a la que se pasa, viene por el camino
			for isla: String in [mar.destino, mar.mandos.isla]:
				if Islas.hecha(isla):
					juego.paquetes.pide(isla)
		return
	var lejos := _lejos()
	if esperan and lejos > SE_ALEJA:
		esperan = false
		juego.puebla(true)
	var toca: bool = juego.listo and lejos < CERCA and juego.jugador.en_pie() and not juego.jugador.preso and not juego.minimapa.abierto
	if toca != _boton.visible:
		_boton.visible = toca
		_salto = 1.0
		_dedo = NADIE
	if not toca:
		return
	_boton.position = centro()
	_salto = maxf(0.0, _salto - dt * 5.0)
	_boton.scale = Vector2.ONE * (1.0 + 0.16 * sin(_salto * PI)) * lerpf(1.0, 0.6, _salto * _salto)
	var dice := "Embarcar" if rumbo == "" or rumbo == donde else "Zarpar a " + str(CartaDatos.ISLAS[rumbo]["nombre"])
	if dice != _dice:
		_dice = dice
		_boton.queue_redraw()


func _input(e: InputEvent) -> void:
	if ocupado:      # con el telon echado no se toca nada de lo que hay detras
		if e is InputEventScreenTouch or e is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
		return
	var t := e as InputEventScreenTouch
	if t != null:
		var p: Vector2 = make_input_local(e).position
		if t.pressed and not t.canceled:
			if _dedo == NADIE and _boton.visible and caja().grow(MARGEN).has_point(p):
				_dedo = t.index
				get_viewport().set_input_as_handled()
		elif t.index == _dedo:
			_dedo = NADIE
			get_viewport().set_input_as_handled()
			if not t.canceled and _boton.visible and caja().grow(MARGEN * 3.0).has_point(p):
				embarca()
	elif e is InputEventScreenDrag and e.index == _dedo:
		get_viewport().set_input_as_handled()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if _boton.visible and not ocupado and k.pressed and not k.echo and k.physical_keycode == KEY_F:
		embarca()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_PAUSED:
		_dedo = NADIE


## Una vela y lo que hace
func _pinta_boton() -> void:
	var q := Rect2(-TALLA * 0.5, TALLA)
	var g := StyleBoxFlat.new()
	g.bg_color = Color(AGUA, 0.94)
	g.border_color = TINTA
	g.set_border_width_all(5)
	g.set_corner_radius_all(26)
	g.anti_aliasing = true
	_boton.draw_style_box(g, q)
	var c := Vector2(q.position.x + 46.0, 2.0)
	_boton.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 11), c + Vector2(20, 11), c + Vector2(12, 22), c + Vector2(-13, 22)]), CREMA)
	_boton.draw_colored_polygon(PackedVector2Array([c + Vector2(1, -24), c + Vector2(19, 6), c + Vector2(1, 6)]), CREMA)
	_boton.draw_colored_polygon(PackedVector2Array([c + Vector2(-3, -17), c + Vector2(-3, 6), c + Vector2(-17, 6)]), Color(CREMA, 0.75))
	var sitio := TALLA.x - 92.0
	var talla := 32
	while talla > 18 and _letra.get_string_size(_dice, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x > sitio:
		talla -= 1
	_boton.draw_string(_letra, Vector2(q.position.x + 78.0, talla * 0.36), _dice, HORIZONTAL_ALIGNMENT_CENTER, sitio, talla, CREMA)


# ---------------------------------------------------------------- el viaje

## Sale al mar desde el muelle de esta isla
func embarca() -> void:
	if ocupado or mar != null:
		return
	ocupado = true
	juego.jugador.intocable = true      # desde ahora ya no se pelea
	_suelta_los_dedos()
	await _echa("")
	await juego._preparado()      # por si se estaba preparando una fruta: usa la camara y la luz de aqui
	juego.jugador.se_embarca()
	_mandos(false)
	await juego.quita_isla()
	mar = Mar.new()
	mar.jugador = juego.jugador
	mar.camara = juego.camara
	mar.entrada = juego.entrada
	mar.capa = get_parent()
	mar.llega.connect(_llega)
	juego.add_child(mar)
	mar.zarpa(donde, rumbo)
	var sin_rumbo := rumbo == ""
	rumbo = ""
	await _abre()
	Engine.time_scale = prisa
	if sin_rumbo and mar != null:      # es el momento de elegir a donde se va
		mar.abre_carta()


## La carta de navegar, en tierra: el rumbo que se elija es el del proximo viaje
func abre_carta() -> void:
	if ocupado or mar != null or donde == "":
		return
	if carta == null:
		carta = Carta.new()
		get_parent().add_child(carta)
		carta.elige.connect(func(isla: String) -> void:
			rumbo = isla
			juego.botonera.avisa("Rumbo a %s" % CartaDatos.ISLAS[isla]["nombre"]))
	_suelta_los_dedos()
	juego.minimapa.abre(false)
	carta.destino = rumbo
	carta.barco = Vector2.INF
	carta.abre(donde, juego.jugador.progreso.talentos.nivel if juego.jugador.progreso != null else 1)


## Ha atracado en esa isla
func _llega(isla: String) -> void:
	while ocupado:      # aun se estaba abriendo el telon al salir
		await get_tree().process_frame
	if mar == null:
		return
	ocupado = true
	Engine.time_scale = 1.0
	_suelta_los_dedos()
	await _echa(Islas.ficha(isla)["nombre"])
	var vuelve := not await _trae(isla)
	if vuelve:      # sin conexion no hay isla: otra vez al muelle del que salio
		isla = donde
	mar.acaba()
	mar = null
	for i in 2:
		await get_tree().process_frame
	juego.pon_isla(isla)
	donde = isla
	pisa_tierra()
	_mandos(true)
	for i in ESPERA:      # en la web los barrios entran de uno en uno
		if juego.escenario.entera():
			break
		await get_tree().process_frame
	await _abre()
	if vuelve:
		juego.botonera.avisa("Sin conexión: has vuelto a %s" % Islas.ficha(isla)["nombre"])
	desembarca.emit(isla)


## Espera con el telon echado a que este bajada, si aun no lo estaba
func _trae(isla: String) -> bool:
	if IslaDatos.hay(isla):
		return true
	juego.paquetes.pide(isla)
	var esta := [false, false]
	var espera := func() -> void:
		esta[1] = await juego.paquetes.trae(isla)
		esta[0] = true
	espera.call()
	while not esta[0]:
		_debajo.text = "Cargando la isla: %d %%" % roundi(juego.paquetes.lleva(isla) * 100.0)
		await get_tree().process_frame
	_debajo.text = ""
	return esta[1]


## Deja a quien juega en el muelle, de cara a la isla. Los enemigos, cuando se aleje
func pisa_tierra() -> void:
	juego.jugador.desembarca(juego.escenario.sitio_libre(muelle(), juego.jugador.radio + 0.1), Islas.ficha(donde)["mira"] + PI)
	esperan = true
	if juego.jugador.progreso != null:
		juego.jugador.progreso.llega_a(donde)


func _suelta_los_dedos() -> void:
	for n: Node in [juego.entrada, juego.botonera, juego.minimapa, juego.auto_boton]:
		n.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)


## Los de pelear y el mapa: en el mar no estan
func _mandos(si: bool) -> void:
	juego.minimapa.abre(false)
	for n: CanvasItem in [juego.botonera, juego.marcador, juego.minimapa, juego.talentos_boton, juego.auto_boton]:
		n.visible = si
		n.process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED      # ocultos seguirian recibiendo los toques


func _echa(que: String) -> void:
	_titulo.text = que
	_papel.modulate.a = 0.0
	_telon.visible = true
	await _mueve_el_telon(1.0)
	await get_tree().process_frame      # que llegue a verse entero antes de lo que tarde la carga


func _abre() -> void:
	for i in 4:      # el primer cuadro tras una carga dura lo que haya durado: que no se coma el fundido
		await get_tree().process_frame
	await _mueve_el_telon(0.0)
	_telon.visible = false
	ocupado = false


func _mueve_el_telon(hasta: float) -> void:
	while _papel.modulate.a != hasta:
		await get_tree().process_frame
		_papel.modulate.a = move_toward(_papel.modulate.a, hasta, minf(get_process_delta_time(), 0.05) / FUNDE)


## Lo leen las pruebas
func estado() -> Dictionary:
	var c := caja().get_center() / size if size.x > 0.0 else Vector2.ZERO
	var e := {"isla": donde, "mar": mar.estado() if mar != null else {}, "ocupado": ocupado, "boton": [c.x, c.y] if _boton.visible else [], "rumbo": rumbo}
	var hoja: Carta = mar.carta if mar != null else carta
	if hoja != null and hoja.abierta:      # donde cae cada isla a la que se puede ir, y el boton de poner rumbo
		var r := hoja.caja_rumbo().get_center() / size
		e["carta"] = {"pon": [r.x, r.y], "elegida": hoja._elegida}
		for id: String in Islas.HECHAS:
			var p: Vector2 = hoja.sitio(id) / size
			e["carta"][id] = [p.x, p.y]
	return e
