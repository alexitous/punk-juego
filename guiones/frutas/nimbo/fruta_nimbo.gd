class_name FrutaNimbo
extends RefCounted
## Fruta Nimbo: tormenta: rayos que saltan, viento y velocidad. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaChispazo.new(),
		TecnicaVendaval.new(),
		TecnicaCentella.new(),
		TecnicaNube.new(),
		Tecnica.new("tormenta", "Tormenta", false),
	]
