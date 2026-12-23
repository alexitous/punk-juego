class_name HilvanEnMano
extends Node3D
## La aguja empunada: la pieza que cuelga de la mano derecha, el cabo de hilo que arrastra por el ojo y el brazo que la lleva.
## Vive por su cuenta: si la tecnica deja de renovarla (cambio de fruta) o le quitan la mano, se guarda sola.

const HUESO := "hand_r"
const SIN_NADIE := 0.3
const CABO := 1.5              ## metros de hilo que arrastra

var quien: Jugador
var aguja: MeshInstance3D
var brazo: HilvanBrazo
var hilo: HilvanHilo
var _queda := SIN_NADIE
var _fin := -1.0


static func saca(j: Jugador) -> HilvanEnMano:
	var m := HilvanEnMano.new()
	m.quien = j
	j.get_parent().add_child(m)
	return m


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	aguja = HilvanPiezas.pieza(HilvanPiezas.aguja())
	quien.transforma.pon(HUESO, aguja, false)
	HilvanPiezas.viste(aguja)
	brazo = HilvanBrazo.pon(quien)
	hilo = HilvanHilo.nuevo(self, 0.036)
	quien.transforma.modification_processed.connect(_coloca)


func _exit_tree() -> void:
	if is_instance_valid(quien) and quien.transforma.modification_processed.is_connected(_coloca):
		quien.transforma.modification_processed.disconnect(_coloca)
	if is_instance_valid(brazo):
		brazo.meta = 0.0


func renueva() -> void:
	_queda = SIN_NADIE


func puesta() -> bool:
	return _fin < 0.0 and is_instance_valid(aguja) and quien.transforma.arma(HUESO) == aguja


## Un punto de la aguja, a tantos metros del agarre, donde se ha dibujado
func en(metros: float) -> Vector3:
	if not is_instance_valid(aguja) or not aguja.is_inside_tree():
		return quien.pecho()
	return quien.transforma.get_skeleton().get_global_transform_interpolated() * (aguja.transform * Vector3(0.0, metros, 0.0))


func guarda() -> void:
	if _fin >= 0.0:
		return
	_fin = 0.0
	if is_instance_valid(brazo):
		brazo.meta = 0.0
	if is_instance_valid(aguja):
		quien.transforma.quita(HUESO, aguja)


## Justo despues de que el esqueleto coloque la aguja: el hilo sale de donde se dibuja el ojo
func _coloca() -> void:
	if is_instance_valid(aguja) and aguja.is_inside_tree():
		hilo.arrastra(en(HilvanPiezas.OJO), CABO, get_process_delta_time(), quien.global_position.y)


func _process(dt: float) -> void:
	if _fin >= 0.0:
		_fin += dt
		hilo.gasta = _fin / 0.25
		if _fin >= 0.3:
			queue_free()
		return
	_queda -= dt
	if _queda < 0.0 or not puesta():
		guarda()
