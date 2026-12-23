class_name Frutas
extends RefCounted
## Todas las frutas prohibidas del juego. Un personaje solo puede tener una; en el entrenamiento se cambia para probarlas.

const TODAS := ["panal", "forja", "tinta", "zarza", "pendulo", "nimbo", "geoda"]

## nombre, color de sus botones y color con la habilidad en marcha
const FICHAS := {
	"panal": ["Panal", Color(0.16, 0.55, 0.50), Color(0.76, 0.86, 0.36)],
	"forja": ["Forja", Color(0.70, 0.30, 0.13), Color(1.0, 0.72, 0.24)],
	"tinta": ["Tinta", Color(0.13, 0.12, 0.22), Color(0.66, 0.64, 0.96)],
	"zarza": ["Zarza", Color(0.20, 0.42, 0.19), Color(0.96, 0.58, 0.70)],
	"pendulo": ["Péndulo", Color(0.60, 0.46, 0.16), Color(0.62, 0.80, 0.96)],
	"nimbo": ["Nimbo", Color(0.22, 0.38, 0.66), Color(1.0, 0.83, 0.27)],
	"geoda": ["Geoda", Color(0.49, 0.25, 0.61), Color(0.96, 0.68, 0.95)],
}


static func tecnicas(id: String) -> Array[Tecnica]:
	match id:
		"forja":
			return FrutaForja.tecnicas()
		"tinta":
			return FrutaTinta.tecnicas()
		"zarza":
			return FrutaZarza.tecnicas()
		"pendulo":
			return FrutaPendulo.tecnicas()
		"nimbo":
			return FrutaNimbo.tecnicas()
		"geoda":
			return FrutaGeoda.tecnicas()
		_:
			return FrutaPanal.tecnicas()


static func datos(id: String) -> Dictionary:
	var f: Array = FICHAS[id]
	return {"nombre": f[0], "color": f[1], "activa": f[2], "tecnicas": tecnicas(id)}
