class_name TecnicaCascaras
extends MoldeToque
## Cascaras: pela tres platanos a la vez y tira las cascaras en abanico, delante del rival.

const LEJOS := 3.6             ## metros a los que caen, si no hay nadie
const SUYAS := 1.1             ## y por delante del rival, si lo hay


func _init() -> void:
	super("cascaras", "Cáscaras")
	espera = 7.0
	sale = 0.14
	libre = 0.45
	alcance = 8.0


func _sale(j: Jugador) -> void:
	var e := j.blanco(alcance)
	var medio := LEJOS
	if e != null:
		medio = clampf(Comun.llano(e.global_position - j.global_position).length() - SUYAS, 1.4, 6.0)
	var de := j.pecho() + hacia * 0.4
	for i in 3:
		var va := hacia.rotated(Vector3.UP, (i - 1) * clampf(1.5 / medio, 0.22, 0.62))
		var hasta := Comun.libre(j, j.global_position, va, medio + (0.0 if i == 1 else 0.55), 0.35)
		MacedoniaCascara.deja(j, "cascaras", de, j.global_position + va * hasta)
	j.camara.sacude(0.010, 0.2)


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(MacedoniaPiezas.cascara()))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# cascara abierta: rabo arriba y tres tiras que caen
	for s: float in [-1.0, 1.0]:
		var p := PackedVector2Array()
		for q: Vector2 in SiestaMalla.curva([Vector2(0.0, -0.36), Vector2(0.44, -0.18), Vector2(0.92, 0.34), Vector2(0.98, 0.62), Vector2(0.56, 0.36), Vector2(0.10, 0.10)], 3):
			p.append(c + r * Vector2(q.x * s, q.y))
		l.draw_colored_polygon(p, col)
	l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(-0.20, -0.30), c + r * Vector2(0.20, -0.30), c + r * Vector2(0.24, 0.36), c + r * Vector2(0.0, 0.84), c + r * Vector2(-0.24, 0.36)]), col)
	l.draw_line(c + r * Vector2(0.0, -0.30), c + r * Vector2(0.12, -0.92), col, r * 0.22, true)
	return true
