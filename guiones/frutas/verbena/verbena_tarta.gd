class_name VerbenaTarta
extends Node3D
## Tarta de tres pisos: primero en la palma de la mano, como un camarero, y luego por el aire dando tumbos hasta que se estampa.

const TARDA := 0.62              ## segundos en el aire
const RADIO := 0.42
const DANO := 8.0
const ALCANCE := 1.9             ## metros a los que salpica
const DIRECTO := 0.95            ## a quien este a menos de esto se le queda el piso de arriba de sombrero
const EMPUJE := 3.5
const SOMBRERO := 2.4
const TALLA := 1.0

var quien: Jugador
var cuerpo: VerbenaCuerpo
var apunte: Apunte               ## el aro se queda hasta que cae
var ficha: Choque.Ataque

var _t := 0.0
var _volando := -1.0             ## segundos volando; negativo, en la mano
var _de := Vector3.ZERO
var _a := Vector3.ZERO
var _arco := 1.5
var _sobra := Vector3.ZERO       ## diferencia entre donde estaba dibujada y el principio del vuelo
var _malla: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_malla = VerbenaPiezas.pieza("tarta")
	_malla.scale = Vector3.ONE * 0.01
	add_child(_malla)
	if cuerpo != null:
		cuerpo.colocado.connect(_en_la_mano)


static func muestra(padre: Node3D) -> void:
	VerbenaPiezas.muestra(padre, ["tarta", "piso"])
	Apunte.muestra(padre)


## En la palma, y se menea mas cuanto mas corre
func _en_la_mano() -> void:
	if _volando >= 0.0 or not is_instance_valid(cuerpo):
		return
	var nace := clampf(_t / 0.18, 0.0, 1.0)
	var k := nace * (1.0 + 0.4 * sin(nace * PI)) * TALLA
	var corre := clampf(quien.rapidez / 4.0, 0.0, 1.0)
	var b := Basis(Vector3.UP, _t * 0.8) if false else Basis()
	b = Basis(Vector3.BACK, (0.05 + 0.10 * corre) * sin(_t * (5.0 + 5.0 * corre))) * Basis(Vector3.RIGHT, (0.03 + 0.08 * corre) * cos(_t * 6.3)) * b
	_malla.global_transform = Transform3D(b * Basis.from_scale(Vector3.ONE * maxf(k, 0.01)), cuerpo.mano + Vector3.UP * 0.17)


func vuela(hasta: Vector3) -> void:
	if is_instance_valid(cuerpo) and cuerpo.colocado.is_connected(_en_la_mano):
		cuerpo.colocado.disconnect(_en_la_mano)
	_volando = 0.0
	_de = cuerpo.mano + Vector3.UP * 0.17 if is_instance_valid(cuerpo) and cuerpo.mano != Vector3.ZERO else quien.global_position + Vector3.UP * 1.9
	_a = hasta
	_arco = 1.1 + 0.13 * _de.distance_to(hasta)
	ficha = Choque.nuevo(quien, "tarta", _anula)


func _punto(t: float) -> Vector3:
	var u := clampf(t / TARDA, 0.0, 1.0)
	return _de.lerp(_a, u) + Vector3.UP * _arco * 4.0 * u * (1.0 - u)


func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	_revienta(punto)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		_acaba()
		return
	if _volando < 0.0:
		return
	var antes := _punto(_volando)
	_volando += dt
	var ahora := _punto(_volando)
	if Barrera.detiene(get_tree(), antes, ahora, RADIO, quien, 1.0, ficha) != null:
		_revienta(antes)
		return
	ficha.tramo(antes, ahora, RADIO)
	if _volando >= TARDA:
		_cae()


## Se estampa en el aire: nata para todos lados, y nada mas
func _revienta(donde: Vector3) -> void:
	_salpica(donde)
	_acaba()


func _salpica(donde: Vector3) -> void:
	Efectos.humo(get_parent(), donde + Vector3.UP * 0.25, VerbenaPiezas.NATA, 14, 0.36, 6.0, 0.75, -4.0)
	VerbenaPapeles.lanza(get_parent(), donde + Vector3.UP * 0.3, Vector3.UP, 14, 8.0, 1.3, 1.6, 0.6)


func _cae() -> void:
	ficha.disco(_a, ALCANCE, 1.2)
	if not ficha.ahora():
		return
	ficha.vivo = false
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		var suya := e is VerbenaPinata and e.bando == quien.bando
		if (e.bando == quien.bando and not suya) or not e.en_pie() or absf(e.global_position.y - _a.y) > 1.6:
			continue
		var d := e.global_position - _a
		d.y = 0.0
		if d.length() - e.radio > ALCANCE or VerbenaNata.tapado(quien, _a + Vector3.UP * 0.6, e.pecho()):
			continue
		if suya:
			e.recibe(99.0, d, 3.0)
			continue
		var antes := e.vida
		e.recibe(DANO, d if d.length() > 0.1 else _a - quien.global_position, EMPUJE)
		if d.length() < DIRECTO and e.vida < antes and e.en_pie():
			var c := VerbenaCuerpo.de(e)
			if c != null:
				c.gorro("piso", SOMBRERO)
	_salpica(_a)
	Efectos.aro(get_parent(), _a + Vector3.UP * 0.02, ALCANCE + 0.6, VerbenaPiezas.MAGENTA, 0.35)
	VerbenaNata.abre(quien, _a)
	quien.camara.sacude(0.07, 0.3)
	_acaba()


func _acaba() -> void:
	set_physics_process(false)
	if is_instance_valid(apunte):
		apunte.queue_free()
	queue_free()


## Se deshace sin lanzarla
func tira_a_la_basura() -> void:
	_acaba()


func _process(dt: float) -> void:
	_t += dt
	if _volando < 0.0:
		return
	# da tumbos sin llegar a volcar: cae siempre de pie
	var u := clampf(_volando / TARDA, 0.0, 1.0)
	var eje := (_a - _de).cross(Vector3.UP).normalized() if (_a - _de).length() > 0.1 else Vector3.RIGHT
	var b := Basis(eje, -0.85 * sin(u * TAU * 1.5) * (1.0 - u * 0.6)) if eje.length() > 0.5 else Basis()
	var estira := 0.18 * sin(u * PI)
	_malla.global_transform = Transform3D(b * Basis.from_scale(Vector3(1.0 - estira * 0.5, 1.0 + estira, 1.0 - estira * 0.5) * TALLA), _punto(_volando))
