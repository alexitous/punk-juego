class_name TecnicaCharco
extends Tecnica
## Charco: se apunta manteniendo pulsado y, al soltar, sale un goteron en arco que abre un charco donde caiga.

enum Fase { NADA, APUNTA, TIRA }

const RECARGA := 5.0
const ALCANCE := 14.0
const TIRA := 0.10            ## segundos del gesto hasta que la bola sale de la mano
const ACABA := 0.36

var _fase := Fase.NADA
var _t := 0.0
var _apunte: Apunte
var _goteron: TintaGoteron
var _donde := Vector3.ZERO


func _init() -> void:
	super("charco", "Charco")


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_fase = Fase.APUNTA
	_apunte = Apunte.crea(j, TintaCharco.RADIO, Tintero.MIRA, ALCANCE)
	_goteron = TintaGoteron.en_mano(j)
	j.postura(true, 1.8, "alza")


func suelta(quien: Luchador) -> void:
	if _fase != Fase.APUNTA:
		return
	var j := quien as Jugador
	_fase = Fase.TIRA
	_t = 0.0
	_donde = _apunte.punto()
	_apunte.set_physics_process(false)
	j.postura(false)
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if _fase == Fase.NADA:
		return
	var j := quien as Jugador
	var d := (_apunte.punto() if _fase == Fase.APUNTA else _donde) - j.global_position
	if Vector2(d.x, d.z).length() > 0.4:
		j.apunta = atan2(d.x, d.z)
	if _fase == Fase.APUNTA:
		return
	_t += dt
	if _goteron != null and _t >= TIRA:
		_goteron.apunte = _apunte
		_goteron.cae.connect(_revienta.bind(quien))
		_goteron.vuela(_donde)
		_goteron = null
		_apunte = null
		espera = RECARGA
		recarga = RECARGA
	if _t >= ACABA:
		_fase = Fase.NADA
		activa = false
		j.apunta = NAN


static func _revienta(donde: Vector3, quien: Luchador) -> void:
	TintaCharco.abre(quien, donde)
	TintaColumna.brota(quien.get_parent(), donde, 1.25, 0.95)
	TintaSalpica.lanza(quien.get_parent(), donde + Vector3.UP * 0.1, Vector3.UP * 1.25, 6.2, 2.1, 1.0, 1.0, 0.95)
	(quien as Jugador).camara.sacude(0.04)


func paso() -> float:
	return 0.7


func muestra(padre: Node3D) -> void:
	TintaBorron.muestra(padre)
	TintaGoteron.muestra(padre)
	TintaColumna.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# gota que cae y charco de borde irregular
	Tintero.icono_gota(lienzo, c + Vector2(0.0, -r * 0.22), r * 0.33, col)
	var p := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var k := 1.0 + 0.13 * sin(a * 3.0 + 0.6) + 0.07 * sin(a * 5.0)
		p.append(c + Vector2(cos(a) * r * 0.92 * k, r * 0.55 + sin(a) * r * 0.27 * k))
	lienzo.draw_colored_polygon(p, col)
	lienzo.draw_circle(c + Vector2(-r * 0.98, r * 0.18), r * 0.09, col)
	lienzo.draw_circle(c + Vector2(r * 0.95, r * 0.14), r * 0.12, col)
	return true
