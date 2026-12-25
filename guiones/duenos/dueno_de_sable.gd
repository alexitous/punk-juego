class_name DuenoDeSable
extends Dueno
## Lo comun a los que mandan en una isla sin tener fruta y pelean con el sable (Cabo, Comandante): su ropa, el arma en la mano y las tomas.

var ropa := "marine"           ## la de Uniforme


func _init() -> void:
	super()
	primera = "sable"
	arsenal = Arsenal.new(self)


func _ready() -> void:
	add_child(arsenal.mira)
	super()


func _carga_modelo() -> void:
	_piel = Uniforme.pintura(ropa)
	_modelo = Uniforme.viste(_piel, ropa)
	_pinturas = [_piel]
	arsenal.cuelga(_modelo)


func _prepara_animacion() -> void:
	arsenal.toma_bibliotecas(_modelo)
	super()
	arsenal.engancha(_arbol, true)


## Lo que sabe hacer: con el sable, y lo que canta
func _saberes() -> Array:
	return [[TecnicaSable.new()], []]


func _equipa(_id: String) -> void:
	for t in repertorio.fisico + repertorio.fruta:
		t.deja()
	var s := _saberes()
	repertorio.fisico.assign(s[0])
	repertorio.fruta.assign(s[1])
	repertorio.id_fruta = ""
	repertorio.nombre_fruta = ""
	repertorio.modo = Repertorio.Modo.FISICO
	arsenal.empunna(Arsenal.SABLE)
	cambia_poderio()


## Con lo que aprende no cambia de postura: sigue con el sable en la mano
func _pon_posturas() -> void:
	pass


## Sin las tecnicas de su rama, que la primera pone el sable a la altura de una fruta; ni temple, que al azar unas visitas esquivaria y otras caeria a la primera
func _aprende(t: Talentos) -> void:
	t.sigue_plan(Escalafon._plan(RamaEspadas, false))


func color() -> Color:
	return Marine.AZUL


func _limpia() -> void:
	super()
	arsenal.limpia()
