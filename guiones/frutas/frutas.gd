class_name Frutas
extends RefCounted
## Todas las frutas prohibidas del juego. Un personaje solo puede tener una; en el entrenamiento se cambia para probarlas.

const TODAS := ["panal", "forja"]


static func datos(id: String) -> Dictionary:
	match id:
		"forja":
			return {"nombre": FrutaForja.NOMBRE, "tecnicas": FrutaForja.tecnicas(), "color": Color(0.70, 0.30, 0.13), "activa": Color(1.0, 0.72, 0.24)}
		_:
			return {"nombre": FrutaPanal.NOMBRE, "tecnicas": FrutaPanal.tecnicas(), "color": Color(0.16, 0.55, 0.50), "activa": Color(0.76, 0.86, 0.36)}
