class_name TecnicaOvejas
extends Tecnica
## Ovejas: planta una valla a su lado y cinco ovejas la saltan en fila hacia el rival. Las cuenta con la mano y sigue a lo suyo.

const ESPERA := 9.0
const BUSCA := 11.0
const LADO := Vector2(0.80, 1.35)  ## metros a su derecha por donde salen: si no, las taparia su espalda. En vertical, menos, que se saldrian de la pantalla
const ROZA := 0.40             ## y a la derecha del rival por donde pasan: le dan igual y se ven mejor
const OCUPA := 0.42

var rebano: SiestaRebano
var _t := 0.0


func _init() -> void:
	super("ovejas", "Ovejas")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	recarga = ESPERA
	var frente := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	var b := j.blanco(BUSCA)
	var meta := j.global_position + frente * BUSCA
	if b != null:
		meta = b.global_position + b.velocity * Vector3(0.6, 0.0, 0.6)
		frente = b.global_position - j.global_position
		frente.y = 0.0
		frente = frente.normalized() if frente.length() > 0.1 else j.global_basis.z
	var derecha := frente.cross(Vector3.UP).normalized()
	var lado := clampf(tan(j.camara.medio_ancho()) * CamaraTercera.DISTANCIA * 0.78, LADO.x, LADO.y)
	var sale := j.global_position + derecha * lado - frente * 0.30
	var va := meta + derecha * ROZA - sale
	va.y = 0.0
	if va.length() < 1.6:   # encima de el: rectas al frente
		va = frente
	rebano = SiestaRebano.crea(j, sale, va)
	j._encarar = atan2(va.x, va.z)
	j.gesto("lanza")
	j.camara.sacude(0.012, 0.25)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= OCUPA:
		activa = false


func paso() -> float:
	return 0.4


func muestra(padre: Node3D) -> void:
	var g := SiestaMalla.grupo(SiestaPiezas.oveja(), 1)
	g.multimesh.set_instance_transform(0, Transform3D())
	padre.add_child(g)
	padre.add_child(SiestaMalla.nodo(SiestaPiezas.valla()))
	padre.add_child(SiestaMalla.nodo(SiestaPiezas.gorro()))
	var s := SiestaAro.sombra(1.0)
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = s.mesh
	m.multimesh.instance_count = 1
	m.multimesh.set_instance_transform(0, Transform3D())   # sin sitio no se dibuja, y entonces no se compila
	m.material_override = s.material_override
	padre.add_child(m)
	s.free()


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# oveja saltando de perfil
	var o := c + Vector2(-r * 0.10, r * 0.02)
	for q: Array in [[-0.42, 0.34, -0.80, 0.72], [-0.22, 0.38, -0.52, 0.86], [0.24, 0.38, 0.62, 0.80], [0.42, 0.32, 0.86, 0.62]]:
		l.draw_line(o + Vector2(q[0], q[1]) * r, o + Vector2(q[2], q[3]) * r, col, r * 0.15, true)
	var p := PackedVector2Array()
	for q in SiestaMalla.nube(0.52, 0.28, 9, 0.22, 0.3, 45):
		p.append(o + q * r)
	l.draw_colored_polygon(p, col)
	var cara := PackedVector2Array()
	for q: Vector2 in SiestaMalla.curva([Vector2(0.62, -0.52), Vector2(0.86, -0.56), Vector2(1.10, -0.30), Vector2(1.18, -0.08), Vector2(1.00, 0.0), Vector2(0.74, -0.12)], 3):
		cara.append(o + q * r)
	l.draw_colored_polygon(cara, Color(col.r * 0.45, col.g * 0.45, col.b * 0.55, col.a))
	l.draw_polyline(cara, col, r * 0.07, true)
	return true
