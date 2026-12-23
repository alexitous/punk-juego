class_name TecnicaRemanso
extends Tecnica
## Remanso: se apunta manteniendo pulsado y, al soltar, deja una burbuja donde el tiempo casi no corre.

const ALCANCE := 14.0
const PASO := 0.6            ## mientras apunta

var apunte: Apunte
var _mira := 0.0
var _angulo := NAN


func _init() -> void:
	super("remanso", "Remanso")
	espera = 10.0


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	apunte = Apunte.crea(j, PenduloRemanso.RADIO, PenduloPiezas.AZUL, ALCANCE)
	j.postura(true, 1.4, "alza")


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
	donde.y = 0.0
	apunte.queue_free()
	apunte = null
	_encara(j, donde)
	_mira = 0.35
	j.gesto("lanza")
	var r := PenduloRemanso.new()
	r.quien = j
	r.position = donde
	r.rotation.y = j.camara.guinada   # las doce, hacia donde mira la camara
	j.get_parent().add_child(r)


func _encara(j: Jugador, donde: Vector3) -> void:
	var d := donde - j.global_position
	_angulo = PenduloPiezas.mira(j, atan2(d.x, d.z))


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if activa:
		_encara(j, apunte.global_position)
	elif _mira > 0.0:
		_mira -= dt
		if _mira <= 0.0:
			PenduloPiezas.deja_de_mirar(j, _angulo)


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	PenduloRemanso.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	# media cupula con un reloj parado dentro y el suelo debajo
	var p := c + Vector2(0.0, r * 0.52)
	lienzo.draw_arc(p, r * 1.05, PI, TAU, 36, col, g, true)
	lienzo.draw_line(p + Vector2(-r * 1.15, 0.0), p + Vector2(r * 1.15, 0.0), col, g, true)
	for i in 5:
		var d := Vector2.from_angle(PI + PI * (i + 1) / 6.0)
		lienzo.draw_line(p + d * r * 0.74, p + d * r * 0.90, col, g * 0.8, true)
	lienzo.draw_line(p, p + Vector2.from_angle(-PI / 2.0 - 0.75) * r * 0.42, col, g * 1.5, true)
	lienzo.draw_line(p, p + Vector2.from_angle(-PI / 2.0 + 0.35) * r * 0.66, col, g, true)
	lienzo.draw_circle(p, g * 1.3, col)
	return true
