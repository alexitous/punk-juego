class_name Combo
extends Tecnica
## Golpes fisicos encadenados: cada toque da el siguiente, y el ultimo empuja mas. Con talentos de temple puede tener mas golpes, ir mas deprisa o
## acabar en un remate que alcanza a todos los de alrededor.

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
var _pasos := PASOS           ## los suyos: con la lluvia de punos, dos mas
var _ritmo := 1.0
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
	_con_dotes(quien as Jugador)
	_paso = i % _pasos.size()
	_t = 0.0
	_dado = false
	_otro = false
	activa = true
	var j := quien as Jugador
	j.encara(3.0)
	_presto = j.presteza()
	j.golpea(_pasos[_paso][0], _ritmo * _presto)
	_ficha = Choque.suelto(j, "golpe", j.temple, _anula.bind(j), Choque.GOLPE)


## Los golpes que da ahora. Los del final de la cadena son siempre los mismos: los de mas van en medio
func _con_dotes(j: Jugador) -> void:
	var lluvia := j.dotes != null and j.dotes.t.tiene("lluvia")
	if lluvia == (_ritmo > 1.0):
		return
	_ritmo = 1.0 + float(RamaTemple.N["lluvia_ritmo"]) if lluvia else 1.0
	_pasos = PASOS.slice(0, 2) + PASOS.slice(0, RamaTemple.N["lluvia_golpes"]) + PASOS.slice(2) if lluvia else PASOS


## Otro ataque se lo ha llevado: el golpe no llega
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	_dado = true
	Choque.recula(j, punto)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_pausa = maxf(0.0, _pausa - dt)
	if not activa:
		return
	_t += dt * _ritmo * _presto
	var p: Array = _pasos[_paso]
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
	if _paso == _pasos.size() - 1 and quien.dotes != null and quien.dotes.t.tiene("remate"):
		_retumba(quien, dano)


## El remate de campana: el ultimo golpe alcanza tambien a los de alrededor, y los aturde a todos
func _retumba(quien: Luchador, dano: float) -> void:
	var radio: float = RamaTemple.N["remate_radio"]
	Efectos.aro(quien.get_parent(), quien.global_position + quien.global_basis.z * 0.7, radio, RamaTemple.COLOR, 0.4, 0.3)
	Efectos.humo(quien.get_parent(), quien.global_position + quien.global_basis.z * 0.7 + Vector3.UP * 0.1, Color(0.80, 0.74, 0.66), 8, 0.2, 3.0, 0.5, 0.5)
	(quien as Jugador).camara.sacude(0.05, 0.25)
	for e in Cuchillas.al_alcance(quien, radio):
		if Barrera.detiene(quien.get_tree(), quien.pecho(), e.pecho(), 0.0, quien, 1.0, _ficha) != null:
			continue
		var d := e.global_position - quien.global_position
		e.recibe(dano * float(RamaTemple.N["remate_parte"]), d, 3.0)
		e.aturde(RamaTemple.N["remate_aturde"])


func paso() -> float:
	return 0.25
