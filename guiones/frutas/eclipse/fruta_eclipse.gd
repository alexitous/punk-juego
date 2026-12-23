class_name FrutaEclipse
extends RefCounted
## Fruta Eclipse, nivel 9: el sol y la luna. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := false      ## true cuando las cinco se pueden jugar: entonces sale en la lista de frutas y la llevan los bots
const FICHA := ["Eclipse", Color(0.10, 0.08, 0.16), Color(1.0, 0.76, 0.26)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 9

## Las que chocan con los ataques del enemigo: [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {
	"fulgor": [-1, 2, 5.0, 2.5, 0.5], "menguante": [0, 2, 5.5, 3.2, 0.5], "mediodia": [1, 2, 5.0, 5.0, 0.7],
	"totalidad": [2, 480, 6.0, 5.0, 0.7],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"fulgor": {"desde": 1.5, "hasta": 12.0, "como": Tacticas.SERIE, "toques": 3, "ritmo": 0.46, "peso": 1.4},
	"menguante": {"desde": 1.5, "hasta": 10.0, "peso": 1.2},
	"aureola": {"hasta": 12.0, "como": Tacticas.MANTEN, "dura": Vector2(1.2, 2.4), "hace": "defiende"},
	"mediodia": {"desde": 2.5, "hasta": 13.0, "como": Tacticas.APUNTA, "dura": Vector2(0.45, 0.8), "peso": 1.2},
	"totalidad": {"hasta": 10.0, "peso": 1.5},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaFulgor.new(),
		TecnicaMenguante.new(),
		TecnicaAureola.new(),
		TecnicaMediodia.new(),
		TecnicaTotalidad.new(),
	]
