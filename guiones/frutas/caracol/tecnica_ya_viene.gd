class_name TecnicaYaViene
extends MoldeToque
## Ya viene: llama a un caracol gigante. Sale a un lado del rival y le cruza por encima: de lado es como mejor se le ve venir.

const ANTES := 3.4             ## metros antes del rival a los que sale
const CRUZA := 1.15            ## radianes que se aparta su camino de la mirada
const LEJOS := 4.6


func _init() -> void:
	super("yaviene", "Ya viene")
	espera = 16.0
	gesto = "tira"
	sale = 0.22
	libre = 0.60
	anda = 0.4
	alcance = 11.0


func _sale(j: Jugador) -> void:
	var e := j.blanco(alcance)
	var meta := Comun.llano(e.global_position) if e != null else Comun.llano(j.global_position) + hacia * Comun.libre(j, j.global_position, hacia, LEJOS, 0.8)
	# por el lado en que quepa mejor
	var mejor := -1.0
	var va := hacia
	for s: float in [1.0, -1.0]:
		var d := hacia.rotated(Vector3.UP, CRUZA * s)
		var hay := Comun.libre(j, meta, -d, ANTES, 0.9)
		if hay > mejor + 0.2:
			mejor = hay
			va = d
	CaracolGigante.llama(j, meta - va * maxf(0.4, mejor), va)


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(CaracolPiezas.gigante(), 0.0055, CaracolPiezas.CREMA))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var hueco := CaracolPiezas.calado(activa)
	# el caracol, enorme, y un monigote planchado delante
	l.draw_line(c + r * Vector2(-0.96, 0.56), c + r * Vector2(0.62, 0.56), col, r * 0.30, true)
	l.draw_line(c + r * Vector2(0.48, 0.52), c + r * Vector2(0.70, -0.22), col, r * 0.26, true)
	for x: float in [0.60, 0.92]:
		l.draw_line(c + r * Vector2(0.70, -0.20), c + r * Vector2(x, -0.78), col, r * 0.10, true)
		l.draw_circle(c + r * Vector2(x, -0.82), r * 0.14, col)
	CaracolPiezas.dibuja_espiral(l, c + r * Vector2(-0.22, -0.14), r * 0.68, col, hueco)
	l.draw_line(c + r * Vector2(0.30, 0.94), c + r * Vector2(1.04, 0.94), col, r * 0.13, true)
	return true
