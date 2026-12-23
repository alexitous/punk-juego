extends SceneTree
## Carga todos los guiones y dice cuales no compilan. pruebas/compila.sh


func _initialize() -> void:
	var malos := 0
	for base: String in ["res://guiones", "res://pruebas"]:
		malos += _mira(base)
	print("COMPILA ", "TODO BIEN" if malos == 0 else "%d MAL" % malos)
	quit(1 if malos else 0)


func _mira(carpeta: String) -> int:
	var malos := 0
	for d in DirAccess.get_directories_at(carpeta):
		malos += _mira(carpeta + "/" + d)
	for f in DirAccess.get_files_at(carpeta):
		if f.ends_with(".gd"):
			var g := load(carpeta + "/" + f) as GDScript
			if g == null or not g.can_instantiate():
				print("NO COMPILA ", carpeta, "/", f)
				malos += 1
	return malos
