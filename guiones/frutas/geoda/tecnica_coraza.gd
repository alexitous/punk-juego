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
	# un busto con los hombros de cristal
	lienzo.draw_circle(c + Vector2(0.0, -r * 0.62), r * 0.24, col)
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * r
	lienzo.draw_colored_polygon(PackedVector2Array([p.call(-0.60, -0.22), p.call(-0.04, -0.30), p.call(-0.04, 0.96), p.call(-0.36, 0.72)]), col)
	lienzo.draw_colored_polygon(PackedVector2Array([p.call(0.60, -0.22), p.call(0.04, -0.30), p.call(0.04, 0.96), p.call(0.36, 0.72)]), Color(col, col.a * 0.62))
	for s: float in [-1.0, 1.0]:
		GeodaCristal.dibuja(lienzo, p.call(s * 0.50, 0.06), p.call(s * 0.92, -1.0), -s * r * 0.44, col, 0.56)
		GeodaCristal.dibuja(lienzo, p.call(s * 0.62, 0.14), p.call(s * 1.22, -0.30), -s * r * 0.32, col, 0.5)
	if puesta():
		# lo que le queda, y el toque que la revienta
		lienzo.draw_arc(c, r * 1.45, -PI / 2.0, -PI / 2.0 + TAU * clampf(coraza.queda / GeodaCoraza.DURA, 0.0, 1.0), 40, Color(0.96, 0.68, 0.95), 7.0, true)
	return true
