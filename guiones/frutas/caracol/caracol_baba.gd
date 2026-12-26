class_name CaracolBaba
extends MoldeCharcos
## La baba: por encima, el que lleva la fruta corre; los rivales andan a la mitad. Si come otra fruta, se seca.

const GRUPO_BABA := "caracol"
const FRENO := 0.5

var _seca := false


static func suya(j: Luchador) -> CaracolBaba:
	return MoldeCharcos.de(j, GRUPO_BABA, func() -> MoldeCharcos: return CaracolBaba.new()) as CaracolBaba


## La que haya, sin hacerla
static func hay(j: Luchador) -> CaracolBaba:
	return MoldeCharcos.busca(j, GRUPO_BABA) as CaracolBaba


func _init() -> void:
	color = CaracolPiezas.BABA
	oscuro = CaracolPiezas.BABA_OSCURA
	claro = CaracolPiezas.BABA_CLARA
	frena = FRENO


func _physics_process(dt: float) -> void:
	super(dt)
	if _seca or not is_instance_valid(quien) or not quien is Jugador or (quien as Jugador).repertorio.id_fruta == "caracol":
		return
	_seca = true
	for i in _dura.size():
		_dura[i] = minf(_dura[i], _t - _nace[i])
