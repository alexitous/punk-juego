class_name MoldeCorre
extends Node3D
## Algo que corre por el suelo en linea recta y hiere a quien pilla: una vez a cada uno, o solo al primero. Ya se encarga de paredes y barreras, de lo que rompe, del
## choque con otros ataques y de que su duenno desaparezca. Lo de cada fruta: sus numeros, `_forma` (lo que se ve) y lo que quiera cambiar de lo demas.
## var x := MiCosa.new();  x.dano = 8.0;  x.sale(j, "id", donde, hacia)

var quien: Luchador
var id := ""                    ## la habilidad, como esta en Frutas.ATAQUES
var va := Vector3.BACK
var rapidez := 8.0
var largo := 8.0
var radio := 0.5
var alto := 1.2                 ## hasta donde llega
var aire := 1.3                 ## a quien tenga los pies mas altos le pasa por debajo
var dano := 5.0
var empuje := 3.0
var fuerza := 1.0               ## con la que da en una barrera
var atraviesa := false          ## no se para en el primero
var ficha: Choque.Ataque
var andado := 0.0
var t := 0.0
var dados := {}
var parado := false             ## ya no anda ni hiere; lo borra quien lo haya parado


func sale(quien_: Luchador, id_: String, donde: Vector3, va_: Vector3) -> void:
	quien = quien_
	id = id_
	va = Comun.llano(va_).normalized()
	position = Vector3(donde.x, 0.0, donde.z)
	rotation.y = atan2(va.x, va.z)
	ficha = Choque.nuevo(quien, id, _anula)
	_forma()
	quien.get_parent().add_child(self)


func _forma() -> void:
	pass


## En cada paso, ya movido
func _anda(_dt: float) -> void:
	pass


## Le ha dado a uno
func _da(_e: Luchador) -> void:
	pass


## Ha topado con una barrera, o una pared. true: sigue vivo (ha rebotado)
func _topa(_q: Barrera, _a: Vector3, _b: Vector3) -> bool:
	return false


## Ha llegado al final sin chocar
func _llega() -> void:
	_rompe()


## Se deshace: contra alguien, contra una pared, contra otro ataque o al final. Tiene que borrarse
func _rompe() -> void:
	queue_free()


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	acaba()


## Se para y se deshace, una sola vez
func acaba() -> void:
	if parado:
		return
	parado = true
	if ficha != null:
		ficha.vivo = false
	_rompe()


func gira(va_: Vector3) -> void:
	va = Comun.llano(va_).normalized()
	rotation.y = atan2(va.x, va.z)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	t += dt
	if parado:
		return
	var a := global_position
	var paso := minf(rapidez * dt, largo - andado)
	var b := a + va * paso
	var h := Vector3.UP * clampf(alto * 0.6, 0.3, 0.95)
	var q := Barrera.detiene(get_tree(), a + h, b + h + va * radio * 0.6, radio * 0.5, quien, fuerza, ficha)
	if q != null:
		if not _topa(q, a + h, b + h + va * radio * 0.6):
			acaba()
		return
	ficha.tramo(a + h, b + h, radio)
	ficha.alto = maxf(ficha.alto, a.y + alto)
	for e in Comun.rivales(quien):
		if dados.has(e) or e.global_position.y > aire or Comun.lejos(e, a, b) > radio + e.radio:
			continue
		if not ficha.ahora():
			return
		dados[e] = true
		global_position = b
		e.recibe(dano, va, empuje)
		_da(e)
		if parado:
			return
		if not atraviesa:
			acaba()
			return
	global_position = b
	andado += paso
	_anda(dt)
	if not parado and andado >= largo - 0.001:
		parado = true
		ficha.vivo = false
		_llega()
