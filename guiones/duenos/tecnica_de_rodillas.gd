class_name TecnicaDeRodillas
extends Tecnica
## La voluntad de la comandante: abre los brazos, el sello crece a sus pies y sale una onda que llega a toda la pista. Quien la recibe se arrodilla. No atraviesa una pared ni un
## pilar, que se queda hecho polvo; y a quien este pegado a ella le pasa por encima.

const CARGA := 1.25            ## segundos reuniendola
const LEJOS := 16.0
const OJO := 2.6               ## metros a su alrededor donde no da
const ACABA := 0.75
const DANO := 17.0
const ATURDE := 1.7            ## antes de lo que aguante cada uno
const PODER := 8
const RECARGA := 7.5

var _t := 0.0
var _fuera := false
var _centro := Vector3.ZERO    ## de donde ha salido la onda
var _sello: SelloTemple
var _de: Dueno


func _init() -> void:
	super("derodillas", "De rodillas")
	rama = Autoria.ESPADAS      # crece con lo que ella ha aprendido
	espera = RECARGA


## De 0 a 1
func carga() -> float:
	return clampf(_t / CARGA, 0.0, 1.0) if activa else 1.0


func pulsa(quien: Luchador) -> void:
	_de = quien as Dueno
	activa = true
	_t = 0.0
	_fuera = false
	_de.postura(true, 0.0, "cruz")
	_sello = SelloTemple.carga(_de)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if is_instance_valid(_sello):
		_sello.crece(carga())
	if not _fuera and _t >= CARGA:
		_suelta_la_onda()
	if _t >= CARGA + ACABA:
		_acaba()


func _suelta_la_onda() -> void:
	_fuera = true
	if is_instance_valid(_sello):
		_sello.queue_free()
	_sello = null
	_de.postura(true, 0.0, "invoca")
	Efectos.humo(_de.get_parent(), _de.global_position + Vector3.UP * 0.1, RamaTemple.LACRE.darkened(0.08), 14, 0.09, 6.5, 0.55, 1.6)
	_centro = _de.global_position
	var o := SelloTemple.onda(_de, LEJOS, 1.0)
	o.a_quien = _le_llega
	for e: Luchador in PliegoPapel.rivales(_de):
		var d := e.global_position - _de.global_position
		var lejos := Vector2(d.x, d.z).length()
		if e is Jugador and not e is Bot:
			(e as Jugador).camara.sacude(0.10, 0.5)
		if lejos < OJO:
			o._dados.append(e)


func _le_llega(e: Luchador, a_cubierto: bool) -> void:
	if not is_instance_valid(_de):
		return
	if a_cubierto:      # lo que lo tapa se lleva el golpe: otra vez, ya no le sirve
		var ficha := Choque.suelto(_de, id, PODER)
		Destrozos.topa(_centro + Vector3.UP * 1.1, e.pecho(), _de, ficha)
		ficha.vivo = false
		return
	var hacia := e.global_position - _centro
	Autoria.pon(_de, rama, id)
	e.recibe(DANO, hacia, 3.0)
	Autoria.quita()
	if is_instance_valid(e) and e.en_pie():
		e.aturde(ATURDE)
		e.frena(0.5, 1.6)


func _acaba() -> void:
	activa = false
	recarga = RECARGA
	if is_instance_valid(_de):
		_de.postura(false)


func deja() -> void:
	if activa and is_instance_valid(_de):
		_de.postura(false)
	activa = false
	if is_instance_valid(_sello):
		_sello.queue_free()
	_sello = null


func paso() -> float:
	return 0.0


func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["sello"], c, r, col)
