class_name TecnicaTijera
extends Tecnica
## Tijera: unas tijeras de sastre de cinco metros bajan a los lados del rival y se cierran: 30 de dano, 45 si esta cosido.

const ESPERA := 10.0
const ALCANCE := 11.0          ## hasta aqui busca un rival
const DELANTE := 4.5           ## sin nadie, caen a estos metros
const SUELTA := 0.16           ## segundos tras el corte en que ya puede hacer otra cosa
const PASO := 0.4
const ALEJA := 2.3             ## metros que se retira la camara: que quepan enteras

var tijera: HilvanTijera
var _quien: Jugador
var _t := 0.0
var _mira := 0.0               ## segundos que la camara sigue lejos despues de soltarla: hasta que se van las hojas


func _init() -> void:
	super("tijera", "Tijera")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_quien = j
	_t = 0.0
	recarga = ESPERA
	var e := j.blanco(ALCANCE)
	var frente := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	var donde := e.global_position if e != null else j.global_position + frente * DELANTE
	var d := donde - j.global_position
	j.apunta = atan2(d.x, d.z)
	j.postura(true, ALEJA, "invoca")
	tijera = HilvanTijera.lanza(j, e, donde)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if not activa:
		if _mira > 0.0:
			_mira -= dt
			if _mira <= 0.0:
				_acerca(j)
		return
	_t += dt
	if _t >= HilvanTijera.AVISO - 0.12 and j._postura_meta > 0.0:   # baja los brazos con las hojas
		j.postura(false)
		j.camara.aleja = ALEJA
	if _t >= HilvanTijera.AVISO + SUELTA:
		activa = false
		j.apunta = NAN
		_mira = 0.45
		tijera = null


## Solo si la camara sigue como la dejo: otra habilidad puede haberla movido entretanto
func _acerca(j: Jugador) -> void:
	_mira = 0.0
	if is_equal_approx(j.camara.aleja, ALEJA):
		j.camara.aleja = 0.0


func deja() -> void:
	if _mira > 0.0 and _quien != null:
		_acerca(_quien)


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	HilvanTijera.muestra(padre)


## Una tijera abierta hacia arriba
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.14)
	var o := c + Vector2(0.0, r * 0.14)
	for s: float in [-1.0, 1.0]:
		var d := Vector2(0.42 * s, -1.0).normalized()
		var n := d.orthogonal() * s
		lienzo.draw_colored_polygon(PackedVector2Array([o - d * r * 0.10 - n * r * 0.10, o + d * r * 1.22, o + d * r * 0.86 + n * r * 0.17, o - d * r * 0.06 + n * r * 0.15]), col)
		lienzo.draw_line(o, o - d * r * 0.42, col, g * 1.2, true)
		var aro := PackedVector2Array()
		var q := o - d * r * 0.72 - n * r * 0.10
		for k in 21:
			var a := TAU * k / 20.0
			aro.append(q + d * cos(a) * r * 0.32 + n * sin(a) * r * 0.24)
		lienzo.draw_polyline(aro, col, g, true)
	lienzo.draw_circle(o, r * 0.10, Color(0.06, 0.05, 0.06, col.a))
	return true
