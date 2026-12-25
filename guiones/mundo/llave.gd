class_name Llave
extends Control
## Lo que se consigue en una isla y hace falta para cruzar a otro mar (CartaDatos.PASOS, `llaves`). En la ficha de la isla va donde se pone uno para ello, con su
## nombre: `carta`, la de mareas de Luna Nacar; `quilla`, la que ponen al barco en Quilla Vieja; `cadena`, la que baja en Fuerte Cerrojo; `cobre`, la rama que se corta en
## Luna Cobre; `forro`, el que le ponen con ella al casco en Yunque; `aldaba`, la que se llama en Fuerte Aldaba; `marcha`, la del cabrestante de La Sirga, por el que se vuelve de Tizon.
## `remo` no abre ningun paso: es el que se deja clavado en Vispera antes de bajar. Si alguien la guarda (`dueno`), antes hay que tumbarlo; si hace
## falta traer algo de otra isla (`pide`), se dice. Lo que se mueve al hacerlo (`<nombre>_mira`: donde) se ve en un Plano; si es de la isla, lo mueve su vivo.gd. Una vez por
## partida (Progreso.llaves); la carta se puede volver a leer. Despues se abre la carta de navegar por el paso que toca, con lo que falta.

const CERCA := 2.8             ## metros a los que sale el boton
## nombre en la ficha -> lo que pone el boton, lo que se dice, si se puede repetir (`otra`), lo que se le pide a vivo.gd, con true si ya esta hecho (`vivo`), y la isla de la que
## hay que traer algo antes (`pide`), con lo que se dice si falta (`falta`). `sin_carta`: al acabar no se abre la carta de navegar
const QUE := {
	"carta": {"boton": "Leer", "titulo": "¡La carta de mareas!", "dice": "Explica cómo cruzar La Bisagra", "otra": true},
	"quilla": {"boton": "Poner quilla", "titulo": "¡Tu barco ya tiene quilla!", "dice": "La corriente ya no lo devuelve"},
	"cadena": {"boton": "Bajar cadena", "titulo": "¡La cadena está bajada!", "dice": "Ya no cierra La Bisagra", "vivo": "baja"},
	"cobre": {"boton": "Cortar cobre", "titulo": "¡Cobre de luna!", "dice": "La herrera de Yunque te forra el casco", "vivo": "saca"},
	"forro": {"boton": "Forrar el casco", "titulo": "¡Tu barco va forrado de cobre!", "dice": "El agua de Tizón ya no lo quema",
		"pide": "luna_cobre", "falta": ["Falta el cobre", "Se corta en la mina de"]},
	"aldaba": {"boton": "Llamar", "titulo": "¡Tres aldabonazos!", "dice": "Ya te abren El Tragadero", "vivo": "llama"},
	"marcha": {"boton": "Poner en marcha", "titulo": "¡Los cables andan!", "dice": "Ya se puede volver de Tizón", "vivo": "marcha"},
	"remo": {"boton": "Clavar tu remo", "titulo": "¡Tu remo se queda aquí!", "dice": "Para cuando vuelvas", "vivo": "clava", "sin_carta": true},
}
const SIN_PASO := ["vispera"]  ## donde se consigue algo que no hace falta para cruzar
const PLANO := {"quilla": PoneQuilla.DURA, "cadena": 5.0, "cobre": 4.0, "forro": PoneForro.DURA, "aldaba": 5.0, "marcha": 6.0, "remo": 4.0}      ## segundos que se mira
## metros en horizontal y de alto desde los que se mira. En vertical se aleja lo que haga falta para que quepa ANCHO
const DESDE := {"quilla": Vector2(7.5, 3.6), "cadena": Vector2(21.0, 9.0), "cobre": Vector2(9.0, 1.2), "forro": Vector2(7.2, 3.5), "aldaba": Vector2(25.0, 5.0),
	"marcha": Vector2(24.0, 10.0), "remo": Vector2(8.0, 2.2)}
const ANCHO := {"quilla": 9.0, "cadena": 16.0, "cobre": 7.0, "forro": 9.0, "aldaba": 26.0, "marcha": 24.0, "remo": 8.0}      ## los que tienen que caber de lado a lado
const SOBRE := {"quilla": 1.5, "forro": 0.4}      ## metros por encima de ese sitio a los que se mira: con la quilla, el barco sube
const DEL_MAR := ["quilla", "cadena"]      ## lo que se mira desde el agua. Lo demas, desde donde se pone uno
const ESPERA := 2.6            ## segundos que se lee el premio antes de que se abra la carta

var juego: Node3D              ## principal.gd

var _boton := BotonSitio.new()
var _isla := ""
var _es := ""                  ## cual es
var _abre := 0.0
var _mirado := false           ## ya se sabe si estaba hecho: la partida se lee despues de poner la isla
var _plano: Plano


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boton.color = Color(0.36, 0.30, 0.62)
	_boton.icono = _pinta
	_boton.pulsado.connect(consigue)
	add_child(_boton)


## Se ha puesto esa isla
func pon_isla(id: String) -> void:
	_isla = id
	_es = ""
	_abre = 0.0
	_mirado = false
	for que: String in QUE:
		if Islas.ficha(id).has(que):
			_es = que
			_boton.dice = QUE[que]["boton"]


## El paso para el que sirve lo de esa isla
static func paso_de(isla: String) -> String:
	for p: Dictionary in CartaDatos.PASOS:
		if isla in p["llaves"]:
			return p["id"]
	return ""


func tiene() -> bool:
	return juego.jugador.progreso != null and juego.jugador.progreso.llaves.has(_isla)


## Quien la guarda sigue en pie, o no ha caido nunca
func guardada() -> bool:
	var d: Duelo = juego.duelo
	return d != null and (d.fase == Duelo.Fase.PELEA or not juego.jugador.progreso.duenos.has(_isla))


func _process(dt: float) -> void:
	var hay: bool = _es != "" and juego.escenario != null and juego.jugador.progreso != null and not juego.viaje.ocupado and juego.viaje.mar == null
	if hay and not _mirado:
		_mirado = true
		_mueve(tiene())
	if _abre > 0.0:
		_abre -= dt
		if _abre <= 0.0 and hay and juego.jugador.en_pie():
			_a_la_carta()
	if not hay or tiene() and not QUE[_es].get("otra", false) or guardada():
		_boton.toca = false
		return
	var j: Jugador = juego.jugador
	var d: Vector3 = j.global_position - Vector3(Islas.ficha(_isla)[_es])
	_boton.toca = juego.listo and _abre <= 0.0 and Vector2(d.x, d.z).length() < CERCA and j.en_pie() and not j.preso and not juego.minimapa.abierto


func consigue() -> void:
	if _es == "" or guardada() or _abre > 0.0 or juego.viaje.ocupado:
		return
	if tiene():
		if QUE[_es].get("otra", false):
			_a_la_carta()
	elif falta_traer():
		var falta: Array = QUE[_es]["falta"]
		Sonido.toca("no")
		juego.jugador.progreso.avisa.emit([falta[0], falta[1], CartaDatos.ISLAS[QUE[_es]["pide"]]["nombre"]])
	elif Islas.ficha(_isla).has(_es + "_mira"):
		_boton.toca = false
		var mira: Vector3 = Islas.ficha(_isla)[_es + "_mira"]
		var a := mira + Vector3.UP * float(SOBRE.get(_es, 0.0))
		var ojo := a + _por_donde(mira) * float(DESDE[_es].x) + Vector3.UP * float(DESDE[_es].y)
		_plano = Plano.pon(juego, a, ojo, PLANO[_es], ANCHO[_es])
		_plano.acaba.connect(_ya_es_suya)
		if _es == "quilla":
			PoneQuilla.pon(juego, mira)
		elif _es == "forro":
			PoneForro.pon(juego, mira, _proa(mira), ojo)
		_mueve(true)
	else:
		_mueve(true)
		_ya_es_suya()


## Aun no se ha traido de otra isla lo que hace falta
func falta_traer() -> bool:
	return QUE[_es].has("pide") and not juego.jugador.progreso.llaves.has(QUE[_es]["pide"])


## Hacia donde mira la proa del barco en su dique, como la del bote amarrado: lo que diga la ficha (`forro_proa`) o, si no, de donde se pone uno para alla
func _proa(mira: Vector3) -> float:
	var va: Vector3 = mira - Vector3(Islas.ficha(_isla)[_es])
	return Islas.ficha(_isla).get(_es + "_proa", atan2(-va.x, -va.z))


## Desde que lado se mira, en horizontal: la quilla y la cadena, desde el mar; el barco en su dique, de costado; lo demas, de frente y algo ladeado, que quien juega no lo tape
func _por_donde(mira: Vector3) -> Vector3:
	if _es in DEL_MAR:
		return Islas.al_mar(_isla).rotated(Vector3.UP, -0.5)
	var d: Vector3 = Vector3(Islas.ficha(_isla)[_es]) - mira
	d.y = 0.0
	if _es == "forro":
		var costado := Basis(Vector3.UP, _proa(mira)).x
		return (costado * (1.0 if costado.dot(d) >= 0.0 else -1.0)).rotated(Vector3.UP, 0.25)
	return (d.normalized() if d.length() > 0.5 else Islas.al_mar(_isla)).rotated(Vector3.UP, 0.35)


func _ya_es_suya() -> void:
	if juego.jugador.progreso.consigue(_isla, QUE[_es]["titulo"], QUE[_es]["dice"]):
		Sonido.toca("llave")
		_abre = 0.0 if QUE[_es].get("sin_carta", false) else ESPERA


func _mueve(si: bool) -> void:
	var vivo: Node = juego.get_node_or_null("Vivo")
	if vivo != null and QUE[_es].has("vivo") and vivo.has_method(QUE[_es]["vivo"]):
		vivo.call(QUE[_es]["vivo"], si)


func _a_la_carta() -> void:
	juego.viaje.abre_carta()
	if juego.viaje.carta != null and juego.viaje.carta.abierta and paso_de(_isla) != "":
		juego.viaje.carta.ensena(paso_de(_isla))


func _pinta(l: CanvasItem, c: Vector2) -> void:
	match _es:
		"quilla":      # un casco de perfil con la quilla debajo, mas oscura
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-21, -10), c + Vector2(22, -14), c + Vector2(12, 7), c + Vector2(-14, 7)]), BotonSitio.CREMA)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 9), c + Vector2(9, 9), c + Vector2(4, 19), c + Vector2(-9, 19)]), Color(0.93, 0.58, 0.20))
		"cadena":      # tres eslabones que bajan
			for k in 3:
				var o := c + Vector2(-11.0 + 11.0 * k, -11.0 + 11.0 * k)
				l.draw_arc(o, 8.5, 0.0, TAU, 20, BotonSitio.CREMA if k % 2 == 0 else Color(0.72, 0.78, 0.86), 5.0, true)
		"cobre":       # una rama de metal, cortada
			for r: Array in [[Vector2(-3, 20), Vector2(0, -4), 8.0], [Vector2(0, -2), Vector2(-15, -17), 6.0], [Vector2(-1, 5), Vector2(15, -9), 6.0], [Vector2(8, -2), Vector2(10, -19), 4.5]]:
				l.draw_line(c + r[0], c + r[1], Color(0.95, 0.60, 0.36), r[2], true)
				l.draw_circle(c + r[1], float(r[2]) * 0.62, Color(1.0, 0.80, 0.55))
		"forro":       # un casco con sus planchas y sus clavos
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-22, -14), c + Vector2(23, -18), c + Vector2(19, -7), c + Vector2(-20, -4)]), BotonSitio.CREMA)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -2), c + Vector2(18, -5), c + Vector2(9, 15), c + Vector2(-14, 15)]), Color(0.95, 0.58, 0.36))
			for k in 6:
				l.draw_circle(c + Vector2(-14.0 + 5.4 * k, 2.0 - 0.4 * k), 1.7, Color(0.45, 0.20, 0.12))
		"aldaba":      # una mano de bronce con su bola
			l.draw_arc(c + Vector2(0, -2), 13.0, PI * 0.12, PI * 0.88, 16, Color(0.93, 0.74, 0.36), 6.0, true)
			l.draw_circle(c + Vector2(0, -14), 6.5, Color(0.78, 0.58, 0.28))
			l.draw_circle(c + Vector2(0, 13), 8.0, Color(1.0, 0.86, 0.50))
		"marcha":      # un cabrestante desde arriba, con sus barras
			for k in 6:
				l.draw_line(c, c + Vector2.from_angle(PI / 6.0 + TAU * k / 6.0) * 21.0, Color(0.93, 0.70, 0.36), 5.0, true)
			l.draw_circle(c, 11.5, BotonSitio.CREMA)
			l.draw_arc(c, 6.0, 0.0, TAU, 20, Color(0.62, 0.36, 0.18), 3.0, true)
		"remo":        # un remo clavado de pie, con su trapo
			l.draw_line(c + Vector2(-7, 21), c + Vector2(-7, -8), BotonSitio.CREMA, 4.5, true)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -22), c + Vector2(-2, -22), c + Vector2(-4, -6), c + Vector2(-10, -6)]), BotonSitio.CREMA)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -4), c + Vector2(17, -8), c + Vector2(12, 1), c + Vector2(18, 10), c + Vector2(-5, 8)]), Color(0.98, 0.50, 0.34))
		_:             # un pliego con sus olas
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -15), c + Vector2(20, -19), c + Vector2(20, 15), c + Vector2(-20, 19)]), BotonSitio.CREMA)
			for k in 2:
				var p := PackedVector2Array()
				for i in 13:
					p.append(c + Vector2(-15.0 + 2.5 * i, -5.0 + 11.0 * k + 3.0 * sin(i * 1.05)))
				l.draw_polyline(p, Color(0.25, 0.45, 0.70), 3.0, true)


## Lo leen las pruebas del navegador
func estado() -> Dictionary:
	if _es == "" or size.x <= 0.0:
		return {}
	var c := _boton.caja().get_center() / size
	return {"es": _es, "tiene": tiene(), "boton": [snappedf(c.x, 0.0001), snappedf(c.y, 0.0001)] if _boton.visible else []}
