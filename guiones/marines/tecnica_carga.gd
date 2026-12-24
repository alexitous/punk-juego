class_name TecnicaCarga
extends Tecnica
## Embestida: se agacha con el sable recogido a un lado, sale disparado hacia su presa y corta al pasar.

const TOMA := {"toma": "carga", "desde": 0.0, "ritmo": 0.80, "estela": [0.285, 0.400]}
const SALTA := 0.19              ## segundos de la animacion: cuando sale
const GOLPE := 0.335             ## cuando la hoja barre por delante
const FRENA := 0.42              ## y cuando se planta
const ACABA := 0.80
const METROS := Vector2(1.2, 3.8)
const METROS_PROPIOS := 5.0      ## quien juega llega mas lejos, y llega justo cuando corta: los marines se quedan cortos a proposito
const DEJA := 1.0                ## metros a los que se queda de su presa
const ALCANCE := 1.95
const COSENO := 0.10
const DANO := 8.0
const EMPUJE := 5.0
const PODER := 1
const RECARGA := 4.5

var _s := 0.0
var _dado := false
var _va := 0.0                   ## m/s
var _ficha: Choque.Ataque


func _init() -> void:
	super("carga", "Embestida")
	rama = Autoria.ESPADAS
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var m := quien as Jugador
	activa = true
	_dado = false
	_va = 0.0
	_s = -float(TOMA["ritmo"]) / Engine.physics_ticks_per_second
	_ficha = Choque.suelto(m, "carga", PODER, _anula.bind(m), Choque.GOLPE)
	m.gesto("carga")
	TecnicaSable.estela(m, TOMA, self)


func _anula(punto: Vector3, _por: Choque.Ataque, m: Jugador) -> void:
	_dado = true
	_va = 0.0
	Choque.recula(m, punto)


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba(quien as Jugador)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var m := quien as Jugador
	var antes := _s
	_s += dt * float(TOMA["ritmo"])
	if _s < SALTA:      # mientras se agacha todavia puede corregir
		m.encara(7.0)
	elif antes < SALTA:
		var b := m.blanco(9.0)
		var lejos := Vector2(b.global_position.x - m.global_position.x, b.global_position.z - m.global_position.z).length() - DEJA if b != null else METROS.x
		if m is Marine:
			_va = clampf(lejos, METROS.x, METROS.y) / ((FRENA - SALTA) / float(TOMA["ritmo"]))
		else:
			_va = clampf(lejos, METROS.x, METROS_PROPIOS) / ((GOLPE - SALTA) / float(TOMA["ritmo"]))
		Efectos.humo(m.get_parent(), m.global_position + Vector3.UP * 0.12, Color(0.86, 0.82, 0.76), 5, 0.16, 1.4, 0.5, 0.5)
	if _s >= (FRENA if m is Marine else GOLPE):
		_va = 0.0
	if not _dado and _s >= GOLPE - 0.10:
		_ficha.arco(m.global_position, m.global_basis.z, ALCANCE + 0.2, COSENO)
	if not _dado and _s >= GOLPE:
		_dado = true
		if _ficha.ahora():
			_ficha.vivo = false
			m.camara.sacude(0.020, 0.18)
			TecnicaSable.pega(m, ALCANCE, COSENO, DANO, EMPUJE, _ficha, Callable(), -0.5)
	if _s >= ACABA:
		_acaba(m)


func _acaba(m: Jugador) -> void:
	activa = false
	_va = 0.0
	recarga = RECARGA
	m.deja_gesto("carga")


func paso() -> float:
	return 0.0


func mueve(quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return v + quien.global_basis.z * _va


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["embestida"], p, r, col)
