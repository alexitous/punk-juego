class_name Partida
extends RefCounted
## La partida guardada, en `user://`. En la web es IndexedDB: Godot la copia alli al cerrar el archivo, y sobrevive a recargar la pagina.
## Un archivo roto, de otra version o a medias no da error: se lee lo que valga y lo demas empieza de cero.

const VERSION := 1

static var archivo := "user://partida.json"      ## las pruebas usan otro: no tocan la de verdad


static func guarda(datos: Dictionary) -> bool:
	var d := datos.duplicate()
	d["version"] = VERSION
	var nuevo := archivo + ".nueva"      # se escribe aqui y luego se cambia el nombre: si se corta a medias, queda la de antes
	var f := FileAccess.open(nuevo, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	var dir := DirAccess.open("user://")
	return dir != null and dir.rename(nuevo, archivo) == OK


static func lee() -> Dictionary:
	if not FileAccess.file_exists(archivo):
		return {}
	var lector := JSON.new()      # y no JSON.parse_string, que con un archivo roto escribe un error
	if lector.parse(FileAccess.get_file_as_string(archivo)) != OK or not lector.data is Dictionary:
		return {}
	return _al_dia(lector.data)


static func borra() -> void:
	for a: String in [archivo, archivo + ".nueva"]:
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(a)


## Pasa una partida vieja a como se guardan ahora. De una version posterior a esta se lee lo que se entienda
static func _al_dia(d: Dictionary) -> Dictionary:
	return d
