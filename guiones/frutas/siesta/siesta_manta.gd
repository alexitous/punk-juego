class_name SiestaManta
extends Node3D
## La manta de cuadros puesta encima de alguien sentado. Cada golpe la baja un escalon (cabeza, cuello, cintura) y el tercero la tira al suelo.
## Respira con el que duerme debajo. Es un nodo del personaje y devuelve sus estados pase lo que pase.

const GOLPES := 3
const ENCAJA := 0.6
const CURA := 5.0              ## vida por segundo
const TIRADA := 1.3            ## segundos que se queda en el suelo
const PONE := 0.20

signal caida

var quien: Jugador
var golpes := 0
var _t := 0.0
var _salta := 0.0              ## 1 al recibir un golpe
var _segundo := 0.0
var _encaja := 1.0
var _quitada := false
var _fin := -1.0
var _malla: MeshInstance3D
var _zetas: SiestaZetas


static func pon(quien_: Jugador) -> SiestaManta:
	var m := SiestaManta.new()
	m.quien = quien_
	m._encaja = quien_.encaja
	quien_.encaja = ENCAJA
	m.top_level = true
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m._malla = SiestaMalla.nodo(SiestaPiezas.manta(0), 0.0056)
	m.add_child(m._malla)
	quien_.add_child(m)
	quien_.golpeado.connect(m._al_golpe)
	quien_.fruta_cambiada.connect(m.quita)
	m._zetas = SiestaZetas.crea(quien_.get_parent(), quien_.global_position + Vector3.UP * 1.3, 1.25)
	m._coloca()
	return m


func puesta() -> bool:
	return not _quitada


func _al_golpe(_cantidad: float, _direccion: Vector3) -> void:
	if _quitada:
		return
	golpes += 1
	_salta = 1.0
	_malla.mesh = SiestaPiezas.manta(mini(golpes, GOLPES))
	if golpes >= GOLPES:
		quita()
		caida.emit()


func _physics_process(dt: float) -> void:
	_t += dt
	if _quitada:
		_fin += dt
		if _fin >= TIRADA:
			queue_free()
		return
	if not quien.en_pie():
		quita()
		return
	var antes := quien.vida
	quien.cura(CURA * dt)
	_segundo += dt
	if _segundo >= 1.0:
		_segundo -= 1.0
		if quien.vida > antes and quien.marcador:
			quien.marcador.texto(quien.global_position + Vector3.UP * 1.75, "+%d" % roundi(CURA), Color(0.22, 0.52, 0.14))


## Se la quitan o se la quita: cae al suelo y ahi se queda un momento
func quita() -> void:
	if _quitada:
		return
	_quitada = true
	_fin = 0.0
	_salta = 1.0
	_malla.mesh = SiestaPiezas.manta(3)
	_devuelve()
	if is_instance_valid(_zetas):
		_zetas.sale = false


func _devuelve() -> void:
	if is_instance_valid(quien) and quien.encaja == ENCAJA:
		quien.encaja = _encaja


func _exit_tree() -> void:
	if not _quitada:
		_quitada = true
		_devuelve()
	if is_instance_valid(_zetas):
		_zetas.sale = false


func _coloca() -> void:
	if not _quitada:
		global_position = quien.get_global_transform_interpolated().origin
		global_basis = Basis(Vector3.UP, quien.rumbo)
	var sale := smoothstep(0.0, 1.0, _t / PONE)
	# ronca: se hincha despacio y se desinfla de golpe
	var f := fmod(_t, 1.6) / 1.6
	var ronca := (smoothstep(0.0, 0.62, f) - smoothstep(0.66, 0.92, f)) * 0.055
	var bote := sin(_salta * PI) * 0.24
	var k := Vector3(1.0 + ronca - bote * 0.5, 1.0 + ronca * 1.3 + bote, 1.0 + ronca - bote * 0.5)
	if _quitada:
		k = Vector3(1.0 + bote * 0.3, 1.0 + bote * 3.0, 1.0 + bote * 0.3) * (1.0 - smoothstep(TIRADA - 0.28, TIRADA, _fin))
	_malla.scale = (k * Vector3(1.0, sale + 0.25 * sin(sale * PI), 1.0)).max(Vector3.ONE * 0.001)
	if is_instance_valid(_zetas):
		_zetas.donde = global_position + Vector3.UP * (1.36 * k.y)


func _process(dt: float) -> void:
	_salta = maxf(0.0, _salta - dt / 0.26)
	if is_instance_valid(quien) and quien.is_inside_tree():
		_coloca()
