class_name FrutaDerribo
extends RefCounted
## Fruta Derribo, nivel 6: recoge lo que rompe del pueblo y pega con ello. El encargo esta en docs/FRUTAS_NUEVAS_2.md

const LISTA := false
const FICHA := ["Derribo", Color(0.80, 0.56, 0.08), Color(1.0, 0.86, 0.30)]
const PODER := 6

## [ajuste del poder; y para la prueba: pasos con el dedo puesto, metros al enemigo, metros al ataque de mentira, su radio]
const ATAQUES := {
	"cazo": [-1, 2, 1.8, 1.4, 0.6],
	"demoledora": [1, 2, 5.0, 4.4, 1.2],
	"martillo": [-1, 50, 1.9, 1.5, 0.6],
	"parapeto": [0, 30, 4.5, 3.2, 0.9],
	"fachada": [2, 2, 5.0, 5.0, 1.4],
}

const PLAN := {
	"cazo": {"hasta": 2.5, "como": Tacticas.SERIE, "toques": 3, "ritmo": 0.42, "peso": 1.4, "mueve": "persigue"},
	"demoledora": {"desde": 1.5, "hasta": 8.0, "peso": 1.3},
	"martillo": {"hasta": 2.3, "como": Tacticas.MANTEN, "dura": Vector2(1.2, 2.3), "peso": 1.1, "mueve": "persigue"},
	"parapeto": {"hasta": 9.0, "como": Tacticas.MANTEN, "dura": Vector2(0.8, 2.0), "hace": "defiende", "mueve": "quieto"},
	"fachada": {"desde": 1.5, "hasta": 10.0, "como": Tacticas.APUNTA, "dura": Vector2(0.35, 0.6), "peso": 1.3},
}


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaCazo.new(),
		TecnicaDemoledora.new(),
		TecnicaMartillo.new(),
		TecnicaParapeto.new(),
		TecnicaFachada.new(),
	]
