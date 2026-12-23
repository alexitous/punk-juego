class_name FrutaPendulo
extends RefCounted
## Fruta Pendulo: control del tiempo: frenar, congelar, volver atras. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaAguja.new(),
		TecnicaRemanso.new(),
		TecnicaRebobina.new(),
		Tecnica.new("pausa", "Pausa", false),
		Tecnica.new("campanada", "Campanada", false),
	]
