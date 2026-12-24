class_name Polvareda
extends CPUParticles3D
## El polvo que levantan los pies de quien corre mas de lo que corre cualquiera, y la nube del frenazo cuando se clava. Dos nodos, que se cuelgan una vez y se
## encienden y se apagan: las bolas son las del humo de Efectos, con el mismo sombreador, que ya se compila en la carga.

const DESDE := 1.15            ## veces Jugador.CORRE a las que empieza a levantarlo
const COLOR := Color(0.86, 0.79, 0.67)
const TAM := 0.12
const CRECE := 0.4             ## y cuanto mas grandes son a diez veces
const DURA := 0.30             ## segundos...
const APRISA := 1.2            ## ...y cuanto antes se acaban a diez veces: la camara les pasa por encima, y de cerca serian bolas enormes. Asi tambien salen mas juntas
const LANZADO := 2.5           ## si venia a tantas veces y se para, hay nube
const CLAVADO := 0.7

var _nube := CPUParticles3D.new()
var _venia := false


func _init() -> void:
	for c: CPUParticles3D in [self, _nube]:
		c.mesh = Efectos.bola()
		c.material_override = Aspecto.liso(COLOR, 0.010 / TAM)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.local_coords = false
		c.emitting = false
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		c.scale_amount_min = TAM * 0.55
		c.scale_amount_max = TAM * 1.30
		c.scale_amount_curve = Efectos.hincha()
	position = Vector3(0.0, 0.07, -0.30)
	amount = 14
	lifetime = DURA
	explosiveness = 0.0
	emission_box_extents = Vector3(0.20, 0.02, 0.12)
	direction = Vector3(0.0, 0.5, 1.0)      # se van un poco con el y se abren a los lados, como una estela
	spread = 70.0
	initial_velocity_min = 0.6
	initial_velocity_max = 2.6
	gravity = Vector3(0.0, 0.9, 0.0)
	_nube.position = Vector3(0.0, 0.0, 0.45)
	_nube.amount = 9
	_nube.one_shot = true
	_nube.lifetime = 0.42
	_nube.explosiveness = 0.95
	_nube.emission_box_extents = Vector3(0.25, 0.02, 0.10)
	_nube.direction = Vector3(0.0, 0.35, 1.0)      # lo que arrastra se va para delante
	_nube.spread = 75.0
	_nube.initial_velocity_min = 1.0
	_nube.initial_velocity_max = 3.2
	_nube.damping_min = 4.0
	_nube.damping_max = 6.0
	_nube.gravity = Vector3(0.0, 0.8, 0.0)
	add_child(_nube)


## En cada paso, a cuantas veces Jugador.CORRE va. Solo toca los nodos cuando cambia algo
func levanta(veces: float, en_el_suelo: bool) -> void:
	var si := veces > DESDE and en_el_suelo
	if emitting != si:
		emitting = si
	if si:
		var cuanto := snappedf(clampf(veces / 10.0, 0.0, 1.0), 0.1)
		if not is_equal_approx(speed_scale, 1.0 + APRISA * cuanto):
			speed_scale = 1.0 + APRISA * cuanto
			scale_amount_max = TAM * 1.30 * (1.0 + CRECE * cuanto)
	if veces > LANZADO:
		_venia = true
	elif _venia and veces < CLAVADO:
		_venia = false
		if en_el_suelo:
			_nube.restart()
