class_name Comun
extends RefCounted
## Cuentas cortas que comparten los moldes y las frutas que se montan con ellos.

const TINTA := Color(0.05, 0.04, 0.047)
const POLVO := Color(0.86, 0.80, 0.70)


static func llano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func frente(j: Jugador) -> Vector3:
	return Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))


## Hacia el blanco, adelantandose a donde estara si se le tira algo a esa rapidez; sin blanco, al frente de la camara
static func hacia(j: Jugador, alcance: float, rapidez: float, desde := Vector3.INF) -> Vector3:
	var e := j.blanco(alcance)
	if e == null:
		return frente(j)
	var d := llano(e.global_position - (j.global_position if desde == Vector3.INF else desde))
	d += llano(e.velocity) * clampf(d.length() / maxf(rapidez, 0.1), 0.0, 0.6) * 0.8
	return d.normalized() if d.length() > 0.05 else frente(j)


## Los de otro bando a los que se puede herir
static func rivales(quien: Luchador) -> Array[Luchador]:
	var hay: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != null and e.bando != quien.bando and e.en_pie() and not e.is_queued_for_deletion():
			hay.append(e)
	return hay


## El rival mas cercano a ese punto, a menos de esos metros; null, ninguno
static func cercano(quien: Luchador, donde: Vector3, alcance: float, salvo := {}) -> Luchador:
	var mejor: Luchador = null
	for e in rivales(quien):
		var d := llano(e.global_position - donde).length()
		if d < alcance and not e.oculto and not e.intocable and not salvo.has(e):
			alcance = d
			mejor = e
	return mejor


## Metros, en planta, de alguien al camino de `a` a `b`
static func lejos(e: Node3D, a: Vector3, b: Vector3) -> float:
	var p := llano(e.global_position)
	return Geometry3D.get_closest_point_to_segment(p, llano(a), llano(b)).distance_to(p)


## Metros libres hacia ahi antes de una pared (capa 1), como mucho `tope`. Deja `hueco` hasta ella
static func libre(quien: Node3D, desde: Vector3, dir: Vector3, tope: float, hueco := 0.5) -> float:
	var q := PhysicsRayQueryParameters3D.create(desde + Vector3.UP * 0.9, desde + Vector3.UP * 0.9 + dir * (tope + hueco), 1)
	var r := quien.get_world_3d().direct_space_state.intersect_ray(q)
	return tope if r.is_empty() else maxf(0.0, (llano(r["position"]) - llano(desde)).length() - hueco)


## Sacude la pantalla de quien juega, menos cuanto mas lejos
static func sacude(quien: Variant, donde: Vector3, fuerza: float, dura := 0.3) -> void:
	if is_instance_valid(quien) and quien is Jugador:
		var j := quien as Jugador
		j.camara.sacude(fuerza * clampf(1.2 - j.global_position.distance_to(donde) / 22.0, 0.25, 1.0), dura)


## Un golpe de algo que no lleva ficha (una trampa, un charco), firmado: asi cuentan los talentos y la experiencia de quien lo puso
static func hiere(quien: Luchador, id: String, e: Luchador, dano: float, dir: Vector3, fuerza := 0.0) -> void:
	Autoria.pon(quien, Autoria.FRUTA, id)
	e.recibe(dano, dir, fuerza)
	Autoria.quita()


## Lo que cae o revienta en el suelo lo hunde y agrieta las paredes de alrededor. Es lo de Destrozos.HUNDE, dicho por la fruta en vez de en aquella lista
static func hunde(ficha: Choque.Ataque, punto: Vector3, radio: float, cuanto: float) -> void:
	if Destrozos.actual != null and ficha != null and cuanto > 0.0:
		Destrozos.actual._retumba(Vector3(punto.x, maxf(punto.y, 0.0), punto.z), radio, Destrozos.fuerza(ficha.poder, ficha.poderio) * cuanto)


## La camara de quien juega se aparta mientras dure ese efecto: con el movil de pie, su espalda tapa lo que pasa delante
static func mira(efecto: Object, quien: Variant, aleja: float) -> void:
	AbismoMira.pon(efecto, AbismoMira.de(quien), aleja)


static func deja_de_mirar(efecto: Object, quien: Variant) -> void:
	AbismoMira.quita(efecto, AbismoMira.de(quien))


## La pantalla esta de pie
static func de_pie(n: Node) -> bool:
	var v := n.get_viewport().get_visible_rect().size
	return v.y > v.x


## Curva de algo que aparece de golpe y se pasa un poco
static func brinca(u: float, sobra := 0.22) -> float:
	u = clampf(u, 0.0, 1.0)
	return smoothstep(0.0, 1.0, u) + sobra * sin(u * PI)


## Una copia de todo lo comun, para compilar los dos sombreadores durante la carga. La llama `muestra` de cada habilidad, con sus propias mallas aparte
static func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(ComunTrozos.malla("cascote")))
	var b := ComunMalla.banco(ComunTrozos.malla("cascote"), 1)
	b.multimesh.set_instance_transform(0, Transform3D())
	padre.add_child(b)
	padre.add_child(ComunSuelo.marca(1.0, Color.WHITE))
	var c := MoldeCharcos.new()
	c.prepara()
	# se para ya dentro: al entrar en la escena Godot enciende solo _process y _physics_process, y sin dueño se vaciaba y se borraba antes de dibujarse
	c.ready.connect(func() -> void:
		c.set_process(false)
		c.set_physics_process(false))
	c._grupo.multimesh.visible_instance_count = 2
	for i in 2:
		c._grupo.multimesh.set_instance_transform(i, Transform3D())
		c._grupo.multimesh.set_instance_custom_data(i, Color(1.0, 0.0, 0.3, float(i)))
	padre.add_child(c)
	Efectos.humo(padre, padre.global_position, Color.WHITE, 2)
	Efectos.aro(padre, padre.global_position, 1.0, Color.WHITE)
	Apunte.muestra(padre)
