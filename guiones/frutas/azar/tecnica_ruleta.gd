class_name TecnicaRuleta
extends AzarTecnica
## Ruleta: se apunta manteniendo pulsado y, al soltar, se abre en el suelo una ruleta con el rival encima.

const ALCANCE := 13.0
const PASO := 0.6            ## mientras apunta

var apunte: Apunte


func _init() -> void:
	super("ruleta", "Ruleta")
	espera = 10.0


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_de = j
	activa = true
	apunte = Apunte.crea(j, AzarPiezas.FUERA, AzarPiezas.ORO, ALCANCE)
	j.postura(true, 1.6, "alza")


func suelta(quien: Luchador) -> void:
	if not activa:
		return
	var j := quien as Jugador
	activa = false
	recarga = espera
	j.postura(false)
	# en un toque rapido el aro no ha llegado aun: vale el blanco
	var b := j.blanco(ALCANCE)
	var donde := b.global_position if b != null else apunte.punto()
	donde.y = maxf(0.0, j.global_position.y) if b == null else maxf(0.0, minf(b.global_position.y, j.global_position.y))
	_quita_apunte()
	_vuelve(j, donde - j.global_position)
	_retira(j, 2.2, AzarRuleta.DURA + 0.7)
	j.gesto("lanza")
	var r := AzarRuleta.new()
	r.quien = j
	r.principal = b
	r.position = donde
	j.get_parent().add_child(r)


func _quita_apunte() -> void:
	if is_instance_valid(apunte):
		apunte.queue_free()
	apunte = null


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if activa:
		_vuelve(quien as Jugador, apunte.global_position - quien.global_position)


func paso() -> float:
	return PASO


func deja() -> void:
	super()
	if activa and is_instance_valid(_de):
		_de.postura(false)
	activa = false
	_quita_apunte()


func muestra(padre: Node3D) -> void:
	AzarRuleta.muestra(padre)


## Rueda de ocho gajos, uno si y otro no, con su bola
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	lienzo.draw_arc(c, r * 0.98, 0.0, TAU, 44, col, g, true)
	for i in 4:
		var a := PI * 0.5 * i + 0.2
		var p := PackedVector2Array()
		for k in 5:
			p.append(c + Vector2.from_angle(a + PI * 0.25 * k / 4.0) * r * 0.78)
		for k in 5:
			p.append(c + Vector2.from_angle(a + PI * 0.25 * (4 - k) / 4.0) * r * 0.27)
		lienzo.draw_colored_polygon(p, col)
	lienzo.draw_circle(c, r * 0.14, col)
	lienzo.draw_circle(c + Vector2.from_angle(-PI * 0.32) * r * 0.62, r * 0.17, col)
	return true
