class_name FrutaGambito
extends RefCounted
## Fruta Gambito, nivel 6: piezas de ajedrez gigantes. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := true       ## las cinco se pueden jugar: sale en la lista de frutas y la llevan los bots
const FICHA := ["Gambito", Color(0.34, 0.12, 0.16), Color(0.96, 0.90, 0.76)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 6

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {
	"peon": [-1, 2, 4.0, 2.6, 0.6],
	"alfil": [0, 2, 3.5, 2.0, 0.6],
	"caballo": [1, 2, 5.0, 5.0, 0.6],
	"torre": [0, 30, 5.0, 3.0, 0.7],
	"jaque": [2, 2, 5.0, 5.0, 0.6],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"peon": {"desde": 0.8, "hasta": 8.0, "como": Tacticas.SERIE, "toques": 3, "ritmo": 0.42, "peso": 1.4},
	"alfil": {"desde": 0.4, "hasta": 5.6, "peso": 1.3, "mueve": "persigue"},
	"caballo": {"desde": 1.2, "hasta": 11.5, "peso": 1.2, "como": Tacticas.APUNTA, "dura": Vector2(0.4, 0.75)},
	"torre": {"hasta": 9.5, "como": Tacticas.MANTEN, "dura": Vector2(1.0, 2.2), "hace": "defiende", "mueve": "quieto"},
	"jaque": {"desde": 1.5, "hasta": 12.0, "peso": 1.3},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaPeon.new(),
		TecnicaAlfil.new(),
		TecnicaCaballo.new(),
		TecnicaTorre.new(),
		TecnicaJaque.new(),
	]
