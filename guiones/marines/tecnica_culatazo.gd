class_name TecnicaCulatazo
extends Tecnica
## Culatazo: a quien se le echa encima al del fusil lo aparta de un golpe.

const ALCANCE := 1.45
const COSENO := 0.35
const DANO := 7.0
const EMPUJE := 8.0
const ATURDE := 0.30
const DURA := 0.60
const PODER := 1
const RECARGA := 1.6

var _t := 0.0
var _dado := false
var _ficha: Choque.Ataque


func _init() -> void:
	super("culatazo", "Culatazo")
	rama = Autoria.FUEGO
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var m := quien as Jugador
	activa = true
	_t = 0.0
	_dado = false
	m.encara(3.0)
	m.gesto("fusil_culatazo")
	_ficha = Choque.suelto(m, "culatazo", PODER, _anula.bind(m), Choque.GOLPE)


func _anula(punto: Vector3, _por: Choque.Ataque, m: Jugador) -> void:
	_dado = true
	Choque.recula(m, punto)


func suelta(quien: Luchador) -> void:
	if not (quien as Jugador).puede_actuar():
		activa = false


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var m := quien as Jugador
	_t += dt
	if not _dado and _t >= PosesFusil.DA - 0.10:
		_ficha.arco(m.global_position, m.global_basis.z, ALCANCE + 0.2, COSENO)
	if not _dado and _t >= PosesFusil.DA:
		_dado = true
		if _ficha.ahora():
			_ficha.vivo = false
			TecnicaSable.pega(m, ALCANCE, COSENO, DANO, EMPUJE, _ficha, func(e: Luchador) -> void: e.aturde(ATURDE))
	if _t >= DURA:
		activa = false
		recarga = RECARGA


func paso() -> float:
	return 0.25


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["culatazo"], p, r, col)
