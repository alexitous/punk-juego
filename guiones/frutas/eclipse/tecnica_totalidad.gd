class_name TecnicaTotalidad
extends Tecnica
## Un disco tapa el sol y el mundo se oscurece 8 s: mas rapido y con la mitad mas de dano. Termina con el anillo de diamante, que barre 10 m.
## Otro toque en plena noche adelanta el final.

const ESPERA := 25.0
const OCUPA := EclipseTotal.TARDA + 0.12
const ENTRE := 1.5             ## segundos de noche antes de poder adelantar el final: que no se vaya con un toque doble

var total: EclipseTotal
var _t := 0.0


func _init() -> void:
	super("totalidad", "Totalidad")
	espera = ESPERA


func _se_puede_adelantar() -> bool:
	return is_instance_valid(total) and total.reina() and total._t > ENTRE


func puede() -> bool:
	return lista and not activa and (recarga <= 0.0 or _se_puede_adelantar())


func pulsa(quien: Luchador) -> void:
	if _se_puede_adelantar():
		total.remata()
		return
	var j := quien as Jugador
	activa = true
	recarga = ESPERA
	_t = 0.0
	total = EclipseTotal.crea(j)
	j.postura(true, 3.4, "invoca")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= OCUPA:
		activa = false
		(quien as Jugador).postura(false)


func paso() -> float:
	return 0.12


func deja() -> void:
	if is_instance_valid(total):
		total.corta()


func muestra(padre: Node3D) -> void:
	EclipseTotal.muestra(padre)


func cara() -> Variant:
	return [_se_puede_adelantar(), ceili(24.0 * (1.0 - total._t / EclipseTotal.DURA)) if is_instance_valid(total) and total.reina() else -1]


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# aro con corona y el diamante arriba a la derecha
	lienzo.draw_arc(c, r * 0.56, 0.0, TAU, 40, col, r * 0.17, true)
	EclipseComun.astro(lienzo, c, r * 0.72, 14, r * 0.36, col, PI / 14.0)
	var p := c + Vector2.from_angle(-PI * 0.25) * r * 0.62
	var s := r * (0.46 if not _se_puede_adelantar() else 0.62)
	var tono := col if activa else Color(EclipseComun.ORO, col.a)
	lienzo.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.24, -s * 0.24), p + Vector2(s, 0), p + Vector2(s * 0.24, s * 0.24), p + Vector2(0, s), p + Vector2(-s * 0.24, s * 0.24), p + Vector2(-s, 0), p + Vector2(-s * 0.24, -s * 0.24)]), tono)
	if is_instance_valid(total) and total.reina():
		EclipseComun.queda(lienzo, c, r, Color(EclipseComun.ORO, col.a), 1.0 - total._t / EclipseTotal.DURA)
	return true
