class_name TecnicaEnsaladera
extends MoldeApunta
## Ensaladera: se apunta y, al soltar, cae boca abajo del cielo.


func _init() -> void:
	super("ensaladera", "Ensaladera")
	espera = 14.0
	radio = 1.65
	alcance = 11.0
	color = MacedoniaPiezas.CORAL
	postura = "invoca"
	aleja = 2.4
	libre = 0.5


func _lanza(j: Jugador, donde: Vector3) -> void:
	MacedoniaEnsaladera.lanza(j, donde)


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(MacedoniaPiezas.ensaladera()))
	padre.add_child(ComunMalla.pieza(MacedoniaPiezas.cucharon()))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# ensaladera boca abajo y el cucharon encima
	var p := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		p.append(c + r * Vector2(-0.10 + cos(a) * 0.82, 0.66 + sin(a) * 0.92))
	l.draw_colored_polygon(p, col)
	l.draw_line(c + r * Vector2(-1.02, 0.72), c + r * Vector2(0.82, 0.72), col, r * 0.20, true)
	l.draw_line(c + r * Vector2(-0.34, -0.36), c + r * Vector2(0.14, -0.36), col, r * 0.18, true)
	l.draw_line(c + r * Vector2(0.30, -0.42), c + r * Vector2(1.02, -1.00), col, r * 0.15, true)
	l.draw_circle(c + r * Vector2(0.30, -0.44), r * 0.24, MacedoniaPiezas.calado(activa))
	l.draw_circle(c + r * Vector2(0.32, -0.48), r * 0.20, col)
	return true
