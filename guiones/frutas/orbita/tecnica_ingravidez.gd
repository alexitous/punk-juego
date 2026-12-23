class_name TecnicaIngravidez
extends Tecnica
## Ingravidez: se apunta manteniendo pulsado y, al soltar, en ese sitio deja de haber gravedad durante dos segundos. Luego vuelve de golpe.

const ESPERA := 10.0
const ALCANCE := 13.0
const PASO := 0.6              ## mientras apunta
const TOQUE := 0.22            ## si se suelta antes, va derecha al blanco
const MIRA := 0.35

var apunte: Apunte
var _t := 0.0
var _mira := 0.0
var _angulo := NAN
var _j: Jugador


func _init() -> void:
	super("ingravidez", "Ingravidez")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	_j = quien as Jugador
	activa = true
	_t = 0.0
	apunte = Apunte.crea(_j, IngravidezOrbita.RADIO, PiezasOrbita.COBALTO, ALCANCE)
	_j.postura(true, 2.0, "alza")


func suelta(quien: Luchador) -> void:
	if not activa:
		return
	var j := quien as Jugador
	var b := j.blanco(ALCANCE)
	var donde := b.global_position + b.velocity * IngravidezOrbita.NACE if b != null and _t < TOQUE else apunte.punto()
	donde.y = 0.0
	recarga = ESPERA
	_deja_de_apuntar(j)
	_encara(j, donde)
	_mira = MIRA
	j.gesto("lanza")
	var z := IngravidezOrbita.new()
	z.quien = j
	z.position = donde
	j.get_parent().add_child(z)
	j.camara.sacude(0.015, 0.2)


func _deja_de_apuntar(j: Jugador) -> void:
	activa = false
	if is_instance_valid(apunte):
		apunte.queue_free()
	apunte = null
	j.postura(false)


func _encara(j: Jugador, donde: Vector3) -> void:
	var d := donde - j.global_position
	if PiezasOrbita.llano(d).length() > 0.2:
		_angulo = PiezasOrbita.mira(j, atan2(d.x, d.z))


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if activa:
		_t += dt
		_encara(j, apunte.global_position)
	elif _mira > 0.0:
		_mira -= dt
		if _mira <= 0.0:
			PiezasOrbita.deja_de_mirar(j, _angulo)


func deja() -> void:
	if activa:
		_deja_de_apuntar(_j)
		_mira = 0.1
	if _mira > 0.0:
		_mira = 0.0
		PiezasOrbita.deja_de_mirar(_j, _angulo)


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	IngravidezOrbita.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.15)
	# uno tumbado en el aire, con los brazos y las piernas sueltos, encima de un aro en el suelo
	var d := Vector2.from_angle(-0.35)
	var n := d.orthogonal()
	var medio := c + Vector2(0.0, -r * 0.42)
	lienzo.draw_circle(medio + d * r * 0.66, r * 0.25, col)
	lienzo.draw_line(medio + d * r * 0.34, medio - d * r * 0.28, col, r * 0.36, true)
	for s: float in [-1.0, 1.0]:
		lienzo.draw_line(medio - d * r * 0.22 + n * r * 0.08 * s, medio - d * r * 0.98 + n * r * (0.30 * s - 0.05), col, g * 1.2, true)
		lienzo.draw_line(medio + d * r * 0.28 + n * r * 0.10 * s, medio + d * r * (0.12 - 0.10 * s) + n * r * 0.62 * s, col, g, true)
	var p := PackedVector2Array()
	for i in 33:
		p.append(c + Vector2(cos(TAU * i / 32.0) * r * 1.08, r * 0.82 + sin(TAU * i / 32.0) * r * 0.27))
	lienzo.draw_polyline(p, col, g, true)
	return true
