class_name FrutaZarza
extends RefCounted
## Fruta Zarza: plantas con espinas: control de la zona, torretas y curacion. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		ZarzaLatigo.new(),
		ZarzaVaina.new(),
		ZarzaCepo.new(),
		Tecnica.new("jardin", "Jardín", false),
		Tecnica.new("fauces", "Fauces", false),
	]
