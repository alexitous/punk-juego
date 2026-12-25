class_name Llave
extends Control
## Lo que se consigue en una isla y hace falta para cruzar a otro mar (CartaDatos.PASOS, `llaves`). En la ficha de la isla va donde se pone uno para ello, con su
## nombre: `carta`, la de mareas de Luna Nacar; `quilla`, la que ponen al barco en Quilla Vieja; `cadena`, la que baja en Fuerte Cerrojo. Si alguien la guarda (`dueno`),
## antes hay que tumbarlo. Lo que se mueve al hacerlo (`<nombre>_mira`: donde) se ve en un Plano; si es de la isla, lo mueve su vivo.gd. Una vez por partida
## (Progreso.llaves); la carta se puede volver a leer. Despues se abre la carta de navegar por el paso que toca, con lo que falta.

const CERCA := 2.8             ## metros a los que sale el boton
const QUE := {      ## nombre en la ficha -> lo que pone el boton, lo que se dice, si se puede repetir, y lo que se le pide a vivo.gd: con true si ya esta hecho
	"carta": {"boton": "Leer", "titulo": "¡La carta de mareas!", "dice": "Explica cómo cruzar La Bisagra", "otra": true},
	"quilla": {"boton": "Poner quilla", "titulo": "¡Tu barco ya tiene quilla!", "dice": "La corriente ya no lo devuelve"},
	"cadena": {"boton": "Bajar cadena", "titulo": "¡La cadena está bajada!", "dice": "Ya no cierra La Bisagra", "vivo": "baja"},
}
const PLANO := {"quilla": PoneQuilla.DURA, "cadena": 5.0}      ## segundos que se mira
const DESDE := {"quilla": Vector3(7.5, 3.6, 0.0), "cadena": Vector3(21.0, 9.0, 0.0)}      ## metros hacia el mar y de alto desde los que se mira...
const ANCHO := {"quilla": 9.0, "cadena": 16.0}      ## ...y los que tienen que caber de lado a lado
const SOBRE := {"quilla": 1.5}      ## metros por encima de ese sitio a los que se mira: el barco sube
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
	elif Islas.ficha(_isla).has(_es + "_mira"):
		_boton.toca = false
		var mira: Vector3 = Islas.ficha(_isla)[_es + "_mira"]
		var d: Vector3 = DESDE[_es]
		var a := mira + Vector3.UP * float(SOBRE.get(_es, 0.0))
		_plano = Plano.pon(juego, a, a + Islas.al_mar(_isla).rotated(Vector3.UP, -0.5) * d.x + Vector3.UP * d.y, PLANO[_es], ANCHO[_es])
		_plano.acaba.connect(_ya_es_suya)
		if _es == "quilla":
			PoneQuilla.pon(juego, mira)
		_mueve(true)
	else:
		_mueve(true)
		_ya_es_suya()


func _ya_es_suya() -> void:
	if juego.jugador.progreso.consigue(_isla, QUE[_es]["titulo"], QUE[_es]["dice"]):
		Sonido.toca("llave")
		_abre = ESPERA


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
