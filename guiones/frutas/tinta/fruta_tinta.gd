class_name FrutaTinta
extends RefCounted
## Fruta Tinta: tinta viva: engano, sigilo y manchas en el suelo. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaTrazo.new(),
		TecnicaCharco.new(),
		TecnicaBuceo.new(),
		Tecnica.new("doble", "Doble", false),
		Tecnica.new("marea", "Marea", false),
	]
