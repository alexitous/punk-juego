class_name TecnicaCaballo
extends Tecnica
## Caballo: se apunta manteniendo pulsado, con su ele dibujada en el suelo, y al soltar salta y cae alli.

const ESPERA := 8.0
const ALCANCE := 12.0
const LIBRE := 0.45            ## segundos tras soltar en que ya puede hacer otra cosa
const TOQUE := 0.22            ## si se suelta antes, va derecho al blanco
const DELANTE := 0.9           ## la ele empieza por delante y al lado de su esquina: de frente, el caballo saldria tapado
const AL_LADO := 1.25
const ALEJA := 2.8
const HOMBRO := 0.9            ## la camara se aparta para que su espalda no tape donde cae

var _apunte: Apunte
var _guia: GambitoCasillas      ## la ele en el suelo mientras apunta
var _t := 0.0
var _soltado := false
var _lado := 1.0
var _meta := Vector3.ZERO
var _j: Jugador
var _mirada := GambitoMirada.new()


func _init() -> void:
	super("caballo", "Caballo")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_j = j
	activa = true
	_soltado = false
	_t = 0.0
	_lado = -_lado
	_apunte = Apunte.crea(j, GambitoCaballo.RADIO, GambitoPieza.COLOR_GRANATE, ALCANCE)
	_guia = GambitoCasillas.guia(j.get_parent(), 16)
	j.postura(true, ALEJA, "apunta")
	j.camara.lado = -HOMBRO * _lado


func suelta(quien: Luchador) -> void:
	if not activa or _soltado:
		return
	var j := quien as Jugador
	_meta = _apunte.punto()
	var e := j.blanco(ALCANCE)
	if e != null and _t < TOQUE:
		_meta = GambitoMano.llano(e.global_position)
	if e != null:   # se adelanta un poco a donde estara
		_meta += GambitoMano.llano(e.velocity).limit_length(5.0) * GambitoCaballo.TARDA * 0.55
	_quita_guia()
	_soltado = true
	_t = 0.0
	recarga = ESPERA
	GambitoCaballo.lanza(j, _ele(j, _meta))
	j.postura(false)
	_mirada.pon(j, -HOMBRO * _lado, ALEJA, GambitoCaballo.TARDA + 0.45)
	j.gesto("tira")


## La ele que acaba ahi, empezando un poco por delante de el
func _ele(j: Jugador, donde: Vector3) -> PackedVector3Array:
	var d := GambitoMano.llano(donde - j.global_position)
	d = d.normalized() if d.length() > 0.05 else j.global_basis.z
	return GambitoCaballo.ele(j.global_position + d * DELANTE - d.cross(Vector3.UP) * AL_LADO * _lado, donde, _lado)


func _quita_guia() -> void:
	if is_instance_valid(_apunte):
		_apunte.queue_free()
	if is_instance_valid(_guia):
		_guia.queue_free()
	_apunte = null
	_guia = null


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if _soltado:
		_mirada.sigue(j, dt, self)
	if not activa:
		return
	_t += dt
	var d := (_meta if _soltado else _apunte.punto()) - j.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		j.apunta = atan2(d.x, d.z)
	if not _soltado:
		_guia.recoloca(GambitoCaballo.casillas(_ele(j, _apunte.punto())))
	elif _t >= LIBRE:
		_acaba(j)


func _acaba(j: Jugador) -> void:
	activa = false
	j.apunta = NAN
	j.deja_gesto("tira")


func paso() -> float:
	return 0.25 if _soltado else 0.6


func deja() -> void:
	_quita_guia()
	if not is_instance_valid(_j):
		return
	if activa:
		_j.postura(false)
		_j.camara.lado = 0.0
		_acaba(_j)
	if _soltado:
		_mirada.quita(_j)


func muestra(padre: Node3D) -> void:
	padre.add_child(GambitoPieza.crea("caballo", 0.0, true))


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	GambitoTalla.dibuja(lienzo, "caballo", c + Vector2(-r * 0.10, -r * 0.06), r * 1.06, col, GambitoMano.calado(activa))
	return true
