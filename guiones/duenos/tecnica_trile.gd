class_name TecnicaTrile
extends Tecnica
## Lo que la encuadernadora hace con la caja de su fruta: en vez de esconderse y andar, el trile (Trile). Mientras dura, ella va dentro de una.

const CADA := 23.0             ## segundos entre uno y otro

var trile: Trile

var _j: Encuadernadora
var _dibujo := TecnicaCaja.new()


func _init() -> void:
	super("caja", "Caja")


func pulsa(quien: Luchador) -> void:
	_j = quien as Encuadernadora
	activa = true
	_j.en_aire(true, "agacha")
	_j.intocable = true
	trile = Trile.pon(_j)
	trile.acaba.connect(_se_acaba)


func _se_acaba() -> void:
	activa = false
	espera = CADA
	recarga = CADA
	trile = null


func deja() -> void:
	if activa and is_instance_valid(trile):
		trile.recoge()
		_j.en_aire(false)


func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0)


func paso() -> float:
	return 0.0


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return _dibujo.icono(l, c, r, col)
