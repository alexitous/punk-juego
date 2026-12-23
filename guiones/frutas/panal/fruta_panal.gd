class_name FrutaPanal
extends RefCounted
## Fruta Panal: barreras de celdas hexagonales de vidrio. Cinco habilidades. De momento solo el domo; las demas ocupan su hueco en la interfaz.

const NOMBRE := "Panal"


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaDomo.new(),
		Tecnica.new("muro", "Muro", false),
		Tecnica.new("ariete", "Muro lanzado", false),
		Tecnica.new("prensa", "Domo aplastante", false),
		Tecnica.new("quinta", "Por decidir", false),
	]
