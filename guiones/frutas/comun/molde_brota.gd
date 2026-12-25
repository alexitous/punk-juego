class_name MoldeBrota
extends Node3D
## Una pieza grande que sale del suelo, hace lo suyo y se vuelve a hundir. Al salir puede herir y levantar a quien tenga encima. Lo de cada fruta: `_forma` (deja en
## `pieza` lo que sale, con los pies en su origen), `_sale_ya` y `_esta`. var x := MiCosa.new();  x.sale(j, "id", donde, hacia)

enum Fase { AVISA, SALE, ESTA, SE_HUNDE }

var quien: Luchador
var id := ""                   ## vacio: no es de las que chocan
var alto := 4.0                ## lo que mide: lo que hay que hundirla para que no se vea
var radio := 1.0               ## lo que pilla al salir
var dano := 0.0                ## 0: no hiere al salir
var empuje := 4.0
var eleva := 0.0
var hunde := 0.0
var avisa := 0.0
var tarda := 0.28              ## segundos en salir
var queda := 1.0
var baja := 0.40
var color := Color(0.8, 0.6, 0.3)
var sacude := 0.04
var fase := Fase.AVISA
var t := 0.0
var vida := 0.0                ## desde el principio
var pieza: Node3D
var ficha: Choque.Ataque
var _marca: ComunSuelo


func sale(quien_: Luchador, id_: String, donde: Vector3, hacia := Vector3.BACK) -> void:
	quien = quien_
	id = id_
	position = Vector3(donde.x, 0.0, donde.z)
	rotation.y = atan2(hacia.x, hacia.z)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if id != "":
		ficha = Choque.nuevo(quien, id, _anula)
	if avisa > 0.0:
		_marca = ComunSuelo.marca(maxf(radio, 0.6), color)
		add_child(_marca)
	_forma()
	if is_instance_valid(pieza):
		pieza.position.y = -alto - 0.1
		if pieza.get_parent() == null:
			add_child(pieza)
	quien.get_parent().add_child(self)


func _forma() -> void:
	pass


## Acaba de salir del todo, con los que ha pillado
func _sale_ya(_pillados: Array[Luchador]) -> void:
	pass


## Mientras esta fuera. Para acabar antes, `se_va()`
func _esta(_dt: float) -> void:
	pass


func _al_hundirse() -> void:
	pass


func _rompe() -> void:
	pass


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	acaba()


func acaba() -> void:
	if is_queued_for_deletion():
		return
	if ficha != null:
		ficha.vivo = false
	set_physics_process(false)
	_rompe()
	queue_free()


func se_va() -> void:
	if fase != Fase.SE_HUNDE:
		_pasa(Fase.SE_HUNDE)
		_al_hundirse()


func _pasa(a: Fase) -> void:
	fase = a
	t = 0.0


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	t += dt
	vida += dt
	match fase:
		Fase.AVISA:
			if is_instance_valid(_marca):
				_marca.pon("avance", clampf(t / maxf(avisa, 0.01), 0.0, 1.0))
			if dano > 0.0 and ficha != null and t > avisa - 0.15:
				ficha.disco(global_position, radio, minf(alto, 3.0))
			if t >= avisa:
				if is_instance_valid(_marca):
					_marca.despide(0.25)
				_pasa(Fase.SALE)
				Efectos.humo(get_parent(), global_position + Vector3.UP * 0.1, Comun.POLVO, 8, 0.26, 3.6, 0.6, 0.6)
				_brota()
		Fase.SALE:
			var u := clampf(t / tarda, 0.0, 1.0)
			if is_instance_valid(pieza):
				pieza.position.y = -alto * pow(1.0 - u, 3.0)
			if u >= 1.0:
				_pasa(Fase.ESTA)
		Fase.ESTA:
			_esta(dt)
			if fase == Fase.ESTA and t >= queda:
				se_va()
		Fase.SE_HUNDE:
			var u := clampf(t / baja, 0.0, 1.0)
			if is_instance_valid(pieza):
				pieza.position.y = -(alto + 0.1) * u * u
			if u >= 1.0:
				queue_free()


func _brota() -> void:
	var pillados: Array[Luchador] = []
	if dano > 0.0 and ficha != null:
		ficha.disco(global_position, radio, minf(alto, 3.0))
		if not ficha.ahora():
			return
		for e in Comun.rivales(quien):
			var d := Comun.llano(e.global_position - global_position)
			if d.length() > radio + e.radio * 0.5 or e.global_position.y > 2.0:
				continue
			e.recibe(dano, d if d.length() > 0.05 else global_basis.z, empuje)
			if eleva > 0.0:
				e.eleva(eleva)
			pillados.append(e)
	Comun.hunde(ficha, global_position, radio, hunde)
	Comun.sacude(quien, global_position, sacude, 0.3)
	_sale_ya(pillados)
