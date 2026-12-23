class_name TintaCharco
extends Node3D
## Charco de tinta: quien lo pisa anda al 40 %, queda manchado y pierde vida poco a poco. Se seca encogiendo por los bordes.

const GRUPO := "tinta_charcos"
const RADIO := 3.0
const DURA := 7.0             ## contando el secado
const NACE := 0.26
const SECA := 1.5
const FRENO := 0.4
const DANO := 3.0
const CADA := 0.5
const MAXIMO := 2             ## charcos a la vez; al abrir otro se seca el mas viejo

var quien: Luchador
var _edad := 0.0
var _fin := DURA - SECA       ## segundo en que empieza a secarse
var _tic := 0.16
var _borron: TintaBorron


static func abre(quien_: Luchador, donde: Vector3) -> TintaCharco:
	var otros := quien_.get_tree().get_nodes_in_group(GRUPO).filter(func(n: Node) -> bool: return (n as TintaCharco).quien == quien_ and not (n as TintaCharco).secandose())
	while otros.size() >= MAXIMO:
		(otros.pop_front() as TintaCharco).seca()
	var c := TintaCharco.new()
	c.quien = quien_
	c.position = Vector3(donde.x, 0.0, donde.z)
	quien_.get_parent().add_child(c)
	return c


func _ready() -> void:
	add_to_group(GRUPO)
	_borron = TintaBorron.crea(RADIO)
	_borron.rotation.y = randf() * TAU
	_borron.ondas(0.55)
	add_child(_borron)
	_borron.set_process(false)


func seca() -> void:
	_fin = minf(_fin, _edad)


func secandose() -> bool:
	return _edad >= _fin


## Radio que moja ahora
func radio() -> float:
	var nace := clampf(_edad / NACE, 0.0, 1.0)
	return RADIO * (1.0 - pow(1.0 - nace, 2.0)) * (1.0 - clampf((_edad - _fin) / SECA, 0.0, 1.0))


func _physics_process(dt: float) -> void:
	_edad += dt
	if _edad >= _fin + SECA or not is_instance_valid(quien):
		queue_free()
		return
	_tic -= dt
	var toca := _tic <= 0.0
	if toca:
		_tic += CADA
	var r := radio()
	for e in Tintero.enemigos(quien):
		if e.intocable or e.global_position.y > 0.25 or Tintero.en_plano(e.global_position, global_position) > r:
			continue
		# lo que haya dentro de una barrera ajena no se moja
		if Tintero.tapado(quien, global_position + Vector3.UP * 0.3, e.global_position + Vector3.UP * 0.3):
			continue
		e.frena(FRENO, 0.12)
		if toca:
			Tintero.desgasta(e, DANO)
		else:
			Tintero.mancha(e)


func _process(_dt: float) -> void:
	_borron.pon(clampf(_edad / NACE, 0.0, 1.0), clampf((_edad - _fin) / SECA, 0.0, 1.0))
