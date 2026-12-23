class_name TecnicaMenhir
extends Tecnica
## Menhir: se apunta manteniendo pulsado y, al soltar, cae del cielo un cristal enorme que se queda clavado. Otro toque lo hace estallar.

const ESPERA := 10.0
const ALCANCE := 13.0
const LIBRE := 0.55            ## segundos tras soltar en que ya puede hacer otra cosa
const TOQUE := 0.22            ## si se suelta antes, va derecho al blanco

var menhir: GeodaMenhir
var _apunte: Apunte
var _t := 0.0
var _soltado := false


func _init() -> void:
	super("menhir", "Menhir")
	espera = ESPERA


func en_pie() -> bool:
	return is_instance_valid(menhir) and menhir.en_pie()


func puede() -> bool:
	return lista and not activa and (en_pie() or recarga <= 0.0)


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	if en_pie():
		j.gesto("lanza")
		menhir.estalla()
		return
	activa = true
	_soltado = false
	_t = 0.0
	_apunte = Apunte.crea(j, GeodaMenhir.RADIO, GeodaCristal.COLOR_MAGENTA, ALCANCE)
	j.postura(true, 2.2, "invoca")


func suelta(quien: Luchador) -> void:
	if not activa or _soltado:
		return
	var j := quien as Jugador
	var donde := _apunte.punto()
	var e := j.blanco(ALCANCE)
	if e != null and _t < TOQUE:
		donde = e.global_position + e.velocity * GeodaMenhir.TARDA * 0.8
	_apunte.queue_free()
	_apunte = null
	_soltado = true
	_t = 0.0
	recarga = ESPERA
	menhir = GeodaMenhir.lanza(j, donde)
	j.postura(false)
	j.gesto("tira")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	var hacia := (menhir.global_position if is_instance_valid(menhir) else j.global_position) if _soltado else _apunte.punto()
	var d := hacia - j.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		j.apunta = atan2(d.x, d.z)
	if _soltado and _t >= LIBRE:
		activa = false
		j.apunta = NAN
		j.deja_gesto("tira")


func paso() -> float:
	return 0.15 if _soltado else 0.6


func muestra(padre: Node3D) -> void:
	var g := GeodaMenhir.new()
	g._monta()
	padre.add_child(g)
	g.remove_from_group(Barrera.GRUPO)
	g.set_process(false)
	g.set_physics_process(false)
	g._cristal.position = Vector3.ZERO


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# cristal que cae de punta sobre el suelo
	var g := maxf(3.0, r * 0.11)
	GeodaCristal.dibuja(lienzo, c + Vector2(0.0, -r * 0.50), c + Vector2(0.0, r * 0.66), -r * 0.74, col, 0.52)
	GeodaCristal.dibuja(lienzo, c + Vector2(0.0, -r * 0.44), c + Vector2(0.0, -r * 1.0), r * 0.74, col, 0.30)
	for s: float in [-1.0, 1.0]:
		lienzo.draw_line(c + Vector2(s * r * 0.62, -r * 0.86), c + Vector2(s * r * 0.62, -r * 0.16), col, g, true)
		lienzo.draw_line(c + Vector2(s * r * 0.30, r * 0.74), c + Vector2(s * r * 0.86, r * 0.46), col, g, true)
	lienzo.draw_line(c + Vector2(-r * 1.02, r * 0.84), c + Vector2(r * 1.02, r * 0.84), col, g * 1.2, true)
	if en_pie():
		lienzo.draw_arc(c, r * 1.45, 0.0, TAU, 40, Color(0.96, 0.68, 0.95), 7.0, true)
	return true
