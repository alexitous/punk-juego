class_name TecnicaMandato
extends Tecnica
## Mandato: abre los brazos en cruz mientras carga, con el sello creciendo a sus pies, y al soltar los alza y su voluntad se extiende en una onda. Lo que le
## hace a cada uno lo decide la puntuacion de los dos (Voluntad.manda). Cuanta mas carga, mas lejos y mas fuerte.

const T := RamaTemple.N
const MINIMO := 0.22           ## segundos que carga como poco, aunque se suelte antes
const AGUANTA := 3.0           ## y como mucho: despues sale sola
const ABRE := 0.42             ## lo que sigue con los brazos abiertos

var _t := 0.0
var _soltado := false
var _abierto := -1.0           ## segundos desde que ha salido la onda; -1, todavia no
var _sello: SelloTemple
var _de: Jugador


func _init() -> void:
	super("mandato", "Mandato")
	rama = Autoria.CUERPO
	espera = T["mandato_recarga"]


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_de = j
	_t = 0.0
	_soltado = false
	_abierto = -1.0
	var seco := j.dotes != null and j.dotes.t.tiene("seco")
	espera = float(T["mandato_recarga"]) * (1.0 - float(T["seco_recarga"]) if seco else 1.0)
	j.postura(true, 0.6, "cruz")
	_sello = SelloTemple.carga(j)


## De 0 a 1
func carga(j: Jugador) -> float:
	var tarda: float = T["seco_carga"] if j.dotes != null and j.dotes.t.tiene("seco") else T["mandato_carga"]
	return clampf(_t / tarda, 0.0, 1.0)


func suelta(quien: Luchador) -> void:
	if not activa:
		return
	if not (quien as Jugador).puede_actuar():
		if _abierto < 0.0:      # se lo han cortado antes de salir
			_acaba(quien as Jugador, 0.4)
		return
	_soltado = true


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	if _abierto >= 0.0:
		_abierto += dt
		if _abierto >= ABRE:
			_acaba(j)
		return
	_t += dt
	if is_instance_valid(_sello):
		_sello.crece(carga(j))
	if (_soltado and _t >= MINIMO) or _t >= AGUANTA:
		_suelta_onda(j)


func _suelta_onda(j: Jugador) -> void:
	_abierto = 0.0
	var c := carga(j)
	var lejos := float(T["mandato_radio"]) * lerpf(0.55, 1.0, c)
	var fuerza := lerpf(0.45, 1.0, c)
	var eco := j.dotes != null and j.dotes.t.tiene("eco")
	if eco:
		lejos += float(T["eco_lejos"]) * c
	if is_instance_valid(_sello):
		_sello.queue_free()
	_sello = null
	j.postura(true, 0.6, "invoca")
	j.camara.sacude(0.04 + 0.06 * c, 0.4)
	Efectos.humo(j.get_parent(), j.global_position + Vector3.UP * 0.1, RamaTemple.LACRE.darkened(0.08), 14, 0.09, 6.5, 0.55, 1.6)      # gotas de lacre
	SelloTemple.onda(j, lejos, fuerza)
	if eco:
		SelloTemple.onda(j, lejos, fuerza * float(T["eco_parte"]), T["eco_tarda"])
	if c >= 1.0 and j.dotes != null and j.dotes.t.tiene("sello"):
		SelloTemple.queda(j)
	Destrozos.sacude(j.global_position + Vector3.UP * 0.8, lejos * 0.45, j, "mandato", 0.0)


func _acaba(j: Jugador, parte := 1.0) -> void:
	activa = false
	recarga = espera * parte
	j.postura(false)
	if is_instance_valid(_sello):
		_sello.queue_free()
	_sello = null


## Se la quitan a medias (cambia de talentos, de fruta o renace): que no se quede con los brazos en cruz
func deja() -> void:
	if activa and is_instance_valid(_de):
		_de.postura(false)
	activa = false
	if is_instance_valid(_sello):
		_sello.queue_free()
	_sello = null


func paso() -> float:
	return 0.3


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["sello"], c, r, col)


func muestra(padre: Node3D) -> void:
	SelloTemple.muestra(padre)
