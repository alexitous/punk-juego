class_name MoldeTrampa
extends Node3D
## Algo que se queda en el suelo y salta cuando lo pisan. Tarda un poco en armarse y, si nadie lo pisa, al final se va solo. No choca con otros ataques: no viaja.
## Lo de cada fruta: `_forma`, `_salta(e)` y, si quiere, `_vive`. var x := MiTrampa.new();  x.queda(j, "id", donde)

const GRUPO := "trampas"

var quien: Luchador
var id := ""
var radio := 0.6
var arma := 0.25               ## segundos hasta que ya salta
var dura := 9.0
var suya := false              ## tambien salta con quien la puso
var aire := 0.45               ## quien tenga los pies mas altos no la pisa
var t := 0.0
var saltada := false
var _fuera := false            ## quien la puso ya se ha quitado de encima


func queda(quien_: Luchador, id_: String, donde: Vector3) -> void:
	quien = quien_
	id = id_
	position = Vector3(donde.x, 0.0, donde.z)
	add_to_group(GRUPO)
	_forma()
	quien.get_parent().add_child(self)


## Las que ese tiene puestas de esa habilidad, de la mas vieja a la mas nueva
static func suyas(quien_: Luchador, id_: String) -> Array[MoldeTrampa]:
	var l: Array[MoldeTrampa] = []
	for n in quien_.get_tree().get_nodes_in_group(GRUPO):
		var x := n as MoldeTrampa
		if x != null and x.quien == quien_ and x.id == id_ and not x.saltada and not x.is_queued_for_deletion():
			l.append(x)
	return l


## Que no tenga mas de esas: sobran las viejas
static func tope(quien_: Luchador, id_: String, cuantas: int) -> void:
	var l := suyas(quien_, id_)
	for i in maxi(0, l.size() - cuantas):
		l[i]._vence()


func _forma() -> void:
	pass


## Alguien la ha pisado. Se queda en la escena hasta que esto la borre
func _salta(_e: Luchador) -> void:
	queue_free()


## Se ha acabado sin que la pise nadie
func _vence() -> void:
	saltada = true
	queue_free()


## En cada paso, armada o no
func _vive(_dt: float) -> void:
	pass


func _toca(e: Luchador) -> bool:
	return e.global_position.y < aire and Comun.llano(e.global_position - global_position).length() < radio + e.radio * 0.5


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	t += dt
	_vive(dt)
	if saltada or is_queued_for_deletion():
		return
	if t > dura:
		_vence()
		return
	if t < arma:
		return
	for e in Comun.rivales(quien):
		if _toca(e) and not e.intocable and not e.preso:
			saltada = true
			_salta(e)
			return
	if suya and quien.en_pie():
		if not _toca(quien):
			_fuera = true
		elif _fuera and not quien.intocable:
			saltada = true
			_salta(quien)
