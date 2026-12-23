class_name ZarzaFauces
extends Tecnica
## Fauces: se apunta manteniendo pulsado y, al soltar, brota alli una planta carnivora que se cierra sobre lo que haya.

const ALCANCE := 13.0
const RECARGA := 12.0
const ACABA := 0.50              ## segundos ocupado despues de soltar
const ALEJA := 1.4

var apunte: Apunte
var boca: ZarzaBoca

var _t := -1.0                   ## desde que suelta; -1 mientras apunta


func _init() -> void:
	super("fauces", "Fauces")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = -1.0
	apunte = Apunte.crea(j, ZarzaBoca.RADIO, ZarzaMalla.FLOR, ALCANCE)
	j.postura(true, ALEJA, "alza")


func suelta(quien: Luchador) -> void:
	if not activa or _t >= 0.0:
		return
	var j := quien as Jugador
	_t = 0.0
	recarga = espera
	var donde := apunte.punto()
	var e := j.blanco(ALCANCE)   # con un toque rapido el aro aun no ha llegado
	if e != null:
		donde = Vector3(e.global_position.x, 0.0, e.global_position.z) + e.velocity * Vector3(0.15, 0.0, 0.15)
	apunte.queue_free()
	apunte = null
	j.postura(false)
	var d := donde - j.global_position
	d.y = 0.0
	d = d.normalized() if d.length() > 0.1 else j.global_basis.z
	j._encarar = atan2(d.x, d.z)
	ZarzaGesto.lanza(j, "planta", 0.30, 2.3)
	boca = ZarzaBoca.new()
	boca.quien = j
	boca.hacia = d
	boca.position = donde
	# la bisagra casi hacia quien mira: las dos valvas se ven de perfil
	boca.rotation.y = atan2(-d.z, d.x) + deg_to_rad(24.0)
	j.get_parent().add_child(boca)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	if _t < 0.0:
		if is_instance_valid(apunte):   # mira hacia donde apunta
			var d := apunte.punto() - j.global_position
			if j.entrada == null or j.entrada.vector == Vector2.ZERO:
				j.rumbo = lerp_angle(j.rumbo, atan2(d.x, d.z), 1.0 - exp(-10.0 * dt))
		return
	_t += dt
	if _t >= ACABA:
		activa = false
		ZarzaGesto.deja(j, "planta")


func paso() -> float:
	return 0.55 if _t < 0.0 else 0.0


func muestra(padre: Node3D) -> void:
	ZarzaBoca.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# boca abierta de perfil: dos valvas con dientes y el tallo
	for s: float in [-1.0, 1.0]:
		var p := PackedVector2Array()
		for i in 9:
			var a := lerpf(0.10, 1.0, i / 8.0) * PI * 0.52
			p.append(c + r * Vector2(s * (0.12 + 0.98 * sin(a)), 0.42 - 1.02 * (1.0 - cos(a)) - 0.10))
		var q := PackedVector2Array()
		for i in 9:
			var a := lerpf(1.0, 0.10, i / 8.0) * PI * 0.52
			q.append(c + r * Vector2(s * (0.08 + 0.68 * sin(a)), 0.28 - 1.02 * (1.0 - cos(a)) - 0.12))
		l.draw_colored_polygon(p + q, col)
		for i in 4:
			var o: Vector2 = q[i * 2]
			var n := (c + r * Vector2(0.0, -0.55) - o).normalized()
			l.draw_colored_polygon(PackedVector2Array([o + n.orthogonal() * r * 0.11, o + n * r * 0.30, o - n.orthogonal() * r * 0.11]), col)
	l.draw_line(c + r * Vector2(0.0, 0.30), c + r * Vector2(0.0, 1.05), col, r * 0.26, true)
	return true
