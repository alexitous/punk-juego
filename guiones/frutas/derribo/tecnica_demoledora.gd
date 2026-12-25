class_name TecnicaDemoledora
extends MoldeToque
## Bola de derribo: llama a la grua y la bola barre al rival, de ida y de vuelta.

const LEJOS := 4.8             ## donde pasa por lo mas bajo, si no hay nadie


func _init() -> void:
	super("demoledora", "Bola de derribo")
	espera = 8.0
	gesto = "tira"
	sale = 0.12
	libre = 0.62
	anda = 0.3
	alcance = 10.0


func _sale(j: Jugador) -> void:
	var e := j.blanco(alcance)
	var lejos := LEJOS
	if e != null:
		lejos = clampf(Comun.llano(e.global_position - j.global_position).length(), 1.6, 8.0)
	# la grua no alcanza al otro lado de una pared: baja delante, y la bola le da a ella
	lejos = maxf(1.2, Comun.libre(j, j.global_position, hacia, lejos, 0.4))
	DerriboCascote.de(j)
	DerriboBola.cuelga(j, j.global_position + hacia * lejos, hacia)
	Comun.sacude(j, j.global_position, 0.015, 0.2)


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(DerriboPiezas.bola()))
	padre.add_child(ComunSuelo.sombra(1.0))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var hueco := DerriboPiezas.calado(activa)
	for i in 4:
		var p := c + r * Vector2(0.78 - 0.22 * i, -0.98 + 0.28 * i)
		l.draw_arc(p, r * 0.13, 0.0, TAU, 14, col, r * 0.09, true)
	l.draw_circle(c + r * Vector2(-0.24, 0.36), r * 0.62, col)
	l.draw_arc(c + r * Vector2(-0.24, 0.36), r * 0.40, PI * 0.95, PI * 1.55, 14, hueco, r * 0.12, true)
	for i in 3:
		l.draw_line(c + r * Vector2(0.62, 0.22 + 0.30 * i), c + r * Vector2(0.98 - 0.08 * i, 0.12 + 0.30 * i), col, r * 0.10, true)
	return true
