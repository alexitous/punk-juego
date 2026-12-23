class_name TecnicaColapso
extends Tecnica
## Colapso: un toque deja un agujero negro sobre el rival, que tira de todo y al final estalla. Mientras tira se puede usar lo demas.

const ESPERA := 16.0
const ALCANCE := 12.0
const SIN_BLANCO := 6.5
const POSE := 0.50             ## segundos con las manos por delante, sin poder hacer otra cosa

var agujero: ColapsoOrbita
var _t := 0.0
var _angulo := NAN
var _j: Jugador


func _init() -> void:
	super("colapso", "Colapso")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_j = j
	activa = true
	recarga = ESPERA
	_t = 0.0
	var b := j.blanco(ALCANCE)
	var donde := b.global_position + b.velocity * 0.2 if b != null else j.global_position + PiezasOrbita.frente(j) * SIN_BLANCO
	donde.y = 0.0
	var d := donde - j.global_position
	_angulo = PiezasOrbita.mira(j, atan2(d.x, d.z))
	j.postura(true, 3.0, "empuja")
	agujero = ColapsoOrbita.new()
	agujero.quien = j
	agujero.position = donde
	j.get_parent().add_child(agujero)
	j.camara.sacude(0.03, 0.4)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= POSE:
		_acaba(quien as Jugador)


func _acaba(j: Jugador) -> void:
	activa = false
	j.postura(false)
	PiezasOrbita.deja_de_mirar(j, _angulo)


func deja() -> void:
	if activa:
		_acaba(_j)


func paso() -> float:
	return 0.25


func muestra(padre: Node3D) -> void:
	ColapsoOrbita.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.12)
	# el agujero y tres brazos que se enroscan en el
	lienzo.draw_circle(c, r * 0.34, col)
	lienzo.draw_arc(c, r * 0.52, 0.0, TAU, 36, col, g * 0.8, true)
	for k in 3:
		var p := PackedVector2Array()
		var w := PackedVector2Array()
		for i in 13:
			var s := i / 12.0
			var a := TAU * k / 3.0 + s * 1.9
			var q := c + Vector2.from_angle(a) * r * (0.52 + 0.62 * s)
			var n := Vector2.from_angle(a) * r * 0.10 * (1.0 - s) + Vector2.from_angle(a) * 0.6
			p.append(q + n)
			w.append(q - n)
		w.reverse()
		p.append_array(w)
		lienzo.draw_colored_polygon(p, col)
	return true
