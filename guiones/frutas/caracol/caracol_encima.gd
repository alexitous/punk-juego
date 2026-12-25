class_name CaracolEncima
extends Node3D
## El caracol que se le ha subido a la cabeza a un rival: pesa. Si ya habia otro, se pone encima del otro.

const DURA := 3.0
const PESA := 0.82
const ALTO := 0.68             ## lo que levanta cada uno
const TALLA := 0.60
const GRUPO := "caracol_encima"

var en: Luchador
var piso := 0
var _t := 0.0
var _malla: MeshInstance3D


static func sube(quien: Luchador, e: Luchador, dorsal: int) -> void:
	var c := CaracolEncima.new()
	c.en = e
	c.piso = cuantos(e)
	c.add_to_group(GRUPO)
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c._malla = ComunMalla.pieza(CaracolPiezas.corredor(dorsal), 0.0052)
	c.add_child(c._malla)
	c.rotation.y = randf() * TAU
	quien.get_parent().add_child(c)
	c._sigue()


static func cuantos(e: Luchador) -> int:
	return e.get_tree().get_nodes_in_group(GRUPO).filter(func(n: Node) -> bool: return (n as CaracolEncima).en == e and not n.is_queued_for_deletion()).size()


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(en) or not en.is_inside_tree() or not en.en_pie() or en.intocable or _t > DURA:
		queue_free()
		return
	if piso == 0 and not en.preso:      # el de abajo lleva la cuenta de todos
		en.frena(pow(PESA, cuantos(en)), 0.1)
	elif piso > 0 and cuantos(en) <= piso:      # se ha ido el de debajo
		piso -= 1


func _process(_dt: float) -> void:
	if is_instance_valid(en):
		_sigue()


func _sigue() -> void:
	var llega := clampf(_t / 0.22, 0.0, 1.0)
	var cuerpo := en.get("_modelo") as Node3D
	var y: float = en.alto * (cuerpo.scale.y if is_instance_valid(cuerpo) else 1.0)
	global_position = en.get_global_transform_interpolated().origin + Vector3.UP * ((y - 0.02 + ALTO * piso) * (0.35 + 0.65 * llega) + 0.5 * sin(llega * PI))
	var s := sin(_t * 6.0 + piso)
	_malla.rotation = Vector3(0.0, 0.0, 0.10 * s * (1 + piso))
	_malla.scale = Vector3(1.0, 1.0 + 0.05 * s, 1.0) * TALLA * maxf(0.001, 1.0 - smoothstep(DURA - 0.25, DURA, _t))
