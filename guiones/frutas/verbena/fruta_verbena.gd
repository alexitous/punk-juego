class_name FrutaVerbena
extends RefCounted
## Fruta Verbena, nivel 1: la fiesta del pueblo en el bolsillo. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Verbena", Color(0.78, 0.16, 0.42), Color(1.0, 0.82, 0.25)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 1

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {}


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("matasuegras", "Matasuegras", false),
		Tecnica.new("confeti", "Confeti", false),
		Tecnica.new("globos", "Globos", false),
		Tecnica.new("pinata", "Piñata", false),
		Tecnica.new("tarta", "Tarta", false),
	]
