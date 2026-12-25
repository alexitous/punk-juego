class_name Seleccion
extends Node3D
## Enemigo seleccionado. Se elige tocandolo; sin eleccion, vale el que quede mas centrado delante de la camara.
## La marca esta siempre en el que devuelve objetivo().

const ALCANCE := 16.0
const SE_PIERDE := 24.0        ## a esta distancia el elegido se suelta solo
const EN_PAZ := 8.0            ## a quien va a lo suyo solo se le marca sin elegirlo si esta asi de cerca
const PULGAR := 62.0           ## margen alrededor de la silueta, en unidades de la interfaz
const AGARRE := 40.0           ## ventaja del automatico ya marcado, para que la marca no salte de uno a otro
const QUIETO := 14.0           ## toque corto: lo que se puede mover el dedo...
const CORTO := 320             ## ...y los milisegundos que dura, igual que en la zona de la camara
const CALLA := 0.65            ## segundos sin marca tras soltarse un preso, para no pisar la explosion
const LADO := 2.4
const TINTA := Color(0.06, 0.05, 0.06)
const LIMA := Color(0.76, 0.86, 0.36)
const GRIS := Color(0.62, 0.61, 0.60)

static var _plano: PlaneMesh

var quien: Luchador
var elegido: Luchador:
	get:
		return elegido if is_instance_valid(elegido) and not elegido.sin_senas else null

var _auto: Luchador            ## ultimo objetivo automatico
var _visto: Luchador           ## el que lleva la marca
var _firme := false
var _salto := 0.0              ## animacion al cambiar de objetivo
var _reloj := 0.0
var _tapado: Luchador          ## el ultimo que estuvo preso, y segundos que le faltan para volver a llevar marca
var _calla := 0.0
var _palanca := {}             ## toque del dedo del joystick: {"dedo", "p", "ms"}
var _aro: MeshInstance3D
var _pintura: ShaderMaterial
var _flecha := Node2D.new()    ## se mueve y se escala; solo se repinta si cambia de color o de forma
var _cara := []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_aro = _crea_aro()
	_aro.visible = false
	_pintura = _aro.material_override
	add_child(_aro)
	# la flecha va en la interfaz: a toda resolucion y debajo de los botones
	var capa := CanvasLayer.new()
	capa.layer = 0
	add_child(capa)
	capa.add_child(_flecha)
	_flecha.draw.connect(_dibuja_flecha)


static func _crea_aro() -> MeshInstance3D:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2.ONE * LADO
	var m := MeshInstance3D.new()
	m.mesh = _plano
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/seleccion.gdshader")
	q.set_shader_parameter("lado", LADO)
	m.material_override = q
	return m


## Copia del aro para compilar su sombreador durante la carga
static func muestra(padre: Node3D) -> void:
	padre.add_child(_crea_aro())


func _enemigos() -> Array[Luchador]:
	var lista: Array[Luchador] = []
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != quien and e.bando != quien.bando and e.en_pie() and not e.sin_senas:
			lista.append(e)
	return lista


func _lejos(e: Luchador) -> float:
	var d := e.global_position - quien.global_position
	return Vector2(d.x, d.z).length()


static func _pies(e: Luchador) -> Vector3:
	return e.get_global_transform_interpolated().origin


## Distancia en la pantalla de `p` a la silueta del enemigo (0 si la toca). La camara ya da unidades de la interfaz
func _a_la_silueta(cam: Camera3D, e: Luchador, p: Vector2) -> float:
	var pies := _pies(e)
	if cam.is_position_behind(pies) or cam.is_position_behind(pies + Vector3.UP * e.alto):
		return INF
	var a := cam.unproject_position(pies + Vector3.UP * e.radio)
	var b := cam.unproject_position(pies + Vector3.UP * (e.alto - e.radio * 0.5))
	var medio := pies + Vector3.UP * e.alto * 0.5
	var grueso := cam.unproject_position(medio).distance_to(cam.unproject_position(medio + cam.global_basis.x * e.radio))
	return maxf(0.0, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - grueso)


## Enemigo que hay bajo el dedo, o null. Si el toque cae sobre varios, el que esta delante
func _bajo(p: Vector2) -> Luchador:
	var cam := get_viewport().get_camera_3d()
	if cam == null or quien == null:
		return null
	var mejor: Luchador
	var cuanto := PULGAR
	var fondo := INF
	for e in _enemigos():
		if _lejos(e) > SE_PIERDE:
			continue
		var d := _a_la_silueta(cam, e, p)
		var z := cam.global_position.distance_to(_pies(e))
		if d < cuanto - 0.5 or (d < cuanto + 0.5 and z < fondo):
			mejor = e
			cuanto = d
			fondo = z
	return mejor


## `p`: punto de la pantalla (en unidades de la interfaz) de un toque corto. Al mismo o al vacio, lo suelta
func toca(p: Vector2) -> void:
	var e := _bajo(p)
	elige(null if e == elegido else e)


func elige(e: Luchador) -> void:
	elegido = e


## El joystick se queda los dedos que bajan a la izquierda: un toque corto encima de un enemigo tambien vale ahi.
## En el vacio no suelta nada, porque en esa zona se dan toques para andar.
func _unhandled_input(ev: InputEvent) -> void:
	var t := ev as InputEventScreenTouch
	var j := quien as Jugador
	if t == null or j == null or j.entrada == null:
		return
	if t.pressed and j.entrada._dedo == t.index:
		_palanca = {"dedo": t.index, "p": t.position, "ms": Time.get_ticks_msec()}
	elif not t.pressed and _palanca.get("dedo", -1) == t.index:
		var p: Vector2 = _palanca["p"]
		var corto := t.position.distance_to(p) < QUIETO and Time.get_ticks_msec() - int(_palanca["ms"]) < CORTO
		_palanca = {}
		if corto and not t.canceled and _bajo(t.position) != null:
			toca(t.position)


## F o T: el siguiente enemigo (la primera vez, el que ya estaba marcado)
func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k.pressed and not k.echo and k.physical_keycode in [KEY_F, KEY_T]:
		siguiente()


func siguiente() -> void:
	var lista := _enemigos().filter(func(e: Luchador) -> bool: return _lejos(e) < SE_PIERDE)
	if lista.is_empty():
		return
	var ya := objetivo()
	if elegido == null and ya != null:
		elige(ya)
	else:
		elige(lista[(lista.find(elegido) + 1) % lista.size()])


## El enemigo sobre el que caeria ahora una habilidad, o null. Si el elegido queda fuera de alcance no se cambia por otro
func objetivo(alcance := ALCANCE) -> Luchador:
	if quien == null:
		return null
	if elegido != null and elegido.en_pie():
		return elegido if _lejos(elegido) <= alcance else null
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var mitad := get_viewport().get_visible_rect().size.x * 0.5
	var mejor: Luchador
	var cuanto := INF
	for e in _enemigos():
		var pecho := _pies(e) + Vector3.UP * e.alto * 0.68
		if _lejos(e) > (minf(alcance, EN_PAZ) if e is Bot and (e as Bot).tranquilo() else alcance) or cam.is_position_behind(pecho):
			continue
		var d := absf(cam.unproject_position(pecho).x - mitad)
		if d > mitad + PULGAR * 0.5:   # no se ve
			continue
		if is_instance_valid(_auto) and e == _auto:
			d -= AGARRE
		if d < cuanto:
			cuanto = d
			mejor = e
	return mejor


func _physics_process(_dt: float) -> void:
	if elegido != null and (not elegido.en_pie() or _lejos(elegido) > SE_PIERDE):
		elige(null)


func _process(dt: float) -> void:
	if quien == null:
		return
	_reloj += dt
	_salto = maxf(0.0, _salto - dt * 5.5)
	var firme := elegido != null
	var e := objetivo()
	if not firme:
		_auto = e
	# al elegido que queda lejos se le deja la marca, en gris; la automatica solo sale si hay habilidades que lanzar
	if firme:
		e = elegido
	elif quien is Jugador and (quien as Jugador).repertorio.modo != Repertorio.Modo.FRUTA:
		e = null
	_calla = maxf(0.0, _calla - dt)
	if e != null and e.preso:   # ya lo marca el domo
		_tapado = e
		_calla = CALLA
	if e != null and _calla > 0.0 and is_instance_valid(_tapado) and e == _tapado:
		e = null
	if e != _visto or firme != _firme:
		_salto = 1.0 if e != null else 0.0
		_visto = e
		_firme = firme
	_aro.visible = e != null
	if e != null:
		_aro.global_position = _pies(e) + Vector3.UP * 0.014
		_pintura.set_shader_parameter("firme", 1.0 if firme else 0.0)
		_pintura.set_shader_parameter("salta", _salto)
		_pintura.set_shader_parameter("relleno", LIMA if _lejos(e) <= ALCANCE else GRIS)
	_pon_flecha()


## Flecha encima de la barra de vida
func _pon_flecha() -> void:
	var cam := get_viewport().get_camera_3d()
	# mismo punto y misma escala que la barra del marcador
	var alto := _pies(_visto) + Vector3.UP * (_visto.alto + 0.28) if is_instance_valid(_visto) else Vector3.ZERO
	_flecha.visible = cam != null and is_instance_valid(_visto) and not cam.is_position_behind(alto)
	if not _flecha.visible:
		return
	var k := clampf(7.0 / cam.global_position.distance_to(alto), 0.62, 1.2)
	var baila := (3.0 + 3.0 * sin(_reloj * 5.0)) * k if _firme else 0.0
	var nombre := maxf(15.0, 21.0 * k) + 3.0 if _visto is Bot and not _visto is Marine else 0.0   # los que tienen fruta la llevan escrita encima de la barra
	_flecha.position = cam.unproject_position(alto) - Vector2(0.0, 15.0 + nombre + baila + 26.0 * _salto * _salto)
	_flecha.scale = Vector2.ONE * k
	_flecha.modulate.a = 1.0 - 0.6 * _salto
	var cara := [_firme, _lejos(_visto) <= ALCANCE]
	if cara != _cara:
		_cara = cara
		_flecha.queue_redraw()


func _dibuja_flecha() -> void:
	if _cara.is_empty():
		return
	var t := Vector2(19.0, 22.0) if _cara[0] else Vector2(15.0, 16.0)
	var f := PackedVector2Array([Vector2.ZERO, Vector2(-t.x, -t.y), Vector2(0.0, -t.y * 0.66), Vector2(t.x, -t.y)])
	var a := 0.96 if _cara[0] else 0.58
	if _cara[0]:
		var borde := f.duplicate()
		borde.append(Vector2.ZERO)
		_flecha.draw_polyline(borde, Color(TINTA, a), 9.0, true)
	_flecha.draw_colored_polygon(f, Color((LIMA if _cara[1] else GRIS) if _cara[0] else TINTA, a))
