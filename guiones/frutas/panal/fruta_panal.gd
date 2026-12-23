class_name FrutaPanal
extends RefCounted
## Fruta Panal: barreras de celdas hexagonales de vidrio. Cinco habilidades.

const NOMBRE := "Panal"


static func tecnicas() -> Array[Tecnica]:
	return [TecnicaDomo.new(), TecnicaMuro.new(), TecnicaAriete.new(), TecnicaPrensa.new(), TecnicaSendero.new()]
