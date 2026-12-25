class_name TecnicaCarrera
extends MoldeToque
## Carrera: tres caracoles con su dorsal salen a la vez hacia el rival. Nunca se sabe cual va a ganar.

const CALLE := 0.95            ## metros entre uno y otro


func _init() -> void:
	super("carrera", "Carrera")
	espera = 9.0
	gesto = "tira"
	sale = 0.18
	libre = 0.50
	anda = 0.5
	alcance = 10.0


func _sale(j: Jugador) -> void:
	var lado := hacia.cross(Vector3.UP)
	var pasos := CaracolCorredor.PASOS.duplicate()
	pasos.shuffle()
	for i in 3:
		var a := j.global_position + hacia * Comun.libre(j, j.global_position, hacia, 0.9, 0.35)
		var va := lado * (i - 1)
		CaracolCorredor.suelta(j, i + 1, pasos[i], a + va * (CALLE if i == 1 else Comun.libre(j, a, va, CALLE, 0.35)), hacia)
	var linea := j.global_position + hacia * 0.9
	Efectos.humo(j.get_parent(), linea + Vector3.UP * 0.1, Comun.POLVO, 7, 0.18, 2.6, 0.4, 0.3)


func muestra(padre: Node3D) -> void:
	for i in 3:
		padre.add_child(ComunMalla.pieza(CaracolPiezas.corredor(i + 1), 0.0055, CaracolPiezas.CREMA))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# tres caracoles en fila, cada uno mas adelante
	var hueco := CaracolPiezas.calado(activa)
	for i in 3:
		var p := c + r * Vector2(-0.52 + 0.40 * i, 0.62 - 0.60 * i)
		l.draw_line(p + r * Vector2(-0.46, 0.20), p + r * Vector2(0.44, 0.20), col, r * 0.17, true)
		l.draw_line(p + r * Vector2(0.40, 0.18), p + r * Vector2(0.54, -0.20), col, r * 0.11, true)
		CaracolPiezas.dibuja_espiral(l, p + r * Vector2(-0.02, -0.04), r * 0.27, col, hueco)
	return true
