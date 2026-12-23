class_name TecnicaDespertar
extends Tecnica
## Despertar: nueve segundos convertido en el idolo. Solo esta activa mientras se transforma: despues se puede usar todo lo demas.
## Lo que dura vive en IdoloDespierto, que cuelga del personaje.

const ESPERA := 30.0           ## desde que se lanza
const POSE := 0.70             ## segundos con los brazos al cielo

var despierto: IdoloDespierto
var _t := 0.0


func _init() -> void:
	super("despertar", "Despertar")
	espera = ESPERA


func puesto() -> bool:
	return is_instance_valid(despierto) and despierto.fase == IdoloDespierto.Fase.DESPIERTO


func puede() -> bool:
	return lista and not activa and recarga <= 0.0 and not puesto()


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	recarga = ESPERA
	j.en_aire(true, "invoca")
	despierto = IdoloDespierto.pon(j)
	var suelo := Vector3(j.global_position.x, 0.0, j.global_position.z)
	IdoloCascotes.machaca(j.get_parent(), suelo, 2.6, 1.6, 1.2)
	j.camara.sacude(0.09, 0.7)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= POSE:
		activa = false
		if puesto():
			(quien as Jugador).en_aire(true, "vuela")


## Cambia de fruta: el dios se va con ella
func deja() -> void:
	if is_instance_valid(despierto):
		despierto.deshace()


func paso() -> float:
	return 0.0


func muestra(padre: Node3D) -> void:
	var g := IdoloDespierto.new()
	g._monta()
	padre.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g._mascara.suelta = 0.0
	for r in g._rueda:
		r.multimesh.visible_instance_count = 1
		r.multimesh.set_instance_transform(0, Transform3D())
		r.multimesh.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# la mascara en medio de una rueda de seis manos
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector2.from_angle(a - PI / 2.0)
		IdoloIcono.mano(lienzo, c + d * r * 1.02, r * 0.36, col, a)
	IdoloIcono.cara(lienzo, c + Vector2(0.0, r * 0.06), r * 0.56, col)
	if puesto():
		lienzo.draw_arc(c, r * 1.45, -PI / 2.0, -PI / 2.0 + TAU * clampf(despierto.queda / IdoloDespierto.DURA, 0.0, 1.0), 40, Color(1.0, 0.46, 0.12), 7.0, true)
	return true
