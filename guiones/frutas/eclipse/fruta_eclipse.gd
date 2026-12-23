class_name FrutaEclipse
extends RefCounted
## Fruta Eclipse, nivel 9: el sol y la luna. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Eclipse", Color(0.10, 0.08, 0.16), Color(1.0, 0.76, 0.26)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 9

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {}


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("fulgor", "Fulgor", false),
		Tecnica.new("menguante", "Menguante", false),
		Tecnica.new("aureola", "Aureola", false),
		Tecnica.new("mediodia", "Mediodía", false),
		Tecnica.new("totalidad", "Totalidad", false),
	]
