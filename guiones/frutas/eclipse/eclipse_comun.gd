class_name EclipseComun
extends RefCounted
## Lo que comparten las habilidades de Eclipse: colores, punteria, hasta donde llega algo y la fuerza que da la Totalidad.

const NEGRO := Color(0.075, 0.055, 0.12)
const ORO := Color(1.0, 0.72, 0.16)
const CLARO := Color(1.0, 0.95, 0.70)
const CARMESI := Color(0.80, 0.10, 0.16)
const HUMO := Color(0.42, 0.33, 0.44)
const EN_TOTALIDAD := &"eclipse_totalidad"     ## marca que lleva puesta quien esta en plena Totalidad
const MAS := 1.5                               ## y lo que multiplica su dano


static func dano(quien: Luchador, cuanto: float) -> float:
	return cuanto * MAS if quien.has_meta(EN_TOTALIDAD) else cuanto


## Donde tiene ahora esa mano
static func mano(j: Jugador, hueso := "hand_r") -> Vector3:
	var esq := j.transforma.get_skeleton()
	return esq.global_transform * esq.get_bone_global_pose(esq.find_bone(hueso)).origin


static func frente(j: Jugador) -> Vector3:
	return Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))


static func llano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Enemigos en pie a esa distancia del punto (en el suelo)
static func cerca(quien: Luchador, punto: Vector3, alcance: float) -> Array[Luchador]:
	var hay: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != quien and e.bando != quien.bando and e.en_pie() and not e.intocable and llano(e.global_position - punto).length() < alcance:
			hay.append(e)
	return hay


## Hay una barrera de otro entre los dos puntos. Solo mira: no cuenta como golpe
static func tapado(quien: Luchador, a: Vector3, b: Vector3) -> bool:
	for n in quien.get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno != quien and q.bloquea() and not q.es_ataque() and not q.corta(a, b, 0.0).is_empty():
			return true
	return false


## Primera pared entre los dos puntos: {} o lo que devuelve el rayo
static func pared(quien: Luchador, a: Vector3, b: Vector3) -> Dictionary:
	return quien.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


## Hasta donde llega algo recto que sale de `a` hacia `b`: la barrera o la pared mas cercana. El golpe se apunta solo a esa barrera
static func llega(quien: Luchador, a: Vector3, b: Vector3, radio: float, fuerza := 1.0, ficha: Choque.Ataque = null) -> Vector3:
	var fin := b
	var choca := pared(quien, a, b)
	if choca:
		fin = choca["position"]
	var con: Barrera = null
	for n in quien.get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno == quien or not q.bloquea() or (ficha != null and ficha.poder > 0 and q.es_ataque()):
			continue
		var c := q.corta(a, fin, radio)
		if not c.is_empty() and a.distance_to(c["punto"]) < a.distance_to(fin):
			fin = c["punto"]
			con = q
	if con != null:
		con.impacto(fin, fuerza)
		if con is Muralla:
			(con as Muralla).alcanza(a, b, quien, ficha)
	return fin


## Punto del tramo mas cercano a alguien, en planta, y a cuanto le pasa: x, z y en y los metros
static func roza(e: Luchador, a: Vector3, b: Vector3) -> Vector3:
	var p := Vector2(e.global_position.x, e.global_position.z)
	var q := Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z))
	return Vector3(q.x, p.distance_to(q), q.y)


# ---------------------------------------------------------------- iconos

## Disco con puntas alrededor: el sol o la corona
static func astro(lienzo: CanvasItem, c: Vector2, r: float, puntas: int, largo: float, col: Color, gira := 0.0) -> void:
	for i in puntas:
		var a := TAU * i / puntas + gira
		var l := largo * (1.0 if i % 2 == 0 else 0.62)
		var m := PI / puntas * 0.62
		lienzo.draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a - m) * r, c + Vector2.from_angle(a) * (r + l), c + Vector2.from_angle(a + m) * r]), col)


## Luna menguante, con los cuernos hacia `gira`
static func luna(lienzo: CanvasItem, c: Vector2, r: float, col: Color, gira := 0.0) -> void:
	var p := PackedVector2Array()
	for q in silueta_luna(r, r * 0.26, r * 0.85, 12):
		p.append(c + q.rotated(gira))
	lienzo.draw_colored_polygon(p, col)


## Contorno de una luna: un circulo de radio `r` al que muerde otro de radio `muerde` con el centro en `cx`. Los cuernos, hacia +X
static func silueta_luna(r: float, cx: float, muerde: float, pasos: int) -> PackedVector2Array:
	var x := (r * r - muerde * muerde + cx * cx) / (2.0 * cx)
	var cuerno := Vector2(x, sqrt(maxf(0.0, r * r - x * x)))
	var a := cuerno.angle()
	var b := (cuerno - Vector2(cx, 0.0)).angle()
	var p := PackedVector2Array()
	for i in pasos + 1:                      # por fuera, de un cuerno al otro
		p.append(Vector2.from_angle(lerpf(a, TAU - a, float(i) / pasos)) * r)
	for i in range(1, pasos):                # y vuelta por dentro
		p.append(Vector2(cx, 0.0) + Vector2.from_angle(lerpf(TAU - b, b, float(i) / pasos)) * muerde)
	return p


## Arco alrededor del icono con lo que queda de una habilidad que se mantiene
static func queda(lienzo: CanvasItem, c: Vector2, r: float, col: Color, parte: float) -> void:
	lienzo.draw_arc(c, r * 1.42, -PI / 2.0, -PI / 2.0 + TAU * clampf(parte, 0.0, 1.0), 40, col, maxf(4.0, r * 0.14), true)
