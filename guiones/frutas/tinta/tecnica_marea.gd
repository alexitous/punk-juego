class_name TecnicaMarea
extends Tecnica
## Marea: levanta los brazos y desde detras de el sale una ola de tinta que arrastra todo lo que tiene delante.

const ALZA := 0.4             ## segundos con los brazos en alto antes de que salga
const BAJA := 0.38
const RECARGA := 11.0
const ALEJA := 3.0

var _t := 0.0
var _dir := Vector3.BACK
var _ola: TintaOla


func _init() -> void:
	super("marea", "Marea")


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	espera = RECARGA
	recarga = RECARGA
	_dir = Tintero.frente(j, TintaOla.RECORRE)
	j.apunta = atan2(_dir.x, _dir.z)
	j.postura(true, ALEJA, "invoca")
	j.camara.sacude(0.015, 0.5)
	_ola = TintaOla.levanta(j, _dir)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if _ola != null and _t >= ALZA:
		if is_instance_valid(_ola):
			_ola.corre()
			j.camara.sacude(0.06, 0.6)
		_ola = null
	if _t >= ALZA + BAJA:
		activa = false
		j.apunta = NAN
		j.postura(false)


## Si la pierde con los brazos en alto, la ola no llega a salir
func deja() -> void:
	if is_instance_valid(_ola):
		_ola.baja()
	_ola = null


func paso() -> float:
	return 0.12


func muestra(padre: Node3D) -> void:
	TintaOla.muestra(padre)
	TintaRastro.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# ola que se riza, con gotas en la punta
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.98, 0.74), Vector2(-0.90, 0.30), Vector2(-0.68, -0.22), Vector2(-0.34, -0.62), Vector2(0.08, -0.80), Vector2(0.48, -0.70), Vector2(0.76, -0.42), Vector2(0.84, -0.06), Vector2(0.62, -0.26), Vector2(0.44, -0.34), Vector2(0.50, -0.06), Vector2(0.28, -0.28), Vector2(0.10, -0.20), Vector2(0.0, 0.06), Vector2(0.10, 0.38), Vector2(0.42, 0.62), Vector2(0.98, 0.74)]:
		p.append(c + q * r)
	lienzo.draw_colored_polygon(p, col)
	lienzo.draw_circle(c + Vector2(r * 0.66, r * 0.16), r * 0.10, col)
	lienzo.draw_circle(c + Vector2(r * 0.90, r * 0.28), r * 0.07, col)
	lienzo.draw_circle(c + Vector2(r * 0.44, r * 0.26), r * 0.07, col)
	return true
