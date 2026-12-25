class_name Viaje
extends Control
## De isla en isla sin recargar el juego, y a veces, a mitad, a la cubierta de otro barco (Abordaje). Al acercarse al muelle sale el boton de embarcar; al pulsarlo se cierra el telon, se quita la isla con todo lo que haya
## encima y se sale al mar (Mar). Al atracar, al reves: se pone la otra isla y se desembarca en su muelle. Los talentos y la partida viajan con quien juega.

signal desembarca(isla: String)

const CERCA := 4.5             ## metros al muelle a los que sale el boton
const SE_ALEJA := 9.0          ## y los que hay que alejarse de el, recien llegado, para que aparezcan los enemigos
const FUNDE := 0.35            ## segundos que tarda el telon
const ESPERA := 600            ## cuadros que se le dan como mucho a la isla para acabar de cargar
const CREMA := Color(0.96, 0.95, 0.91)
const AGUA := Color(0.16, 0.42, 0.62)
const PAPEL := Color(0.97, 0.95, 0.90)
const NOCHE := Color(0.05, 0.04, 0.07)      ## el telon de cuando lo tumban

var juego: Node3D              ## principal.gd
var donde := ""                ## la isla en la que se esta, o de la que se ha salido
var rumbo := ""                ## la que se ha elegido en la carta; "", ninguna
var mar: Mar                   ## solo mientras se navega
var abordaje: Abordaje         ## solo mientras se pelea en la cubierta de otro barco. Entonces `mar` es null: lo guarda el
var carta: Carta               ## la que se mira en tierra; en el mar cada viaje trae la suya
var ocupado := false           ## con el telon echado o moviendose: nadie toca nada
var esperan := false           ## los enemigos salen cuando se aleje del muelle
var prisa := 1.0               ## en la web, ?barco=5: en el mar el tiempo pasa esas veces mas deprisa

var _boton := BotonSitio.new()
var _telon := CanvasLayer.new()
var _papel := ColorRect.new()
var _titulo := Label.new()
var _debajo := Label.new()     ## lo que falta por bajar de la isla


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boton.icono = _pinta_vela
	_boton.pulsado.connect(embarca)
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
	return _boton.centro()


func caja() -> Rect2:
	return _boton.caja()


## Donde tiene los pies: `donde`, salvo en la cubierta de un barco. De esa no se entera la partida
func aqui() -> String:
	return abordaje.cual if abordaje != null else donde


func _lejos() -> float:
	var d: Vector3 = juego.jugador.global_position - muelle()
	return Vector2(d.x, d.z).length()


func _process(dt: float) -> void:
	if donde == "" or ocupado or mar != null or abordaje != null:
		_boton.toca = false
		_boton.visible = false
		if mar != null and mar.mandos != null:
			_pide_lo_del_camino()
		return
	var lejos := _lejos()
	if esperan and lejos > SE_ALEJA and juego.listo:      # a media carga no: al acabarla salen otra vez, y serian el doble
		esperan = false
		juego.puebla(true)
	_boton.toca = juego.listo and lejos < CERCA and juego.jugador.en_pie() and not juego.jugador.preso and not juego.minimapa.abierto
	_boton.dice = "Embarcar" if rumbo == "" or rumbo == donde else "Zarpar a " + str(CartaDatos.ISLAS[rumbo]["nombre"])


## Lo que quede por bajar de la isla a la que se va, o junto a la que se pasa, viene por el camino. Y cuando ya esta, las cubiertas de los barcos que haya, por si se aborda alguno
func _pide_lo_del_camino() -> void:
	var falta := false
	for isla: String in [mar.destino, mar.mandos.isla]:
		if Islas.hecha(isla) and not Paquetes.completa(isla):
			juego.paquetes.pide(isla)
			falta = true
	for cual in mar.trafico.cuales():
		if not falta and not Paquetes.completa(cual):
			juego.paquetes.pide(cual)
			falta = true


func _input(e: InputEvent) -> void:
	if ocupado and (e is InputEventScreenTouch or e is InputEventScreenDrag):      # con el telon echado no se toca nada de lo que hay detras
		get_viewport().set_input_as_handled()


func _pinta_vela(l: CanvasItem, c: Vector2) -> void:
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 11), c + Vector2(20, 11), c + Vector2(12, 22), c + Vector2(-13, 22)]), CREMA)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(1, -24), c + Vector2(19, 6), c + Vector2(1, 6)]), CREMA)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-3, -17), c + Vector2(-3, 6), c + Vector2(-17, 6)]), Color(CREMA, 0.75))


# ---------------------------------------------------------------- el viaje

## Sale al mar desde el muelle de esta isla
func embarca() -> void:
	if ocupado or mar != null:
		return
	ocupado = true
	juego.jugador.intocable = true      # desde ahora ya no se pelea
	suelta_los_dedos()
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
	mar.aborda.connect(_al_abordaje)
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
	if abordaje != null:
		juego.minimapa.abre(false)
		juego.botonera.avisa("La carta está en tu barco")
		return
	if carta == null:
		carta = Carta.new()
		get_parent().add_child(carta)
		carta.elige.connect(func(isla: String) -> void:
			rumbo = isla
			juego.botonera.avisa("Rumbo a %s" % CartaDatos.ISLAS[isla]["nombre"]))
	suelta_los_dedos()
	juego.minimapa.abre(false)
	carta.destino = rumbo
	carta.barco = Vector2.INF
	carta.encargos = juego.jugador.progreso.encargos.por_islas() if juego.jugador.progreso != null else {}
	carta.esconden = juego.jugador.progreso.esconden() if juego.jugador.progreso != null else {}
	carta.sigue = Rumbo.siguiente(juego.jugador.progreso) if juego.jugador.progreso != null else {}
	carta.llaves.assign(juego.jugador.progreso.llaves if juego.jugador.progreso != null else [])
	carta.abre(donde, juego.jugador.progreso.talentos.nivel if juego.jugador.progreso != null else 1)


## Ha atracado en esa isla
func _llega(isla: String) -> void:
	while ocupado:      # aun se estaba abriendo el telon al salir
		await get_tree().process_frame
	if mar == null:
		return
	ocupado = true
	Engine.time_scale = 1.0
	suelta_los_dedos()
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
	await juego._preparado()      # la fruta de su dueno, si tiene
	await _abre()
	if vuelve:
		juego.botonera.avisa("Sin conexión: has vuelto a %s" % Islas.ficha(isla)["nombre"])
	desembarca.emit(isla)


# ---------------------------------------------------------------- la cubierta de otro barco

## A la cubierta de ese barco. El mar se queda guardado tal como estaba, y la partida no se entera
func _al_abordaje(cual: String) -> void:
	while ocupado:
		await get_tree().process_frame
	if mar == null or mar.atracado():
		return
	ocupado = true
	Engine.time_scale = 1.0
	suelta_los_dedos()
	await _echa("¡Al abordaje!")
	var j: Jugador = juego.jugador
	var suyo := mar.trafico.con
	Islas.a_bordo = {"nivel": Abordaje.nivel(suyo.hacia, j.progreso.talentos.nivel if j.progreso != null else 1), "zona": mar.zona}
	var guardado := mar
	mar = null
	guardado.duerme()
	juego.pon_isla(cual)
	var f := Islas.ficha(cual)
	var p: Vector3 = juego.escenario.sitio_libre(f["muelle"], j.radio + 0.1)
	j.desembarca(p, atan2(f["hacia"].x - p.x, f["hacia"].z - p.z))
	abordaje = Abordaje.new()
	abordaje.juego = juego
	abordaje.cual = cual
	abordaje.bajas = suyo.bajas
	abordaje.mar = guardado
	abordaje.acaba.connect(_vuelve_al_mar)
	add_child(abordaje)
	_mandos(true)
	for i in ESPERA:
		if juego.escenario.entera():
			break
		await get_tree().process_frame
	await juego._preparado()
	await _abre()
	abordaje.empieza()


## Por la plancha, a su barco. gana: ha limpiado la cubierta
func _vuelve_al_mar(gana: bool) -> void:
	if ocupado or abordaje == null:
		return
	ocupado = true
	juego.jugador.intocable = true
	suelta_los_dedos()
	await _echa("")
	await _despierta_el_mar("gana" if gana else "deja")


func _despierta_el_mar(como: String, dura := 0.0) -> void:
	await juego._preparado()
	juego.jugador.se_embarca()
	_mandos(false)
	mar = abordaje.mar
	abordaje.mar = null
	abordaje.queue_free()
	await juego.quita_isla()
	abordaje = null
	Islas.a_bordo = {}
	if dura > 0.0:
		await get_tree().create_timer(dura, true, false, true).timeout
	juego.add_child(mar)
	mar.despierta(como)
	await _abre()
	Engine.time_scale = prisa


## Espera con el telon echado a que este bajada, si aun no lo estaba
func _trae(isla: String) -> bool:
	if Paquetes.completa(isla):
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


func suelta_los_dedos() -> void:
	for n: Node in [juego.entrada, juego.botonera, juego.minimapa, juego.auto_boton]:
		n.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)


## Lo han tumbado (Derrota): se despierta en el muelle, sin enemigos a la vista. En la cubierta de un barco, en el suyo
func despierta(dura: float) -> void:
	if abordaje != null:
		_debajo.text = "Te despiertas en tu barco"
		await _echa("Te han tirado al agua", true)
		await _despierta_el_mar("pierde", dura)
		_debajo.text = ""
		return
	_debajo.text = "Despiertas en el muelle de %s" % Islas.ficha(donde)["nombre"]
	await _echa("Te han tumbado", true)
	await juego._preparado()
	juego.jugador.se_embarca()      # suelta lo que tuviera entre manos y recupera la vida
	await juego.despeja()
	pisa_tierra()
	await get_tree().create_timer(dura, true, false, true).timeout
	await _abre()
	_debajo.text = ""


## Los de pelear y el mapa: en el mar no estan
func _mandos(si: bool) -> void:
	juego.minimapa.abre(false)
	for n: CanvasItem in [juego.botonera, juego.marcador, juego.minimapa, juego.talentos_boton, juego.auto_boton, juego.encargos_renglones]:
		n.visible = si
		n.process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED      # ocultos seguirian recibiendo los toques


func _echa(que: String, noche := false) -> void:
	_papel.color = NOCHE if noche else PAPEL
	_titulo.add_theme_color_override("font_color", CREMA if noche else AGUA)
	_debajo.add_theme_color_override("font_color", Color(CREMA if noche else AGUA, 0.8))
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
	var e := {"isla": donde, "mar": mar.estado() if mar != null else {}, "ocupado": ocupado, "telon": snappedf(_papel.modulate.a, 0.01) if _telon.visible else 0.0, "boton": [c.x, c.y] if _boton.visible else [], "rumbo": rumbo}
	if abordaje != null:
		e["abordaje"] = abordaje.estado()
	var hoja: Carta = mar.carta if mar != null else carta
	if hoja != null and hoja.abierta:      # donde cae cada isla a la que se puede ir, y el boton de poner rumbo
		var r := hoja.caja_rumbo().get_center() / size
		e["carta"] = {"pon": [r.x, r.y], "elegida": hoja._elegida}
		for id: String in Islas.HECHAS:
			var p: Vector2 = hoja.sitio(id) / size
			e["carta"][id] = [p.x, p.y]
	return e
