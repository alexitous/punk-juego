class_name Proyectil
extends Node3D
## Bola que lanza el enemigo de entrenamiento. La paran las barreras y hace dano al jugador.

const GRUPO := "proyectiles"
const RADIO := 0.15

var de: Luchador
var velocidad := Vector3.ZERO
var dano := 9.0
var tempo := 1.0            ## velocidad de su tiempo, como en Luchador
var ficha: Choque.Ataque    ## para chocar con otros ataques: su poder se fija al salir

var _edad := 0.0
static var _malla: SphereMesh
static var _pintura: ShaderMaterial


func _enter_tree() -> void:
	add_to_group(GRUPO)


func _ready() -> void:
	if _malla == null:
		_malla = SphereMesh.new()
		_malla.radius = RADIO
		_malla.height = RADIO * 2.0
		_malla.radial_segments = 14
		_malla.rings = 8
		_pintura = Aspecto.liso(Color(0.93, 0.36, 0.16), 0.016)
	var m := MeshInstance3D.new()
	m.mesh = _malla
	m.material_override = _pintura
	add_child(m)


## Se deshace en el aire: cortado, tragado, parado
func rompe() -> void:
	Efectos.chispas(get_parent(), global_position, Vector3.UP, Color(0.98, 0.55, 0.25), 8)
	queue_free()


## Cambia de duenno y sale hacia ese lado: ahora hiere a los de quien lo lanzo
func devuelve(nuevo: Luchador, hacia: Vector3) -> void:
	de = nuevo
	velocidad = hacia.normalized() * maxf(13.0, velocidad.length())
	_edad = 0.0
	ficha = null


## La que le toca la primera vez que se mueve
func _hace_ficha() -> Choque.Ataque:
	return Choque.suelto(de, "bola", Choque.SUELTO, _anula)


## Ha perdido contra otro ataque
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	set_physics_process(false)
	rompe()


func _physics_process(dt: float) -> void:
	if not is_instance_valid(de):
		queue_free()
		return
	dt *= tempo
	_edad += dt
	velocidad.y -= 3.2 * dt
	var a := global_position
	var b := a + velocidad * dt
	if ficha == null:
		ficha = _hace_ficha()
	if Barrera.detiene(get_tree(), a, b, RADIO, de, 1.0, ficha) != null:
		queue_free()
		return
	ficha.tramo(a, b, RADIO)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == de or e.bando == de.bando or not e.en_pie():
			continue
		var eje := Vector3(e.global_position.x, clampf(b.y, e.global_position.y + 0.2, e.global_position.y + e.alto - 0.1), e.global_position.z)
		if eje.distance_to(b) < e.radio + RADIO:
			if not ficha.ahora():
				return
			ficha.vivo = false
			e.recibe(dano, velocidad, 2.4)
			Efectos.chispas(get_parent(), b, -velocidad.normalized(), Color(0.98, 0.55, 0.25), 12)
			queue_free()
			return
	global_position = b
	if b.y < RADIO or _edad > 4.0:
		Efectos.chispas(get_parent(), b, Vector3.UP, Color(0.98, 0.55, 0.25), 7)
		queue_free()
