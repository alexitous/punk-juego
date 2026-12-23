class_name FrutaAzar
extends RefCounted
## Fruta Azar, nivel 5: dados, naipes y ruleta: tan buena como la suerte de quien la lleva. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := true       ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Azar", Color(0.10, 0.42, 0.28), Color(0.98, 0.80, 0.30)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 5

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {
	"dados": [0, 2, 5.0, 2.6, 0.6],
	"naipes": [-1, 2, 4.0, 2.2, 0.8],
	"ruleta": [1, 20, 5.0, 5.0, 0.8],
	"bote": [2, 100, 5.0, 5.0, 0.8],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"dados": {"desde": 1.5, "hasta": 7.0, "peso": 1.3},
	"naipes": {"desde": 0.8, "hasta": 7.5, "como": Tacticas.SERIE, "toques": 4, "ritmo": 0.44, "peso": 1.4},
	"ruleta": {"desde": 1.5, "hasta": 12.0, "como": Tacticas.APUNTA, "dura": Vector2(0.4, 0.7)},
	"cambiazo": {"desde": 3.0, "hasta": 12.0, "peso": 0.7},
	"bote": {"desde": 1.0, "hasta": 13.0, "peso": 1.2},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaDados.new(),
		TecnicaNaipes.new(),
		TecnicaRuleta.new(),
		TecnicaCambiazo.new(),
		TecnicaBote.new(),
	]
