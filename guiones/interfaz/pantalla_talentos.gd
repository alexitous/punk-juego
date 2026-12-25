class_name PantallaTalentos
extends CanvasLayer
## La pantalla de los talentos: puntuacion y de donde sale, nivel y experiencia, una pestanna por rama, el arbol y, al tocar un talento, lo que hace, con
## numeros de antes y de despues, y el boton de aprenderlo. Al abrirse el juego se para. Todo se dibuja con lineas y solo cuando algo cambia: ni un
## sombreador nuevo. Vale para cualquier numero de ramas, en vertical y en horizontal, y nada que se toque mide menos de 72 unidades.

const TINTA := Color(0.06, 0.05, 0.06)
const CREMA := Color(0.96, 0.95, 0.91)
const PAPEL := Color(0.13, 0.115, 0.15, 0.97)
const HUECO := Color(0.22, 0.20, 0.25)
const APAGADO := Color(0.50, 0.48, 0.52)
## los talentos que aun no se pueden aprender: grises, pero que se vean en un movil a pleno sol
const CERRADO := Color(0.29, 0.27, 0.33)
const CERRADO_BORDE := Color(0.52, 0.50, 0.56)
const CERRADO_ICONO := Color(0.78, 0.76, 0.79)
const LIMA := Color(0.76, 0.84, 0.36)
const ROJO := Color(0.88, 0.30, 0.24)
const CUERPO := Color(0.58, 0.55, 0.50)
const NADIE := -1
const RADIO := 36.0            ## de cada talento
const TOCA := 72.0             ## lo menos que mide algo que se toca
const MARGEN := 34.0           ## a la izquierda del arbol, para los puntos que pide cada fila
const SEPARA := 14.0           ## entre las ramas de una misma pestanna
const ROTULO := 27.0           ## lo que ocupan sus nombres
const DEL_CUERPO := "cuerpo:"  ## y la estadistica, cuando lo elegido no es un talento
const TEXTO_CUERPO := {
	&"vida": "Los golpes que aguantas antes de caer. Crece más si los encajas.",
	&"fuerza": "Todo el daño que haces, sea con lo que sea. Crece más si pegas.",
	&"velocidad": "Lo que corres, y lo deprisa que pegas, apuntas y recargas. Crece más si te mueves con enemigos cerca.",
}

enum { NADA, CIERRA, REINICIA, APRENDE, QUITA }

var quien: Jugador
var sueltan: Array[Node] = []  ## los mandos: al abrirla, sueltan los dedos que tuvieran puestos
var abierta := false
var juego_boton: BotonTalentos ## el que la abre

var _hoja: Hoja
var _rama := 0
var _elegido := ""
var _seguro := false           ## ya ha tocado Reiniciar una vez
var _letra: Font


## El lienzo: pinta lo que diga la pantalla y le pasa los toques
class Hoja:
	extends Control

	var p: PantallaTalentos
	var _dedo := PantallaTalentos.NADIE
	var _toco: Variant = null

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		resized.connect(queue_redraw)

	func _draw() -> void:
		p._pinta(self)

	func _input(e: InputEvent) -> void:
		if not p.abierta:
			return
		if e is InputEventKey:
			var k := e as InputEventKey
			if k.pressed and not k.echo and k.physical_keycode in [KEY_ESCAPE, KEY_T]:
				p.cierra()
			get_viewport().set_input_as_handled()
			return
		var t := e as InputEventScreenTouch
		if t == null:
			if e is InputEventScreenDrag:
				get_viewport().set_input_as_handled()
			return
		var donde: Vector2 = make_input_local(e).position
		get_viewport().set_input_as_handled()
		if t.pressed and not t.canceled:
			if _dedo == PantallaTalentos.NADIE:
				_dedo = t.index
				_toco = p._que_hay(donde)
		elif t.index == _dedo:
			_dedo = PantallaTalentos.NADIE
			var suelta: Variant = p._que_hay(donde)
			if _toco != null and typeof(suelta) == typeof(_toco) and suelta == _toco:      # vale si lo suelta donde lo ha puesto
				p._toca(_toco)
			_toco = null


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_hoja = Hoja.new()
	_hoja.p = self
	add_child(_hoja)
	_letra = _hoja.get_theme_default_font()


func abre() -> void:
	if abierta or quien == null or quien.progreso == null:
		return
	abierta = true
	visible = true
	_seguro = false
	if juego_boton != null:
		juego_boton.calla()
	for n in sueltan:
		n.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	if _elegido == "":
		_elige_rama(0)
	get_tree().paused = true
	_hoja.queue_redraw()


func cierra() -> void:
	if not abierta:
		return
	abierta = false
	visible = false
	get_tree().paused = false
	quien.progreso.escribe()


## Lo que leen las pruebas del navegador: la carrera y donde se toca, en partes de la pantalla
func estado() -> Dictionary:
	if quien == null or quien.progreso == null:
		return {}
	var t := _t()
	var donde := func(q: Rect2) -> Array: return [snappedf(q.get_center().x / _hoja.size.x, 0.0001), snappedf(q.get_center().y / _hoja.size.y, 0.0001)]
	return {"nivel": t.nivel, "cuerpo": t.cuerpo.a_datos(), "xp": snappedf(quien.progreso.xp, 0.01), "total": snappedf(quien.progreso.total, 0.01), "puntos": t.libres(), "poder": quien.poderio(), "talentos": t.rangos,
		"guarda": quien.progreso.guarda, "abre": donde.call(juego_boton.caja()) if juego_boton != null else [], "aprende": donde.call(caja_aprende()), "cierra": donde.call(caja_cierra())}


# ---------------------------------------------------------------- donde va cada cosa

func _alta() -> bool:
	return _hoja.size.y >= _hoja.size.x


func caja_arbol() -> Rect2:
	var s := _hoja.size
	return Rect2(20.0, 394.0, s.x - 40.0, s.y - 394.0 - 304.0) if _alta() else Rect2(500.0, 104.0, s.x - 960.0, s.y - 116.0)


func caja_ficha() -> Rect2:
	var s := _hoja.size
	return Rect2(16.0, s.y - 296.0, s.x - 32.0, 284.0) if _alta() else Rect2(s.x - 440.0, 104.0, 424.0, s.y - 120.0)


func caja_pestanna(i: int) -> Rect2:
	var n := Ramas.TODAS.size()
	var todo := Rect2(20.0, 280.0, _hoja.size.x - 40.0, TOCA) if _alta() else Rect2(500.0, 16.0, _hoja.size.x - 960.0, TOCA)
	var w := (todo.size.x - 8.0 * (n - 1)) / n
	return Rect2(todo.position + Vector2((w + 8.0) * i, 0.0), Vector2(w, TOCA))


## Vida, fuerza y velocidad: una caja para cada una
func caja_cuerpo(i: int) -> Rect2:
	var n := Estadisticas.CUALES.size()
	var todo := Rect2(20.0, 204.0, _hoja.size.x - 40.0, 66.0) if _alta() else Rect2(24.0, _hoja.size.y - 226.0, 440.0, 76.0)
	var w := (todo.size.x - 8.0 * (n - 1)) / n
	return Rect2(todo.position + Vector2((w + 8.0) * i, 0.0), Vector2(w, todo.size.y))


func caja_cierra() -> Rect2:
	return Rect2(_hoja.size.x - 88.0, 16.0, TOCA, TOCA)


func caja_reinicia() -> Rect2:
	return Rect2(_hoja.size.x - 88.0 - 160.0, 16.0, 150.0, TOCA) if _alta() else Rect2(24.0, _hoja.size.y - 90.0, 210.0, 74.0)


func caja_aprende() -> Rect2:
	var f := caja_ficha()
	var ancho := 236.0 if _alta() else f.size.x - 32.0
	if _libre():
		ancho = 150.0 if _alta() else ancho * 0.5 - 6.0
	return Rect2(f.end.x - 14.0 - ancho, f.position.y + 14.0 if _alta() else f.end.y - 92.0, ancho, 78.0)


func caja_quita() -> Rect2:
	var a := caja_aprende()
	return Rect2(a.position - Vector2(a.size.x + 10.0, 0.0), a.size)


func centro(id: String) -> Vector2:
	var s: Vector2i = Ramas.ficha(id)["sitio"]
	return Vector2(_x(Ramas.de(id), s.x + 0.5), _y(Ramas.de(id), s.y + 0.5))


## Donde cae esa columna; con decimales, dentro de ella. Entre las ramas de Temple queda un hueco
func _x(r: Script, columna: float) -> float:
	var q := caja_arbol()
	var g := Ramas.grupos(r)
	var antes := 0
	for cual: String in g:
		antes += int(columna > g[cual]["columnas"][-1] + 1.0)
	return q.position.x + MARGEN + (q.size.x - MARGEN - SEPARA * (g.size() - 1)) * columna / Ramas.columnas(r) + SEPARA * antes


func _y(r: Script, fila: float) -> float:
	var q := caja_arbol()
	var baja := ROTULO if Ramas.grupos(r).size() > 1 else 0.0
	return q.position.y + baja + (q.size.y - baja) * fila / Ramas.FILAS.size()


## Que hay ahi: uno de los botones, ["rama", i], ["cuerpo", i], el id de un talento o null
func _que_hay(p: Vector2) -> Variant:
	if caja_cierra().grow(6.0).has_point(p):
		return CIERRA
	if caja_reinicia().has_point(p):
		return REINICIA
	if caja_aprende().has_point(p):
		return APRENDE
	if _libre() and caja_quita().has_point(p):
		return QUITA
	for i in Ramas.TODAS.size():
		if caja_pestanna(i).has_point(p):
			return ["rama", i]
	for i in Estadisticas.CUALES.size():
		if caja_cuerpo(i).grow(3.0).has_point(p):
			return ["cuerpo", i]
	for id: String in Ramas.TODAS[_rama].TALENTOS:
		if p.distance_to(centro(id)) <= maxf(RADIO + 6.0, TOCA * 0.5):
			return id
	return null


# ---------------------------------------------------------------- lo que hace cada toque

func _t() -> Talentos:
	return quien.progreso.talentos


func _libre() -> bool:
	return quien != null and quien.progreso != null and _t().libre


func _toca(que: Variant) -> void:
	var antes := _seguro
	_seguro = false
	Sonido.toca("toque")
	if que is String:
		_elegido = que
	elif que is Array and que[0] == "cuerpo":
		_elegido = DEL_CUERPO + String(Estadisticas.CUALES[que[1]])
	elif que is Array:
		_elige_rama(que[1])
	elif que == CIERRA:
		cierra()
		return
	elif que == REINICIA and _t().gastados() > 0:
		if antes:
			_t().reinicia()
			quien.progreso.escribe()
		else:
			_seguro = true
	elif que == APRENDE and Ramas.existe(_elegido) and _t().aprende(_elegido):
		Sonido.toca("aprende")
		quien.progreso.escribe()      # el juego esta parado: si espera al siguiente paso y se cierra la pagina, se pierde
	elif que == QUITA and Ramas.existe(_elegido) and _t().quita(_elegido):
		quien.progreso.escribe()
	_hoja.queue_redraw()


## Cambia de pestanna y se fija en el primer talento que se pueda aprender en ella
func _elige_rama(i: int) -> void:
	_rama = i
	var r := Ramas.TODAS[i]
	_elegido = r.TALENTOS.keys()[0]
	for id: String in r.TALENTOS:
		if _t().pega(id) == "":
			_elegido = id
			return


# ---------------------------------------------------------------- las cuentas

## Como queda el personaje con esos talentos: [que, cuanto]. Comparando dos listas sale lo que cambia un talento
func cuentas(t: Talentos) -> Array:
	var n := t.cuerpo.veces(Estadisticas.FUERZA)
	var r := [["Vida", "%d" % roundi(quien.vida_base * t.cuerpo.veces(Estadisticas.VIDA) * (1.0 + t.v("vida")))]]
	var golpe := 14.0 * n * (1.0 + t.v("dano_cuerpo"))
	r.append(["Último puñetazo", _n(golpe)])
	if t.tiene("pulso"):
		r.append(["Con todos los latidos", _n(golpe * (1.0 + int(RamaTemple.N["latidos"]) * t.v("latido_dano")))])
		r.append(["Fuerza al chocar", "%d" % clampi(roundi(t.v("temple")), 0, 10)])
	if t.tiene("sable"):
		var tajo := 9.0 * n * (1.0 + t.v("dano_espadas"))
		r.append(["Tercer tajo", _n(tajo)])
		r.append(["Tajo a compás", _n(tajo * (1.0 + t.v("compas")))])
		r.append(["Rapidez del sable", "x%s" % _n(1.0 + t.v("ritmo_espadas"), 2)])
	if t.tiene("fusil"):
		var tiro := TecnicaFusil.DANO * n * (1.0 + t.v("dano_fuego"))
		r.append(["Disparo", _n(tiro)])
		r.append(["Disparo a pie quieto", _n(tiro * (1.0 + t.v("quieto")))])
		r.append(["Tarda en apuntar", "%s s" % _n(TecnicaFusil.APUNTA / maxf(0.4, 1.0 + t.v("apunta")), 2)])
	r.append(["Daño de la fruta", "+%d %%" % roundi(100.0 * (n * (1.0 + t.v("dano_fruta")) - 1.0))])
	# [clave, que se lee, forma]: "%" es una parte, "s" son segundos y "+" un numero entero de mas
	for d: Array in [["prisa_fruta", "Recarga de la fruta más rápida", "%"], ["prisa_espadas", "Recarga del sable más rápida", "%"], ["prisa_fuego", "Recarga del fusil más rápida", "%"],
			["menos_dano", "Daño que no te llega", "%"], ["firme", "Empujones que aguantas", "%"], ["yunque", "Lo que devuelves de cerca", "%"], ["atraviesa", "Daño que atraviesa defensas", "%"],
			["enmovimiento", "En marcha, daño que no te llega", "%"], ["flaco", "Daño de más al punto flaco", "%"], ["sabido", "Menos daño por cada vez que te da", "%"],
			["espalda", "Por la espalda, daño que no te llega", "%"], ["contrapie", "Daño de más a quien ataca", "%"], ["calma", "Esquivar vuelve antes", "%"],
			["lejos", "Daño de lejos del puñetazo", "%"], ["rodillas", "Peso de tu voluntad", "%"], ["herido", "Lo que descuenta un rival sin vida", "%"], ["aire", "Daño de más a quien doblas", "%"],
			["tributo", "Vida que te da cada uno", "%"],
			["puntilla", "Daño de más al rematar", "%"], ["guardia", "Con el sable, daño que no te llega", "%"], ["robo_espadas", "Vida que robas al cortar", "%"],
			["robo_fruta", "Vida que robas con la fruta", "%"], ["corte", "Lo que sangra cada tajo", "%"], ["encadena", "Lo que adelanta cada tajo", "s"],
			["diana", "En marcha, daño que no te llega", "%"], ["metralla", "Lo que salpica la bala", "%"], ["presa", "Daño de más por marca", "%"], ["cascara", "Cáscara, de tu vida", "%"],
			["empacho", "Daño de menos del empachado", "%"], ["racimo", "Lo que salta a los de al lado", "%"], ["regusto", "Lo que repite el golpe", "%"],
			["contagio", "Lo que valen los latidos en tus armas", "%"], ["poder_espadas", "Fuerza del sable al chocar", "+"], ["poder_fuego", "Fuerza de la bala al chocar", "+"], ["poder_fruta", "Fuerza de la fruta al chocar", "+"]]:
		var x := t.v(d[0])
		r.append([d[1], "%s %%" % _n(100.0 * x) if d[2] == "%" else ("%s s" % _n(x * float(RamaEspadas.N["encadena_segundos"])) if d[2] == "s" else "+%d" % roundi(x))])
	if t.v("ligero") > 0.0:
		r.append(["Velocidad", "%d" % roundi(100.0 * t.cuerpo.veces(Estadisticas.VELOCIDAD) * (1.0 + t.v("ligero")))])
	if t.tiene("reflejo"):
		r.append(["Te apartas solo", "cada %s s" % _n((float(RamaTemple.N["paso_cada"]) - float(RamaTemple.N["paso_menos"]) * (t.rango("reflejo") - 1)) * (1.0 - t.v("calma")))])
	if t.tiene("presencia"):
		r.append(["Tu presencia llega a", "%s m" % _n(float(RamaTemple.N["presencia_radio"]) + t.rango("presencia"))])
	if t.tiene("recamara"):
		r.append(["Tiro doble", "cada %d" % (int(RamaFuego.N["recamara_menos"]) - int(t.v("recamara")))])
	var f := quien.ficha()
	f.nivel = t.nivel
	for rama: Script in Ramas.TODAS:
		f.ramas[rama.ID] = t.maestria(rama)
	r.append(["Puntuación de poder", "%d" % f.poderio()])
	return r


## [que, antes, despues] de aprender un rango mas de ese
func cambios(id: String) -> Array:
	var luego := _t().copia()
	luego.libre = true
	if luego.rango(id) >= Ramas.rangos(id):
		return []
	luego.aprende(id)
	var tenia := {}
	for par: Array in cuentas(_t()):
		tenia[par[0]] = par[1]
	var r := []
	for par: Array in cuentas(luego):
		if tenia.get(par[0], "") != par[1]:
			r.append([par[0], tenia.get(par[0], ""), par[1]])
	return r


static func _n(x: float, decimales := 1) -> String:
	return String.num(x, decimales).trim_suffix(".0").replace(".", ",")


## El texto de un talento con los numeros de su rama puestos: {clave}, tal cual; {%clave}, en tanto por ciento
static func texto(r: Script, id: String) -> String:
	var que: String = r.TALENTOS[id]["texto"]
	for clave: String in r.N:
		var x: Variant = r.N[clave]
		if x is float or x is int:
			que = que.replace("{%s}" % clave, _n(x)).replace("{%%%s}" % clave, "%d %%" % roundi(100.0 * x))
	return que


# ---------------------------------------------------------------- dibujo

func _pinta(l: Control) -> void:
	if quien == null or quien.progreso == null:
		return
	l.draw_rect(Rect2(Vector2.ZERO, l.size), PAPEL)
	_pinta_poder(l)
	_pinta_cuerpo(l)
	_pinta_pestannas(l)
	_pinta_arbol(l)
	_pinta_ficha(l)
	_boton(l, caja_cierra(), HUECO, "")
	var c := caja_cierra().get_center()
	for s: float in [1.0, -1.0]:
		l.draw_line(c + Vector2(-15.0, -15.0 * s), c + Vector2(15.0, 15.0 * s), CREMA, 6.0, true)
	_boton(l, caja_reinicia(), ROJO if _seguro else HUECO, "¿Seguro?" if _seguro else "Reiniciar", CREMA if _t().gastados() > 0 else APAGADO)


## La puntuacion en grande, el grado, el nivel y la experiencia, y de donde sale
func _pinta_poder(l: Control) -> void:
	var alta := _alta()
	var t := _t()
	var puntos := quien.poderio()
	var grande := 72 if alta else 92
	var w := _ancho(str(puntos), grande)
	_pon(l, Vector2(24.0, 72.0 if alta else 96.0), str(puntos), grande, CREMA)
	var hasta := quien.progreso.hasta_subir()
	var sitio := Vector2(40.0 + w, 42.0 if alta else 58.0)
	_pon(l, sitio, FichaPoder.grado(puntos), 30 if alta else 36, LIMA)
	_pon(l, sitio + Vector2(0.0, 32.0 if alta else 38.0), "Nivel %d" % t.nivel if hasta <= 0.0 else "Nivel %d · faltan %d" % [t.nivel, ceili(hasta - quien.progreso.xp)], 22, CREMA)
	var barra := Rect2(24.0, 100.0, l.size.x - 48.0, 10.0) if alta else Rect2(24.0, 118.0, 440.0, 12.0)
	l.draw_rect(barra, HUECO)
	if hasta > 0.0:
		l.draw_rect(Rect2(barra.position, Vector2(barra.size.x * clampf(quien.progreso.xp / hasta, 0.0, 1.0), barra.size.y)), LIMA)
	var partes := quien.ficha().partes()
	if alta:      # una barra partida y, debajo, cada parte con sus puntos
		var todo := Rect2(24.0, 122.0, l.size.x - 48.0, 22.0)
		l.draw_rect(todo, HUECO)
		var donde := todo.position.x
		var ancho := todo.size.x / partes.size()
		for i in partes.size():
			var p: Array = partes[i]
			var suyo: float = todo.size.x * p[1] / 1000.0
			l.draw_rect(Rect2(donde, todo.position.y, suyo, todo.size.y), _color(p[3]))
			donde += suyo
			var q := Vector2(todo.position.x + ancho * i, 170.0)
			l.draw_rect(Rect2(q + Vector2(0.0, -15.0), Vector2(14.0, 14.0)), _color(p[3]))
			_pon(l, q + Vector2(20.0, 0.0), p[0], 22, CREMA)
			_pon(l, q + Vector2(20.0, 25.0), "%d" % roundi(p[1]), 22, Color(CREMA, 0.75))
	else:
		_pon(l, Vector2(24.0, 172.0), "De dónde sale tu poder", 24, LIMA)
		var paso := minf(76.0, (l.size.y - 474.0) / partes.size())
		for i in partes.size():
			var p: Array = partes[i]
			var y := 212.0 + paso * i
			_pon(l, Vector2(24.0, y), p[0], 22, CREMA)
			var n := "%d de %d" % [roundi(p[1]), roundi(p[2])]
			_pon(l, Vector2(464.0 - _ancho(n, 22), y), n, 22, CREMA)
			var q := Rect2(24.0, y + 8.0, 440.0, 14.0)
			l.draw_rect(q, HUECO)
			l.draw_rect(Rect2(q.position, Vector2(q.size.x * p[1] / p[2], q.size.y)), _color(p[3]))
	var libres := t.libres()
	var que := "Modo libre: aprende y quita lo que quieras" if t.libre else ("Tienes %d %s por gastar" % [libres, "punto" if libres == 1 else "puntos"] if libres > 0 else "Sin puntos: pelea para subir de nivel")
	_pon(l, Vector2(24.0, 381.0 if alta else l.size.y - 112.0), que, 24 if alta else 22, LIMA if libres > 0 or t.libre else APAGADO)


## Vida, fuerza y velocidad. En vertical, en una linea; en horizontal, el nombre encima
func _pinta_cuerpo(l: Control) -> void:
	var alta := _alta()
	for i in Estadisticas.CUALES.size():
		var cual := Estadisticas.CUALES[i]
		var q := caja_cuerpo(i)
		var suya := _elegido == DEL_CUERPO + String(cual)
		_pastilla(l, q, HUECO, LIMA if suya else TINTA, 16, 4)
		var que: String = Estadisticas.NOMBRES[cual]
		var n := str(valor_cuerpo(cual))
		if alta:
			var w := _ancho(que, 22) + 10.0 + _ancho(n, 30)
			var x := q.get_center().x - w * 0.5
			_pon(l, Vector2(x, q.get_center().y + 9.0), que, 22, Color(CREMA, 0.80))
			_pon(l, Vector2(x + _ancho(que, 22) + 10.0, q.get_center().y + 11.0), n, 30, CREMA)
		else:
			_pon(l, Vector2(q.get_center().x - _ancho(que, 22) * 0.5, q.position.y + 29.0), que, 22, Color(CREMA, 0.80))
			_pon(l, Vector2(q.get_center().x - _ancho(n, 30) * 0.5, q.position.y + 62.0), n, 30, CREMA)


## La vida, la que tiene de verdad; las otras, sobre las 100 con que se empieza
func valor_cuerpo(cual: StringName) -> int:
	return roundi(quien.vida_maxima) if cual == Estadisticas.VIDA else _t().cuerpo.ensena(cual)


func _pinta_ficha_cuerpo(l: Control, cual: StringName) -> void:
	var q := caja_ficha()
	_pastilla(l, q, Color(TINTA, 0.85), CUERPO, 18, 3)
	var x := q.position.x + 18.0
	var y := q.position.y + 40.0
	_pon(l, Vector2(x, y), "%s: %d" % [Estadisticas.NOMBRES[cual], valor_cuerpo(cual)], 32, LIMA)
	y = _lineas(l, TEXTO_CUERPO[cual], Vector2(x, y + 44.0), q.size.x - 36.0, CREMA, 9) + 8.0
	_lineas(l, "Las tres suben solas con cada nivel, y más la que más uses para llegar a él.", Vector2(x, y), q.size.x - 36.0, Color(CREMA, 0.75), 4)


func _color(id: StringName) -> Color:
	var r := Ramas.rama(id)
	return r.COLOR.lightened(0.18) if r != null else CUERPO


func _pinta_pestannas(l: Control) -> void:
	for i in Ramas.TODAS.size():
		var r := Ramas.TODAS[i]
		var q := caja_pestanna(i)
		var suya := i == _rama
		_boton(l, q, r.COLOR.lightened(0.06) if suya else HUECO, "", CREMA, r.ACTIVA if suya else TINTA)
		var c := q.get_center()
		_pon(l, Vector2(c.x - _ancho(r.CORTO, 24) * 0.5, c.y - 3.0), r.CORTO, 24, CREMA)
		var n := "%d/%d" % [_t().gastados(r), Ramas.caben(r)]
		_pon(l, Vector2(c.x - _ancho(n, 22) * 0.5, c.y + 24.0), n, 22, r.ACTIVA if suya else Color(CREMA, 0.7))


func _pinta_arbol(l: Control) -> void:
	var r := Ramas.TODAS[_rama]
	var t := _t()
	var grupos := Ramas.grupos(r)
	for cual: String in grupos:
		_pinta_grupo(l, r, cual, grupos[cual])
	for id: String in r.TALENTOS:
		var f: Dictionary = r.TALENTOS[id]
		var uno: Array = f.get("uno", [])
		for p: String in f.get("pide", []) + uno:
			var a := centro(p)
			var b := centro(id)
			var d := (b - a).normalized()
			var col := CERRADO_BORDE
			if t.tiene(p):
				col = Ramas.activa(id) if t.tiene(id) else Color(CREMA, 0.80)
			if p in uno:      # a trazos: con uno de los que tiene en puntos basta
				l.draw_dashed_line(a + d * RADIO, b - d * (RADIO + 4.0), col, 4.0, 9.0)
			else:
				l.draw_line(a + d * RADIO, b - d * (RADIO + 4.0), col, 5.0, true)
	for id: String in r.TALENTOS:
		_pinta_talento(l, r, id)
	for id: String in r.TALENTOS:      # donde hay que elegir uno de los dos
		var otro: String = r.TALENTOS[id].get("cierra", "")
		if otro != "" and id < otro:
			_ficha_puntos(l, (centro(id) + centro(otro)) * 0.5, "o")


## Una de las ramas de la pestanna: su nombre, las filas que aun no se han abierto, con los puntos que piden, y de cuales cuelga
func _pinta_grupo(l: Control, r: Script, cual: String, g: Dictionary) -> void:
	var t := _t()
	var de: float = _x(r, g["columnas"][0] + 0.001)
	var a: float = _x(r, g["columnas"][-1] + 1.0)
	var primera := 99
	for id: String in r.TALENTOS:
		if Ramas.grupo(id) == cual:
			primera = mini(primera, r.TALENTOS[id]["sitio"].y)
	if g["nombre"] != "":
		var activa: Color = g["activa"]
		var n := "%d/%d" % [t.gastados(r, cual), Ramas.caben(r, cual)]
		var ancho := _ancho(g["nombre"], 24) + 8.0 + _ancho(n, 20)
		var y := _y(r, primera) - (6.0 if primera == 0 else 8.0)
		var pide: Dictionary = g.get("pide", {})
		if not pide.is_empty():      # cuelga de las otras: de cada una le llega un trazo, encendido cuando ya tiene los puntos
			var falta := false
			for otro: String in pide:
				var suyo: Dictionary = Ramas.grupos(r)[otro]
				var hay := t.gastados(r, otro) >= int(pide[otro])
				falta = falta or not hay
				var izquierda: bool = suyo["columnas"][0] < g["columnas"][0]
				var sale := Vector2(_x(r, suyo["columnas"][-1] + 0.5) + RADIO if izquierda else _x(r, suyo["columnas"][0] + 0.5) - RADIO, _y(r, primera - 0.5))
				var llega := Vector2((de + a) * 0.5 + (-ancho * 0.5 - 4.0 if izquierda else ancho * 0.5 + 4.0), y - 9.0)
				var col: Color = suyo["activa"] if hay or t.libre else CERRADO_BORDE
				l.draw_line(sale, Vector2(sale.x + (llega.x - sale.x) * 0.35, llega.y), col, 5.0, true)
				l.draw_line(Vector2(sale.x + (llega.x - sale.x) * 0.35, llega.y), llega, col, 5.0, true)
			if falta and not t.libre:
				var alto := _y(r, 1.0) - _y(r, 0.0)
				for i in 2:
					var que: String = ["Se abre con %d puntos" % pide.values()[0], "en cada una de las otras"][i]
					_pon(l, Vector2((de + a) * 0.5 - _ancho(que, 20) * 0.5, _y(r, primera - 1.0) - alto * 0.32 + 25.0 * i), que, 20, Color(CREMA, 0.85))
		_pon(l, Vector2((de + a - ancho) * 0.5, y), g["nombre"], 24, activa)
		_pon(l, Vector2((de + a - ancho) * 0.5 + ancho - _ancho(n, 20), y), n, 20, Color(CREMA, 0.75))
	if t.libre:
		return
	for i in range(maxi(1, primera), Ramas.FILAS.size()):
		var hacen: int = g["filas"][i]
		if t.gastados(r, cual) < hacen:
			var y := _y(r, i)
			l.draw_line(Vector2(de + 4.0 if g["nombre"] != "" else caja_arbol().position.x, y), Vector2(a - 4.0 if g["nombre"] != "" else a, y), Color(CREMA, 0.16), 2.0)
			_ficha_puntos(l, Vector2(caja_arbol().position.x + 14.0 if g["columnas"][0] == 0 else de - SEPARA * 0.5, _y(r, i + 0.5)), str(hacen))


func _pinta_talento(l: Control, r: Script, id: String) -> void:
	var t := _t()
	var f: Dictionary = r.TALENTOS[id]
	var color := Ramas.color(id)
	var activa := Ramas.activa(id)
	var c := centro(id)
	var n := t.rango(id)
	var tope := Ramas.rangos(id)
	var puede := t.pega(id) == ""
	var otro: String = f.get("cierra", "")
	if id == _elegido:
		l.draw_circle(c, RADIO + 10.0, Color(activa, 0.35))
	if f.get("cumbre", false):      # las cumbres llevan un aro de picos
		for i in 12:
			var d := Vector2.from_angle(TAU * i / 12.0)
			l.draw_line(c + d * (RADIO + 1.0), c + d * (RADIO + 7.5), activa if n > 0 else CERRADO_BORDE, 5.0, true)
	l.draw_circle(c, RADIO, color.lightened(0.10) if n > 0 else (HUECO.lightened(0.10) if puede else CERRADO))
	l.draw_arc(c, RADIO, 0.0, TAU, 48, LIMA if puede else (CERRADO_BORDE if n == 0 else activa), 6.0 if puede else (3.0 if n == 0 else 5.0), true)
	IconosTalentos.pinta(l, f["icono"], c, RADIO * 0.62, CREMA if n > 0 or puede else CERRADO_ICONO)
	if otro != "" and t.tiene(otro) and not t.libre:      # se eligio el otro camino
		l.draw_line(c + Vector2(-RADIO, -RADIO) * 0.62, c + Vector2(RADIO, RADIO) * 0.62, ROJO, 6.0, true)
	if tope > 1:
		var que := "%d/%d" % [n, tope]
		var w := _ancho(que, 22) + 14.0
		var q := Rect2(c + Vector2(RADIO * 0.72 - w * 0.5, RADIO * 0.50), Vector2(w, 27.0))
		_pastilla(l, q, TINTA, activa if n > 0 else (LIMA if puede else CERRADO_BORDE), 13, 3)
		_pon(l, q.position + Vector2(7.0, 21.0), que, 22, CREMA if n > 0 or puede else CERRADO_ICONO)


func _pinta_ficha(l: Control) -> void:
	if _elegido.begins_with(DEL_CUERPO):
		_pinta_ficha_cuerpo(l, StringName(_elegido.trim_prefix(DEL_CUERPO)))
		return
	if not Ramas.existe(_elegido):
		return
	var r := Ramas.de(_elegido)
	var f: Dictionary = r.TALENTOS[_elegido]
	var t := _t()
	var q := caja_ficha()
	var alta := _alta()
	var rangos := Ramas.rangos(_elegido)
	var pega := t.pega(_elegido)
	var b := caja_aprende()
	var avisa := pega != "" and t.rango(_elegido) < rangos
	_pastilla(l, q, Color(TINTA, 0.85), Ramas.color(_elegido).lightened(0.2), 18, 3)
	var x := q.position.x + 18.0
	var ancho := q.size.x - 36.0
	var y := q.position.y + 40.0
	var sitio := (caja_quita().position.x if t.libre else b.position.x) - x - 12.0 if alta else ancho
	var talla := 32
	while talla > 22 and _ancho(f["nombre"], talla) > sitio:
		talla -= 1
	_pon(l, Vector2(x, y), f["nombre"], talla, Ramas.activa(_elegido))
	_pon(l, Vector2(x, y + 30.0), "Rango %d de %d" % [t.rango(_elegido), rangos] if rangos > 1 else ("Aprendido" if t.tiene(_elegido) else ("Cumbre de la rama" if f.get("cumbre", false) else "Cuesta un punto")), 22, Color(CREMA, 0.75))
	y += 70.0
	# por que no se puede: en vertical, antes del texto; en horizontal, encima del boton
	if avisa and alta:
		y = _lineas(l, pega, Vector2(x, y), ancho, ROJO.lightened(0.25), 2)
	elif avisa:
		_lineas(l, pega, Vector2(x, b.position.y - 42.0), ancho, ROJO.lightened(0.25), 2)
	y = _lineas(l, texto(r, _elegido), Vector2(x, y), ancho, CREMA, 9) + 4.0
	# los numeros: los que quepan, y la puntuacion siempre
	var fin := q.end.y - 12.0 if alta else b.position.y - (78.0 if avisa else 16.0)
	var cambian := cambios(_elegido)
	var caben := maxi(1, floori((fin - y) / 27.0) + 1)
	if cambian.size() > caben:
		cambian = cambian.slice(0, caben - 1) + [cambian[-1]]
	for c: Array in cambian:
		var que := "%s: " % c[0]
		_pon(l, Vector2(x, y), que, 22, Color(CREMA, 0.75))
		_pon(l, Vector2(x + _ancho(que, 22), y), "%s → %s" % [c[1], c[2]] if c[1] != "" else str(c[2]), 22, LIMA)
		y += 27.0
	_boton(l, b, LIMA if pega == "" else HUECO, "Aprender" if pega == "" else ("Entero" if t.rango(_elegido) >= rangos else "Bloqueado"), TINTA if pega == "" else APAGADO)
	if t.libre:
		_boton(l, caja_quita(), HUECO, "Quitar", CREMA if t.tiene(_elegido) else APAGADO)


## Texto de 22 partido en lineas. Devuelve donde iria la siguiente
func _lineas(l: Control, que: String, p: Vector2, ancho: float, color: Color, tope: int) -> float:
	var lineas: Array[String] = [""]
	for palabra in que.split(" "):
		var con: String = palabra if lineas[-1] == "" else lineas[-1] + " " + palabra
		if _ancho(con, 22) > ancho and lineas[-1] != "":
			lineas.append(palabra)
		else:
			lineas[-1] = con
	for i in mini(tope, lineas.size()):
		_pon(l, p + Vector2(0.0, 27.0 * i), lineas[i], 22, color)
	return p.y + 27.0 * mini(tope, lineas.size())


func _pon(l: Control, p: Vector2, que: String, talla: int, color: Color) -> void:
	l.draw_string(_letra, p, que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, color)


func _boton(l: Control, q: Rect2, fondo: Color, que: String, letra := CREMA, borde := TINTA) -> void:
	_pastilla(l, q, fondo, borde, 20, 4)
	if que != "":
		_pon(l, Vector2(q.get_center().x - _ancho(que, 26) * 0.5, q.get_center().y + 9.0), que, 26, letra)


func _pastilla(l: Control, q: Rect2, fondo: Color, borde: Color, radio: int, grueso: int) -> void:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(radio)
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grueso)
	l.draw_style_box(s, q)


func _ficha_puntos(l: Control, c: Vector2, que: String) -> void:
	l.draw_circle(c, 15.0, TINTA)
	l.draw_arc(c, 15.0, 0.0, TAU, 24, CERRADO_BORDE, 2.0, true)
	_pon(l, c + Vector2(-_ancho(que, 22) * 0.5, 7.5), que, 22, Color(CREMA, 0.90))


func _ancho(que: String, talla: int) -> float:
	return _letra.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, talla).x
