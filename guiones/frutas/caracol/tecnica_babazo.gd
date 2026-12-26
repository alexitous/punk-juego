class_name TecnicaBabazo
extends MoldeToque
## Babazo: escupe un pegote. Y, por ser la que se lleva siempre puesta, la que lo hace lento: fuera de su baba anda poco mas que a la mitad; encima, corre un tercio
## mas que nadie.

const ANDA := 0.55
const CORRE := 1.33
const LEJOS := 4.4             ## donde cae, si no hay nadie


func _init() -> void:
	super("babazo", "Babazo")
	en_serie = true
	gesto = "lanza"
	sale = 0.12
	libre = 0.42
	anda = 0.7
	alcance = 8.0
	rapidez = 10.0


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var baba := CaracolBaba.hay(quien)
	quien.frena(CORRE if baba != null and baba.pisa(quien.global_position, 0.15) else ANDA, 0.1)


func _sale(j: Jugador) -> void:
	var de := j.global_position + Vector3.UP * 1.52 + hacia * 0.32
	var e := j.blanco(alcance)
	var a := j.global_position + hacia * LEJOS
	if e != null:
		a = e.global_position + Vector3.UP * e.alto * 0.7 + Comun.llano(e.velocity) * clampf(Comun.llano(e.global_position - de).length() / rapidez, 0.1, 0.7) * 0.8
	if Barrera.tapado(j, j.pecho(), de):
		de = j.pecho()
	CaracolPegote.escupe(j, de, a)


func muestra(padre: Node3D) -> void:
	Comun.muestra(padre)
	CaracolPiezas.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# un goteron que cae en su charco
	var p := PackedVector2Array()
	for q: Vector2 in SiestaMalla.curva([Vector2(0.0, -1.0), Vector2(0.42, -0.24), Vector2(0.40, 0.22), Vector2(0.0, 0.44), Vector2(-0.40, 0.22), Vector2(-0.42, -0.24)], 4):
		p.append(c + r * q)
	l.draw_colored_polygon(p, col)
	l.draw_arc(c + r * Vector2(-0.04, 0.06), r * 0.22, PI * 0.45, PI * 1.05, 10, CaracolPiezas.calado(activa), r * 0.10, true)
	var o := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		o.append(c + r * Vector2(cos(a) * (0.94 + 0.08 * sin(a * 3.0)), 0.80 + sin(a) * 0.20))
	l.draw_colored_polygon(o, col)
	return true
