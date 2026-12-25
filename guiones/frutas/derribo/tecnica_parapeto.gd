class_name TecnicaParapeto
extends MoldeManten
## Parapeto: se cubre tras una valla de obra llena de cascote. Al soltar, la empuja.

var valla: DerriboParapeto


func _init() -> void:
	super("parapeto", "Parapeto")
	espera = 9.0
	dura = 3.0
	minimo = 0.22
	anda = 0.35
	postura = "empuja"
	aleja = 1.0


func _empieza(j: Jugador) -> void:
	DerriboCascote.de(j)
	var e := j.blanco(12.0)
	if e != null:
		var d := Comun.llano(e.global_position - j.global_position)
		j.apunta = atan2(d.x, d.z)
	valla = DerriboParapeto.planta(j)


func _mantiene(j: Jugador, _dt: float) -> void:
	if not is_instance_valid(valla) or not valla.vivo:
		acaba(j, true)
		return
	var e := j.blanco(12.0)
	var d := Comun.llano(e.global_position - j.global_position) if e != null else Comun.frente(j)
	if d.length() > 0.2:
		j.apunta = atan2(d.x, d.z)


func _suelta(j: Jugador, bien: bool) -> void:
	j.apunta = NAN
	var esta := is_instance_valid(valla) and valla.vivo
	if esta:
		valla.quita()
		if bien:
			var hacia := j.global_basis.z
			DerriboEmpuje.empuja(j, j.global_position + hacia * Comun.libre(j, j.global_position, hacia, DerriboParapeto.DELANTE, 0.2), hacia)
			j.gesto("lanza")
	valla = null


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(DerriboPiezas.valla()))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var hueco := DerriboPiezas.calado(activa)
	for y: float in [-0.62, -0.06]:
		l.draw_rect(Rect2(c + r * Vector2(-0.98, y), r * Vector2(1.96, 0.38)), col)
		for i in 3:
			var x := -0.66 + 0.58 * i
			l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(x, y), c + r * Vector2(x + 0.24, y), c + r * Vector2(x + 0.04, y + 0.38), c + r * Vector2(x - 0.20, y + 0.38)]), hueco)
	for x: float in [-0.70, 0.70]:
		l.draw_line(c + r * Vector2(x, -0.62), c + r * Vector2(x, 0.92), col, r * 0.15, true)
	for q: Array in [[-0.32, 0.74, 0.24], [0.14, 0.70, 0.29], [0.46, 0.82, 0.17]]:
		l.draw_circle(c + r * Vector2(q[0], q[1]), r * float(q[2]), col)
	reloj(l, c, r, col)
	return true
