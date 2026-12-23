class_name FrutaAbismo
extends RefCounted
## Fruta Abismo, nivel 8: lo que vive en el fondo del mar. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Abismo", Color(0.04, 0.30, 0.36), Color(0.55, 0.98, 0.80)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 8

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {}


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("medusas", "Medusas", false),
		Tecnica.new("presion", "Presión", false),
		Tecnica.new("tentaculos", "Tentáculos", false),
		Tecnica.new("burbuja", "Burbuja", false),
		Tecnica.new("ballena", "Ballena", false),
	]
