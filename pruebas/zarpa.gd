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
	juego.pon_isla("albada" if de != "albada" else "cascabel")
	for i in 20:
		await process_frame
	var quedan := suyos.keys().filter(func(k: int) -> bool: return is_instance_id_valid(k)).map(func(k: int) -> String: return suyos[k])
	var bien: bool = suyos.size() > 1 and quedan.is_empty() and is_instance_valid(juego.jugador) and juego.jugador.is_inside_tree()
	print("%s al irse de %s se van sus %d cosas; quedan %s" % ["OK   " if bien else "FALLO", de, suyos.size(), quedan])
	print("RESULTADO TODO BIEN" if bien else "RESULTADO 1 FALLOS")
	quit(0 if bien else 1)
