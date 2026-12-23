class_name FrutaGeoda
extends RefCounted
## Fruta Geoda: cristal: fuerza bruta y aguante. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaPunos.new(),
		TecnicaGrieta.new(),
		TecnicaCoraza.new(),
		TecnicaPrisma.new(),
		Tecnica.new("menhir", "Menhir", false),
	]
