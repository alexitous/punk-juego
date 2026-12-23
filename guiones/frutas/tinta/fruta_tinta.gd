class_name FrutaTinta
extends RefCounted
## Fruta Tinta: tinta viva: engano, sigilo y manchas en el suelo. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("trazo", "Trazo", false),
		Tecnica.new("charco", "Charco", false),
		Tecnica.new("buceo", "Buceo", false),
		Tecnica.new("doble", "Doble", false),
		Tecnica.new("marea", "Marea", false),
	]
