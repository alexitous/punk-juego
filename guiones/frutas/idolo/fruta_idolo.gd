class_name FrutaIdolo
extends RefCounted
## Fruta Idolo, nivel 10: un dios de piedra volcanica que despierta. No tiene cuerpo: una mascara colosal y unas manos sueltas de basalto,
## con vetas de lava y remates de oro, que imitan los gestos del personaje. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Ídolo", Color(0.24, 0.19, 0.23), Color(1.0, 0.46, 0.12)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 10

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {
	"manotazo": [-1, 2, 3.0, 1.8, 0.5],
	"palma": [1, 2, 5.0, 5.0, 0.6],
	"plegaria": [0, 30, 3.4, 3.0, 0.5],
	"mirada": [1, 90, 5.0, 3.0, 0.6],
	"despertar": [2, 2, 5.0, 5.0, 0.7],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"manotazo": {"hasta": 4.2, "como": Tacticas.SERIE, "ritmo": 0.44, "peso": 1.5, "mueve": "persigue"},
	"palma": {"desde": 2.5, "hasta": 13.0, "como": Tacticas.APUNTA, "dura": Vector2(0.45, 0.8), "peso": 1.3},
	"plegaria": {"hasta": 6.0, "como": Tacticas.MANTEN, "dura": Vector2(0.9, 2.0), "hace": "defiende", "mueve": "quieto"},
	"mirada": {"desde": 2.5, "hasta": 13.0, "como": Tacticas.MANTEN, "dura": Vector2(1.6, 2.5), "peso": 1.2},
	"despertar": {"hasta": 11.0, "peso": 1.8},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaManotazo.new(),
		TecnicaPalma.new(),
		TecnicaPlegaria.new(),
		TecnicaMirada.new(),
		TecnicaDespertar.new(),
	]
