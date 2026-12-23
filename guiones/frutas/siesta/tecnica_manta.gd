class_name TecnicaManta
extends Tecnica
## Manta: mientras se mantiene pulsado se sienta tapado hasta la cabeza y se echa una siesta que cura. No se mueve; al tercer golpe se queda sin manta.

const ESPERA := 4.0            ## si la suelta el
const TIRADA := 7.0            ## si se la tiran
const ACABA := 0.24            ## lo que tarda en levantarse

var manta: SiestaManta
var _t := 0.0
var _saliendo := -1.0


func _init() -> void:
	super("manta", "Manta")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_saliendo = -1.0
	j.en_aire(true, "agacha")
	manta = SiestaManta.pon(j)
	manta.caida.connect(_se_cae.bind(j))
	Efectos.aro(j.get_parent(), j.global_position + Vector3.UP * 0.02, 1.2, SiestaMalla.LAVANDA, 0.4, 0.2)


func suelta(quien: Luchador) -> void:
	if not activa or _saliendo >= 0.0:
		return
	espera = ESPERA
	recarga = ESPERA
	if is_instance_valid(manta):
		manta.quita()
	_levanta(quien as Jugador)


## Tres golpes: se queda sin manta y despierto
func _se_cae(j: Jugador) -> void:
	if not activa or _saliendo >= 0.0:
		return
	espera = TIRADA
	recarga = TIRADA
	SiestaPlumas.suelta(j.get_parent(), j.global_position + Vector3.UP * 0.8, Vector3.UP + j.global_basis.z * 0.3)
	j.camara.sacude(0.03, 0.25)
	_levanta(j)


func _levanta(j: Jugador) -> void:
	_saliendo = 0.0
	manta = null
	j.en_aire(false)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _saliendo >= 0.0:
		_saliendo += dt
		if _saliendo >= ACABA:
			activa = false
	elif not is_instance_valid(manta):
		suelta(quien)


func paso() -> float:
	return 0.0


## Sentado: ni anda ni lo mueven
func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0) if _saliendo < 0.0 else v


func deja() -> void:
	if is_instance_valid(manta):
		manta.quita()


func muestra(padre: Node3D) -> void:
	for i in 4:
		padre.add_child(SiestaMalla.nodo(SiestaPiezas.manta(i)))
	var g := SiestaMalla.grupo(SiestaPiezas.zeta(), 1)
	g.multimesh.set_instance_transform(0, Transform3D())
	padre.add_child(g)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# un bulto tapado, con sus cuadros, y una zeta encima
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.98, 0.92), Vector2(-0.74, 0.30), Vector2(-0.56, -0.22), Vector2(-0.34, -0.56), Vector2(-0.08, -0.68), Vector2(0.20, -0.56), Vector2(0.40, -0.22), Vector2(0.60, 0.30), Vector2(0.86, 0.92), Vector2(0.52, 0.80), Vector2(0.22, 0.96), Vector2(-0.08, 0.80), Vector2(-0.40, 0.96), Vector2(-0.68, 0.80)]:
		p.append(c + q * r)
	l.draw_colored_polygon(p, col)
	var raya := Color(0.10, 0.10, 0.24, col.a * 0.55)
	for q: Array in [[-0.70, 0.36, 0.56, 0.36], [-0.52, -0.10, 0.38, -0.10], [-0.34, -0.40, -0.46, 0.78], [0.12, -0.52, 0.20, 0.80]]:
		l.draw_line(c + Vector2(q[0], q[1]) * r, c + Vector2(q[2], q[3]) * r, raya, r * 0.11, true)
	l.draw_polyline(PackedVector2Array([c + Vector2(0.50, -0.98) * r, c + Vector2(0.98, -0.98) * r, c + Vector2(0.52, -0.46) * r, c + Vector2(1.02, -0.46) * r]), col, r * 0.17, true)
	return true
