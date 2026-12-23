class_name TecnicaMediodia
extends Tecnica
## Se apunta manteniendo pulsado y, al soltar, baja un sol que se posa de golpe y deja el suelo ardiendo.

const ESPERA := 10.0
const ALCANCE := 13.0
const LIBRE := 0.50            ## segundos tras soltar en que ya puede hacer otra cosa
const TOQUE := 0.22            ## si se suelta antes, va derecho al blanco

var sol: EclipseSol
var _apunte: Apunte
var _t := 0.0
var _soltado := false
var _angulo := NAN


func _init() -> void:
	super("mediodia", "Mediodía")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_soltado = false
	_t = 0.0
	_apunte = Apunte.crea(j, EclipseSol.RADIO, EclipseComun.ORO, ALCANCE)
	j.postura(true, 2.4, "invoca")


func suelta(quien: Luchador) -> void:
	if not activa or _soltado:
		return
	var j := quien as Jugador
	var donde := _apunte.punto()
	var e := j.blanco(ALCANCE)
	if e != null and _t < TOQUE:
		donde = e.global_position + e.velocity * EclipseSol.TARDA * 0.7
	_apunte.queue_free()
	_apunte = null
	_soltado = true
	_t = 0.0
	recarga = ESPERA
	sol = EclipseSol.lanza(j, donde)
	j.postura(false)
	j.gesto("tira")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	var hacia := (sol.global_position if is_instance_valid(sol) else j.global_position) if _soltado else _apunte.punto()
	var d := hacia - j.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		_angulo = atan2(d.x, d.z)
		j.apunta = _angulo
	if _soltado and _t >= LIBRE:
		activa = false
		j.apunta = NAN
		j.deja_gesto("tira")


func paso() -> float:
	return 0.15 if _soltado else 0.6


func muestra(padre: Node3D) -> void:
	EclipseSol.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# medio sol que se posa en el suelo, con sus rayos
	var g := maxf(3.0, r * 0.14)
	var o := c + Vector2(0.0, r * 0.46)
	var p := PackedVector2Array()
	for i in 17:
		p.append(o + Vector2.from_angle(PI + PI * i / 16.0) * r * 0.50)
	lienzo.draw_colored_polygon(p, col)
	for i in 7:
		var a := PI + PI * i / 6.0
		var l := 0.52 if i % 2 == 1 else 0.40
		lienzo.draw_colored_polygon(PackedVector2Array([o + Vector2.from_angle(a - 0.17) * r * 0.64, o + Vector2.from_angle(a) * r * (0.64 + l), o + Vector2.from_angle(a + 0.17) * r * 0.64]), col)
	lienzo.draw_line(c + Vector2(-r * 1.0, r * 0.62), c + Vector2(r * 1.0, r * 0.62), col, g, true)
	lienzo.draw_line(c + Vector2(-r * 0.55, r * 0.90), c + Vector2(r * 0.55, r * 0.90), col, g, true)
	return true
