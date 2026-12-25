class_name Faro
extends Control
## El faro de una isla (Islas: `faro`, donde se pone uno para encenderlo, y `linterna`, donde esta la luz). Al llegar a su pie sale el boton; al pulsarlo se mira un
## momento la linterna mientras se enciende (`enciende` del vivo.gd de la isla), y desde entonces la carta de navegar ensena lo que esconde cada isla
## (Progreso.esconden). Se enciende una vez por partida y asi se queda.

const CERCA := 3.4             ## metros a los que sale el boton
const PLANO := 4.4             ## segundos que se mira la linterna
const LEJOS := 19.0            ## metros a los que se mira...
const ABAJO := 5.0             ## ...lo que se queda por debajo...
const RODEA := 0.09            ## ...y radianes por segundo que se va de lado

var juego: Node3D              ## principal.gd
var mirando := false           ## con el plano puesto

var _boton := BotonSitio.new()
var _isla := ""
var _mirado := false           ## ya se sabe si estaba encendido: la partida se lee despues de poner la isla
var _ojo: Camera3D
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boton.color = Color(0.70, 0.42, 0.10)
	_boton.dice = "Encender"
	_boton.icono = _pinta_llama
	_boton.pulsado.connect(enciende)
	add_child(_boton)


## Se ha puesto esa isla
func pon_isla(id: String) -> void:
	_isla = id if Islas.ficha(id).has("faro") else ""
	_mirado = false
	juego.minimapa.faro = Vector3.INF


func encendido() -> bool:
	return _isla != "" and juego.jugador.progreso != null and juego.jugador.progreso.faros.has(_isla)


func _process(dt: float) -> void:
	if mirando:
		_mira(dt)
		return
	var hay: bool = _isla != "" and juego.escenario != null and juego.jugador.progreso != null and not juego.viaje.ocupado and juego.viaje.mar == null
	if hay and not _mirado:
		_mirado = true
		if encendido():
			_da_luz()
		else:
			juego.minimapa.faro = Islas.ficha(_isla)["faro"]
	if not hay or encendido():
		_boton.toca = false
		return
	var j: Jugador = juego.jugador
	var d: Vector3 = j.global_position - Vector3(Islas.ficha(_isla)["faro"])
	_boton.toca = juego.listo and Vector2(d.x, d.z).length() < CERCA and j.en_pie() and not j.preso and not juego.minimapa.abierto


func _da_luz() -> void:
	var vivo: Node = juego.get_node_or_null("Vivo")
	if vivo != null and vivo.has_method("enciende"):
		vivo.call("enciende", true)


## Mientras se mira no se toca nada ni lo hiere nadie
func enciende() -> void:
	if mirando or encendido() or juego.viaje.ocupado:
		return
	mirando = true
	_t = 0.0
	_boton.toca = false
	var viaje: Viaje = juego.viaje
	viaje.ocupado = true
	viaje.suelta_los_dedos()
	juego.seleccion.elige(null)
	juego.jugador.a_salvo = maxf(juego.jugador.a_salvo, PLANO + 1.0)
	viaje._mandos(false)
	juego.entrada.visible = false
	_ojo = Camera3D.new()
	_ojo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ojo.fov = juego.camara.lente.fov
	_ojo.far = juego.camara.lente.far
	_ojo.cull_mask = juego.camara.lente.cull_mask
	juego.add_child(_ojo)
	_coloca()
	_ojo.make_current()
	_da_luz()


## Desde el lado del muelle, que es hacia donde mira la linterna apagada
func _coloca() -> void:
	var luz: Vector3 = Islas.ficha(_isla).get("linterna", Islas.ficha(_isla)["faro"] + Vector3.UP * 20.0)
	var a := Islas.al_mar(_isla).rotated(Vector3.UP, -0.30 + RODEA * _t)
	_ojo.look_at_from_position(luz + a * (LEJOS - 0.9 * _t) + Vector3.DOWN * ABAJO, luz + Vector3.DOWN * 1.2)


func _mira(dt: float) -> void:
	_t += dt
	_coloca()
	if _t >= PLANO:
		_acaba()


func _acaba() -> void:
	mirando = false
	juego.camara.lente.make_current()
	_ojo.queue_free()
	_ojo = null
	juego.entrada.visible = true
	juego.viaje._mandos(true)
	juego.viaje.ocupado = false
	juego.jugador.progreso.enciende_faro(_isla)
	juego.minimapa.faro = Vector3.INF


func _pinta_llama(l: CanvasItem, c: Vector2) -> void:
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -23), c + Vector2(9, -9), c + Vector2(15, 5), c + Vector2(9, 18), c + Vector2(-9, 18), c + Vector2(-15, 5), c + Vector2(-7, -5)]), BotonSitio.CREMA)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(1, -5), c + Vector2(7, 8), c + Vector2(3, 16), c + Vector2(-5, 16), c + Vector2(-7, 7)]), Color(0.96, 0.62, 0.16))


## Lo leen las pruebas del navegador
func estado() -> Dictionary:
	if _isla == "" or size.x <= 0.0:
		return {}
	var c := _boton.caja().get_center() / size
	return {"encendido": encendido(), "mirando": mirando, "boton": [snappedf(c.x, 0.0001), snappedf(c.y, 0.0001)] if _boton.visible else []}
