class_name FrutaPendulo
extends RefCounted
## Fruta Pendulo: control del tiempo: frenar, congelar, volver atras. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		Tecnica.new("aguja", "Aguja", false),
		Tecnica.new("remanso", "Remanso", false),
		Tecnica.new("rebobina", "Rebobina", false),
		Tecnica.new("pausa", "Pausa", false),
		Tecnica.new("campanada", "Campanada", false),
	]
