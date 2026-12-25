class_name Barreno
extends Node3D
## Una carga de polvora enterrada: el suelo la marca con un aro que se va cerrando y, cuando se cierra, revienta. Quien sale del aro se libra. Los que estaban en
## ristra salen uno detras de otro, y todos con el mismo aviso.

const RADIO := 2.4             ## metros que alcanza
const TARDA := 1.25            ## segundos desde que se ve el aro hasta que revienta
const DANO := Vector2(30.0, 18.0)      ## en el centro y en el borde, antes de los talentos
const EMPUJE := Vector2(8.5, 5.0)
const ID := "barreno"

var de: Luchador
var _t := 0.0
var _aro: Obus.Aro


static func pon(de_: Luchador, donde: Vector3, tras := 0.0) -> Barreno:
	var b := Barreno.new()
	b.de = de_
	b._t = -tras
	b.position = donde
	de_.get_parent().add_child(b)
	return b


func _marca() -> void:
	Sonido.toca("mecha", global_position)
	_aro = Obus.Aro.new()
	_aro.alcanza(RADIO)
	_aro.position.y = 0.02
	add_child(_aro)


func _physics_process(dt: float) -> void:
	_t += dt
	if _t < 0.0:
		return
	if _aro == null:
		_marca()
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.1, Color(0.78, 0.74, 0.70), 5, 0.16, 1.2, 0.5, 0.6)
	_aro.cae(clampf(_t / TARDA, 0.0, 1.0))
	if Engine.get_physics_frames() % 7 == 0:
		Efectos.chispas(get_parent(), global_position + Vector3.UP * 0.08, Vector3.UP, Color(1.0, 0.70, 0.22), 2)
	if _t >= TARDA:
		_revienta()


func _revienta() -> void:
	if is_instance_valid(de):
		var x := Explosion.new()
		x.de = de
		x.radio = RADIO
		x.dano = DANO
		x.empuje = EMPUJE
		x.position = global_position + Vector3.UP * 0.12
		get_parent().add_child(x)
		Autoria.pon(de, Autoria.FUEGO, ID)
		x.estalla()
		Autoria.quita()
	queue_free()


static func muestra(padre: Node3D) -> void:
	padre.add_child(Obus.Aro.new())
	var x := Explosion.new()
	padre.add_child(x)
	x.set_process(false)      # si corre el tiempo, el fogonazo se apaga antes de dibujarse
	Explosion.Nube.crea(padre, Vector3.ZERO, 2, 5.5, 0.9, true).bocanada(Vector3.ZERO, Vector3.ZERO, 1.0, 1.0, 0.5)
	Remaches.crea(padre, Vector3.ZERO, 0, 2).acaba()
