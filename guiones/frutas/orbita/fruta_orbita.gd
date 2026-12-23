class_name FrutaOrbita
extends RefCounted
## Fruta Orbita, nivel 7: lunas y rocas que giran a su alrededor. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Órbita", Color(0.12, 0.20, 0.46), Color(1.0, 0.60, 0.24)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 7

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {
	"satelite": [-1, 2, 5.0, 4.5, 0.9],
	"anillo": [0, 40, 3.7, 3.2, 0.5],
	"honda": [0, 2, 5.0, 2.5, 0.6],
	"ingravidez": [1, 2, 5.0, 5.0, 0.6],
	"colapso": [2, 80, 5.0, 5.0, 0.6],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"satelite": {"desde": 0.0, "hasta": 9.0, "como": Tacticas.SERIE, "toques": 4, "ritmo": 0.34, "peso": 1.5},
	"anillo": {"hasta": 5.0, "como": Tacticas.MANTEN, "dura": Vector2(1.2, 2.4), "hace": "defiende"},
	"honda": {"desde": 1.0, "hasta": 7.6, "atrapa": true, "mueve": "quieto"},
	"ingravidez": {"desde": 2.5, "hasta": 12.0, "como": Tacticas.APUNTA, "dura": Vector2(0.4, 0.7), "atrapa": true},
	"colapso": {"desde": 3.0, "hasta": 11.5, "peso": 1.1},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaSatelite.new(),
		TecnicaAnillo.new(),
		TecnicaHonda.new(),
		TecnicaIngravidez.new(),
		TecnicaColapso.new(),
	]
