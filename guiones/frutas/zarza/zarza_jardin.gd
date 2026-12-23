class_name ZarzaJardin
extends Tecnica
## Jardin: abre a su alrededor un corro de flores que lo cura mientras este dentro y frena a los enemigos que entran.

const RECARGA := 14.0
const SALE := 0.16               ## segundos con los brazos subiendo antes de que brote
const ACABA := 0.70
const ALEJA := 1.5

var corro: ZarzaCorro

var _t := 0.0
var _salido := false


func _init() -> void:
	super("jardin", "Jardín")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	activa = true
	recarga = espera
	_t = 0.0
	_salido = false
	(quien as Jugador).postura(true, ALEJA, "invoca")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if not _salido and _t >= SALE:
		_salido = true
		corro = ZarzaCorro.new()
		corro.quien = quien
		corro.position = Vector3(quien.global_position.x, 0.0, quien.global_position.z)
		quien.get_parent().add_child(corro)
		Efectos.aro(quien.get_parent(), corro.position, ZarzaCorro.RADIO + 0.6, ZarzaMalla.HOJA, 0.55, 0.20)
		(quien as Jugador).camara.sacude(0.015, 0.3)
	if _t >= ACABA:
		activa = false
		(quien as Jugador).postura(false)


func paso() -> float:
	return 0.3


func muestra(padre: Node3D) -> void:
	ZarzaCorro.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# flor de cinco petalos con el centro hueco, sobre el arco del corro
	var o := c + r * Vector2(0.0, -0.16)
	for i in 5:
		var d := Vector2.from_angle(TAU * i / 5.0 - PI / 2.0)
		l.draw_circle(o + d * r * 0.44, r * 0.30, col)
	l.draw_circle(o, r * 0.24, Color(0.20, 0.42, 0.19) if col.get_luminance() > 0.5 else Color(0.96, 0.58, 0.70))
	l.draw_circle(o, r * 0.12, col)
	var p := PackedVector2Array()
	for i in 13:
		var a := lerpf(0.10, 0.90, i / 12.0) * PI
		p.append(c + r * Vector2(cos(a) * 1.04, 0.42 + sin(a) * 0.52))
	l.draw_polyline(p, col, r * 0.13, true)
	for i: int in [1, 4, 8, 11]:
		var d := (p[i] - c - r * Vector2(0.0, 0.30)).normalized()
		l.draw_colored_polygon(PackedVector2Array([p[i] + d.orthogonal() * r * 0.12, p[i] + d * r * 0.30, p[i] - d.orthogonal() * r * 0.12]), col)
	return true
