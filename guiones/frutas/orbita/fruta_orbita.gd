class_name FrutaOrbita
extends RefCounted
## Fruta Orbita, nivel 7: lunas y rocas que giran a su alrededor. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Órbita", Color(0.12, 0.20, 0.46), Color(1.0, 0.60, 0.24)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 7

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {}


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("satelite", "Satélite", false),
		Tecnica.new("anillo", "Anillo", false),
		Tecnica.new("honda", "Honda", false),
		Tecnica.new("ingravidez", "Ingravidez", false),
		Tecnica.new("colapso", "Colapso", false),
	]
