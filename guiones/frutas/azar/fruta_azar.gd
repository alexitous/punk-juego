class_name FrutaAzar
extends RefCounted
## Fruta Azar, nivel 5: dados, naipes y ruleta: tan buena como la suerte de quien la lleva. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Azar", Color(0.10, 0.42, 0.28), Color(0.98, 0.80, 0.30)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 5

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {}


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("dados", "Dados", false),
		Tecnica.new("naipes", "Naipes", false),
		Tecnica.new("ruleta", "Ruleta", false),
		Tecnica.new("cambiazo", "Cambiazo", false),
		Tecnica.new("bote", "Bote", false),
	]
