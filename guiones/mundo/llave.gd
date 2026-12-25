class_name Llave
extends Control
## Lo que se consigue en una isla y hace falta para cruzar a otro mar (CartaDatos.PASOS, `llaves`). En la ficha de la isla va donde se pone uno para ello, con su
## nombre: `carta`, la de mareas de Luna Nacar. Si alguien la guarda (`dueno`), antes hay que tumbarlo. Una vez por partida (Progreso.llaves); la carta se puede volver
## a leer. Al conseguirlo se abre la carta de navegar por el paso que toca, con lo que falta.

const CERCA := 2.8             ## metros a los que sale el boton
const QUE := {      ## nombre en la ficha -> lo que pone el boton, lo que se dice y si se puede repetir
	"carta": {"boton": "Leer", "titulo": "¡La carta de mareas!", "dice": "Explica cómo cruzar La Bisagra", "otra": true},
}
const ESPERA := 2.6            ## segundos que se lee el premio antes de que se abra la carta

var juego: Node3D              ## principal.gd

var _boton := BotonSitio.new()
var _isla := ""
var _es := ""                  ## cual es
var _abre := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boton.color = Color(0.36, 0.30, 0.62)
	_boton.icono = _pinta_carta
	_boton.pulsado.connect(consigue)
	add_child(_boton)


## Se ha puesto esa isla
func pon_isla(id: String) -> void:
	_isla = id
	_es = ""
	_abre = 0.0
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
	if _es == "" or guardada() or _abre > 0.0:
		return
	if juego.jugador.progreso.consigue(_isla, QUE[_es]["titulo"], QUE[_es]["dice"]):
		_abre = ESPERA
	else:
		_a_la_carta()


func _a_la_carta() -> void:
	juego.viaje.abre_carta()
	if juego.viaje.carta != null and juego.viaje.carta.abierta and paso_de(_isla) != "":
		juego.viaje.carta.ensena(paso_de(_isla))


## Un pliego con sus olas y una flecha
func _pinta_carta(l: CanvasItem, c: Vector2) -> void:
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
