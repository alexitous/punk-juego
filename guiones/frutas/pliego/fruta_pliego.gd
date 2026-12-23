class_name FrutaPliego
extends RefCounted
## Fruta Pliego, nivel 3: papel que se dobla solo. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Pliego", Color(0.80, 0.25, 0.18), Color(0.95, 0.84, 0.62)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 3

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio].
## El avion va a 0 y no a -1: con 2 empataria hasta con el ataque mas flojo. El abanico, a +1: con 3 empata con un disparo suelto, y devolverlo es su gracia. La caja esconde: no choca
const ATAQUES := {
	"avion": [0, 2, 5.0, 2.5, 0.6],
	"abanico": [1, 2, 2.0, 1.4, 0.5],
	"grulla": [1, 30, 7.0, 4.0, 0.6],
	"tigre": [2, 2, 6.5, 4.5, 0.7],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"avion": {"desde": 1.5, "hasta": 11.0, "como": Tacticas.SERIE, "toques": 4, "ritmo": 0.36, "peso": 1.5},
	"abanico": {"hasta": 2.3, "peso": 1.4, "mueve": "persigue"},
	"caja": {"hasta": 10.0, "como": Tacticas.MANTEN, "dura": Vector2(1.4, 3.0), "hace": "huye", "mueve": "rodea"},
	"grulla": {"desde": 4.0, "hasta": 13.0, "como": Tacticas.MANTEN, "dura": Vector2(0.5, 1.1), "mueve": "persigue"},
	"tigre": {"desde": 1.5, "hasta": 9.5, "peso": 1.2, "mueve": "quieto"},
}


static func tecnicas() -> Array[Tecnica]:
	return [TecnicaAvion.new(), TecnicaAbanico.new(), TecnicaCaja.new(), TecnicaGrulla.new(), TecnicaTigre.new()]
