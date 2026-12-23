class_name FrutaHilvan
extends RefCounted
## Fruta Hilvan, nivel 4: costura: aguja, hilo y tijera. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := true       ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Hilván", Color(0.72, 0.13, 0.20), Color(0.86, 0.89, 0.92)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 4

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {
	"puntada": [-1, 2, 2.2, 1.3, 0.5],
	"enhebra": [0, 2, 6.0, 3.0, 0.6],
	"acerico": [1, 30, 6.0, 6.0, 0.8],
	"tijera": [2, 2, 5.0, 5.0, 0.7],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"puntada": {"hasta": 2.6, "como": Tacticas.SERIE, "ritmo": 0.32, "toques": 3, "peso": 1.5, "mueve": "persigue"},
	"enhebra": {"desde": 1.5, "hasta": 10.0, "peso": 1.3},
	"remiendo": {"hasta": 12.0, "hace": "defiende"},
	"acerico": {"desde": 2.0, "hasta": 11.0, "como": Tacticas.APUNTA, "dura": Vector2(0.45, 0.8)},
	"tijera": {"desde": 1.0, "hasta": 10.0, "peso": 1.3},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaPuntada.new(),
		TecnicaEnhebra.new(),
		TecnicaRemiendo.new(),
		TecnicaAcerico.new(),
		TecnicaTijera.new(),
	]
