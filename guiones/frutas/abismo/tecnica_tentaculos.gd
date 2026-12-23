class_name TecnicaTentaculos
extends Tecnica
## Tentaculos: se apunta manteniendo pulsado y, al soltar, se abre alli un charco del que salen cinco tentaculos que azotan durante tres segundos.

const ALCANCE := 12.0
const RECARGA := 10.0
const LIBRE := 0.55            ## segundos tras soltar en que ya puede hacer otra cosa
const TOQUE := 0.22            ## si se suelta antes, va derecho al blanco
const ALEJA := 2.2

var charco: AbismoTentaculos
var _apunte: Apunte
var _t := 0.0
var _soltado := false
var _angulo := NAN


func _init() -> void:
	super("tentaculos", "Tentáculos")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_soltado = false
	_t = 0.0
	_angulo = NAN
	_apunte = Apunte.crea(j, AbismoTentaculos.RADIO, FrutaAbismo.FICHA[1].lightened(0.15), ALCANCE)
	j.postura(true, ALEJA, "invoca")


func suelta(quien: Luchador) -> void:
	if not activa or _soltado:
		return
	var j := quien as Jugador
	var donde := j.global_position + j.global_basis.z * 4.0
	if is_instance_valid(_apunte):
		donde = _apunte.punto()
		_apunte.queue_free()
	_apunte = null
	var e := j.blanco(ALCANCE)
	if e != null and _t < TOQUE:
		donde = e.global_position + e.velocity * 0.4
	_soltado = true
	_t = 0.0
	recarga = espera
	charco = AbismoTentaculos.new()
	charco.quien = j
	charco.position = Vector3(donde.x, 0.0, donde.z)
	j.get_parent().add_child(charco)
	j.postura(false)
	j.gesto("tira")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	var hacia := j.global_position
	if _soltado:
		hacia = charco.global_position if is_instance_valid(charco) else hacia
	elif is_instance_valid(_apunte):
		hacia = _apunte.punto()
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
	AbismoTentaculos.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# tres tentaculos que salen de un charco y se enroscan
	for k in 3:
		var x: float = [-0.52, 0.02, 0.54][k]
		var s: float = [-1.0, 1.0, 1.0][k]
		var alto: float = [0.98, 1.34, 0.90][k]
		var eje := PackedVector2Array()
		var a := -PI * 0.5
		var p := Vector2(x, 0.62)
		for i in 15:
			eje.append(p)
			var u := i / 14.0
			a += s * (0.02 + 0.62 * smoothstep(0.45, 1.0, u))
			p += Vector2.from_angle(a) * alto / 14.0
		for i in 14:
			var g := lerpf(0.30, 0.09, i / 13.0)
			l.draw_line(c + r * eje[i], c + r * eje[i + 1], col, r * g, true)
			l.draw_circle(c + r * eje[i + 1], r * g * 0.5, col)
	var suelo := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		suelo.append(c + r * Vector2(cos(a) * 1.02, 0.70 + sin(a) * 0.22))
	l.draw_colored_polygon(suelo, col)
	return true
