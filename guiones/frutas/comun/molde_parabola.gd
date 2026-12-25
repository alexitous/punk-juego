class_name MoldeParabola
extends Node3D
## Algo lanzado por el aire, en parabola: hiere al primero que toca o cae al suelo. Se encarga de paredes, barreras, lo que rompe y el choque.
## var x := MiFruta.new();  x.sale(j, "id", mano, MoldeParabola.tiro(mano, meta, 0.6, x.gravedad))

var quien: Luchador
var id := ""
var v := Vector3.ZERO
var gravedad := 14.0
var radio := 0.28
var dano := 4.0
var empuje := 2.5
var fuerza := 1.0
var dura := 4.0
var tumba := Vector3(7.0, 0.0, 0.0)      ## vueltas que da, en radianes por segundo y en sus ejes
var ficha: Choque.Ataque
var t := 0.0
var parado := false
var pieza: Node3D               ## lo que se ve, si da tumbos


## Velocidad con que hay que tirarlo desde `de` para que llegue a `a` en esos segundos
static func tiro(de: Vector3, a: Vector3, tarda: float, g := 14.0) -> Vector3:
	return (a - de) / tarda + Vector3.UP * g * tarda * 0.5


func sale(quien_: Luchador, id_: String, donde: Vector3, v_: Vector3) -> void:
	quien = quien_
	id = id_
	v = v_
	position = donde
	rotation.y = atan2(v.x, v.z)
	ficha = Choque.nuevo(quien, id, _anula)
	_forma()
	quien.get_parent().add_child(self)


func _forma() -> void:
	pass


func _vuela(_dt: float) -> void:
	pass


## Le ha dado a uno
func _da(_e: Luchador) -> void:
	pass


## Ha caido al suelo sin darle a nadie
func _cae(_punto: Vector3) -> void:
	pass


func _topa(_q: Barrera, _a: Vector3, _b: Vector3) -> bool:
	return false


func _rompe() -> void:
	queue_free()


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	acaba()


func acaba() -> void:
	if parado:
		return
	parado = true
	if ficha != null:
		ficha.vivo = false
	_rompe()


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	t += dt
	if parado:
		return
	v.y -= gravedad * dt
	var a := global_position
	var b := a + v * dt
	if is_instance_valid(pieza):
		pieza.basis = (pieza.basis * Basis.from_euler(tumba * dt)).orthonormalized()
	var q := Barrera.detiene(get_tree(), a, b, radio, quien, fuerza, ficha)
	if q != null:
		if not _topa(q, a, b):
			acaba()
		return
	ficha.tramo(a, b, radio)
	for e in Comun.rivales(quien):
		var eje := Vector3(e.global_position.x, clampf(b.y, e.global_position.y + 0.1, e.global_position.y + e.alto), e.global_position.z)
		if Geometry3D.get_closest_point_to_segment(eje, a, b).distance_to(eje) > radio + e.radio:
			continue
		if not ficha.ahora():
			return
		global_position = b
		e.recibe(dano, v, empuje)
		_da(e)
		acaba()
		return
	if b.y <= radio * 0.6 and v.y < 0.0 or t > dura:
		global_position = Vector3(b.x, maxf(b.y, radio * 0.6), b.z)
		if ficha.ahora():      # aunque no haya nadie, lo que haya ahi construido lo nota
			_cae(Vector3(b.x, 0.0, b.z))
			acaba()
		return
	global_position = b
	_vuela(dt)
