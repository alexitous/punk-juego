class_name TecnicaCaballo
extends Tecnica
## Caballo: se apunta manteniendo pulsado, con su ele dibujada en el suelo, y al soltar salta y cae alli.

const ESPERA := 8.0
const ALCANCE := 12.0
const LIBRE := 0.45            ## segundos tras soltar en que ya puede hacer otra cosa
const TOQUE := 0.22            ## si se suelta antes, va derecho al blanco
const DELANTE := 1.4

var _apunte: Apunte
var _t := 0.0
var _soltado := false
var _lado := 1.0
var _meta := Vector3.ZERO
var _j: Jugador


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
	j.postura(true, 2.0, "apunta")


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
	_apunte.queue_free()
	_apunte = null
	_soltado = true
	_t = 0.0
	recarga = ESPERA
	var d := GambitoMano.llano(_meta - j.global_position)
	d = d.normalized() if d.length() > 0.05 else j.global_basis.z
	GambitoCaballo.lanza(j, GambitoCaballo.ele(j.global_position + d * DELANTE, _meta, _lado))
	j.postura(false)
	j.gesto("tira")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	var d := (_meta if _soltado else _apunte.punto()) - j.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		j.apunta = atan2(d.x, d.z)
	if _soltado and _t >= LIBRE:
		activa = false
		j.apunta = NAN
		j.deja_gesto("tira")


func paso() -> float:
	return 0.25 if _soltado else 0.6


func deja() -> void:
	if is_instance_valid(_apunte):
		_apunte.queue_free()
	if activa and is_instance_valid(_j):
		activa = false
		_j.apunta = NAN
		_j.postura(false)


func muestra(padre: Node3D) -> void:
	padre.add_child(GambitoPieza.crea("caballo"))


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	GambitoTalla.dibuja(lienzo, "caballo", c + Vector2(-r * 0.10, -r * 0.06), r * 1.06, col, GambitoMano.calado(activa))
	return true
