class_name TecnicaCoraza
extends Tecnica
## Coraza de cristal: seis segundos aguantando casi todo sin moverse del sitio. Otro toque la revienta y devuelve lo que ha parado.
## No se queda activa: con ella puesta se puede usar el resto.

const ESPERA := 12.0
const POSE := 0.42             ## segundos cruzado de brazos mientras crece

var coraza: GeodaCoraza
var _t := 0.0


func _init() -> void:
	super("coraza", "Coraza")
	espera = ESPERA


func puesta() -> bool:
	return is_instance_valid(coraza) and not coraza.is_queued_for_deletion()


func puede() -> bool:
	return lista and not activa and (puesta() or recarga <= 0.0)


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	if puesta():
		coraza.revienta()
		return
	activa = true
	_t = 0.0
	j.en_aire(true, "agacha")
	coraza = GeodaCoraza.pon(j)
	coraza.reventada.connect(_al_reventar)
	Efectos.aro(j.get_parent(), j.global_position, 1.3, GeodaCristal.COLOR_AMATISTA, 0.4, 0.16)
	GeodaRaja.crater(j.get_parent(), j.global_position, 1.15, 0.7)


func _al_reventar() -> void:
	recarga = ESPERA


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= POSE:
		activa = false
		(quien as Jugador).en_aire(false)
		(quien as Jugador).camara.sacude(0.03, 0.25)


func paso() -> float:
	return 0.0


func muestra(padre: Node3D) -> void:
	padre.add_child(GeodaCoraza.pieza("spine_03", GeodaCristal.pintura()))


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# un peto tallado como una gema
	var p := PackedVector2Array([Vector2(-0.86, -0.72), Vector2(-0.30, -0.92), Vector2(0.0, -0.66), Vector2(0.30, -0.92), Vector2(0.86, -0.72), Vector2(0.72, 0.12), Vector2(0.0, 0.98), Vector2(-0.72, 0.12)])
	var q := PackedVector2Array()
	for v in p:
		q.append(c + v * r)
	var m := c + Vector2(0.0, r * 0.06)
	lienzo.draw_colored_polygon(PackedVector2Array([q[0], q[1], q[2], m, q[7]]), col)
	lienzo.draw_colored_polygon(PackedVector2Array([q[2], q[3], q[4], q[5], m]), Color(col, col.a * 0.62))
	lienzo.draw_colored_polygon(PackedVector2Array([q[7], m, q[6]]), Color(col, col.a * 0.80))
	lienzo.draw_colored_polygon(PackedVector2Array([m, q[5], q[6]]), Color(col, col.a * 0.42))
	if puesta():
		# lo que le queda, y el toque que la revienta
		lienzo.draw_arc(c, r * 1.45, -PI / 2.0, -PI / 2.0 + TAU * clampf(coraza.queda / GeodaCoraza.DURA, 0.0, 1.0), 40, Color(0.96, 0.68, 0.95), 7.0, true)
	return true
