class_name Gente
extends Control
## Los vecinos de la isla (Islas: `gente`, con `quien`, `donde` y `mira`; y los Paisanos que pone Poblacion, sin nombre en la ficha) y la conversacion con ellos. Saludan al verlo pasar; al lado sale el boton Hablar, y lo que
## cuentan va en un bocadillo blanco sobre su cabeza, de uno en uno: el mismo boton pasa al siguiente. Mientras dura nadie ataca a quien juega; si se va o pelea, se
## acaba. Quien tiene algo nuevo que contar lleva la llamada encima, como el tablon. Con una pelea al lado se agachan.

const CERCA := 3.0             ## metros a los que sale el boton
const SE_VA := 6.0             ## y a los que se da por acabada
const SALUDA := 10.0
const OYE := 13.5              ## a los que se le oye lo que suelta sin que nadie le pregunte
const ESTORBA := 0.62          ## lo que se aparta uno de ellos
const LETRAS := 55.0           ## por segundo
const RESTO := 3.5             ## segundos que se queda lo ultimo que ha dicho
const ALTURA := 2.35           ## metros a los que flota la llamada
const TINTA := Color(0.06, 0.05, 0.06)
const PAPEL := Color(1.0, 0.98, 0.93)

var juego: Node3D              ## principal.gd
var vecinos: Array[Vecino] = []
var con: Vecino                ## con quien se habla, o quien saluda

var _boton := BotonSitio.new()
var _globo := Node2D.new()
var _letra: Font
var _ficha := StyleBoxFlat.new()
var _llamadas := {}            ## Vecino -> la suya
var _saludados := {}
var _nuevos := {}              ## Vecino -> si tiene algo que contar
var _frases: Array = []
var _cual := -1                ## por que frase va; -1, solo saluda
var _charla := 0
var _t := 0.0                  ## segundos con esta frase
var _dura := 0.0               ## los que se queda si nadie toca nada; 0, hasta que se toque
var _lineas: Array[String] = []
var _cuerpo := 30
var _talla := Vector2.ZERO
var _sale := 0                 ## letras a la vista
var _reloj := 0.0
var _mira_en := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra = get_theme_default_font()
	_ficha.bg_color = PAPEL
	_ficha.border_color = TINTA
	_ficha.set_border_width_all(4)
	_ficha.set_corner_radius_all(24)
	_ficha.anti_aliasing_size = 0.8
	_globo.draw.connect(_pinta_globo)
	_globo.visible = false
	add_child(_globo)
	_boton.color = Color(0.24, 0.50, 0.36)
	_boton.icono = _pinta_boca
	_boton.pulsado.connect(toca)
	add_child(_boton)


## La isla se va, y sus vecinos con ella
func quita_isla() -> void:
	vecinos.clear()
	_llamadas.clear()
	_saludados.clear()
	_nuevos.clear()
	calla()


## Se ha puesto esa isla: los suyos. Los que no tienen nombre los pone despues Poblacion
func pon_isla(id: String) -> void:
	quita_isla()
	if not tienen_cuerpo():
		return
	for f: Dictionary in Islas.ficha(id).get("gente", []):
		var v := Vecino.pon(juego, f)
		vecinos.append(v)
		var m := Tablon.llamada()
		m.position = Vector3.UP * ALTURA
		m.scale = Vector3.ONE * 0.75
		m.visible = false
		v.add_child(m)
		_llamadas[v] = m
	_mira_en = 0.0


## Mientras lleven la malla de un contrabandista no salen: parecerian enemigos. Las pruebas, si (VECINOS=1)
static func tienen_cuerpo() -> bool:
	return Uniforme.ROPA["vecina_1"][0] != "contrabandista.glb" or OS.get_environment("VECINOS") == "1"


func _hay() -> bool:
	return not vecinos.is_empty() and juego.escenario != null and juego.jugador.progreso != null and not juego.viaje.ocupado and juego.viaje.mar == null


## En plena pelea con un dueno nadie da conversacion
func _peleando() -> bool:
	return juego.duelo != null and juego.duelo.fase == Duelo.Fase.PELEA


## Para saber a quien se le habla: el mas cercano, pero de los que estan a mano, antes el que tiene nombre que uno que pasaba
func _antes(v: Vecino) -> float:
	var d := lejos(v)
	return d - 100.0 if d < CERCA and not v is Paisano else d


func lejos(v: Vecino) -> float:
	var d: Vector3 = juego.jugador.global_position - v.global_position
	return Vector2(d.x, d.z).length()


func _process(dt: float) -> void:
	_reloj += dt
	if not _hay():
		_boton.toca = false
		if con != null:
			calla()
		return
	_mira_en -= dt
	if _mira_en <= 0.0:
		_mira_en = 0.5
		var vienen: Array = juego.bots.filter(func(b: Bot) -> bool: return b.en_pie() and b.pelea and b.presa != null)
		for v in vecinos:
			var cual := Vector3.INF
			for b: Bot in vienen:
				if b.global_position.distance_to(v.global_position) < minf(v.teme, cual.distance_to(v.global_position)):
					cual = b.global_position
			if v.susto <= 0.0:
				v.jaleo = cual
				v.asustado = cual.is_finite()
			if not v is Paisano:
				_nuevos[v] = juego.jugador.progreso.oidas.get(v.quien, 0) != Charlas.numero(v.quien, Charlas.toca(v.quien, juego.jugador.progreso))
	var mejor: Vecino = null
	var conocido: Vecino = null      # el mas cercano de los que tienen nombre: es quien saluda
	for v in vecinos:
		v.atiende(juego.jugador.global_position, dt)
		if mejor == null or _antes(v) < _antes(mejor):
			mejor = v
		if v is Paisano:
			continue
		if conocido == null or lejos(v) < lejos(conocido):
			conocido = v
		var m: MeshInstance3D = _llamadas[v]
		m.visible = _nuevos.get(v, false) and v != con
		m.position.y = ALTURA + 0.07 * sin(_reloj * 2.6 + v.position.x)
		m.rotation.y = _reloj * 1.4
	var d := lejos(mejor)
	if juego.listo and con == null and conocido != null and lejos(conocido) < SALUDA and not _saludados.has(conocido) and not _peleando():
		_saluda(conocido)
	if _cual >= 0 and juego.jugador.repertorio.en_marcha() != null or con != null and (_peleando() or lejos(con) > (SE_VA if _cual >= 0 else SALUDA + 4.0)):
		calla()
	var libre: bool = juego.listo and juego.jugador.en_pie() and not juego.jugador.preso and not juego.minimapa.abierto and not _peleando()
	_boton.toca = libre and (_cual >= 0 and _dura <= 0.0 or d < CERCA and _cual < 0) and not _hay_otro_boton()
	_boton.dice = "Hablar" if _cual < 0 else "Sigue" if _cual < _frases.size() - 1 else "Adiós"
	if con != null:
		_lee(dt)


## Embarcar o leer el tablon van antes: salen en el mismo sitio de la pantalla
func _hay_otro_boton() -> bool:
	return get_tree().get_nodes_in_group(BotonSitio.GRUPO).any(func(b: BotonSitio) -> bool: return b != _boton and b.toca)


## No se los atraviesa
func _physics_process(_dt: float) -> void:
	if not _hay():
		return
	var j: Jugador = juego.jugador
	for v in vecinos:
		var d := j.global_position - v.global_position
		d.y = 0.0
		if d.length() < ESTORBA and absf(j.global_position.y - v.global_position.y) < 1.8:
			var q := v.global_position + (d.normalized() if d.length() > 0.02 else v.global_basis.z) * ESTORBA
			if juego.escenario.libre(q, j.radio):
				j.global_position = Vector3(q.x, j.global_position.y, q.z)


# ---------------------------------------------------------------- lo que dicen

func _saluda(v: Vecino) -> void:
	_saludados[v] = true
	con = v
	_cual = -1
	v.gesto("alza", 1.2)
	_di(v.datos()["saluda"], 2.6)


## Uno de ellos dice algo por su cuenta, si se le oye y no hay ya una charla: el sereno, cuando canta las horas. Devuelve si lo ha dicho
func suelta(quien: String, que: String, dura := 2.6) -> bool:
	if not _hay() or _cual >= 0 or _peleando():
		return false
	for v in vecinos:
		if v.quien == quien and not v.asustado and lejos(v) < OYE:
			calla()
			con = v
			v.gesto("alza", 1.0)
			_di(que, dura)
			return true
	return false


## El boton: empezar, pasar al siguiente o despedirse
func toca() -> void:
	if _cual < 0:
		var mejor: Vecino = null
		for v in vecinos:
			if mejor == null or _antes(v) < _antes(mejor):
				mejor = v
		if mejor == null or lejos(mejor) > CERCA + 0.5:
			return
		con = mejor
		_saludados[con] = true
		if con is Paisano:
			_frases = [(con as Paisano).poblacion.frase()]
		else:
			_charla = Charlas.toca(con.quien, juego.jugador.progreso)
			_frases = Charlas.frases(con.quien, _charla)
		_cual = 0
		con.habla(true)
		juego.jugador.de_charla = true
		_di(_frases[0], 0.0)
	elif _sale < _letras():      # con prisa: entera de golpe
		_t = INF
	elif _cual < _frases.size() - 1:
		_cual += 1
		if _cual % 2:
			con.gesto("alza", 0.9)
		_di(_frases[_cual], 0.0)
	else:
		calla()


func _di(que: String, dura: float) -> void:
	Sonido.habla(con.voz(), que, con.cabeza())
	_t = 0.0
	_sale = 0
	_dura = dura
	_parte(que)
	_globo.queue_redraw()
	if _cual >= 0 and _cual == _frases.size() - 1 and not con is Paisano:      # ya se sabe entera
		juego.jugador.progreso.oye(con.quien, Charlas.numero(con.quien, _charla))
		_mira_en = 0.0


func calla() -> void:
	if is_instance_valid(con):
		con.habla(false)
	con = null
	_cual = -1
	_dura = 0.0
	_globo.visible = false
	juego.jugador.de_charla = false


func _letras() -> int:
	return _lineas.reduce(func(n: int, l: String) -> int: return n + l.length(), 0)


func _lee(dt: float) -> void:
	_t += dt
	var van := _letras() if _t == INF else mini(_letras(), int(_t * LETRAS))
	if van != _sale:
		_sale = van
		_globo.queue_redraw()
	if _dura > 0.0 and _t > _dura:
		calla()
		return
	_coloca_el_globo()


## En renglones: tan ancho como quepa en la pantalla
func _parte(que: String) -> void:
	var de_pie := size.y > size.x
	_cuerpo = 32 if de_pie else 28
	var ancho := minf(size.x - 120.0, 560.0)
	_lineas.clear()
	var l := ""
	for p in que.split(" "):
		if l != "" and _letra.get_string_size(l + " " + p, HORIZONTAL_ALIGNMENT_LEFT, -1, _cuerpo).x > ancho:
			_lineas.append(l)
			l = p
		else:
			l = p if l == "" else l + " " + p
	_lineas.append(l)
	var w := 0.0
	for x in _lineas:
		w = maxf(w, _letra.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, _cuerpo).x)
	_talla = Vector2(w + 56.0, _lineas.size() * _cuerpo * 1.25 + 34.0 + (_cuerpo * 0.95 if _cual >= 0 else 0.0))


func _coloca_el_globo() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(con):
		return
	var c := con.cabeza()
	_globo.visible = not cam.is_position_behind(c) or _cual >= 0
	var p := cam.unproject_position(c) if not cam.is_position_behind(c) else Vector2(size.x * 0.5, size.y * 0.4)
	var medio := _talla * 0.5
	p.y -= 24.0 + medio.y
	_globo.position = Vector2(clampf(p.x, medio.x + 20.0, maxf(medio.x + 20.0, size.x - medio.x - 20.0)), clampf(p.y, medio.y + (270.0 if size.y > size.x else 70.0), size.y * 0.62 - medio.y))
	var u := minf(1.0, _t / 0.16) if _t != INF else 1.0
	_globo.scale = Vector2.ONE * (0.6 + 0.4 * u + 0.16 * sin(u * PI))


# ---------------------------------------------------------------- pintar

func _pinta_globo() -> void:
	var r := Rect2(-_talla * 0.5, _talla)
	var punta := PackedVector2Array([Vector2(-15.0, r.end.y - 5.0), Vector2(15.0, r.end.y - 5.0), Vector2(0.0, r.end.y + 22.0)])
	var borde := punta.duplicate()
	borde.append(punta[0])
	_globo.draw_polyline(borde, TINTA, 8.0)
	_globo.draw_style_box(_ficha, r)
	_globo.draw_colored_polygon(punta, PAPEL)
	var y := r.position.y + 17.0
	if _cual >= 0 and is_instance_valid(con):
		var n := con.nombre()
		var tinte: Color = (con.datos().get("tinte", TINTA) as Color).darkened(0.25)
		_globo.draw_string(_letra, Vector2(r.position.x + 28.0, y + _cuerpo * 0.62), n, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_cuerpo * 0.72), tinte)
		y += _cuerpo * 0.95
	var quedan := _sale
	for l in _lineas:
		if quedan <= 0:
			break
		_globo.draw_string(_letra, Vector2(r.position.x + 28.0, y + _cuerpo * 0.95), l.left(quedan), HORIZONTAL_ALIGNMENT_LEFT, -1, _cuerpo, TINTA)
		quedan -= l.length()
		y += _cuerpo * 1.25


func _pinta_boca(l: CanvasItem, c: Vector2) -> void:
	var g := StyleBoxFlat.new()
	g.bg_color = BotonSitio.CREMA
	g.set_corner_radius_all(11)
	l.draw_style_box(g, Rect2(c + Vector2(-21.0, -18.0), Vector2(42.0, 28.0)))
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-9.0, 8.0), c + Vector2(4.0, 8.0), c + Vector2(-10.0, 20.0)]), BotonSitio.CREMA)
	for k in 3:
		l.draw_circle(c + Vector2(-11.0 + 11.0 * k, -4.0), 3.6, BotonSitio.TINTA)


## Lo leen las pruebas del navegador
func estado() -> Dictionary:
	if vecinos.is_empty() or size.x <= 0.0:
		return {}
	var b := _boton.caja().get_center() / size
	return {"hay": vecinos.filter(func(v: Vecino) -> bool: return not v is Paisano).map(func(v: Vecino) -> String: return v.quien), "con": con.quien if con != null else "", "va": _cual, "de": _frases.size(),
		"boton": [snappedf(b.x, 0.0001), snappedf(b.y, 0.0001)] if _boton.visible else []}
