class_name TrazosNimbo
extends RefCounted
## Dibujos de los iconos de Nimbo y utilidades cortas que comparten sus habilidades.

const RAYO := [Vector2(0.34, -1.0), Vector2(-0.58, 0.18), Vector2(-0.08, 0.18), Vector2(-0.34, 1.0), Vector2(0.58, -0.18), Vector2(0.08, -0.18)]


static func rayo(lienzo: CanvasItem, c: Vector2, r: float, col: Color, giro := 0.0) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in RAYO:
		p.append(c + (q * r).rotated(giro))
	lienzo.draw_colored_polygon(p, col)


## Nube de tres bolas con la panza plana; `c` es el centro de la panza
static func nube(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	lienzo.draw_circle(c + Vector2(-r * 0.52, -r * 0.30), r * 0.32, col)
	lienzo.draw_circle(c + Vector2(r * 0.02, -r * 0.50), r * 0.46, col)
	lienzo.draw_circle(c + Vector2(r * 0.56, -r * 0.33), r * 0.35, col)
	lienzo.draw_rect(Rect2(c + Vector2(-r * 0.55, -r * 0.34), Vector2(r * 1.13, r * 0.36)), col)


## Donde tiene ahora esa mano
static func mano(j: Jugador, hueso := "hand_r") -> Vector3:
	var esq := j.transforma.get_skeleton()
	return esq.global_transform * esq.get_bone_global_pose(esq.find_bone(hueso)).origin


static func frente(j: Jugador) -> Vector3:
	return Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))


## Enemigos en pie a esa distancia del punto (en el suelo), del mas cercano al mas lejano
static func cerca(quien: Luchador, punto: Vector3, alcance: float) -> Array[Luchador]:
	var hay: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando != quien.bando and e.en_pie() and llano(e.global_position - punto).length() < alcance:
			hay.append(e)
	hay.sort_custom(func(a: Luchador, b: Luchador) -> bool: return llano(a.global_position - punto).length_squared() < llano(b.global_position - punto).length_squared())
	return hay


static func llano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Hay una barrera de otro entre los dos puntos. Solo mira: no cuenta como golpe. Las que tambien son ataques no tapan: choca con ellas
static func tapado(quien: Luchador, a: Vector3, b: Vector3, radio := 0.0) -> bool:
	for n in quien.get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno != quien and q.bloquea() and not q.es_ataque() and not q.corta(a, b, radio).is_empty():
			return true
	return false


## Linea de viento con un rizo al final. giro: -1 se riza hacia arriba, 1 hacia abajo
static func soplo(lienzo: CanvasItem, desde: Vector2, largo: float, rizo: float, giro: float, col: Color, g: float) -> void:
	var p := PackedVector2Array([desde])
	var c := desde + Vector2(largo, giro * rizo)
	for i in 13:
		var a := i / 12.0 * 4.3
		var r := rizo * (1.0 - 0.35 * i / 12.0)
		p.append(c + Vector2(sin(a) * r, -giro * cos(a) * r))
	lienzo.draw_polyline(p, col, g, true)


## Arco alrededor del icono con lo que queda de una habilidad que se mantiene
static func queda(lienzo: CanvasItem, c: Vector2, r: float, col: Color, parte: float) -> void:
	lienzo.draw_arc(c, r * 1.42, -PI / 2.0, -PI / 2.0 + TAU * clampf(parte, 0.0, 1.0), 40, col, maxf(4.0, r * 0.14), true)
