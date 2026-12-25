class_name MoldeEscudo
extends Barrera
## Un escudo que se mantiene: un cilindro alrededor de quien lo lleva, o solo un frente. Para golpes, disparos y todo lo que pregunte por barreras; aguanta unos
## cuantos y se rompe. Va con el y se quita con `quita`. Lo de cada fruta: `_forma`, `_encaja` (cada golpe que para) y `_rompe`.

const GUARDA := 0.20           ## lo que llega junto (una rafaga) cuenta como un golpe

var ancho := 1.1               ## radio
var alto := 2.3
var mira := -1.0               ## coseno del medio angulo que tapa; -1, todo alrededor
var aguanta := 3               ## golpes; 0, todos
var aparta_ := true            ## los rivales no pueden meterse dentro
var letrero := "BLOQUEADO"
var color := Color(0.9, 0.9, 0.85)
var golpes := 0
var vivo := true
var t := 0.0
var _ultimo := -9.0


func pon(quien: Luchador) -> void:
	duenno = quien
	position = quien.global_position
	rotation.y = quien.rotation.y
	_forma()
	quien.get_parent().add_child(self)


func _forma() -> void:
	pass


## Ha parado un golpe que viene de ahi. van: los que lleva
func _encaja(_punto: Vector3, _van: int) -> void:
	pass


## Se ha llevado el ultimo que aguantaba
func _se_rompe() -> void:
	pass


## Se quita sin romperse
func _se_quita() -> void:
	queue_free()


func quita() -> void:
	if vivo:
		vivo = false
		_se_quita()


func bloquea() -> bool:
	return vivo


func frente() -> Vector3:
	return global_basis.z


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	if not vivo or not aparta_ or mira > -0.99:
		return pos
	return _fuera_del_pilar(pos, radio_, ancho, alto + global_position.y)


func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	if not vivo:
		return {}
	var c := _corta_el_pilar(a, b, radio_, ancho, alto + global_position.y)
	if c.is_empty() or mira <= -0.99:
		return c
	# de frente: cuenta por donde entra, y lo que sale de dentro no lo para
	var n: Vector3 = c["normal"]
	return c if n.dot(frente()) > mira and Comun.llano(b - a).dot(n) < 0.0 else {}


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	if t - _ultimo < GUARDA:
		return
	_ultimo = t
	golpes += 1
	var n := Comun.llano(punto - global_position).normalized()
	Efectos.chispas(get_parent(), punto, n + Vector3.UP * 0.4, color, 8)
	if is_instance_valid(duenno) and duenno.marcador and letrero != "":
		duenno.marcador.texto(punto + n * 0.2 + Vector3.UP * 0.3, letrero, color.darkened(0.35))
	_encaja(punto, golpes)
	if aguanta > 0 and golpes >= aguanta and vivo:
		vivo = false
		_se_rompe()


func _physics_process(dt: float) -> void:
	t += dt
	if not is_instance_valid(duenno):
		queue_free()
		return
	if vivo:
		global_position = duenno.global_position
		rotation.y = duenno.rotation.y
		if aparta_ and mira <= -0.99:
			aparta()
