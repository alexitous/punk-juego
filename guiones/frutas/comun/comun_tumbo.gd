class_name ComunTumbo
extends Node
## Resbala: los pies se le van, cae sentado, patina y se levanta. Cuelga de quien lo sufre, se quita solo y le devuelve su postura.

const CAE := 0.22
const LEVANTA := 0.26

var quien: Luchador
var dura := 0.8
var _t := 0.0
var _cuerpo: Node3D


## dura: segundos en el suelo. va: hacia donde patina. fuerza: metros por segundo con que sale (9: dos metros y medio)
static func tira(e: Luchador, dura_: float, va: Vector3, fuerza := 8.0) -> void:
	if not is_instance_valid(e) or not e.en_pie() or e.preso or e.intocable:
		return
	e.aturde(dura_)
	e.empuje = Comun.llano(va).normalized() * fuerza * e.aplomo
	Sonido.toca("resbala", e.global_position)
	for n in e.get_children():
		if n is ComunTumbo and not n.is_queued_for_deletion():
			n.dura = maxf(n.dura, n._t + dura_)
			return
	var t := ComunTumbo.new()
	t.quien = e
	t.dura = dura_
	t._cuerpo = e.get("_modelo")
	e.add_child(t)


func _process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien) or not is_instance_valid(_cuerpo) or not quien.en_pie() or quien.preso or _t >= dura:
		_pon(0.0)
		queue_free()
		return
	var u := smoothstep(0.0, 1.0, _t / CAE) * (1.0 - smoothstep(dura - LEVANTA, dura, _t))
	_pon(u + 0.12 * sin(clampf(_t / CAE - 0.7, 0.0, 1.0) * PI))


func _pon(u: float) -> void:
	if not is_instance_valid(quien) or not is_instance_valid(_cuerpo):
		return
	if quien is Jugador:
		(quien as Jugador).vuelco = -1.25 * u
	else:
		_cuerpo.rotation.x = -1.25 * u
	_cuerpo.position.y = 0.16 * u


func _exit_tree() -> void:
	_pon(0.0)
