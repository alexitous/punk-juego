class_name FrutaVerbena
extends RefCounted
## Fruta Verbena, nivel 1: la fiesta del pueblo en el bolsillo. Cinco habilidades. El encargo esta en docs/FRUTAS_NUEVAS.md

const LISTA := true       ## las cinco se pueden jugar: sale en la lista de frutas y la llevan los bots
const FICHA := ["Verbena", Color(0.78, 0.16, 0.42), Color(1.0, 0.82, 0.25)]   ## nombre, color de los botones y color con la habilidad en marcha
const PODER := 1

## Las que chocan con los ataques del enemigo. Las dos van a +2: hacen falta dos puntos de ventaja para ganar un choque, asi que con menos esta fruta
## no podria con nada. El matasuegras no esta: con -1 su poder seria 0, que en Choque es el de un golpe corriente. [ajuste del poder, de -1 a +2; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {
	"confeti": [2, 2, 3.6, 2.0, 0.6],
	"tarta": [2, 25, 5.0, 5.0, 0.7],
}

## Como las usa un bot; lo que falte vale lo de Tacticas.BASE
const PLAN := {
	"matasuegras": {"hasta": 2.4, "como": Tacticas.SERIE, "toques": 6, "ritmo": 0.34, "peso": 2.4, "mueve": "persigue"},
	"confeti": {"desde": 0.8, "hasta": 4.4, "peso": 1.4},
	"globos": {"hasta": 7.0, "como": Tacticas.MANTEN, "dura": Vector2(1.6, 3.4), "peso": 0.7, "hace": "defiende"},
	"pinata": {"desde": 2.0, "hasta": 9.0, "peso": 1.2, "hace": "huye"},
	"tarta": {"desde": 3.0, "hasta": 11.5, "como": Tacticas.APUNTA, "dura": Vector2(0.5, 0.9), "peso": 1.6},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaMatasuegras.new(),
		TecnicaConfeti.new(),
		TecnicaGlobos.new(),
		TecnicaPinata.new(),
		TecnicaTarta.new(),
	]
