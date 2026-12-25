class_name Marcador
extends Control
## Barras de vida y textos flotantes, dibujados sobre el mundo. Si dos rivales se tapan, la barra del de detras sube hasta que se leen las dos.

var jugador: Luchador
var minimapa: Minimapa    ## los avisos del borde le dejan sitio

const SE_LEE := 8.0   ## metros a los que sale la barra de quien va a lo suyo: con ella se ve que se le puede dar, y lo fuerte que es

var fuera := 0        ## rivales que no caben en la pantalla y se avisan en el borde

var _textos: Array[Dictionary] = []   ## cada uno con su letrero, que se mueve y se apaga sin repintarse
var _vista := {}      ## vida que se ve en la barra (baja con retraso)
var _chapas := {}     ## luchador -> su barra, su nombre o su ficha del borde: solo se repinta cuando cambia
var _caras := {}      ## como era cada una la ultima vez
var _puestas := {}    ## las que se ven en este cuadro
var _sube := {}       ## luchador -> lo que esta subida su barra para no pisar la de otro
var _libres: Array[Node2D] = []       ## letreros que ya se han apagado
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
	var l: Node2D
	if _libres.is_empty():
		l = Node2D.new()
		l.draw.connect(_pinta_letrero.bind(l))
		add_child(l)
	else:
		l = _libres.pop_back()
	l.set_meta(&"dice", [que, color])
	l.visible = false
	l.queue_redraw()
	_textos.append({"donde": donde + Vector3(randf_range(-0.12, 0.12), 0.0, 0.0), "que": que, "color": color, "edad": 0.0, "letrero": l})


func _process(dt: float) -> void:
	for t in _textos:
		t["edad"] += dt
		if t["edad"] >= 0.9:
			t["letrero"].visible = false
			_libres.append(t["letrero"])
	_textos = _textos.filter(func(t: Dictionary) -> bool: return t["edad"] < 0.9)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		_vista[e] = lerpf(_vista.get(e, e.vida), e.vida, 1.0 - exp(-5.0 * dt))
	var cam := get_viewport().get_camera_3d()
	if cam != null and jugador != null:
		_coloca(cam, dt)


## Los rivales se van todos a la vez, al embarcar: con ellos, sus barras y los numeros que quedaran en el aire
func olvida() -> void:
	for e: Variant in _chapas:
		_chapas[e].queue_free()
	for d: Dictionary in [_chapas, _caras, _vista, _sube, _puestas]:
		d.clear()
	for t in _textos:
		t["letrero"].visible = false
		_libres.append(t["letrero"])
	_textos.clear()


## La pieza de ese luchador, que se repinta si `cara` no es la de la ultima vez
func _chapa(e: Luchador, cara: Array) -> Node2D:
	var c: Node2D = _chapas.get(e)
	if c == null:
		c = Node2D.new()
		c.draw.connect(_pinta_chapa.bind(c, e))
		add_child(c)
		move_child(c, 0)
		_chapas[e] = c
	_puestas[e] = true
	if cara != _caras.get(e, []):
		_caras[e] = cara
		c.queue_redraw()
	return c


func _coloca(cam: Camera3D, dt: float) -> void:
	for e: Variant in _vista.keys():      # los que ya no estan, tuvieran barra o no: al embarcar se borran al acabar el cuadro, y aqui se les vuelve a apuntar
		if not is_instance_valid(e):
			if _chapas.has(e):
				_chapas[e].queue_free()
			_chapas.erase(e)
			_caras.erase(e)
			_vista.erase(e)
			_sube.erase(e)
	_puestas.clear()
	var barras := []
	var ancho := minf(330.0, size.x * 0.42)
	_chapa(jugador, ["barra", ancho, 20.0, roundi(ancho * jugador.vida / jugador.vida_maxima), roundi(ancho * _vista[jugador] / jugador.vida_maxima), true, "", 0, ""]).position = Vector2(28.0, 26.0)
	var puestos := [0, 0]
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == jugador or not e.en_pie() or e.de_papel or e.sin_senas or (e.oculto and e.bando != jugador.bando):
			continue
		if e is Bot and (e as Bot).tranquilo() and jugador.seleccion.elegido != e and (e.global_position.distance_to(jugador.global_position) > SE_LEE or not _se_ve(cam, e.pecho())):
			continue
		if e is Bot and not _se_ve(cam, e.pecho()):
			_avisa_fuera(cam, e as Bot, puestos)
			continue
		if e is Dueno and not (e as Dueno).espera:      # la suya va arriba, en grande (BarraDueno)
			continue
		var alto := e.global_position + Vector3.UP * (e.alto + 0.28)
		if cam.is_position_behind(alto):
			continue
		# el tamano va a saltitos de un 4 %: no se notan, y asi no hay que repintarla cada vez que se mueve
		var k := snappedf(clampf(7.0 / cam.global_position.distance_to(alto), 0.45, 1.2), 0.04)
		var largo := 92.0 * k
		var b := e as Bot
		_chapa(e, ["barra", largo, 9.0 * k, roundi(largo * e.vida / e.vida_maxima), roundi(largo * _vista[e] / e.vida_maxima), e.bando == jugador.bando, b.repertorio.id_fruta if b else "", roundi(maxf(15.0, 21.0 * k)), k, e.poderio() if b else 0, (e as Marine).cargo() if e is Marine else ""]).position = cam.unproject_position(alto)
		barras.append([roundi(cam.global_position.distance_to(alto)), e.get_instance_id(), e])
	_separa(barras, dt)
	# al final y de una vez: Godot repinta lo que pasa de oculto a visible, aunque no haya cambiado
	for e: Luchador in _chapas:
		_chapas[e].visible = _puestas.has(e)
	fuera = puestos[0] + puestos[1]
	for t in _textos:
		var l: Node2D = t["letrero"]
		l.visible = not cam.is_position_behind(t["donde"])
		if not l.visible:
			continue
		var u: float = t["edad"] / 0.9
		l.position = cam.unproject_position(t["donde"]) + Vector2(0.0, -58.0 * (1.0 - pow(1.0 - u, 2.0)))
		# los de las peleas lejanas, mas pequenos
		l.scale = Vector2.ONE * clampf(11.0 / cam.global_position.distance_to(t["donde"]), 0.5, 1.0)
		l.modulate.a = 1.0 - smoothstep(0.6, 1.0, u)


## Lo que ocupa la barra de un rival con lo que lleva escrito, desde su punto
func _hueco(e: Luchador) -> Rect2:
	var c: Array = _caras[e]
	var arriba := 7.0
	if c[6] != "":
		arriba = 9.0 * c[8] + c[7]
	elif c[10] != "":
		arriba = 14.0 + maxi(20, c[7])
	var puntos := 6.0 + _letra.get_string_size(str(c[9]), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(maxf(17.0, 19.0 * c[8]))).x if c[9] > 0 else 0.0
	return Rect2(-c[1] * 0.5 - 3.0, -arriba, c[1] + 6.0 + puntos, arriba + c[2] + 1.0)


## La del mas cercano se queda en su sitio; las que se le echan encima suben, poco a poco para que no den saltos
func _separa(barras: Array, dt: float) -> void:
	barras.sort()      # por metros enteros y, a igual distancia, siempre en el mismo orden
	var puestas: Array[Rect2] = []
	for b: Array in barras:
		var e: Luchador = b[2]
		var chapa: Node2D = _chapas[e]
		var r := _hueco(e)
		r.position += chapa.position
		var suyo := r.position.y
		for vuelta in puestas.size():
			var pisa := false
			for otra in puestas:
				if r.intersects(otra):
					r.position.y = otra.position.y - r.size.y - 2.0
					pisa = true
			if not pisa:
				break
		puestas.append(r)
		_sube[e] = lerpf(_sube.get(e, 0.0), suyo - r.position.y, 1.0 - exp(-12.0 * dt))
		chapa.position.y -= _sube[e]


func _pinta_letrero(l: Node2D) -> void:
	var d: Array = l.get_meta(&"dice", ["", Color.WHITE])
	_centrado(l, Vector2.ZERO, d[0], 30 if d[0] != "BLOQUEADO" else 24, d[1], 8)


func _pinta_chapa(l: Node2D, e: Luchador) -> void:
	var c: Array = _caras.get(e, [])
	if c.is_empty() or not is_instance_valid(e):
		return
	if c[0] == "ficha":
		_pinta_ficha(l, e as Bot, c)
		return
	var propia := e == jugador
	var talla := Vector2(c[1], c[2])
	var p := Vector2.ZERO if propia else -Vector2(talla.x * 0.5, 4.0)
	l.draw_rect(Rect2(p - Vector2.ONE * 3.0, talla + Vector2.ONE * 6.0), Color(0.06, 0.05, 0.06, 0.85))
	l.draw_rect(Rect2(p, talla), Color(0.25, 0.22, 0.24, 0.9))
	l.draw_rect(Rect2(p, Vector2(clampf(c[4], 0.0, talla.x), talla.y)), Color(0.96, 0.93, 0.85))
	l.draw_rect(Rect2(p, Vector2(clampf(c[3], 0.0, talla.x), talla.y)), Color(0.62, 0.80, 0.25) if c[5] else Color(0.88, 0.33, 0.26))
	if c.size() > 9 and c[9] > 0:   # su puntuacion de poder, pequena, a la derecha de la barra
		var letra := roundi(maxf(17.0, 19.0 * c[8]))
		var pos := p + Vector2(talla.x + 6.0, talla.y * 0.5 + letra * 0.36)
		l.draw_string_outline(_letra, pos, str(c[9]), HORIZONTAL_ALIGNMENT_LEFT, -1, letra, 6, Color(1.0, 1.0, 0.96))
		l.draw_string(_letra, pos, str(c[9]), HORIZONTAL_ALIGNMENT_LEFT, -1, letra, Color(0.06, 0.05, 0.06))
	if c.size() > 10 and c[10] != "":   # el grado de un mando
		_centrado(l, Vector2(0.0, -14.0), c[10], maxi(20, c[7]), Escalafon.ORO.darkened(0.5), 7)
	if c[6] != "":   # el nombre de su fruta, con su color
		var b := e as Bot
		var t: int = c[7]
		var k: float = c[8]
		var w := _centrado(l, Vector2(t * 0.62, -9.0 * k), b.repertorio.nombre_fruta, t, b.color().darkened(0.25), 6)
		Botonera.chapa(l, _letra, Vector2(-w * 0.5 - t * 0.24, -9.0 * k - t * 0.36), t * 0.66, c[6])


func _se_ve(cam: Camera3D, p: Vector3) -> bool:
	if cam.is_position_behind(p):
		return false
	var q := cam.unproject_position(p)
	return q.x > 6.0 and q.x < size.x - 6.0 and q.y > 0.0 and q.y < size.y


## Ficha pegada al borde del lado hacia el que hay que girar, con la fruta o el arma, los metros y la vida. puestos: cuantas hay ya a cada lado
func _avisa_fuera(cam: Camera3D, b: Bot, puestos: Array) -> void:
	var d := b.global_position - jugador.global_position
	var der := (b.global_position - cam.global_position).dot(cam.global_basis.x) >= 0.0
	var cargo := (b as Marine).cargo() if b is Marine else ""
	var que := "%s  %d m" % [cargo if cargo != "" else b.rotulo(), roundi(Vector2(d.x, d.z).length())]
	var ancho := _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 54.0
	# en vertical, a la altura del horizonte; en horizontal, entre los botones de arriba y los de abajo
	var y: float = (size.y * 0.26 if size.y > size.x else (108.0 if der else 146.0)) + 50.0 * puestos[int(der)]
	puestos[int(der)] += 1
	var borde := size.x - 10.0
	if der and minimapa and minimapa.visible and y < minimapa.caja().end.y:
		borde = minimapa.caja().position.x - 10.0
	_chapa(b, ["ficha", ancho, der, que, roundi((ancho - 54.0) * clampf(b.vida / b.vida_maxima, 0.0, 1.0)), b.repertorio.id_fruta]).position = Vector2(borde - ancho if der else 10.0, y)


func _pinta_ficha(l: Node2D, b: Bot, c: Array) -> void:
	var talla := Vector2(c[1], 42.0)
	var der: bool = c[2]
	_ficha.bg_color = b.color().darkened(0.32)
	l.draw_style_box(_ficha, Rect2(Vector2.ZERO, talla))
	var punta := Vector2(talla.x - 12.0, 19.0) if der else Vector2(12.0, 19.0)
	var atras := -11.0 if der else 11.0
	l.draw_colored_polygon(PackedVector2Array([punta, punta + Vector2(atras, -8.0), punta + Vector2(atras, 8.0)]), Color(1.0, 1.0, 0.96))
	var a := Vector2(18.0 if der else 34.0, 25.0)
	l.draw_string(_letra, a, c[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 1.0, 0.96))
	l.draw_rect(Rect2(a.x, 31.0, talla.x - 54.0, 4.0), Color(0.06, 0.05, 0.06, 0.6))
	l.draw_rect(Rect2(a.x, 31.0, c[4], 4.0), Color(1.0, 0.62, 0.52))


## Devuelve lo que ocupa
func _centrado(l: CanvasItem, p: Vector2, que: String, talla: int, c: Color, borde: int) -> float:
	var w := _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
	l.draw_string_outline(_letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, borde, Color(1.0, 1.0, 0.96, c.a))
	l.draw_string(_letra, p - Vector2(w * 0.5, 0.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, c)
	return w
