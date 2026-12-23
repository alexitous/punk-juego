class_name FrutaSiesta
extends RefCounted
## Fruta Siesta, nivel 2: sueno que se contagia. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := true       ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Siesta", Color(0.23, 0.25, 0.50), Color(0.80, 0.74, 0.98)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 2

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
## El almohadazo y el bostezo van a +1: con 2 o menos no podrian ni con lo mas flojo que hay, que es un 1, y chocarian siempre en tablas
const ATAQUES := {
	"almohada": [1, 2, 1.7, 1.2, 0.5],
	"bostezo": [1, 2, 5.0, 2.6, 0.6],
	"ovejas": [1, 2, 5.0, 3.0, 1.0],
	"despertador": [2, 2, 5.0, 3.0, 0.7],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"almohada": {"hasta": 2.0, "como": Tacticas.SERIE, "toques": 2, "ritmo": 0.40, "peso": 1.4, "mueve": "persigue"},
	"bostezo": {"desde": 1.2, "hasta": 7.5, "peso": 1.2},
	"manta": {"hasta": 14.0, "como": Tacticas.MANTEN, "dura": Vector2(2.2, 4.0), "hace": "cura", "mueve": "quieto"},
	"ovejas": {"desde": 1.8, "hasta": 9.0, "peso": 1.2},
	"despertador": {"desde": 2.5, "hasta": 10.0, "como": Tacticas.APUNTA, "dura": Vector2(0.4, 0.7)},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaAlmohada.new(),
		TecnicaBostezo.new(),
		TecnicaManta.new(),
		TecnicaOvejas.new(),
		TecnicaDespertador.new(),
	]
