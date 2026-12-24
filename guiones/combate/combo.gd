class_name Combo
extends Tecnica
## Golpes fisicos encadenados: cada toque da el siguiente, y el ultimo empuja mas. Con Sin tocar llegan mas alla del brazo.

## animacion, segundo del impacto, segundo en que ya se puede encadenar, dano, empuje
const PASOS := [["golpe1", 0.24, 0.42, 6.0, 1.6], ["golpe2", 0.30, 0.50, 8.0, 2.2], ["golpe1", 0.22, 0.40, 6.0, 1.6], ["golpe2", 0.30, 0.62, 14.0, 7.5]]
const ALCANCE := 1.55
const SALE := 0.15            ## segundos antes del impacto en que el brazo ya va hacia delante

var _paso := -1
var _t := 0.0
var _dado := false
var _otro := false
var _pausa := 0.0
var _ficha: Choque.Ataque     ## solo choca si quien pega tiene temple: ese es su poder
var _presto := 1.0            ## lo que annade su velocidad


func _init() -> void:
	super("golpe", "Golpe")
	rama = Autoria.CUERPO


func puede() -> bool:
	return lista   # pulsar durante un golpe encadena el siguiente


func pulsa(quien: Luchador) -> void:
	if activa:
		_otro = true
	else:
		_empieza(quien, _paso + 1 if _pausa > 0.0 else 0)


func _empieza(quien: Luchador, i: int) -> void:
	_paso = i % PASOS.size()
	_t = 0.0
	_dado = false
	_otro = false
	activa = true
	var j := quien as Jugador
	j.encara(3.0)
	_presto = j.presteza()
	j.golpea(PASOS[_paso][0], _presto)
	_ficha = Choque.suelto(j, "golpe", j.temple, _anula.bind(j), Choque.GOLPE)


## Otro ataque se lo ha llevado: el golpe no llega
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	_dado = true
	Choque.recula(j, punto)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_pausa = maxf(0.0, _pausa - dt)
	if not activa:
		return
	_t += dt * _presto
	var p: Array = PASOS[_paso]
	if not _dado and _t >= p[1] - SALE:
		_ficha.arco(quien.global_position, quien.global_basis.z, ALCANCE + 0.3, 0.35)
	if not _dado and _t >= p[1]:
		_dado = true
		if _ficha.ahora():
			_ficha.vivo = false
			_pega(quien, p[3], p[4])
	if _t >= p[2]:
		if _otro:
			_empieza(quien, _paso + 1)
		else:
			activa = false
			_pausa = 0.35


func _pega(quien: Luchador, dano: float, fuerza: float) -> void:
	var frente := quien.global_basis.z
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == quien.bando or not e.en_pie():
			continue
		var d := e.global_position - quien.global_position
		d.y = 0.0
		if d.length() < ALCANCE + e.radio and d.normalized().dot(frente) > 0.35:
			if Barrera.detiene(quien.get_tree(), quien.pecho(), e.pecho(), 0.0, quien, 1.0, _ficha) == null:
				e.recibe(dano, d, fuerza)
				Efectos.chispas(quien.get_parent(), e.pecho() - d.normalized() * 0.3, -d.normalized(), Color(1.0, 0.93, 0.7), 10)
	if quien.dotes != null and quien.dotes.t.v("lejos") > 0.0:
		quien.dotes.voluntad.sin_tocar(dano, fuerza, ALCANCE)


func paso() -> float:
	return 0.25


## Con el id de siempre lo dibuja la botonera
func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return id != "golpe" and IconosTalentos.pinta(l, ["puno", "soplo"], c, r, col)
