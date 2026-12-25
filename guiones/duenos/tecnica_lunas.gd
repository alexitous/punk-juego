class_name TecnicaLunas
extends Tecnica
## Medias lunas: tres cortes que vuelan en abanico a ras del suelo. Entre uno y otro se cabe. Desde la segunda fase suelta detras otros dos, por los huecos de los primeros.

const SALE := 0.30             ## segundos del gesto al primero
const SEGUNDA := 0.42          ## y de la primera tanda a la otra
const ACABA := 0.45
const ABRE := 0.42             ## radianes entre uno y otro
const LEJOS := 15.0
const ANCHO := 0.85
const DANO := 10.0
const PODER := 4
const RECARGA := 4.2

var _t := 0.0
var _van := 0
var _tandas := 1


func _init() -> void:
	super("lunas", "Medias lunas")
	rama = Autoria.ESPADAS
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var m := quien as Dueno
	activa = true
	_t = 0.0
	_van = 0
	_tandas = 1 if m.fase == 0 else 2
	m.encara(16.0)
	m.gesto("tajo1")


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var m := quien as Dueno
	var antes := _t
	_t += dt
	if _van < _tandas and _t >= SALE + SEGUNDA * _van:
		for g: float in ([-ABRE, 0.0, ABRE] if _van == 0 else [-ABRE * 0.5, ABRE * 0.5]):
			_lanza(m, g)
		_van += 1
	if _tandas > 1 and antes < SALE + 0.12 and _t >= SALE + 0.12:
		m.encara(16.0)
		m.gesto("tajo2")
	if _t >= SALE + SEGUNDA * (_tandas - 1) + ACABA:
		_acaba()


func _lanza(m: Dueno, giro: float) -> void:
	var l := MediaLuna.lanza(m, DANO, LEJOS, ANCHO, PODER, id, 4.0)
	l._hacia = m.global_basis.z.rotated(Vector3.UP, giro)
	l.velocidad = l._hacia * MediaLuna.RAPIDEZ
	l.position = m.global_position + Vector3.UP * MediaLuna.ALTO + l._hacia * 0.6
	l.basis = Basis(Vector3.UP, atan2(l._hacia.x, l._hacia.z)).scaled_local(Vector3.ONE * ANCHO)
	l.reset_physics_interpolation()


func _acaba() -> void:
	activa = false
	recarga = RECARGA


func deja() -> void:
	activa = false


func paso() -> float:
	return 0.0


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["medialuna"], p, r, col)
