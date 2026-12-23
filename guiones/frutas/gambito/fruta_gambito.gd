class_name FrutaGambito
extends RefCounted
## Fruta Gambito, nivel 6: piezas de ajedrez gigantes. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Gambito", Color(0.34, 0.12, 0.16), Color(0.96, 0.90, 0.76)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 6

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {}


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("peon", "Peón", false),
		Tecnica.new("alfil", "Alfil", false),
		Tecnica.new("caballo", "Caballo", false),
		Tecnica.new("torre", "Torre", false),
		Tecnica.new("jaque", "Jaque mate", false),
	]
