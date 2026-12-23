class_name FrutaNimbo
extends RefCounted
## Fruta Nimbo: tormenta: rayos que saltan, viento y velocidad. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("chispazo", "Chispazo", false),
		Tecnica.new("vendaval", "Vendaval", false),
		Tecnica.new("centella", "Centella", false),
		Tecnica.new("nube", "Nube", false),
		Tecnica.new("tormenta", "Tormenta", false),
	]
