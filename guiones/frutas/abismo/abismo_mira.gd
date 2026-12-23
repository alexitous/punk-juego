class_name AbismoMira
extends RefCounted
## Aparta la camara de la pantalla mientras dura un efecto que ya no tiene ocupado a quien lo lanzo. El efecto lo pide en cada paso y lo quita al acabar.
## Lleva la cuenta de lo que piden todos y de lo que hayan puesto las demas habilidades: gana el que mas necesita y al final queda como estaba.

const LADEA := 0.85             ## metros a un lado, para que el personaje no tape lo que pasa delante de el
const LADEA_VERTICAL := 1.5     ## con la pantalla en vertical la camara solo aplica la tercera parte

static var _piden := {}         ## efecto -> metros que se aparta
static var _puesto := 0.0       ## lo que ha puesto esta clase...
static var _base := 0.0         ## ...y lo que habia debajo
static var _lado := 0.0


## La camara de quien juega, si es el; null si es un bot
static func de(quien: Variant) -> CamaraTercera:
	if not is_instance_valid(quien) or not quien is Jugador or quien is Bot or not quien.is_inside_tree():
		return null
	return (quien as Jugador).camara


static func pon(efecto: Object, c: CamaraTercera, aleja: float, lado := INF) -> void:
	if c == null:
		return
	_piden[efecto.get_instance_id()] = aleja
	_aplica(c)
	if is_inf(lado):
		var v := c.get_viewport().get_visible_rect().size
		lado = LADEA if v.x >= v.y else LADEA_VERTICAL
	if absf(c.lado) < 0.001 or c.lado == _lado:   # si lo ha movido otra habilidad, manda ella
		_lado = lado
		c.lado = lado


static func quita(efecto: Object, c: CamaraTercera) -> void:
	if not _piden.erase(efecto.get_instance_id()) or c == null:
		return
	_aplica(c)
	if _piden.is_empty():
		if c.lado == _lado:
			c.lado = 0.0
		_lado = 0.0


static func _aplica(c: CamaraTercera) -> void:
	if not is_equal_approx(c.aleja, _puesto):
		_base = c.aleja
	_puesto = _base
	for a: float in _piden.values():
		_puesto = maxf(_puesto, a)
	c.aleja = _puesto
	if _piden.is_empty():
		_base = 0.0
		_puesto = 0.0
