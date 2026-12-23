class_name FrutaAbismo
extends RefCounted
## Fruta Abismo, nivel 8: lo que vive en el fondo del mar. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Abismo", Color(0.04, 0.30, 0.36), Color(0.55, 0.98, 0.80)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 8

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
## La burbuja choca cuando revienta: mientras dura es una defensa
const ATAQUES := {
	"medusas": [-1, 2, 5.0, 2.4, 0.6], "presion": [0, 2, 6.0, 3.0, 0.6], "tentaculos": [1, 30, 6.0, 6.0, 2.6],
	"burbuja": [0, 40, 2.6, 2.6, 0.6], "ballena": [2, 2, 6.0, 6.0, 1.2],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"medusas": {"desde": 1.5, "hasta": 8.5, "como": Tacticas.SERIE, "toques": 4, "ritmo": 0.42, "peso": 1.4},
	"presion": {"desde": 1.5, "hasta": 11.5, "atrapa": true},
	"tentaculos": {"desde": 2.0, "hasta": 11.0, "como": Tacticas.APUNTA, "dura": Vector2(0.45, 0.75)},
	"burbuja": {"hasta": 5.0, "como": Tacticas.MANTEN, "dura": Vector2(1.3, 2.6), "hace": "defiende", "mueve": "persigue"},
	"ballena": {"desde": 2.0, "hasta": 12.0, "peso": 1.3},
}


static func tecnicas() -> Array[Tecnica]:
	return [TecnicaMedusas.new(), TecnicaPresion.new(), TecnicaTentaculos.new(), TecnicaBurbuja.new(), TecnicaBallena.new()]
