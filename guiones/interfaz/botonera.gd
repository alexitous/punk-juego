class_name Botonera
extends Control
## Botones de ataque: selector de postura (fisico, fruta y las que den los talentos; solo si hay mas de una) y los huecos del modo elegido.
## Mantener pulsado mantiene la habilidad; arrastrar el dedo sin soltar gira la camara.
## Cada boton es una pieza aparte que solo se repinta cuando cambia. Repintarlo todo en cada cuadro era lo que mas procesador gastaba del juego,
## y en la web cada arco y cada poligono crea y borra memoria de la tarjeta grafica.

signal arrastra_camara(delta: Vector2)

const NADA := -2
const SELECTOR := -1
const CAMBIA_FRUTA := -3
const LISTA := -4         ## la lista de frutas desplegada
const FILA := 56.0
const TOQUE := 14.0       ## si el dedo se mueve menos, elige; si se mueve mas, arrastra la lista
const AGARRE := 4.5       ## lo que tarda en pararse al soltarla: mas, antes
const GRANDE := 66.0
const CHICO := 47.0
const ARCO := 200.0
const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const HUECOS := 5
const PASOS := 48         ## partes en que se ve bajar la recarga
const VIVO := 10.0        ## veces por segundo que se repinta el boton de una habilidad en marcha: algunos iconos llevan su cuenta atras
const REPASO := 1.0       ## y los demas, por si un icono cambia sin avisar en `Tecnica.cara()`

var quien: Jugador
var prepara := Callable()  ## (fruta) -> true si ya se puede comer; si no, quien la puso la prepara y se la da

var _dedos := {}          ## dedo -> hueco
var _antes := {}          ## dedo -> ultima posicion
var lanzadas := 0         ## habilidades lanzadas, para las pruebas
var _aviso := ""
var _aviso_t := 0.0
var _salto := 0.0         ## animacion al cambiar de modo
var _abierta := false     ## lista de frutas desplegada
var _corre := 0.0         ## lo que se ha arrastrado, en puntos
var _corria := 0.0
var _lanzada := 0.0       ## velocidad que lleva al soltarla
var _toque := Vector2.ZERO
var _movido := 0.0

var _letra: Font
var _piezas: Array[Node2D] = []    ## los botones, con el centro en su origen
var _cuentas: Array[Node2D] = []   ## encima, lo que les falta para recargarse
var _fijo := Node2D.new()          ## selector, boton de la fruta y el fondo de su lista
var _ventana := Control.new()      ## recorta la lista
var _rollo := Node2D.new()         ## la lista entera: se pinta una vez y al arrastrarla solo se mueve
var _barra := Node2D.new()
var _letrero := Node2D.new()
var _caras := []                   ## como era cada boton la ultima vez que se pinto
var _pasos := PackedInt32Array()
var _cara_fija := []
var _escrito := ""
var _reloj := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	for i in HUECOS:
		_piezas.append(_pieza(Node2D.new(), _pinta_boton.bind(i)))
		_caras.append([])
		_pasos.append(-1)
	for i in HUECOS:
		_cuentas.append(_pieza(Node2D.new(), _pinta_cuenta.bind(i)))
	_pieza(_fijo, _pinta_fijo)
	_ventana.clip_contents = true
	_ventana.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ventana.visible = false
	add_child(_ventana)
	_rollo.draw.connect(_pinta_rollo)
	_ventana.add_child(_rollo)
	_pieza(_barra, _pinta_barra)
	_barra.visible = false
	_pieza(_letrero, _pinta_letrero)


func _pieza(n: Node2D, pinta: Callable) -> Node2D:
	n.draw.connect(pinta)
	add_child(n)
	return n


func _rep() -> Repertorio:
	return quien.repertorio


## La postura que ensena. Con el boton Auto puesto, la que llevaba quien juega: la suya va cambiando y no habria forma de acertar a un boton
func _modo() -> int:
	return quien.piloto.postura() if quien.piloto != null else _rep().modo


func _lista() -> Array[Tecnica]:
	return _rep().de_modo(_modo())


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
	var n := _rep().modos().size() if quien else 2
	var ancho := 248.0 if n <= 2 else 92.0 * n      # cada postura, sitio para un dedo; crece hacia la izquierda
	return Rect2(minf(c.x + 70.0, size.x - 20.0) - ancho, c.y - ARCO - CHICO - 104.0, ancho, 78.0)


## Solo en el entrenamiento: para probar todas las frutas con el mismo personaje
func caja_fruta() -> Rect2:
	return Rect2(24.0, 88.0, 246.0, 46.0)


## Dos columnas en vertical y tres en horizontal
func _columnas() -> int:
	return 3 if size.x > 1000.0 else 2


func _alto_lista() -> float:
	return ceilf(Frutas.TODAS.size() / float(_columnas())) * FILA - (FILA - caja_fruta().size.y)


## La ventana por la que se ve la lista, debajo del boton. En vertical acaba antes de los mandos. Si no cabe entera, corta una fila por la mitad: asi se
## nota que hay mas
func caja_lista() -> Rect2:
	var q := caja_fruta()
	var de := q.position + Vector2(0.0, 58.0)
	var cabe := (caja_selector().position.y if size.y >= size.x else size.y) - 30.0 - de.y
	var alto := _alto_lista()
	if alto > cabe:
		alto = maxf(FILA, floorf((cabe - FILA * 0.5) / FILA) * FILA + FILA * 0.5)
	return Rect2(de, Vector2(258.0 * _columnas() - 12.0, alto))


## Lo mas que se puede arrastrar
func _resto() -> float:
	return maxf(0.0, _alto_lista() - caja_lista().size.y)


## Lugar de cada fruta en la lista, tal como este arrastrada
func caja_opcion(i: int) -> Rect2:
	var n := _columnas()
	return Rect2(caja_lista().position + Vector2((i % n) * 258.0, floorf(i / float(n)) * FILA - _corre), caja_fruta().size)


## Arrastra la lista hasta que esa quede en medio, si puede
func asoma(i: int) -> void:
	_lanzada = 0.0
	_corre = clampf(floorf(i / float(_columnas())) * FILA + FILA * 0.5 - caja_lista().size.y * 0.5, 0.0, _resto())
	_corria = _corre


## La fruta que hay ahi; -1, ninguna
func _opcion_en(p: Vector2) -> int:
	if caja_lista().grow(4.0).has_point(p):
		for i in Frutas.TODAS.size():
			if caja_opcion(i).grow(4.0).has_point(p):
				return i
	return -1


func _que_hay(p: Vector2) -> int:
	if _abierta and caja_lista().grow(12.0).has_point(p):
		return LISTA
	if _rep().tiene_fruta() and caja_fruta().grow(8.0).has_point(p):
		return CAMBIA_FRUTA
	if _rep().modos().size() > 1 and caja_selector().grow(8.0).has_point(p):
		return SELECTOR
	for i in _lista().size():
		if p.distance_to(centro(i)) < radio(i) + 8.0:
			return i
	return NADA


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var p: Vector2 = make_input_local(e).position
		if e.pressed and not e.canceled:
			var h := _que_hay(p)
			if h != CAMBIA_FRUTA and h != LISTA:
				_abierta = false
			if h == NADA:
				return
			get_viewport().set_input_as_handled()
			_dedos[e.index] = h
			_antes[e.index] = p
			if h == LISTA:
				_toque = p
				_movido = 0.0
				_lanzada = 0.0
			elif h == CAMBIA_FRUTA:
				_abierta = not _abierta and _rep().en_marcha() == null
				if _abierta:
					asoma(Frutas.TODAS.find(_rep().id_fruta))
			elif h == SELECTOR:
				var modos := _rep().modos()
				_elige(modos[clampi(floori((p.x - caja_selector().position.x) / caja_selector().size.x * modos.size()), 0, modos.size() - 1)])
			else:
				_pulsa(h)
		elif _dedos.has(e.index):
			get_viewport().set_input_as_handled()
			var h: int = _dedos[e.index]
			_dedos.erase(e.index)
			if h >= 0:
				_suelta(h)
			elif h == LISTA and _abierta and _movido < TOQUE and not e.canceled:
				var i := _opcion_en(p)
				if i >= 0:
					_abierta = false
					_come(Frutas.TODAS[i])
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		get_viewport().set_input_as_handled()
		var p: Vector2 = make_input_local(e).position
		if _dedos[e.index] >= 0:
			arrastra_camara.emit(p - _antes[e.index])
		elif _dedos[e.index] == LISTA:
			var ya := _movido >= TOQUE
			_movido = maxf(_movido, p.distance_to(_toque))
			if _movido >= TOQUE:
				_corre = clampf(_corre - (p.y - (_antes[e.index].y if ya else _toque.y)), 0.0, _resto())
		_antes[e.index] = p


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k.echo:
		return
	if k.pressed and k.physical_keycode in [KEY_Q, KEY_TAB]:
		var modos := _rep().modos()
		_elige(modos[(modos.find(_modo()) + 1) % modos.size()])
	if k.pressed and k.physical_keycode == KEY_E:
		_otra_fruta()
	var i := int(k.physical_keycode) - KEY_1
	if i >= 0 and i < _lista().size():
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


func _elige(m: int) -> void:
	if quien.piloto.elige(m) if quien.piloto != null and quien.piloto.puesto else _rep().cambia(m):
		Sonido.toca("cambia")
		_salto = 1.0


func _pulsa(i: int) -> void:
	var t := _lista()[i]
	if not t.lista:
		_aviso = "%s: todavía no disponible" % t.nombre
		_aviso_t = 1.6
		return
	if quien.piloto != null and quien.piloto.puesto:
		quien.piloto.pide(t)
	elif quien.puede_actuar() and _rep().lanza(t, quien):
		lanzadas += 1
	elif not t.activa:
		Sonido.toca("no")


func _suelta(i: int) -> void:
	if i >= _lista().size():
		return
	if quien.piloto != null and quien.piloto.puesto:
		quien.piloto.despide(_lista()[i])
	else:
		_lista()[i].suelta(quien)


func _process(dt: float) -> void:
	_aviso_t = maxf(0.0, _aviso_t - dt)
	_salto = maxf(0.0, _salto - dt * 5.0)
	_reloj += dt
	if quien == null:
		return
	var rep := _rep()
	var modo := _modo()
	var lista := rep.de_modo(modo)
	var marcha := rep.en_marcha()
	var talla := Vector2.ONE * (1.0 - 0.18 * _salto)
	for i in HUECOS:
		var p := _piezas[i]
		var q := _cuentas[i]
		p.visible = i < lista.size()
		q.visible = p.visible and lista[i].recarga > 0.0 and lista[i].espera > 0.0
		if not p.visible:
			continue
		var t := lista[i]
		var c := centro(i)
		if p.position != c or p.scale != talla:
			p.position = c
			p.scale = talla
			q.position = c
			q.scale = talla
		var cara := [t, t.lista, t.activa, marcha != null and marcha != t, modo, t.cara(), floori((_reloj + 0.2 * i) * (VIVO if t.activa else REPASO))]
		if cara != _caras[i]:
			_caras[i] = cara
			p.queue_redraw()
		var paso := ceili(t.recarga / t.espera * PASOS) if q.visible else -1
		if paso != _pasos[i]:
			_pasos[i] = paso
			q.queue_redraw()
	var fija := [rep.tiene_fruta(), modo, rep.modos().size(), marcha != null, _abierta, rep.id_fruta, size, Frutas.TODAS.size()]
	if fija != _cara_fija:
		_cara_fija = fija
		_fijo.queue_redraw()
		_rollo.queue_redraw()
		_barra.queue_redraw()
	_mueve_lista(dt, rep.tiene_fruta())
	_letrero.visible = _aviso_t > 0.0
	if _letrero.visible:
		_letrero.position = Vector2(size.x * 0.5, size.y * 0.30)
		_letrero.modulate.a = minf(1.0, _aviso_t * 2.5)
		if _aviso != _escrito:
			_escrito = _aviso
			_letrero.queue_redraw()


## La lista sigue corriendo un poco al soltarla, y se para
func _mueve_lista(dt: float, hay: bool) -> void:
	_ventana.visible = _abierta and hay
	_barra.visible = _ventana.visible and _resto() > 0.0
	if not _ventana.visible:
		return
	if LISTA in _dedos.values():
		_lanzada = lerpf(_lanzada, (_corre - _corria) / maxf(dt, 0.001), 0.35)
	elif absf(_lanzada) > 8.0:
		_corre += _lanzada * dt
		_lanzada *= exp(-AGARRE * dt)
	else:
		_lanzada = 0.0
	_corre = clampf(_corre, 0.0, _resto())
	_corria = _corre
	var q := caja_lista()
	_ventana.position = q.position
	_ventana.size = q.size
	_rollo.position = Vector2(0.0, -roundf(_corre))
	if _barra.visible:
		_barra.position = Vector2(q.end.x + 2.0, q.position.y + _corre / _alto_lista() * q.size.y)


func _pinta_boton(i: int) -> void:
	if quien == null or i >= _lista().size():
		return
	var l := _piezas[i]
	var t := _lista()[i]
	var marcha := _rep().en_marcha()
	var r := radio(i)
	var apagada := not t.lista or (marcha != null and marcha != t)
	var a := 0.62 if apagada else 0.94
	var encendida := _rep().activa_modo(_modo())
	var fondo := _rep().color_modo(_modo()) if not t.activa else encendida
	if apagada:
		fondo = fondo.lerp(Color(0.38, 0.37, 0.38), 0.72)
	if t.activa:
		l.draw_circle(Vector2.ZERO, r + 11.0, Color(encendida, 0.35))
	l.draw_circle(Vector2.ZERO, r, Color(fondo, a * 0.86))
	l.draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(TINTA, a), 5.0, true)
	var tono := Color(TINTA if t.activa else CREMA, a)
	if not t.icono(l, Vector2.ZERO, r * 0.62, tono):
		_icono(l, t.id, Vector2.ZERO, r * 0.62, tono)
	if not t.lista:
		_candado(l, Vector2(r, r) * 0.66, 13.0)
	elif i == 0:
		_escribe(l, Vector2(0.0, r + 25.0), t.nombre, 21, Color(TINTA, 0.9))


func _pinta_cuenta(i: int) -> void:
	if _pasos[i] > 0:
		_cuentas[i].draw_arc(Vector2.ZERO, radio(i) - 6.0, -PI / 2.0, -PI / 2.0 + TAU * _pasos[i] / PASOS, 40, Color(CREMA, 0.8), 6.0, true)


func _pinta_fijo() -> void:
	if quien == null:
		return
	var quieto := _rep().en_marcha() != null
	if _rep().modos().size() > 1:
		_dibuja_selector(_fijo, quieto)
	if _rep().tiene_fruta():
		_dibuja_fruta(_fijo, quieto)


func _pinta_letrero() -> void:
	_escribe(_letrero, Vector2.ZERO, _escrito, 26, TINTA)


## Ranking de una fruta: su numero del 1 al 10 en una chapa redonda. Tambien va encima de los bots
static func chapa(lienzo: CanvasItem, letra: Font, c: Vector2, r: float, id: String, a := 1.0) -> void:
	lienzo.draw_circle(c, r, Color(TINTA, a))
	lienzo.draw_circle(c, r * 0.84, Color(CREMA, a))
	var n := str(int(Frutas.PODER[id]))
	var talla := maxi(8, roundi(r * 1.35))
	var w := letra.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
	lienzo.draw_string(letra, c + Vector2(-w * 0.5, talla * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, Color(TINTA, a))


func _escribe(l: CanvasItem, p: Vector2, que: String, talla: int, c: Color) -> void:
	var w := _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
	l.draw_string_outline(_letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, 7, Color(CREMA, c.a * 0.9))
	l.draw_string(_letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, c)


func _dibuja_selector(l: CanvasItem, quieto: bool) -> void:
	var q := caja_selector()
	var modos := _rep().modos()
	var cual := modos.find(_modo())
	var parte := q.size.x / modos.size()
	var a := 0.5 if quieto else 0.95
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(39)
	s.bg_color = Color(TINTA, 0.55 * a)
	s.border_color = Color(TINTA, a)
	s.set_border_width_all(5)
	l.draw_style_box(s, q)
	var mitad := Rect2(q.position + Vector2(parte * cual, 0.0), Vector2(parte, q.size.y))
	var m := StyleBoxFlat.new()
	m.set_corner_radius_all(32)
	m.bg_color = Color(_rep().color_modo(_modo()), a)
	l.draw_style_box(m, mitad.grow(-8.0))
	var talla := 24 if modos.size() <= 2 else 22
	for i in modos.size():
		var c := Vector2(q.position.x + parte * (0.5 + i), q.get_center().y + 8.0)
		var t := _rep().nombre_modo(modos[i])
		var w := _letra.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
		l.draw_string(_letra, c - Vector2(w * 0.5, 0.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, Color(CREMA, a if i == cual else a * 0.7))


func _dibuja_fruta(l: CanvasItem, quieto: bool) -> void:
	if _abierta:
		var fondo := StyleBoxFlat.new()
		fondo.set_corner_radius_all(30)
		fondo.bg_color = Color(CREMA, 0.88)
		fondo.border_color = Color(TINTA, 0.9)
		fondo.set_border_width_all(4)
		l.draw_style_box(fondo, caja_lista().grow(12.0))
	var q := caja_fruta()
	var a := 0.45 if quieto else 0.95
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(23)
	s.bg_color = Color(_rep().color_fruta, a)
	s.border_color = Color(TINTA, a)
	s.set_border_width_all(4)
	l.draw_style_box(s, q)
	chapa(l, _letra, q.position + Vector2(q.size.y * 0.5, q.size.y * 0.5), q.size.y * 0.33, _rep().id_fruta, a)
	# los nombres largos, algo mas pequenos: que no pisen la flecha de cambiar
	var dice := "Fruta: %s" % _rep().nombre_fruta
	var cabe := q.size.x - q.size.y * 0.5 - 22.0 - 44.0
	var tam := mini(21, int(21.0 * cabe / maxf(1.0, _letra.get_string_size(dice, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x)))
	l.draw_string(_letra, q.position + Vector2(q.size.y * 0.5 + 22.0, 31.0), dice, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(CREMA, a))
	# dos flechas en circulo: cambiar
	var c := q.position + Vector2(q.size.x - 28.0, q.size.y * 0.5)
	for i in 2:
		var g := PI * i
		l.draw_arc(c, 9.0, g + 0.35, g + 2.6, 12, Color(CREMA, a), 3.0, true)
		var p := c + Vector2.from_angle(g + 2.75) * 9.0
		var t := Vector2.from_angle(g + 2.75 + PI / 2.0)
		l.draw_colored_polygon(PackedVector2Array([p + t * 6.0, p + t.orthogonal() * 5.0, p - t.orthogonal() * 5.0]), Color(CREMA, a))


## Todas las frutas, sin contar lo que se haya arrastrado: de eso se encarga la posicion de `_rollo`
func _pinta_rollo() -> void:
	if quien == null or not _abierta:
		return
	var sube := Vector2(0.0, _corre) - caja_lista().position
	for i in Frutas.TODAS.size():
		var id: String = Frutas.TODAS[i]
		var f: Array = Frutas.FICHAS[id]
		var o := caja_opcion(i)
		o.position += sube
		var p := StyleBoxFlat.new()
		p.set_corner_radius_all(23)
		p.bg_color = f[1]
		p.border_color = f[2] if id == _rep().id_fruta else TINTA
		p.set_border_width_all(6 if id == _rep().id_fruta else 4)
		_rollo.draw_style_box(p, o)
		var w := _letra.get_string_size(f[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		_rollo.draw_string(_letra, o.get_center() + Vector2(-w * 0.5 + 12.0, 8.0), f[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, CREMA)
		chapa(_rollo, _letra, Vector2(o.position.x + o.size.y * 0.5, o.get_center().y), o.size.y * 0.31, id)


## Por donde va la lista: solo si no cabe entera
func _pinta_barra() -> void:
	if quien == null or not _abierta or _resto() <= 0.0:
		return
	var q := caja_lista()
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(4)
	s.bg_color = Color(TINTA, 0.8)
	_barra.draw_style_box(s, Rect2(0.0, 0.0, 7.0, q.size.y * q.size.y / _alto_lista()))


func _candado(l: CanvasItem, c: Vector2, r: float) -> void:
	l.draw_circle(c, r + 6.0, Color(TINTA, 0.85))
	l.draw_arc(c + Vector2(0.0, -r * 0.25), r * 0.45, PI, TAU, 14, CREMA, 3.0, true)
	l.draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.2), Vector2(r * 1.24, r * 0.9)), CREMA)


func _icono(l: CanvasItem, id: String, c: Vector2, r: float, col: Color) -> void:
	var g := maxf(3.0, r * 0.11)
	match id:
		"golpe":
			for i in 4:
				var x := c.x + r * (-0.62 + 0.34 * i)
				l.draw_rect(Rect2(x, c.y - r * 0.55, r * 0.29, r * 0.62), col)
			l.draw_rect(Rect2(c.x - r * 0.62, c.y + r * 0.14, r * 1.31, r * 0.44), col)
			l.draw_line(c + Vector2(-r * 0.80, -r * 0.02), c + Vector2(r * 0.10, r * 0.08), col, g * 1.8, true)
		"domo":
			_persona(l, c + Vector2(0.0, r * 0.62), r * 0.80, col)
			l.draw_arc(c + Vector2(0.0, r * 0.60), r * 1.02, PI, TAU, 36, col, g, true)
			l.draw_line(c + Vector2(-r * 1.12, r * 0.62), c + Vector2(r * 1.12, r * 0.62), col, g, true)
		"muro", "ariete":
			var talla := r * (1.36 if id == "muro" else 1.10)
			_losa(l, Rect2(c + Vector2(-talla * 0.5 if id == "muro" else -r * 0.24, -talla * 0.5), Vector2.ONE * talla), col, g)
			if id == "ariete":
				for i in 3:
					l.draw_line(c + Vector2(-r * (0.98 - 0.14 * (i % 2)), r * (-0.36 + 0.36 * i)), c + Vector2(-r * 0.40, r * (-0.36 + 0.36 * i)), col, g, true)
		"tenaza":
			_persona(l, c + Vector2(0.0, r * 0.52), r * 0.92, col)
			for i: float in [-1.0, 1.0]:
				l.draw_rect(Rect2(c + Vector2(r * (0.86 * i - 0.10), -r * 0.62), Vector2(r * 0.20, r * 1.24)), col)
				var p := c + Vector2(r * 0.34 * i, 0.0)
				l.draw_colored_polygon(PackedVector2Array([p, p + Vector2(r * 0.30 * i, -r * 0.20), p + Vector2(r * 0.30 * i, r * 0.20)]), col)
		"prensa":
			_persona(l, c + Vector2(0.0, r * 0.38), r * 0.55, col)
			l.draw_arc(c, r * 0.62, 0.0, TAU, 36, col, g * 0.8, true)
			for i in 4:
				var d := Vector2.from_angle(PI / 4.0 + PI / 2.0 * i)
				var p := c + d * r * 0.74
				l.draw_colored_polygon(PackedVector2Array([p, p + d * r * 0.36 + d.orthogonal() * r * 0.2, p + d * r * 0.36 - d.orthogonal() * r * 0.2]), col)
		_:
			var w := _letra.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.7)).x
			l.draw_string(_letra, c + Vector2(-w * 0.5, r * 0.62), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.7), col)


## Cuadrado de vidrio con su reflejo
func _losa(l: CanvasItem, q: Rect2, col: Color, g: float) -> void:
	l.draw_rect(q, col, false, g)
	for i: float in [0.42, 0.62]:
		l.draw_line(q.position + Vector2(q.size.x * 0.18, q.size.y * (i + 0.18)), q.position + Vector2(q.size.x * (i + 0.18), q.size.y * 0.18), col, g * 0.7, true)


func _persona(l: CanvasItem, pie: Vector2, h: float, col: Color) -> void:
	l.draw_circle(pie + Vector2(0.0, -h * 0.80), h * 0.20, col)
	l.draw_rect(Rect2(pie + Vector2(-h * 0.19, -h * 0.55), Vector2(h * 0.38, h * 0.55)), col)
