extends SceneTree
## Arranca el juego como quien juega, en la isla que se pida, y se va de ella: no se tiene que quedar nada suyo. Las demas pruebas entran entrenando, sin isla puesta, y no lo ven.
## uso: PIDE="isla=cascabel" godot --headless --path . --fixed-fps 60 -s pruebas/zarpa.gd

func _initialize() -> void:
	var juego: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(juego)
	_va(juego)


func _va(juego: Node) -> void:
	for i in 150:
		await process_frame
	var de: String = juego.viaje.donde
	var suyos := {}
	for n: Node in juego._de_la_isla:
		suyos[n.get_instance_id()] = n.get_script().resource_path.get_file() if n.get_script() != null else n.get_class()
	await juego.quita_isla()
	for i in 4:
		await process_frame
	var restos := _borrados(juego)      # en el mar: nadie se ha quedado con una lista de lo que ya no existe
	juego.pon_isla("albada" if de != "albada" else "cascabel")
	for i in 20:
		await process_frame
	var quedan := suyos.keys().filter(func(k: int) -> bool: return is_instance_id_valid(k)).map(func(k: int) -> String: return suyos[k])
	var bien: bool = suyos.size() > 1 and quedan.is_empty() and restos.is_empty() and is_instance_valid(juego.jugador) and juego.jugador.is_inside_tree()
	print("%s al irse de %s se van sus %d cosas; quedan %s%s" % ["OK   " if bien else "FALLO", de, suyos.size(), quedan, "" if restos.is_empty() else "; y en el mar, listas con lo borrado: %s" % [restos]])
	print("RESULTADO TODO BIEN" if bien else "RESULTADO 1 FALLOS")
	quit(0 if bien else 1)


## Las listas y los diccionarios que guardan nodos ya borrados, en lo que sigue vivo y en lo que cuelga de ello
func _borrados(juego: Node) -> Array:
	var mal := []
	var vistos := {}
	var por_mirar: Array = [juego]
	por_mirar.append_array(juego.find_children("*", "", true, false))
	while not por_mirar.is_empty():
		var o: Object = por_mirar.pop_back()
		if vistos.has(o.get_instance_id()) or o.get_script() == null:
			continue
		vistos[o.get_instance_id()] = true
		for p: Dictionary in o.get_property_list():
			if not p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				continue
			var x: Variant = o.get(p["name"])
			if typeof(x) == TYPE_OBJECT and is_instance_valid(x) and x is RefCounted:
				por_mirar.append(x)
			var cuales: Array = []
			if typeof(x) == TYPE_ARRAY:
				cuales = x
			elif typeof(x) == TYPE_DICTIONARY:
				cuales = (x as Dictionary).keys() + (x as Dictionary).values()
			for y: Variant in cuales:
				if typeof(y) == TYPE_OBJECT and str(y) == "<Freed Object>":
					mal.append("%s.%s" % [o.get_script().resource_path.get_file(), p["name"]])
					break
	return mal
