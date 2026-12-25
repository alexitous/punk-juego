class_name DibujoUnico
extends RefCounted
## Un icono de la interfaz (circulos, arcos, lineas y poligonos) en un solo dibujo. En Godot cada draw_circle es uno, y cada arco o linea suavizados, tres: un boton con dos arcos y un borde
## salia por once, que en el mar y en la pelea van contados. Solo para lo que se pinta de vez en cuando: aqui los triangulos los echa GDScript.
##   var t := DibujoUnico.new()
##   t.circulo(Vector2.ZERO, 48.0, FONDO)
##   t.arco(Vector2.ZERO, 48.0, 0.0, TAU, 5.0, TINTA)
##   t.pinta(self)      # dentro de su _draw

const SUAVE := 1.1             ## lo que se difumina cada canto, en unidades de la interfaz

var _p := PackedVector2Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


func circulo(c: Vector2, r: float, color: Color) -> void:
	var n := clampi(roundi(r * 1.1), 14, 56)
	var b := _p.size()
	_p.append(c)
	_c.append(color)
	for k in n:
		var d := Vector2.from_angle(TAU * k / n)
		_p.append(c + d * r)
		_p.append(c + d * (r + SUAVE))
		_c.append(color)
		_c.append(Color(color, 0.0))
	for k in n:
		var s := b + 1 + k * 2
		var t := b + 1 + (k + 1) % n * 2
		_i.append_array([b, s, t, s, s + 1, t + 1, s, t + 1, t])


## Entero, si a - de llega a la vuelta
func arco(c: Vector2, r: float, de: float, a: float, ancho: float, color: Color) -> void:
	var entero := absf(a - de) >= TAU - 0.001
	var n := maxi(4, ceili(absf(a - de) * maxf(r, 12.0) / 6.5))
	var p := PackedVector2Array()
	for k in n + int(not entero):
		p.append(c + Vector2.from_angle(lerpf(de, a, float(k) / n)) * r)
	linea(p, ancho, color, entero)


## Por esos puntos, con las esquinas a inglete
func linea(p: PackedVector2Array, ancho: float, color: Color, cerrada := false) -> void:
	var n := p.size()
	var b := _p.size()
	var nada := Color(color, 0.0)
	for k in n:
		var viene := (p[k] - p[posmod(k - 1, n)]).normalized() if cerrada or k > 0 else (p[1] - p[0]).normalized()
		var va := (p[(k + 1) % n] - p[k]).normalized() if cerrada or k < n - 1 else viene
		var lado := (viene + va).normalized().orthogonal()
		lado /= maxf(0.4, lado.dot(viene.orthogonal()))
		for q: float in [-0.5 * ancho - SUAVE, -0.5 * ancho, 0.5 * ancho, 0.5 * ancho + SUAVE]:
			_p.append(p[k] + lado * q)
			_c.append(color if absf(q) <= 0.5 * ancho else nada)
	for k in n if cerrada else n - 1:
		var s := b + k * 4
		var t := b + (k + 1) % n * 4
		for f in 3:
			_i.append_array([s + f, s + f + 1, t + f + 1, s + f, t + f + 1, t + f])


func poligono(p: PackedVector2Array, color: Color) -> void:
	var b := _p.size()
	for q in p:
		_p.append(q)
		_c.append(color)
	for k in Geometry2D.triangulate_polygon(p):
		_i.append(b + k)


func pinta(en: CanvasItem) -> void:
	if not _i.is_empty():
		RenderingServer.canvas_item_add_triangle_array(en.get_canvas_item(), _i, _p, _c)
