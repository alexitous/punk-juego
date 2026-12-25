class_name TecnicaCocotero
extends MoldeToque
## Cocotero: planta una palmera junto al rival, que le suelta tres cocos en la cabeza.

const AL_LADO := 1.05          ## metros a un lado del rival: si no, lo taparia el tronco
const LEJOS := 3.4             ## adonde sale, si no hay nadie


func _init() -> void:
	super("cocotero", "Cocotero")
	espera = 10.0
	gesto = "tira"
	sale = 0.16
	libre = 0.50
	anda = 0.3
	alcance = 12.0


func _sale(j: Jugador) -> void:
	var e := j.blanco(alcance)
	var lado := hacia.cross(Vector3.UP)
	var donde: Vector3
	var mira: Vector3
	if e != null:
		var p := Comun.llano(e.global_position)
		# por detras y a un lado, el que este libre
		var fuera := (hacia * 0.75 + lado * AL_LADO).normalized()
		if Comun.libre(j, p, fuera, 1.4, 0.3) < 1.3:
			fuera = (hacia * 0.75 - lado * AL_LADO).normalized()
			if Comun.libre(j, p, fuera, 1.4, 0.3) < 1.3:
				fuera = -hacia
		donde = p + fuera * MacedoniaCocotero.LARGO
		mira = -fuera
	else:
		var hasta := Comun.libre(j, j.global_position, hacia, LEJOS + MacedoniaCocotero.LARGO, 0.35)
		donde = Comun.llano(j.global_position) + hacia * maxf(0.6, hasta - MacedoniaCocotero.LARGO)
		mira = hacia
	MacedoniaCocotero.planta(j, donde, mira, e)


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(MacedoniaPiezas.cocotero()))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# palmera vencida, y un coco que cae
	var p := PackedVector2Array()
	for i in 8:
		var u := i / 7.0
		p.append(c + r * Vector2(-0.52 + 0.62 * u * u, 0.98 - 1.36 * u))
	l.draw_polyline(p, col, r * 0.19, true)
	var copa := c + r * Vector2(0.10, -0.42)
	for q: Array in [[Vector2(-0.98, 0.10), Vector2(-0.52, -0.50)], [Vector2(-0.62, 0.62), Vector2(-0.50, -0.04)], [Vector2(0.92, 0.18), Vector2(0.52, -0.46)], [Vector2(0.10, -0.62), Vector2(-0.10, -0.40)], [Vector2(0.66, -0.50), Vector2(0.24, -0.46)]]:
		var h := PackedVector2Array()
		for i in 7:
			var u := i / 6.0
			h.append(copa + r * ((q[1] as Vector2) * 2.0 * u * (1.0 - u) + (q[0] as Vector2) * u * u))
		for i in 6:
			l.draw_line(h[i], h[i + 1], col, r * lerpf(0.24, 0.06, i / 5.0), true)
	l.draw_circle(c + r * Vector2(0.62, 0.62), r * 0.21, col)
	return true
