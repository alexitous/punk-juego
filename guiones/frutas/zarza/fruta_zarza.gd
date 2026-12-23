class_name FrutaZarza
extends RefCounted
## Fruta Zarza: plantas con espinas: control de la zona, torretas y curacion. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("latigo", "Látigo", false),
		Tecnica.new("vaina", "Vaina", false),
		Tecnica.new("cepo", "Cepo", false),
		Tecnica.new("jardin", "Jardín", false),
		Tecnica.new("fauces", "Fauces", false),
	]
