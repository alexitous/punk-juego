class_name DerriboEmpuje
extends MoldeCorre
## La valla, empujada: arrasa siete metros con el cascote por delante y se deshace.

const DANO := 10.0

var pieza: MeshInstance3D


static func empuja(j: Jugador, donde: Vector3, hacia: Vector3) -> DerriboEmpuje:
	var x := DerriboEmpuje.new()
	x.rapidez = 13.0
	x.largo = 7.0
	x.radio = 1.15
	x.alto = 1.5
	x.dano = DANO + DerriboCascote.lleva(j)
	x.empuje = 7.0
	x.fuerza = 1.6
	x.atraviesa = true
	x.sale(j, "parapeto", donde, hacia)
	return x


func _forma() -> void:
	pieza = ComunMalla.pieza(DerriboPiezas.valla(), 0.0060)
	add_child(pieza)


func _anda(_dt: float) -> void:
	pieza.position.y = 0.05 * absf(sin(andado * 5.0))
	pieza.rotation = Vector3(0.10, 0.0, 0.05 * sin(andado * 7.0))
	if Engine.get_physics_frames() % 5 == 0:
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.15 - va * 0.4, Comun.POLVO, 3, 0.22, 2.0, 0.45, 0.4)


func _da(e: Luchador) -> void:
	Comun.sacude(quien, e.global_position, 0.05, 0.25)


func _rompe() -> void:
	var p := global_position + Vector3.UP * 0.5
	ComunTrozos.revienta(get_parent(), p, "cascote", DerriboPiezas.DE_CASA, 14, 0.32, 4.6, va * 3.0, 0.8)
	ComunTrozos.revienta(get_parent(), p + Vector3.UP * 0.5, "astilla", [DerriboPiezas.AMARILLO, DerriboPiezas.NEGRO], 9, 0.44, 5.0, va * 2.4, 0.8)
	Efectos.humo(get_parent(), p, Comun.POLVO, 9, 0.30, 4.0, 0.6, 0.6)
	Comun.sacude(quien, p, 0.04, 0.25)
	queue_free()
