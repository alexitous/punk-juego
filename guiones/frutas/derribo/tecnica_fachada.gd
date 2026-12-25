class_name TecnicaFachada
extends MoldeApunta
## Fachada: se apunta y, al soltar, sale detras del rival y se le cae encima. Gasta todo el cascote que lleve.


func _init() -> void:
	super("fachada", "Fachada")
	espera = 16.0
	radio = 2.6
	alcance = 11.0
	color = DerriboPiezas.AMARILLO
	postura = "invoca"
	aleja = 2.8
	libre = 0.55
	adelanta = 0.30


func _lanza(j: Jugador, donde: Vector3) -> void:
	DerriboFachada.alza(j, donde, DerriboCascote.de(j).gasta())


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(DerriboPiezas.fachada()))
	padre.add_child(ComunMalla.pieza(DerriboPiezas.losas()))
	padre.add_child(ComunSuelo.crea(ComunSuelo.CARRIL, Vector2(2.0, 2.0), Color.WHITE))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var hueco := DerriboPiezas.calado(activa)
	# la fachada, vencida, y dos ventanas
	var g := func(x: float, y: float) -> Vector2: return c + r * Vector2(0.10 + x * 0.96 - y * 0.30, 0.86 - y * 0.94 - x * 0.28)
	l.draw_colored_polygon(PackedVector2Array([g.call(-0.70, 0.0), g.call(0.70, 0.0), g.call(0.70, 1.62), g.call(-0.70, 1.62)]), col)
	l.draw_line(g.call(-0.88, 1.66), g.call(0.88, 1.66), col, r * 0.22, true)
	for q: Array in [[-0.36, 0.98], [0.34, 0.98]]:
		l.draw_colored_polygon(PackedVector2Array([g.call(q[0] - 0.19, q[1]), g.call(q[0] + 0.19, q[1]), g.call(q[0] + 0.19, q[1] + 0.40), g.call(q[0] - 0.19, q[1] + 0.40)]), hueco)
	l.draw_colored_polygon(PackedVector2Array([g.call(-0.21, 0.0), g.call(0.21, 0.0), g.call(0.21, 0.62), g.call(-0.21, 0.62)]), hueco)
	return true
