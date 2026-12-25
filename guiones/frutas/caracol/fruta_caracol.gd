class_name FrutaCaracol
extends RefCounted
## Fruta Caracol, nivel 1: la mas lenta del juego. Solo corre por encima de su propia baba. El encargo esta en docs/FRUTAS_NUEVAS_2.md

const LISTA := false
const FICHA := ["Caracol", Color(0.66, 0.40, 0.20), Color(0.80, 0.91, 0.50)]
const PODER := 1

## Van a +2: con menos quedarian en tablas hasta con lo mas flojo que hay
## [ajuste del poder; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {
	"babazo": [2, 2, 4.0, 2.2, 0.8],
	"carrera": [2, 2, 3.4, 2.2, 1.3],
	"yaviene": [2, 2, 4.0, 4.0, 1.2],
}

const PLAN := {
	"babazo": {"desde": 1.0, "hasta": 7.5, "como": Tacticas.SERIE, "toques": 3, "ritmo": 0.48, "peso": 1.4},
	"reptar": {"desde": 5.0, "hasta": 16.0, "como": Tacticas.MANTEN, "dura": Vector2(0.9, 1.8), "peso": 1.2, "mueve": "persigue"},
	"concha": {"hasta": 9.0, "como": Tacticas.MANTEN, "dura": Vector2(1.6, 3.4), "hace": "defiende", "mueve": "quieto"},
	"carrera": {"desde": 1.5, "hasta": 8.0, "peso": 1.2},
	"yaviene": {"desde": 1.5, "hasta": 9.0, "peso": 1.2},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaBabazo.new(),
		TecnicaReptar.new(),
		TecnicaConcha.new(),
		TecnicaCarrera.new(),
		TecnicaYaViene.new(),
	]
