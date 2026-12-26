class_name MoldeCae
extends Node3D
## Algo que cae del cielo: una marca en el suelo que se va llenando, la caida, el golpe en redondo, un rato alli y se va. Se encarga del choque, de las barreras que
## tenga encima el rival, del crater y de lo que rompe. Lo de cada fruta: `_forma` (deja en `pieza` lo que cae), los numeros y lo que pase al dar.
## var x := MiCosa.new();  x.sale(j, "id", donde)

enum Fase { AVISA, CAE, QUEDA, SE_VA }

const ASOMA := 0.15            ## segundos antes del golpe en que ya choca con otros ataques

var quien: Luchador
var id := ""
var color := Color(0.9, 0.5, 0.2)
var radio := 2.0
var alto := 2.4                ## a quien este mas arriba no le da
var dano := 14.0
var borde := -1.0              ## lo que hace en el borde; -1, lo mismo en todas partes
var empuje := 5.0
var aturde := 0.0
var hunde := 0.6               ## crater, en veces lo que le toca por su fuerza
var avisa := 0.35              ## segundos con la marca antes de que empiece a caer
var cae := 0.24
var altura := 9.0
var queda := 0.6
var se_va := 0.35
var sacude := 0.06
var fase := Fase.AVISA
var t := 0.0                   ## desde que empezo la fase
var pieza: Node3D
var ficha: Choque.Ataque
var _marca: ComunSuelo


func sale(quien_: Luchador, id_: String, donde: Vector3) -> void:
	quien = quien_
	id = id_
	position = Vector3(donde.x, 0.0, donde.z)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ficha = Choque.nuevo(quien, id, _anula)
	_marca = ComunSuelo.marca(radio, color)
	add_child(_marca)
	_forma()
	if is_instance_valid(pieza):
		pieza.position.y = altura
		pieza.visible = false
		if not pieza.is_inside_tree() and pieza.get_parent() == null:
			add_child(pieza)
	quien.get_parent().add_child(self)


func _forma() -> void:
	pass


## Mientras cae, u de 0 a 1
func _baja(_u: float) -> void:
	pass


## A cada uno que pilla, ya herido
func _da(_e: Luchador) -> void:
	pass


## El golpe, con los que ha pillado: chispas, polvo, lo que sea
func _golpea(_pillados: Array[Luchador]) -> void:
	pass


## Mientras esta ahi puesto
func _esta(_dt: float) -> void:
	pass


## Mientras se va, u de 0 a 1. Si no se cambia, encoge
func _se_va(u: float) -> void:
	if is_instance_valid(pieza):
		pieza.scale = Vector3.ONE * maxf(0.001, 1.0 - u)


## Un ataque mas fuerte, o una barrera, lo deshace en el aire
func _rompe() -> void:
	pass


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	acaba()


func acaba() -> void:
	if is_queued_for_deletion():
		return
	ficha.vivo = false
	set_physics_process(false)
	_rompe()
	queue_free()


func _pasa(a: Fase) -> void:
	fase = a
	t = 0.0


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	t += dt
	match fase:
		Fase.AVISA:
			_marca.pon("avance", clampf(t / (avisa + cae), 0.0, 1.0))
			if t > avisa + cae - ASOMA:
				ficha.disco(global_position, radio, alto)
			if t >= avisa:
				_pasa(Fase.CAE)
				if is_instance_valid(pieza):
					pieza.visible = true
		Fase.CAE:
			var u := clampf(t / cae, 0.0, 1.0)
			_marca.pon("avance", clampf((avisa + t) / (avisa + cae), 0.0, 1.0))
			if is_instance_valid(pieza):
				pieza.position.y = altura * (1.0 - u * u)
			_baja(u)
			if is_queued_for_deletion():
				return
			if t > cae - ASOMA:
				ficha.disco(global_position, radio, alto)
			if u >= 1.0 and ficha.ahora():
				ficha.vivo = false
				_da_en_el_suelo()
		Fase.QUEDA:
			_esta(dt)
			if t >= queda and fase == Fase.QUEDA:
				_pasa(Fase.SE_VA)
		Fase.SE_VA:
			var u := clampf(t / se_va, 0.0, 1.0)
			_se_va(u)
			if u >= 1.0:
				queue_free()


func _da_en_el_suelo() -> void:
	_pasa(Fase.QUEDA)
	_marca.despide(0.25)
	var pillados: Array[Luchador] = []
	for e in Comun.rivales(quien):
		var d := Comun.llano(e.global_position - global_position)
		if d.length() > radio + e.radio * 0.5 or e.global_position.y > alto or Barrera.detiene(get_tree(), global_position + Vector3.UP, e.pecho(), 0.0, quien, 1.2) != null:
			continue
		e.recibe(dano if borde < 0.0 else lerpf(dano, borde, clampf(d.length() / radio, 0.0, 1.0)), d if d.length() > 0.05 else Comun.llano(global_position - quien.global_position), empuje)
		if aturde > 0.0:
			e.aturde(aturde)
		pillados.append(e)
		_da(e)
	Comun.hunde(ficha, global_position, radio, hunde)
	Comun.sacude(quien, global_position, sacude, 0.35)
	_golpea(pillados)
