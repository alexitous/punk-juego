class_name FrutaGeoda
extends RefCounted
## Fruta Geoda: cristal: fuerza bruta y aguante. Cinco habilidades.


static func tecnicas() -> Array[Tecnica]:
	return [
		TecnicaPunos.new(),
		Tecnica.new("grieta", "Grieta", false),
		Tecnica.new("coraza", "Coraza", false),
		Tecnica.new("prisma", "Prisma", false),
		Tecnica.new("menhir", "Menhir", false),
	]
