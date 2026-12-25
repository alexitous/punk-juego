class_name FrutaMacedonia
extends RefCounted
## Fruta Macedonia, nivel 2: cada lanzamiento es una fruta distinta. El encargo esta en docs/FRUTAS_NUEVAS_2.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Macedonia", Color(0.78, 0.20, 0.27), Color(0.99, 0.85, 0.36)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 2

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
## Van a +1: con menos chocarian en tablas hasta con lo mas flojo que hay
const ATAQUES := {
	"frutazo": [1, 2, 5.0, 2.6, 0.9],
	"mediasandia": [1, 40, 2.2, 1.4, 0.6],
	"cocotero": [1, 2, 4.0, 4.0, 0.7],
	"ensaladera": [2, 2, 4.5, 4.5, 0.7],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"frutazo": {"desde": 1.0, "hasta": 10.0, "como": Tacticas.SERIE, "toques": 3, "ritmo": 0.46, "peso": 1.4},
	"cascaras": {"desde": 1.5, "hasta": 7.0, "peso": 1.1},
	"mediasandia": {"hasta": 9.0, "como": Tacticas.MANTEN, "dura": Vector2(2.2, 3.8), "hace": "cura", "mueve": "quieto"},
	"cocotero": {"desde": 1.0, "hasta": 11.0, "peso": 1.2},
	"ensaladera": {"desde": 1.5, "hasta": 11.0, "como": Tacticas.APUNTA, "dura": Vector2(0.4, 0.7), "atrapa": true},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaFrutazo.new(),
		TecnicaCascaras.new(),
		TecnicaMediasandia.new(),
		TecnicaCocotero.new(),
		TecnicaEnsaladera.new(),
	]
