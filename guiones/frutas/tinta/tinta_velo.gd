class_name TintaVelo
extends Node
## Tinta que cubre al personaje: durante unos segundos los enemigos no lo ven. Va aparte de la habilidad que lo pone para que
## se quite solo pase lo que pase (que cambie de fruta, que lance otra cosa).

const NOMBRE := "TintaVelo"

var quien: Jugador
var _edad := 0.0
var _queda := 1.2


static func pon(j: Jugador, dura: float) -> void:
	quita(j)
	var v := TintaVelo.new()
	v.name = NOMBRE
	v.quien = j
	v._queda = dura
	j.oculto = true
	j.add_child(v)


## Lo quita antes de tiempo (el buceo, que se encarga el de esconderlo)
static func quita(j: Jugador) -> void:
	var v := j.get_node_or_null(NOMBRE) as TintaVelo
	if v != null:
		v.name = "TintaVeloViejo"
		v._acaba()


func _physics_process(dt: float) -> void:
	_edad += dt
	_queda -= dt
	if _queda <= 0.0:
		_acaba()
		return
	Tintero.tizna(quien, smoothstep(0.0, 0.08, _edad) * smoothstep(0.0, 0.25, _queda))


func _acaba() -> void:
	set_physics_process(false)
	quien.oculto = false
	Tintero.tizna(quien, 0.0)
	if quien.repertorio.en_marcha() == null:   # por si perdio la fruta a medio deslizarse
		quien.apunta = NAN
		quien.en_aire(false)
	queue_free()
