class_name Tablon
extends Control
## El tablon de encargos de una base. La tabla ya esta en la malla de la isla; aqui van la llamada que flota encima mientras queden papeles sin coger, y el boton que
## sale al acercarse. Su sitio va en la ficha: Islas.HECHAS[...]["tablon"], donde esta clavada, y ["tablon_ante"], donde se pone uno para leerla.

const CERCA := 3.6             ## metros a los que sale el boton
const ALTURA := 3.25

var juego: Node3D              ## principal.gd
var pantalla := PantallaEncargos.new()

var _boton := BotonSitio.new()
var _llama: MeshInstance3D     ## la llamada
var _isla := ""
var _reloj := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boton.color = Color(0.52, 0.33, 0.18)
	_boton.dice = "Encargos"
	_boton.icono = _pinta_papel
	_boton.pulsado.connect(func() -> void: pantalla.abre())
	add_child(_boton)
	add_child(pantalla)


func _sin_coger() -> int:
	return Encargos.PAPELES - juego.jugador.progreso.encargos.cogidos().size()


## Se ha puesto esa isla
func pon_isla(id: String) -> void:
	_isla = id if Islas.ficha(id).has("tablon") else ""
	_llama = null
	if _isla == "":
		return
	_llama = llamada()
	_llama.position = Vector3(Islas.ficha(id)["tablon"]) + Vector3.UP * ALTURA
	_llama.scale = Vector3.ONE * 1.35
	juego.add_child(_llama)      # se va con la isla


## La admiracion de laton que flota sobre quien tiene algo que decir: el tablon y los vecinos (Gente)
static func llamada() -> MeshInstance3D:
	var f := Forjado.new()
	f.torno("laton", PackedVector2Array([Vector2(0.0, 0.16), Vector2(0.055, 0.17), Vector2(0.11, 0.56), Vector2(0.10, 0.62), Vector2(0.0, 0.64)]), Transform3D.IDENTITY)
	f.torno("laton", PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.06, -0.06), Vector2(0.085, 0.0), Vector2(0.06, 0.06), Vector2(0.0, 0.08)]), Transform3D.IDENTITY)
	var m := Armeria._nodo(Armeria._una(f), Armeria.pintura())
	m.name = "Llamada"
	return m


func _process(dt: float) -> void:
	var hay: bool = _isla != "" and juego.escenario != null and juego.jugador.progreso != null and not juego.viaje.ocupado and juego.viaje.mar == null
	if not hay:
		_boton.toca = false
		return
	var j: Jugador = juego.jugador
	var quedan := _sin_coger()
	if is_instance_valid(_llama):
		_reloj += dt
		_llama.visible = quedan > 0
		_llama.position.y = ALTURA + 0.10 * sin(_reloj * 2.6)
		_llama.rotation.y = _reloj * 1.4
	var d: Vector3 = j.global_position - Vector3(Islas.ficha(_isla)["tablon_ante"])
	_boton.toca = juego.listo and Vector2(d.x, d.z).length() < CERCA and j.en_pie() and not j.preso and not juego.minimapa.abierto and not pantalla.abierta
	_boton.chapa = quedan


func _pinta_papel(l: CanvasItem, c: Vector2) -> void:
	l.draw_set_transform(c, -0.12)
	l.draw_rect(Rect2(-16.0, -20.0, 32.0, 41.0), BotonSitio.CREMA)
	for k in 3:
		l.draw_line(Vector2(-10.0, -7.0 + 9.0 * k), Vector2(10.0 if k < 2 else 3.0, -7.0 + 9.0 * k), Color(BotonSitio.TINTA, 0.65), 3.0)
	l.draw_circle(Vector2(0.0, -17.0), 5.0, Color(0.80, 0.26, 0.22))
	l.draw_set_transform(Vector2.ZERO, 0.0)


## Lo leen las pruebas del navegador: donde se toca, en partes de la pantalla
func estado() -> Dictionary:
	var parte := func(q: Rect2) -> Array: return [snappedf(q.get_center().x / size.x, 0.0001), snappedf(q.get_center().y / size.y, 0.0001)]
	if size.x <= 0.0 or not (_boton.visible or pantalla.abierta):
		return {}
	return {"boton": parte.call(_boton.caja()), "abierto": pantalla.abierta, "coge": range(Encargos.PAPELES).map(func(i: int) -> Array: return parte.call(pantalla.caja_boton(i))), "cierra": parte.call(pantalla.caja_cierra())}
