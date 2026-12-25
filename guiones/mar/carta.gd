class_name Carta
extends Control
## La carta de navegar, a pantalla completa: los tres mares, las islas con su nombre y sus niveles, donde se esta y a donde se va. Se arrastra con un dedo y se acerca con dos.
## Al tocar una isla sale su ficha, con «Poner rumbo». Funciona sin Mar: en tierra, abre(isla, nivel) y escuchar elige y cerrada.
## El dibujo es una malla (CartaDibujo) que se mueve entera; los nombres son nodos que se colocan encima y solo se pintan al abrirla.

signal cerrada
signal elige(isla: String)     ## ha tocado «Poner rumbo». La carta se cierra sola

const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const PAPEL := Color(0.15, 0.17, 0.25, 0.97)
const HUECO := Color(0.27, 0.30, 0.40)
const APAGADO := Color(0.58, 0.58, 0.64)
const ORO := Color(1.0, 0.86, 0.36)
const LIMA := Color(0.76, 0.86, 0.36)
const CORTO := Color(1.0, 0.62, 0.40)      ## el nivel que pide lo siguiente, si va corto
const BOTON := 98.0            ## lo que ocupa abajo de la ficha el boton de poner rumbo
const TOCA := 72.0             ## lo menos que mide algo que se toca
const CERCA := 4.2             ## aumento maximo y...
const QUIETO := 14.0           ## lo que se perdona a un dedo para que siga siendo un toque
const ORO_VIVO := Color(1.0, 0.80, 0.30)
const RETOS := [      ## color y que se lee. Segun el nivel mas bajo de la isla y el del jugador
	[Color(0.42, 0.78, 0.40), "A tu alcance"], [Color(0.98, 0.73, 0.26), "Difícil"], [Color(0.90, 0.34, 0.30), "Una locura"], [Color(0.38, 0.66, 0.94), "Base segura"]]

enum { NADA, CIERRA, YO, RUMBO, FICHA }

var para := true               ## el juego se detiene mientras esta abierta. En el mar no: el barco sigue su camino
var abierta := false
var encargos := {}             ## isla -> renglones de lo que se lleva entre manos en ella (Encargos.por_islas)
var esconden := {}             ## isla -> lo que se sabe de ella con un faro encendido, o con el mapa de su mar (Progreso.esconden)
var sigue := {}                ## lo siguiente del camino principal (Rumbo.siguiente): a esa isla, una estrella
var llaves: Array[String] = [] ## las islas donde ya ha conseguido lo suyo para cruzar (Progreso.llaves)
var nivel := 1
var aqui := ""                 ## la isla en la que se esta, o de la que se ha salido
var mar := -1                  ## el mar en que esta el barco; -1, en tierra: el de esa isla
var destino := ""
var barco := Vector2.INF       ## donde esta el barco, en metros del mundo; INF, en tierra
var rumbo := 0.0

var _letra: Font
var _hoja := MeshInstance2D.new()
var _camino := Node2D.new()
var _marca := Node2D.new()
var _estrella := Node2D.new()
var _cortadas := 0             ## lineas de la ficha que no han cabido la ultima vez que se pinto. Para las pruebas
var _aro := Node2D.new()
var _nombres := Node2D.new()
var _rotulos := {}             ## isla -> Node2D
var _mares: Array[Node2D] = []
var _topes := PackedFloat32Array()
var _fijo := Node2D.new()      ## botones y leyenda
var _ficha := Node2D.new()
var _zoom := 1.0
var _centro := Vector2.ZERO    ## que punto de la hoja cae en medio de la pantalla
var _elegida := ""            ## una isla o un paso
var _pasos := {}               ## paso -> su rotulo
var _dedos := {}               ## dedo -> donde esta
var _empezo := Vector2.ZERO
var _movio := false
var _toco := NADA
var _paro := false
var _reloj := 0.0
var _vista := Vector3.ZERO     ## con que tamanno se pintaron los botones y la ficha
var _grueso := 0.0             ## y con que aumento, el camino


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	clip_contents = true
	visible = false
	set_process(false)
	_letra = get_theme_default_font()
	add_child(_hoja)
	for par: Array in [[_camino, _pinta_camino], [_aro, _pinta_aro], [_nombres, null], [_marca, _pinta_marca], [_estrella, _pinta_estrella], [_fijo, _pinta_fijo], [_ficha, _pinta_ficha]]:
		add_child(par[0])
		if par[1] != null:
			par[0].draw.connect(par[1])
	resized.connect(_recoloca)


## Con esa isla como «estas aqui» y los colores segun ese nivel
func abre(isla: String, el_nivel: int) -> void:
	if abierta:
		return
	aqui = isla
	nivel = el_nivel
	abierta = true
	visible = true
	_hoja.mesh = CartaDibujo.malla()
	if _rotulos.is_empty():
		_haz_rotulos()
	_dedos.clear()
	_toco = NADA
	_elegida = destino
	_paro = para and not get_tree().paused
	if _paro:
		get_tree().paused = true
	for id: String in _rotulos:
		(_rotulos[id] as Node2D).queue_redraw()
	_ficha.queue_redraw()
	_aro.queue_redraw()
	_camino.queue_redraw()
	# el mar en que se esta, entero a lo ancho; y uno mismo, dentro
	var z: Dictionary = CartaDatos.ZONAS[_mia()]
	var ancho := 940.0
	_zoom = clampf(size.x / ancho, _minimo(), CERCA) if _alta() else clampf(size.y / 900.0, _minimo(), CERCA)
	_centro = Vector2(z["centro"][0], z["centro"][1]) * CartaDibujo.ESCALA if _alta() else _yo().lerp(Vector2(z["centro"][0], z["centro"][1]) * CartaDibujo.ESCALA, 0.5)
	if destino != "" and not _alta():      # que la ficha del destino no tape el mar
		_centro.x += caja_ficha().size.x * 0.5 / _zoom
	_estrella.visible = senalada() != ""
	if _estrella.visible:
		_encuadra([_yo(), _punto(senalada())])
	set_process(true)
	_recoloca()
	get_viewport().disable_3d = true      # lo tapa todo: que no se dibuje lo de debajo


## La isla de la estrella: adonde manda el camino principal, si no se esta ya en ella ni falta por hacer
func senalada() -> String:
	return sigue["isla"] if not sigue.is_empty() and not sigue["aqui"] and not sigue["pronto"] else ""


## Lo que se ve de la hoja sin que lo tapen la leyenda, los botones ni la ficha, y con sitio alrededor para el nombre de una isla
func _hueco() -> Rect2:
	if _alta():
		return Rect2(90.0, 330.0, size.x - 180.0, (caja_ficha().position.y if _elegida != "" else size.y) - 330.0 - 110.0)
	return Rect2(330.0, 130.0, (caja_ficha().position.x if _elegida != "" else size.x - 100.0) - 330.0 - 80.0, size.y - 130.0 - 100.0)


## Que se vean a la vez esos sitios de la hoja, moviendola lo menos posible
func _encuadra(que: Array[Vector2]) -> void:
	var a := _hueco()
	var q := Rect2(que[0], Vector2.ZERO)
	for p in que:
		q = q.expand(p)
	_zoom = clampf(minf(_zoom, minf(a.size.x / maxf(q.size.x, 1.0), a.size.y / maxf(q.size.y, 1.0))), _minimo(), CERCA)
	var s := Rect2(a_pantalla(q.position), q.size * _zoom)
	for e in 2:
		if s.position[e] < a.position[e]:
			_centro[e] += (s.position[e] - a.position[e]) / _zoom
		elif s.end[e] > a.end[e]:
			_centro[e] += (s.end[e] - a.end[e]) / _zoom


## Con la ficha de esa isla o de ese paso abierta y a la vista
func ensena(id: String) -> void:
	_zoom = maxf(_zoom, 1.0)
	_centro = _punto(id)
	_escoge(id)


func cierra() -> void:
	if not abierta:
		return
	abierta = false
	visible = false
	set_process(false)
	_dedos.clear()
	get_viewport().disable_3d = false
	if _paro:
		_paro = false
		get_tree().paused = false
	cerrada.emit()


func _exit_tree() -> void:
	if abierta:
		get_viewport().disable_3d = false
	if _paro:
		get_tree().paused = false


func pon_barco(donde: Vector2, hacia: float) -> void:
	barco = donde
	rumbo = hacia


# ---------------------------------------------------------------- cuentas

func _alta() -> bool:
	return size.y >= size.x


func _yo() -> Vector2:
	return (barco if barco != Vector2.INF else IslasMar.sitio(aqui)) * CartaDibujo.ESCALA


func _minimo() -> float:
	return minf(size.x / 2500.0, size.y / 1500.0)


func a_pantalla(hoja: Vector2) -> Vector2:
	return (hoja - _centro) * _zoom + size * 0.5


func a_hoja(p: Vector2) -> Vector2:
	return (p - size * 0.5) / _zoom + _centro


## Donde se ve esa isla ahora mismo. Tambien para las pruebas
func sitio(id: String) -> Vector2:
	return a_pantalla(_punto(id))


func _punto(id: String) -> Vector2:
	var p := paso(id)
	return (IslasMar.sitio(id) if p.is_empty() else Vector2(p["punto"][0], p["punto"][1])) * CartaDibujo.ESCALA


## Los datos de ese paso de un mar a otro; {} si no lo es
static func paso(id: String) -> Dictionary:
	for p: Dictionary in CartaDatos.PASOS:
		if p["id"] == id:
			return p
	return {}


## Lo que falta para cruzarlo
func faltan(id: String) -> int:
	return paso(id)["llaves"].filter(func(isla: String) -> bool: return not llaves.has(isla)).size()


## 0 a tu alcance, 1 dificil, 2 una locura, 3 base segura
func reto(id: String) -> int:
	var f: Dictionary = CartaDatos.ISLAS[id]
	var sobra: int = f["nivel"][0] - nivel
	if sobra <= 3:
		return 3 if f["segura"] else 0
	return 1 if sobra <= 10 else 2


## Lo que hay hasta alli. Si esta en otro mar, pasando por donde se cruza
func metros(id: String) -> float:
	var yo := _yo() / CartaDibujo.ESCALA
	var por := por_donde(id)
	if por == "":
		return yo.distance_to(IslasMar.sitio(id))
	var p := _punto(por) / CartaDibujo.ESCALA
	return yo.distance_to(p) + p.distance_to(IslasMar.sitio(id))


func _mia() -> int:
	return CartaDatos.ISLAS[aqui]["zona"] if mar < 0 else mar


## El paso que hay que cruzar para ir a esa isla; "" si no hace falta o no lo hay. De momento, La Bisagra: por los otros aun no se navega
func por_donde(id: String) -> String:
	if not CartaDatos.ISLAS.has(id) or CartaDatos.ISLAS[id]["zona"] == _mia():
		return ""
	var entre: Array = paso(Bisagra.ID)["entre"]
	return Bisagra.ID if _mia() in entre and int(CartaDatos.ISLAS[id]["zona"]) in entre else ""


func caja_cierra() -> Rect2:
	return Rect2(size.x - 16.0 - TOCA, 16.0, TOCA, TOCA)


func caja_yo() -> Rect2:
	return Rect2(size.x - 16.0 - TOCA, 28.0 + TOCA, TOCA, TOCA)


## En vertical, tan alta como pida lo que cuenta; en apaisado, de arriba abajo de la pantalla
func caja_ficha() -> Rect2:
	if not _alta():
		return Rect2(size.x - 580.0, 16.0, 476.0, size.y - 32.0)
	var alto := 358.0
	if CartaDatos.ISLAS.has(_elegida):
		alto = maxf(alto, _cuenta(size.x - 72.0)[1] + 14.0 + BOTON)
	return Rect2(14.0, size.y - 14.0 - alto, size.x - 28.0, alto)


func caja_rumbo() -> Rect2:
	var f := caja_ficha()
	return Rect2(f.position.x + 20.0, f.end.y - BOTON, f.size.x - 40.0, 80.0)


## "" si se le puede poner rumbo; si no, por que no
func pega(id: String) -> String:
	if id == "" or not CartaDatos.ISLAS.has(id):
		return "nada"
	if CartaDatos.ISLAS[id]["zona"] != _mia():
		var por := por_donde(id)
		if por == "" or faltan(por) > 0:
			return "Está en otro mar" if por == "" else "Falta abrir %s" % paso(por)["nombre"]
	if id == aqui and barco == Vector2.INF:
		return "Estás aquí"
	if id == destino:
		return "Vas hacia allí"
	return ""


# ---------------------------------------------------------------- dedos

func _input(e: InputEvent) -> void:
	if not abierta:
		return
	if e is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		var p: Vector2 = make_input_local(e).position
		if e.pressed and not e.canceled:
			_dedos[e.index] = p
			if _dedos.size() == 1:
				_empezo = p
				_movio = false
				_toco = _que_hay(p)
			else:
				_movio = true
		elif _dedos.has(e.index):
			_dedos.erase(e.index)
			if _dedos.is_empty() and not _movio and not e.canceled:
				if _toco == _que_hay(p):
					_pulsa(_toco, p)
			elif not _dedos.is_empty():
				_movio = true
	elif e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		if not _dedos.has(e.index):
			return
		var p: Vector2 = make_input_local(e).position
		var antes: Vector2 = _dedos[e.index]
		if _dedos.size() == 1:
			_dedos[e.index] = p
			if not _movio and p.distance_to(_empezo) > QUIETO:
				_movio = true
				antes = _empezo
			if _movio and _toco == NADA:
				_centro -= (p - antes) / _zoom
				_recoloca()
		else:
			var otro := Vector2.ZERO
			for i: int in _dedos:
				if i != e.index:
					otro = _dedos[i]
					break
			_dedos[e.index] = p
			var d0 := antes.distance_to(otro)
			var d1 := p.distance_to(otro)
			var fijo := a_hoja((antes + otro) * 0.5)
			if d0 > 20.0 and d1 > 20.0:
				_zoom = clampf(_zoom * d1 / d0, _minimo(), CERCA)
			_centro = fijo - ((p + otro) * 0.5 - size * 0.5) / _zoom
			_recoloca()
	elif e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var p: Vector2 = make_input_local(e).position
			var fijo := a_hoja(p)
			_zoom = clampf(_zoom * (1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.87), _minimo(), CERCA)
			_centro = fijo - (p - size * 0.5) / _zoom
			_recoloca()
	elif e is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
	elif e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo and e.physical_keycode in [KEY_M, KEY_ESCAPE]:
			cierra()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_PAUSED:
		_dedos.clear()


func _que_hay(p: Vector2) -> int:
	if caja_cierra().grow(8.0).has_point(p):
		return CIERRA
	if caja_yo().grow(4.0).has_point(p):
		return YO
	if _elegida != "":
		if caja_rumbo().has_point(p) and paso(_elegida).is_empty():
			return RUMBO
		if caja_ficha().has_point(p):
			return FICHA
	return NADA


func _pulsa(que: int, p: Vector2) -> void:
	Sonido.toca("rumbo" if que == RUMBO and pega(_elegida) == "" else "toque")
	match que:
		CIERRA:
			cierra()
		YO:
			_centro = _yo()
			_zoom = maxf(_zoom, 1.0)
			_recoloca()
		RUMBO:
			if pega(_elegida) == "":
				var id := _elegida
				destino = id
				cierra()
				elige.emit(id)
		NADA:
			_escoge(_isla_en(p))


## La isla que se ha querido tocar: la que quede mas cerca del dedo
func _isla_en(p: Vector2) -> String:
	var mejor := ""
	var d := INF
	for id: String in CartaDatos.ISLAS:
		var f: Dictionary = CartaDatos.ISLAS[id]
		var medio: float = maxf(f["talla"][0], f["talla"][1]) * 0.5 * CartaDibujo.ESCALA * CartaDatos.AUMENTO * _zoom
		var q := p.distance_to(sitio(id)) - maxf(0.0, medio - TOCA * 0.5)
		if q < TOCA * 0.62 and q < d:
			d = q
			mejor = id
	for p_: Dictionary in CartaDatos.PASOS:
		var q := p.distance_to(sitio(p_["id"]))
		if q < TOCA * 0.55 and q < d:
			d = q
			mejor = p_["id"]
	return mejor


func _escoge(id: String) -> void:
	_elegida = id
	_ficha.queue_redraw()
	_aro.queue_redraw()
	_camino.queue_redraw()
	if id != "":      # que la ficha no la tape
		var s := sitio(id)
		var f := caja_ficha()
		if _alta() and s.y > f.position.y - 70.0:
			_centro.y += (s.y - f.position.y + 150.0) / _zoom
		elif not _alta() and s.x > f.position.x - 70.0:
			_centro.x += (s.x - f.position.x + 170.0) / _zoom
	_recoloca()


# ---------------------------------------------------------------- colocarlo

func _process(dt: float) -> void:
	_reloj += dt
	_marca.position = a_pantalla(_yo())
	_marca.rotation = (PI - rumbo) if barco != Vector2.INF else 0.0
	_marca.scale = Vector2.ONE * (1.0 + 0.07 * sin(_reloj * 4.0))
	if _estrella.visible:      # encima de su isla, latiendo despacio
		var id := senalada()
		_estrella.position = sitio(id) - Vector2(0.0, float(CartaDatos.ISLAS[id]["talla"][1]) * 0.5 * CartaDibujo.ESCALA * CartaDatos.AUMENTO * _zoom + 12.0)
		_estrella.scale = Vector2.ONE * (1.0 + 0.15 * sin(_reloj * 2.2))


func _recoloca() -> void:
	if not abierta:
		return
	_zoom = clampf(_zoom, _minimo(), CERCA)
	var mundo := Vector2(CartaDatos.MUNDO[0], CartaDatos.MUNDO[1]) * CartaDibujo.ESCALA
	_centro = _centro.clamp(Vector2.ZERO, mundo)
	for n: Node2D in [_hoja, _camino, _aro]:
		n.position = a_pantalla(Vector2.ZERO)
		n.scale = Vector2.ONE * _zoom
	var talla := clampf(0.55 + 0.45 * _zoom, 0.72, 1.25)
	for id: String in _rotulos:
		var r: Node2D = _rotulos[id]
		var f: Dictionary = CartaDatos.ISLAS[id]
		r.position = sitio(id) + Vector2(0.0, f["talla"][1] * 0.5 * CartaDibujo.ESCALA * CartaDatos.AUMENTO * _zoom + 18.0 * talla)
		r.scale = Vector2.ONE * talla
		r.visible = (_zoom > 0.66 or f["clave"] > 1 and _zoom > 0.44 or id == _elegida) and Rect2(-120.0, -60.0, size.x + 240.0, size.y + 90.0).has_point(r.position)
	for id: String in _pasos:
		var r: Node2D = _pasos[id]
		r.position = sitio(id) + Vector2(7.5 * _zoom + 8.0, 1.0)      # a su derecha: debajo cae el nivel de la isla de al lado
		r.scale = Vector2.ONE * talla
		r.visible = _zoom > 0.66 or id == _elegida
	for i in _mares.size():
		var z: Dictionary = CartaDatos.ZONAS[i]
		_mares[i].position = a_pantalla(Vector2(z["centro"][0], _arriba(i)) * CartaDibujo.ESCALA) + Vector2(0.0, -52.0)
		_mares[i].scale = Vector2.ONE * clampf(_zoom * 1.3, 0.62, 1.0)
	if _vista != Vector3(size.x, size.y, 0.0):      # los botones y la ficha no se mueven con la hoja
		_vista = Vector3(size.x, size.y, 0.0)
		_fijo.queue_redraw()
		_ficha.queue_redraw()
	if not is_equal_approx(_grueso, _zoom):
		_grueso = _zoom
		_camino.queue_redraw()


## Por donde empieza ese mar, en metros
func _arriba(i: int) -> float:
	if _topes.is_empty():
		for z: Dictionary in CartaDatos.ZONAS:
			var y := INF
			for p in IslasMar.poligono(z["poligono"]):
				y = minf(y, p.y)
			_topes.append(y)
	return _topes[i]


func _haz_rotulos() -> void:
	for id: String in CartaDatos.ISLAS:
		var n := Node2D.new()
		n.draw.connect(_pinta_rotulo.bind(n, id))
		_nombres.add_child(n)
		_rotulos[id] = n
	for p: Dictionary in CartaDatos.PASOS:
		var n := Node2D.new()
		n.draw.connect(_pinta_paso.bind(n, p))
		_nombres.add_child(n)
		_pasos[p["id"]] = n
	for i in CartaDatos.ZONAS.size():
		var n := Node2D.new()
		n.draw.connect(_pinta_mar.bind(n, i))
		_nombres.add_child(n)
		_mares.append(n)


# ---------------------------------------------------------------- dibujo

func _ancho(que: String, talla: int) -> float:
	return _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x


func _pon(l: CanvasItem, p: Vector2, que: String, talla: int, color: Color) -> void:
	l.draw_string(_letra, p, que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, color)


func _pastilla(l: CanvasItem, q: Rect2, fondo: Color, borde: Color, radio: int, grueso := 4) -> void:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(radio)
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grueso)
	l.draw_style_box(s, q)


static func _niveles(id: String) -> String:
	var n: Array = CartaDatos.ISLAS[id]["nivel"]
	return "%d–%d" % [n[0], n[1]]


## Su nombre y sus niveles. En las que se puede desembarcar, enteros y con un ancla; en las demas, a media tinta
func _pinta_rotulo(l: Node2D, id: String) -> void:
	var que: String = CartaDatos.ISLAS[id]["nombre"]
	var hecha := Mar.hecha(id)
	var talla := 27 if hecha else 22
	var tinta := 1.0 if hecha else 0.52
	var w := _ancho(que, talla)
	l.draw_string_outline(_letra, Vector2(-w * 0.5, 6.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, 11 if hecha else 7, Color(1.0, 1.0, 0.97, 1.0 if hecha else 0.45))
	_pon(l, Vector2(-w * 0.5, 6.0), que, talla, Color(0.16, 0.15, 0.32, 1.0 if hecha else 0.66))
	var n := _niveles(id)
	var ancla := 22.0 if hecha else 0.0
	var a := _ancho(n, 20) + 20.0 + ancla
	var col: Color = RETOS[reto(id)][0]
	_pastilla(l, Rect2(-a * 0.5, 13.0, a, 27.0), Color(col, tinta), Color(TINTA, tinta), 13, 3 if hecha else 2)
	_pon(l, Vector2(-a * 0.5 + 10.0 + ancla, 33.5), n, 20, Color(TINTA, 1.0 if hecha else 0.70))
	if encargos.has(id):      # un papel clavado junto al nombre
		var h := Vector2(w * 0.5 + 22.0, -4.0)
		l.draw_rect(Rect2(h - Vector2(12.0, 14.0), Vector2(24.0, 29.0)), TINTA)
		l.draw_rect(Rect2(h - Vector2(9.0, 11.0), Vector2(18.0, 23.0)), Color(1.0, 0.86, 0.36))
		for k in 3:
			l.draw_line(h + Vector2(-5.0, -4.0 + 5.5 * k), h + Vector2(5.0, -4.0 + 5.5 * k), TINTA, 2.0)
	if esconden.has(id):
		var lado := -w * 0.5 - 24.0
		if esconden[id]["cofre"]:
			var h := Vector2(lado, -3.0)
			l.draw_rect(Rect2(h - Vector2(14.0, 12.0), Vector2(28.0, 23.0)), TINTA)
			l.draw_rect(Rect2(h - Vector2(11.0, 9.0), Vector2(22.0, 7.0)), ORO)
			l.draw_rect(Rect2(h + Vector2(-11.0, 0.0), Vector2(22.0, 8.0)), Color(0.72, 0.44, 0.20))
			l.draw_rect(Rect2(h + Vector2(-3.0, -4.0), Vector2(6.0, 8.0)), TINTA)
			lado -= 32.0
		if esconden[id]["dueno"]:      # una corona
			var h := Vector2(lado, -3.0)
			l.draw_colored_polygon(PackedVector2Array([h + Vector2(-15, 12), h + Vector2(-17, -11), h + Vector2(-7, -4), h + Vector2(0, -16), h + Vector2(7, -4), h + Vector2(17, -11), h + Vector2(15, 12)]), TINTA)
			l.draw_colored_polygon(PackedVector2Array([h + Vector2(-11, 8), h + Vector2(-12.5, -5), h + Vector2(-6, 0), h + Vector2(0, -9.5), h + Vector2(6, 0), h + Vector2(12.5, -5), h + Vector2(11, 8)]), ORO)
	if hecha:
		var c := Vector2(-a * 0.5 + 18.0, 26.5)
		l.draw_multiline(PackedVector2Array([c + Vector2(0, -6), c + Vector2(0, 8), c + Vector2(-4, -3), c + Vector2(4, -3)]), TINTA, 2.6)
		l.draw_arc(c + Vector2(0.0, 1.5), 6.5, 0.25, PI - 0.25, 10, TINTA, 2.6, true)


func _pinta_paso(l: Node2D, p: Dictionary) -> void:
	l.draw_string_outline(_letra, Vector2(0.0, 6.0), p["nombre"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 9, Color(1.0, 1.0, 0.97, 0.9))
	_pon(l, Vector2(0.0, 6.0), p["nombre"], 22, Color(0.45, 0.20, 0.10))


func _pinta_mar(l: Node2D, i: int) -> void:
	var z: Dictionary = CartaDatos.ZONAS[i]
	for par: Array in [[z["nombre"], 34, 0.0], ["%s · niveles %d–%d" % [z["rotulo"], z["nivel"][0], z["nivel"][1]], 22, 30.0]]:
		var w := _ancho(par[0], par[1])
		l.draw_string_outline(_letra, Vector2(-w * 0.5, par[2]), par[0], HORIZONTAL_ALIGNMENT_LEFT, -1, par[1], 11, Color(1.0, 1.0, 0.97))
		_pon(l, Vector2(-w * 0.5, par[2]), par[0], par[1], Color(0.16, 0.15, 0.32))


## De donde se esta a la isla elegida
func _pinta_camino() -> void:
	if _elegida == "":
		return
	var a := _yo()
	var b := _punto(_elegida)
	if por_donde(_elegida) != "":      # primero hasta el paso
		var c := _punto(por_donde(_elegida))
		_camino.draw_dashed_line(a, c, TINTA, 4.4 / _zoom, 15.0 / _zoom)
		_camino.draw_dashed_line(a, c, LIMA, 2.6 / _zoom, 15.0 / _zoom)
		a = c
	if a.distance_to(b) > 4.0:
		_camino.draw_dashed_line(a, b, TINTA, 4.4 / _zoom, 15.0 / _zoom)
		_camino.draw_dashed_line(a, b, LIMA, 2.6 / _zoom, 15.0 / _zoom)


func _pinta_aro() -> void:
	if _elegida == "":
		return
	var r := 14.0
	if CartaDatos.ISLAS.has(_elegida):
		var f: Dictionary = CartaDatos.ISLAS[_elegida]
		r = maxf(f["talla"][0], f["talla"][1]) * 0.5 * CartaDibujo.ESCALA * CartaDatos.AUMENTO + 7.0
	var c := _punto(_elegida)
	_aro.draw_arc(c, r, 0.0, TAU, 48, TINTA, 4.6, true)
	_aro.draw_arc(c, r, 0.0, TAU, 48, LIMA, 2.6, true)


## Un barquito visto desde arriba, o una chincheta en tierra
func _pinta_marca() -> void:
	if barco != Vector2.INF:
		var f := PackedVector2Array([Vector2(0.0, -22.0), Vector2(10.0, -4.0), Vector2(8.0, 16.0), Vector2(-8.0, 16.0), Vector2(-10.0, -4.0)])
		_marca.draw_colored_polygon(f, Color(0.93, 0.47, 0.43))
		f.append(f[0])
		_marca.draw_polyline(f, TINTA, 4.0, true)
		_marca.draw_colored_polygon(PackedVector2Array([Vector2(0.0, -10.0), Vector2(14.0, 8.0), Vector2(0.0, 5.0)]), CREMA)
		_marca.draw_polyline(PackedVector2Array([Vector2(0.0, -10.0), Vector2(14.0, 8.0), Vector2(0.0, 5.0), Vector2(0.0, -10.0)]), TINTA, 2.5, true)
		return
	_marca.draw_colored_polygon(PackedVector2Array([Vector2(-11.0, -20.0), Vector2(11.0, -20.0), Vector2(0.0, 2.0)]), TINTA)
	_marca.draw_circle(Vector2(0.0, -26.0), 17.0, TINTA)
	_marca.draw_circle(Vector2(0.0, -26.0), 13.0, LIMA)
	_marca.draw_circle(Vector2(0.0, -26.0), 5.5, TINTA)


## La de los vientos, de cuatro puntas: la misma que lleva en tierra el renglon del rumbo (RenglonesEncargos)
static func estrella(l: CanvasItem, c: Vector2, r: float) -> void:
	var puntos := PackedVector2Array()
	var colores := PackedColorArray()
	var caras := PackedInt32Array()
	for par: Array in [[r * 1.3, TINTA], [r, ORO_VIVO]]:      # el borde y ella, en un solo dibujo
		var medio := puntos.size()
		puntos.append(c)
		colores.append(par[1])
		for i in 8:
			puntos.append(c + Vector2.UP.rotated(TAU * i / 8.0) * float(par[0]) * (1.0 if i % 2 == 0 else 0.42))
			colores.append(par[1])
			caras.append_array([medio, medio + 1 + i, medio + 1 + (i + 1) % 8])
	RenderingServer.canvas_item_add_triangle_array(l.get_canvas_item(), caras, puntos, colores)


func _pinta_estrella() -> void:
	_estrella.draw_circle(Vector2.ZERO, 36.0, Color(ORO_VIVO, 0.30))
	estrella(_estrella, Vector2.ZERO, 25.0)
	_estrella.draw_circle(Vector2.ZERO, 4.0, CREMA)


func _pinta_fijo() -> void:
	if not abierta:
		return
	_pastilla(_fijo, caja_cierra(), PAPEL, TINTA, 20)
	var c := caja_cierra().get_center()
	for s: float in [1.0, -1.0]:
		_fijo.draw_line(c + Vector2(-15.0, -15.0 * s), c + Vector2(15.0, 15.0 * s), CREMA, 6.0, true)
	_pastilla(_fijo, caja_yo(), PAPEL, TINTA, 20)
	c = caja_yo().get_center()
	_fijo.draw_arc(c, 15.0, 0.0, TAU, 32, CREMA, 4.5, true)
	_fijo.draw_circle(c, 5.5, LIMA)
	for i in 4:
		var d := Vector2.from_angle(PI * 0.5 * i)
		_fijo.draw_line(c + d * 15.0, c + d * 23.0, CREMA, 4.5, true)
	var x := 16.0
	var y := 16.0
	_pastilla(_fijo, Rect2(x, y, 236.0, 200.0), Color(PAPEL, 0.86), TINTA, 18)
	var c0 := Vector2(x + 26.0, y + 170.0)
	_fijo.draw_multiline(PackedVector2Array([c0 + Vector2(0, -9), c0 + Vector2(0, 10), c0 + Vector2(-6, -4), c0 + Vector2(6, -4)]), CREMA, 3.4)
	_fijo.draw_arc(c0 + Vector2(0.0, 1.0), 9.0, 0.25, PI - 0.25, 12, CREMA, 3.4, true)
	_pon(_fijo, Vector2(x + 48.0, y + 178.0), "Se puede atracar", 22, CREMA)
	for i in 4:
		_fijo.draw_circle(Vector2(x + 26.0, y + 28.0 + 36.0 * i), 11.0, TINTA)
		_fijo.draw_circle(Vector2(x + 26.0, y + 28.0 + 36.0 * i), 8.5, RETOS[i][0])
		_pon(_fijo, Vector2(x + 48.0, y + 36.0 + 36.0 * i), RETOS[i][1], 22, CREMA)


func _pinta_ficha() -> void:
	_cortadas = 0
	if not abierta or _elegida == "":
		return
	if not paso(_elegida).is_empty():
		_pinta_ficha_del_paso(paso(_elegida))
		return
	var q := caja_ficha()
	var color: Color = RETOS[reto(_elegida)][0]
	_pastilla(_ficha, q, PAPEL, color, 22)
	var n := "Nivel " + _niveles(_elegida)
	var w := _ancho(n, 24) + 28.0
	var pildora := Rect2(q.end.x - 20.0 - w, q.position.y + 16.0, w, 38.0) if _alta() else Rect2(q.position + Vector2(22.0, 62.0), Vector2(w, 38.0))
	_pastilla(_ficha, pildora, color, TINTA, 19, 3)
	_pon(_ficha, pildora.position + Vector2(14.0, 28.0), n, 24, TINTA)
	var que: String = RETOS[reto(_elegida)][1]
	_pon(_ficha, Vector2(pildora.position.x - _ancho(que, 22) - 14.0, q.position.y + 44.0) if _alta() else Vector2(pildora.end.x + 14.0, pildora.position.y + 27.0), que, 22, color)
	for t: Array in _cuenta(q.size.x - 44.0)[0]:
		if t[1] == "":
			estrella(_ficha, q.position + t[0], 11.0)
		else:
			_pon(_ficha, q.position + t[0], t[1], t[2], t[3])
	var b := caja_rumbo()
	if not Mar.hecha(_elegida):
		_pon(_ficha, Vector2(q.position.x + 22.0, b.position.y - 14.0), "Aún no se puede desembarcar", 22, Color(0.98, 0.73, 0.26))
	var no := pega(_elegida)
	_pastilla(_ficha, b, LIMA if no == "" else HUECO, TINTA, 22)
	var texto := "Poner rumbo" if no == "" else no
	_pon(_ficha, Vector2(b.get_center().x - _ancho(texto, 30) * 0.5, b.get_center().y + 11.0), texto, 30, TINTA if no == "" else APAGADO)


## Lo que cuenta la ficha de una isla, de arriba abajo: [trozos, hasta donde llegan]. Cada trozo, [donde, desde la esquina de la ficha; que pone; talla; color].
## El que no pone nada es la estrella del rumbo
func _cuenta(ancho: float) -> Array:
	_cortadas = 0
	var f: Dictionary = CartaDatos.ISLAS[_elegida]
	var t := [[Vector2(22.0, 46.0), f["nombre"], 36, CREMA]]
	var y := 84.0 if _alta() else 136.0      # en apaisado, el nivel va debajo del nombre
	var m := metros(_elegida)
	var minutos := m / CartaDatos.BARCO / 60.0
	var lejos := "Estás aquí"
	if m > 60.0:
		lejos = "%s km · %s" % [String.num(m / 1000.0, 1).replace(".", ","), "menos de un minuto" if minutos < 0.8 else ("un minuto" if minutos < 1.4 else "%d minutos" % roundi(minutos))]
		if por_donde(_elegida) != "":
			lejos += " · por " + str(paso(por_donde(_elegida))["nombre"])
	t.append([Vector2(22.0, y), lejos, 24, LIMA])
	var parrafos := []
	if encargos.has(_elegida):
		var piden := "Encargo: " + " · ".join(encargos[_elegida])
		if _ancho(lejos, 24) + 24.0 + _ancho(piden, 22) <= ancho:      # a la derecha, en el mismo renglon
			t.append([Vector2(22.0 + ancho - _ancho(piden, 22), y), piden, 22, ORO])
		else:
			parrafos.append([piden, ORO])
	if _elegida == senalada():
		y += 34.0
		t.append([Vector2(33.0, y - 8.0), "", 0, ORO_VIVO])
		var x := 52.0
		for trozo in _parte(sigue["dice"], 24, ancho - 30.0):
			y += 28.0 if x > 52.0 else 0.0
			t.append([Vector2(52.0, y), trozo, 24, ORO_VIVO])
			x = 52.0 + _ancho(trozo, 24) + 18.0
		if sigue["pide"] > 0:
			var pide := "Pide nivel %d" % sigue["pide"]
			if x + _ancho(pide, 24) > 22.0 + ancho:
				x = 52.0
				y += 28.0
			t.append([Vector2(x, y), pide, 24, CORTO])
	if esconden.has(_elegida):
		parrafos.append(["%s: %s." % [esconden[_elegida].get("de", "A la luz del faro"), esconden[_elegida]["dice"]], ORO])
	parrafos.append([f["se_ve"] + ".", CREMA])
	parrafos.append([f["hay"], Color(CREMA, 0.72)])
	var aviso := 0.0 if Mar.hecha(_elegida) else 30.0      # encima del boton, que aun no se puede desembarcar
	var fondo := INF if _alta() else size.y - 32.0 - BOTON - 12.0 - aviso
	y += 38.0
	for p: Array in parrafos:
		var lineas := _parte(p[0], 22, ancho)
		for i in lineas.size():
			if y > fondo:
				if _cortadas == 0:
					t[-1][1] = str(t[-1][1]).rstrip(" .,;:") + "…"
				_cortadas += lineas.size() - i
				break
			t.append([Vector2(22.0, y), lineas[i], 22, p[1]])
			y += 27.0
		y += 6.0
	return [t, y - 33.0 + aviso]


## Que es y lo que hace falta para cruzarlo, con una marca en lo que ya se tiene
func _pinta_ficha_del_paso(p: Dictionary) -> void:
	var q := caja_ficha()
	var quedan := faltan(p["id"])
	var color: Color = LIMA if quedan == 0 else ORO
	_pastilla(_ficha, q, PAPEL, color, 22)
	var x := q.position.x + 22.0
	var ancho := q.size.x - 44.0
	var y := q.position.y + 46.0
	_pon(_ficha, Vector2(x, y), p["nombre"], 36, CREMA)
	var n := ("Ya puedes cruzar" if p["id"] == Bisagra.ID else "Aún no se puede cruzar") if quedan == 0 else ("Te falta una cosa" if quedan == 1 else "Te faltan %d cosas" % quedan)
	var w := _ancho(n, 24) + 28.0
	var pildora := Rect2(q.end.x - 20.0 - w, q.position.y + 16.0, w, 38.0) if _alta() else Rect2(x, y + 16.0, w, 38.0)
	_pastilla(_ficha, pildora, color, TINTA, 19, 3)
	_pon(_ficha, pildora.position + Vector2(14.0, 28.0), n, 24, TINTA)
	if not _alta():
		y += 52.0
	_pon(_ficha, Vector2(x, y + 38.0), "Del %s al %s" % [CartaDatos.ZONAS[p["entre"][0]]["nombre"], CartaDatos.ZONAS[p["entre"][1]]["nombre"]], 24, LIMA)
	y += 76.0
	for linea in _parte(p["que_es"], 22, ancho):
		_pon(_ficha, Vector2(x, y), linea, 22, Color(CREMA, 0.85))
		y += 27.0
	y += 16.0
	for i in (p["piden"] as Array).size():
		var tiene := llaves.has(p["llaves"][i])
		var c := Vector2(x + 13.0, y - 1.0)
		_ficha.draw_circle(c, 13.0, LIMA if tiene else HUECO)
		_ficha.draw_arc(c, 13.0, 0.0, TAU, 28, TINTA, 3.0, true)
		if tiene:
			_ficha.draw_polyline(PackedVector2Array([c + Vector2(-6.0, 0.5), c + Vector2(-1.5, 5.5), c + Vector2(7.0, -5.0)]), TINTA, 4.0, true)
		_pon(_ficha, Vector2(x + 38.0, y + 8.0), p["piden"][i], 24, CREMA if not tiene else Color(CREMA, 0.6))
		y += 40.0
	_cortadas = ceili(maxf(0.0, y - 40.0 + 20.0 - q.end.y) / 40.0)


## Un texto, partido en lineas que no pasen de ese ancho
func _parte(que: String, talla: int, ancho: float) -> Array[String]:
	var lineas: Array[String] = [""]
	for palabra in que.split(" "):
		var con: String = palabra if lineas[-1] == "" else lineas[-1] + " " + palabra
		if _ancho(con, talla) > ancho and lineas[-1] != "":
			lineas.append(palabra)
		else:
			lineas[-1] = con
	return lineas
