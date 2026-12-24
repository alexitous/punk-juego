class_name Polvareda
extends CPUParticles3D
## El polvo que levantan los pies de quien corre mas de lo que corre cualquiera. Un solo nodo, que se cuelga una vez y se enciende y se apaga: las bolas son
## las del humo de Efectos, con el mismo sombreador, que ya se compila en la carga.

const DESDE := 1.15            ## veces Jugador.CORRE a las que empieza a levantarlo
const COLOR := Color(0.86, 0.79, 0.67)
const TAM := 0.12
const DURA := 0.30             ## segundos: a esa velocidad la camara pasa por encima al tercio de segundo, y de cerca serian bolas enormes


func _init() -> void:
	mesh = Efectos.bola()
	material_override = Aspecto.liso(COLOR, 0.010 / TAM)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(0.0, 0.07, -0.30)
	local_coords = false
	emitting = false
	amount = 14
	lifetime = DURA
	explosiveness = 0.0
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(0.20, 0.02, 0.12)
	direction = Vector3(0.0, 0.5, 1.0)      # se van un poco con el y se abren a los lados, como una estela
	spread = 70.0
	initial_velocity_min = 0.6
	initial_velocity_max = 2.6
	gravity = Vector3(0.0, 0.9, 0.0)
	scale_amount_min = TAM * 0.55
	scale_amount_max = TAM * 1.30
	scale_amount_curve = Efectos.hincha()


## En cada paso, a cuanto va. Solo toca el nodo cuando cambia
func levanta(si: bool) -> void:
	if emitting != si:
		emitting = si
