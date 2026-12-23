class_name FrutaPanal
extends RefCounted
## Fruta Panal: barreras de vidrio liso que protegen y aplastan. Cinco habilidades.

const NOMBRE := "Panal"


static func tecnicas() -> Array[Tecnica]:
	return [TecnicaDomo.new(), TecnicaMuro.new(), TecnicaAriete.new(), TecnicaPrensa.new(), TecnicaTenaza.new()]
