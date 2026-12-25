class_name CaracolPegote
extends MoldeParabola
## Un pegote de baba por el aire. A quien le da lo frena y se le queda pegado un rato; donde cae, un charco.

const DANO := 2.0
const CHARCO := 1.1
const SECA := 12.0
const FRENO := 0.6
const PEGADO := 1.2


static func escupe(j: Jugador, de: Vector3, a: Vector3) -> CaracolPegote:
	var x := CaracolPegote.new()
	x.radio = 0.24
	x.dano = DANO
	x.empuje = 0.8
	x.tumba = Vector3.ZERO
	x.sale(j, "babazo", de, tiro(de, a, clampf(de.distance_to(a) / 10.0, 0.24, 0.80), x.gravedad))
	return x


func _forma() -> void:
	pieza = ComunMalla.pieza(CaracolPiezas.pegote(), 0.0052)
	add_child(pieza)


func _vuela(_dt: float) -> void:
	if v.length() > 0.1:
		look_at(global_position - v, Vector3.UP)      # la cola, hacia atras
	pieza.scale = Vector3(1.0 + 0.12 * sin(t * 30.0), 1.0 - 0.12 * sin(t * 30.0), 1.1)


func _da(e: Luchador) -> void:
	e.frena(FRENO, PEGADO)
	CaracolPlasta.pon(e, -v)
	CaracolBaba.suya(quien).vierte(e.global_position, CHARCO * 0.9, SECA)


func _cae(donde: Vector3) -> void:
	CaracolBaba.suya(quien).vierte(donde, CHARCO, SECA)


func _rompe() -> void:
	if is_inside_tree():
		ComunTrozos.revienta(get_parent(), global_position, "gota", [CaracolPiezas.BABA, CaracolPiezas.BABA_CLARA], 8, 0.14, 2.8, Vector3.ZERO, 0.12)
	queue_free()
