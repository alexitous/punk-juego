class_name TecnicaPalma
extends Tecnica
## Palma: se apunta manteniendo pulsado y, al soltar, cae del cielo una mano de cinco metros. Deja su huella ardiendo en el suelo.

const ESPERA := 8.0
const ALCANCE := 14.0
const LIBRE := 0.66            ## segundos tras soltar en que ya puede hacer otra cosa
const TOQUE := 0.22            ## si se suelta antes, va derecha al blanco
const ALEJA := 2.8
const LADEA := 1.0             ## metros que se aparta la camara, para que el cuerpo no tape la mano
const LADEA_VERTICAL := 1.7    ## con la pantalla en vertical la camara solo aplica la tercera parte

var palma: IdoloPalma
var _apunte: Apunte
var _t := 0.0
var _soltado := false


func _init() -> void:
	super("palma", "Palma")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_soltado = false
	_t = 0.0
	_apunte = Apunte.crea(j, IdoloPalma.RADIO, IdoloCascotes.LAVA, ALCANCE)
	j.postura(true, ALEJA, "invoca")   # los dos brazos al cielo, a por ella
	var v := quien.get_viewport().get_visible_rect().size
	j.camara.lado = LADEA if v.x >= v.y else LADEA_VERTICAL


func suelta(quien: Luchador) -> void:
	if not activa or _soltado:
		return
	var j := quien as Jugador
	var donde := _apunte.punto() if is_instance_valid(_apunte) else j.global_position + j.global_basis.z * 4.0
	var e := j.blanco(ALCANCE)
	if e != null and _t < TOQUE:
		donde = e.global_position + e.velocity * IdoloPalma.TARDA * 0.7
	if is_instance_valid(_apunte):
		_apunte.queue_free()
	_apunte = null
	_soltado = true
	_t = 0.0
	recarga = ESPERA
	palma = IdoloPalma.lanza(j, donde)
	j.postura(false)
	j.camara.aleja = ALEJA
	j.gesto("tira")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	var hacia := j.global_position
	if _soltado and is_instance_valid(palma):
		hacia = palma.global_position
	elif not _soltado and is_instance_valid(_apunte):
		hacia = _apunte.punto()
	var d := hacia - j.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		j.apunta = atan2(d.x, d.z)
	if _soltado and _t >= LIBRE:
		activa = false
		j.apunta = NAN
		j.camara.aleja = 0.0
		j.camara.lado = 0.0
		j.deja_gesto("tira")


func paso() -> float:
	return 0.15 if _soltado else 0.6


func muestra(padre: Node3D) -> void:
	for huella: bool in [false, true]:
		var g := IdoloHuella._hazla(Transform3D.IDENTITY, IdoloMano.malla(true), huella)
		padre.add_child(g)
		g.set_physics_process(false)
		g.position = Vector3.ZERO


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# una mano que cae de punta sobre el suelo, con las rayas de la caida
	IdoloIcono.mano(lienzo, c + Vector2(0.0, -r * 0.16), r * 0.80, col, PI)
	var g := maxf(3.0, r * 0.12)
	for s: float in [-1.0, 1.0]:
		lienzo.draw_line(c + Vector2(s * r * 0.78, -r * 0.92), c + Vector2(s * r * 0.78, -r * 0.20), col, g, true)
		lienzo.draw_line(c + Vector2(s * r * 0.62, r * 0.80), c + Vector2(s * r * 1.02, r * 0.52), col, g, true)
	lienzo.draw_line(c + Vector2(-r * 0.86, r * 0.92), c + Vector2(r * 0.86, r * 0.92), col, g * 1.2, true)
	return true
