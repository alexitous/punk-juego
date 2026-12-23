class_name FrutaForja
extends RefCounted
## Fruta Forja: partes del cuerpo que se vuelven metal al rojo y toman forma de arma, de filo o de fuego. Cinco habilidades.

const NOMBRE := "Forja"


static func tecnicas() -> Array[Tecnica]:
	return [TecnicaFilo.new(), TecnicaRafaga.new(), TecnicaBombarda.new(), TecnicaTorbellino.new(), TecnicaArpon.new()]
