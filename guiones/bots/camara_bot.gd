class_name CamaraBot
extends CamaraTercera
## Camara que no se ve: da a las habilidades de un bot lo que piden de la del jugador (hacia donde se mira, donde esta el ojo).
## Sus sacudidas llegan a la pantalla del jugador si pasan cerca.

const LLEGA := 16.0            ## metros a los que un golpe de un bot deja de notarse en la pantalla
const PARTE := 0.6


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	add_child(lente)   # sin `current`: no dibuja nada


func acompana(_lado_: float, _ritmo: float, _dt: float) -> void:
	pass


func sacude(fuerza: float, dura := 0.3) -> void:
	var cam := get_viewport().get_camera_3d()
	var real := cam.get_parent() as CamaraTercera if cam else null
	if real == null or real == self or real.objetivo == null or objetivo == null:
		return
	var cerca := 1.0 - real.objetivo.global_position.distance_to(objetivo.global_position) / LLEGA
	if cerca > 0.0:
		real.sacude(fuerza * cerca * PARTE, dura)


func _process(_dt: float) -> void:
	if objetivo:
		var giro := Basis(Vector3.UP, guinada) * Basis(Vector3.RIGHT, -cabeceo)
		lente.global_transform = Transform3D(giro, objetivo.global_position + Vector3.UP * ALTURA + giro.z * distancia)
