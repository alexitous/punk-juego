class_name FrutaPliego
extends RefCounted
## Fruta Pliego, nivel 3: papel que se dobla solo. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Pliego", Color(0.80, 0.25, 0.18), Color(0.95, 0.84, 0.62)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 3

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {}


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("avion", "Avión", false),
		Tecnica.new("abanico", "Abanico", false),
		Tecnica.new("caja", "Caja", false),
		Tecnica.new("grulla", "Grulla", false),
		Tecnica.new("tigre", "Tigre de papel", false),
	]
