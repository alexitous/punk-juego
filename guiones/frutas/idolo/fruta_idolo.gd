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
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"manotazo": {"hasta": 4.2, "como": Tacticas.SERIE, "ritmo": 0.44, "peso": 1.5, "mueve": "persigue"},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaManotazo.new(),
		Tecnica.new("palma", "Palma", false),
		Tecnica.new("plegaria", "Plegaria", false),
		Tecnica.new("mirada", "Mirada", false),
		Tecnica.new("despertar", "Despertar", false),
	]
