class_name MacedoniaClavada
extends Node3D
## La pina clavada en un rival, o en el suelo: tiembla cada vez mas y a los siete decimos revienta y empuja.

const TARDA := 0.7
const DANO := 4.0
const RADIO := 1.7
const EMPUJE := 7.0

var quien: Luchador
var en: Luchador
var _t := 0.0
var _suelta := Vector3.ZERO
var _malla: MeshInstance3D


static func clava(quien_: Luchador, en_: Luchador, donde: Vector3) -> void:
	var c := MacedoniaClavada.new()
	c.quien = quien_
	c.en = en_
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c._suelta = donde - en_.global_position if en_ != null else Vector3.ZERO
	c.position = Vector3(donde.x, maxf(donde.y, 0.24), donde.z)
	c.rotation = Vector3(0.5, randf() * TAU, 0.3)
	c._malla = ComunMalla.pieza(MacedoniaPiezas.fruta(MacedoniaPiezas.PINA), 0.0052)
	c.add_child(c._malla)
	quien_.get_parent().add_child(c)


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien):
		queue_free()
		return
	if is_instance_valid(en) and en.is_inside_tree():
		global_position = en.global_position + _suelta
	if _t >= TARDA:
		_revienta()


func _process(_dt: float) -> void:
	var u := clampf(_t / TARDA, 0.0, 1.0)
	_malla.scale = Vector3.ONE * (1.0 + 0.35 * u * u + 0.10 * sin(_t * _t * 90.0) * u)
	ComunMalla.pon(_malla, "destello", 0.75 * u * float(fmod(_t * (4.0 + 14.0 * u), 1.0) > 0.5))


func _revienta() -> void:
	set_physics_process(false)
	var p := global_position
	Destrozos.sacude(p, RADIO, quien, "frutazo")
	for e in Comun.rivales(quien):
		var d := Comun.llano(e.global_position - p)
		if d.length() > RADIO + e.radio or absf(e.global_position.y + 0.9 - p.y) > 2.0 or Barrera.tapado(quien, p + Vector3.UP * 0.2, e.pecho()):
			continue
		if d.length() < 0.35:      # la lleva puesta: sale hacia donde lo empujaba quien la lanzo
			d = Comun.llano(e.global_position - quien.global_position)
		Comun.hiere(quien, "frutazo", e, DANO, d, EMPUJE)
	ComunTrozos.revienta(get_parent(), p, "cascara", [MacedoniaPiezas.DORADO, MacedoniaPiezas.HOJA, MacedoniaPiezas.AMARILLO], 13, 0.22, 6.0)
	Efectos.aro(get_parent(), Comun.llano(p) + Vector3.UP * 0.02, RADIO, MacedoniaPiezas.AMARILLO, 0.36, 0.28)
	Efectos.humo(get_parent(), p, MacedoniaPiezas.AMARILLO, 7, 0.24, 4.0, 0.45, 0.4)
	Comun.sacude(quien, p, 0.05, 0.25)
	queue_free()
