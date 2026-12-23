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
	# boca abierta de perfil: dos valvas en V con los dientes hacia dentro, y el tallo
	for s: float in [-1.0, 1.0]:
		var o := Vector2(s * 0.05, 0.46)
		var largo := Vector2(s * 0.66, -0.75) * 1.42
		var fuera := Vector2(s * 0.75, 0.66)
		var p := PackedVector2Array([c + r * o])
		for i in 9:
			var u := i / 8.0
			p.append(c + r * (o + largo * (1.0 - u) + fuera * 0.44 * sin(PI * (0.10 + 0.80 * u))))
		p.insert(1, c + r * (o + largo))
		l.draw_colored_polygon(p, col)
		for i in 3:
			var q := o + largo * (0.40 + 0.25 * i)
			var d := largo.normalized() * 0.12
			l.draw_colored_polygon(PackedVector2Array([c + r * (q - d), c + r * (q - fuera * 0.36 + d * 0.8), c + r * (q + d)]), col)
	l.draw_line(c + r * Vector2(0.0, 0.40), c + r * Vector2(0.0, 1.08), col, r * 0.26, true)
	return true
