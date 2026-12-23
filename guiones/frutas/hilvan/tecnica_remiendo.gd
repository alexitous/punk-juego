class_name TecnicaRemiendo
extends Tecnica
## Remiendo: tres parches de tela se le cosen al cuerpo. Cada uno para un golpe entero de hasta 15 y se descose. Duran 10 s.
## No se queda activa: con ellos puestos se puede usar todo lo demas. Los parches son HilvanParches.

const ESPERA := 12.0
const POSE := 0.34             ## segundos con los brazos cruzados mientras se cosen
const PASO := 0.5

var parches: HilvanParches
var _t := 0.0


func _init() -> void:
	super("remiendo", "Remiendo")
	espera = ESPERA


func puestos() -> int:
	return parches.puestos.size() if is_instance_valid(parches) and not parches.is_queued_for_deletion() else 0


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	recarga = ESPERA
	if puestos() > 0:
		parches.deshace()
	parches = HilvanParches.pon(j)
	j.postura(true, 0.0, "cruz")
	Efectos.aro(j.get_parent(), j.global_position, 1.2, HilvanPiezas.ROJO, 0.4, 0.16)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= POSE:
		activa = false
		(quien as Jugador).postura(false)
		(quien as Jugador).camara.sacude(0.018, 0.18)


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	for s: Array in HilvanParches.SITIOS:   # las tres mallas, ya hechas
		padre.add_child(HilvanPiezas.pieza(HilvanPiezas.parche_en(s[1], s[2], s[3], s[4])))


## Un parche torcido con sus puntadas; debajo, los que le quedan puestos
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var e := [Vector2(-0.72, -0.62), Vector2(0.66, -0.74), Vector2(0.74, 0.62), Vector2(-0.64, 0.72)]
	var p := PackedVector2Array()
	for v: Vector2 in e:
		p.append(c + v * r)
	lienzo.draw_colored_polygon(p, Color(col, col.a * 0.55))
	var g := maxf(3.0, r * 0.13)
	for i in 4:
		var a := p[i]
		var b := p[(i + 1) % 4]
		lienzo.draw_line(a, b, col, g * 0.75, true)
		var n := (b - a).normalized().orthogonal() * r * 0.21
		for k in 3:
			var o := a.lerp(b, 0.2 + 0.3 * k)
			lienzo.draw_line(o - n, o + n, col, g, true)
	var quedan := puestos()
	for i in quedan:
		lienzo.draw_circle(c + Vector2((i - (quedan - 1) * 0.5) * r * 0.42, r * 1.32), r * 0.15, Color(0.96, 0.90, 0.77))
	return true
