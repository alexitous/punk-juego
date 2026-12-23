class_name FrutaNimbo
extends RefCounted
## Fruta Nimbo: tormenta: rayos que saltan, viento y velocidad. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaChispazo.new(),
		TecnicaVendaval.new(),
		Tecnica.new("centella", "Centella", false),
		Tecnica.new("nube", "Nube", false),
		Tecnica.new("tormenta", "Tormenta", false),
	]
