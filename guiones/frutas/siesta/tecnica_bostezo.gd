class_name TecnicaBostezo
extends Tecnica
## Bostezo: se estira, la boca le crece en forma de O y la suelta. A quien toca le entra sueno y se lo pega a otro.

const ESPERA := 6.0
const ABRE := 0.42             ## segundos hinchando la O
const ACABA := 0.62
const BUSCA := 9.0

var aro: SiestaAro
var _t := 0.0


func _init() -> void:
	super("bostezo", "Bostezo")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	recarga = ESPERA
	j.en_aire(true, "invoca")
	j.apunta = _hacia(j)
	aro = SiestaAro.abre(j.get_parent(), j, j, 1.0, ABRE)


func _hacia(j: Jugador) -> float:
	var b := j.blanco(BUSCA)
	if b != null:
		var d := b.global_position - j.global_position
		return atan2(d.x, d.z)
	return j.camara.guinada + PI


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if aro != null:
		j.apunta = _hacia(j)
		if _t >= ABRE:
			if is_instance_valid(aro):
				aro.suelta(Vector3(sin(j.apunta), 0.0, cos(j.apunta)))
				j.camara.sacude(0.014, 0.3)
			aro = null
			j.en_aire(false)
	if _t >= ACABA:
		activa = false
		j.apunta = NAN


func paso() -> float:
	return 0.15


func muestra(padre: Node3D) -> void:
	padre.add_child(SiestaMalla.nodo(SiestaPiezas.aro()))
	padre.add_child(SiestaMalla.nodo(SiestaPiezas.gorro()))
	padre.add_child(SiestaAro.sombra(1.0))
	for m: ArrayMesh in [SiestaPiezas.aro(), SiestaPiezas.zeta()]:
		var g := SiestaMalla.grupo(m, 1)
		g.multimesh.set_instance_transform(0, Transform3D())
		padre.add_child(g)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# una O grande y dos que se van haciendo pequenas
	for q: Array in [[Vector2(-0.30, 0.18), 0.62, 0.30], [Vector2(0.52, -0.34), 0.30, 0.17], [Vector2(0.92, -0.80), 0.15, 0.11]]:
		var p := PackedVector2Array()
		for i in 29:
			var a := TAU * i / 28.0
			p.append(c + r * ((q[0] as Vector2) + Vector2(cos(a) * float(q[1]) * 0.82, sin(a) * float(q[1]))))
		l.draw_polyline(p, col, r * float(q[2]), true)
	return true
