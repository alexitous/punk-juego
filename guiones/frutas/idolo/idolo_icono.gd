class_name IdoloIcono
extends RefCounted
## Piezas de los iconos del Idolo: la mano de bloques y la cara de la mascara.


## Mano abierta vista por el dorso. giro en radianes
static func mano(lienzo: CanvasItem, c: Vector2, r: float, col: Color, giro := 0.0, cerrada := false) -> void:
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y).rotated(giro) * r
	var hueco := Color(0.0, 0.0, 0.0, col.a * 0.55) if col.v > 0.5 else Color(1.0, 0.94, 0.85, col.a * 0.75)
	lienzo.draw_colored_polygon(PackedVector2Array([p.call(-0.46, -0.02), p.call(0.46, -0.02), p.call(0.40, 0.62), p.call(-0.40, 0.62)]), col)
	lienzo.draw_colored_polygon(PackedVector2Array([p.call(-0.44, 0.70), p.call(0.44, 0.70), p.call(0.38, 0.96), p.call(-0.38, 0.96)]), col)
	for i in 4:
		var x := -0.36 + 0.24 * i
		var alto: float = ([0.20, 0.24, 0.24, 0.20] if cerrada else [0.70, 0.86, 0.80, 0.58])[i]
		lienzo.draw_colored_polygon(PackedVector2Array([p.call(x - 0.10, -0.07), p.call(x + 0.10, -0.07), p.call(x + 0.085, -0.07 - alto), p.call(x - 0.085, -0.07 - alto)]), col)
	if not cerrada:
		lienzo.draw_colored_polygon(PackedVector2Array([p.call(-0.42, 0.44), p.call(-0.50, 0.14), p.call(-0.90, -0.18), p.call(-0.78, 0.12)]), col)
	lienzo.draw_colored_polygon(PackedVector2Array([p.call(0.0, 0.10), p.call(0.15, 0.30), p.call(0.0, 0.50), p.call(-0.15, 0.30)]), hueco)


## Cara de la mascara, de frente. abiertos: con los ojos encendidos
static func cara(lienzo: CanvasItem, c: Vector2, r: float, col: Color, abiertos := true) -> void:
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * r
	var hueco := Color(0.0, 0.0, 0.0, col.a * 0.62) if col.v > 0.5 else Color(1.0, 0.94, 0.85, col.a * 0.8)
	for i in 5:
		var x := -0.52 + 0.26 * i
		var alto: float = [0.28, 0.42, 0.62, 0.42, 0.28][i]
		lienzo.draw_colored_polygon(PackedVector2Array([p.call(x - 0.10, -0.52), p.call(x + 0.10, -0.52), p.call(x + 0.09 + x * 0.15, -0.52 - alto), p.call(x - 0.09 + x * 0.15, -0.52 - alto)]), col)
	lienzo.draw_colored_polygon(PackedVector2Array([p.call(-0.74, -0.46), p.call(0.74, -0.46), p.call(0.70, 0.36), p.call(0.40, 0.98), p.call(-0.40, 0.98), p.call(-0.70, 0.36)]), col)
	for s: float in [-1.0, 1.0]:
		if abiertos:
			lienzo.draw_colored_polygon(PackedVector2Array([p.call(s * 0.12, -0.06), p.call(s * 0.60, -0.24), p.call(s * 0.56, 0.10), p.call(s * 0.24, 0.12)]), hueco)
		else:
			lienzo.draw_line(p.call(s * 0.14, 0.04), p.call(s * 0.60, -0.08), hueco, maxf(2.0, r * 0.10), true)
	lienzo.draw_line(p.call(-0.34, 0.56), p.call(0.34, 0.56), hueco, maxf(2.0, r * 0.12), true)
