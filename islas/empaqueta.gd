extends SceneTree
## Hace un paquete por isla con todo lo suyo (guiones, mallas, luz y mapas ya importados) y la lista que lee Paquetes. Lo llama exporta_web.sh, en su copia.
## godot --headless --path . -s islas/empaqueta.gd -- <carpeta de salida>


func _initialize() -> void:
	var sale: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(sale)
	var lista := {}
	var mal := false
	for isla in DirAccess.get_directories_at("res://islas"):
		var raiz := "res://islas/%s/" % isla
		if not FileAccess.file_exists(raiz + "datos.gd"):
			continue
		var p := PCKPacker.new()
		var a := sale.path_join(isla + ".pck")
		mal = p.pck_start(a) != OK or mal
		var n := 0
		for f in DirAccess.get_files_at(raiz):
			if f.ends_with(".gd"):
				mal = p.add_file(raiz + f, raiz + f) != OK or mal
				n += 1
			elif f.ends_with(".import"):
				var c := ConfigFile.new()
				mal = c.load(raiz + f) != OK or mal
				mal = p.add_file(raiz + f, raiz + f) != OK or mal
				n += 1
				for d: String in c.get_value("deps", "dest_files", []):
					mal = p.add_file(d, d) != OK or mal
					n += 1
		mal = p.flush() != OK or mal
		lista[isla] = {"bytes": FileAccess.get_file_as_bytes(a).size(), "huella": FileAccess.get_md5(a).left(12)}
		print("%s: %d archivos, %.2f MB" % [isla, n, lista[isla]["bytes"] / 1e6])
	var s := FileAccess.open("res://islas/paquetes.json", FileAccess.WRITE)
	s.store_string(JSON.stringify(lista))
	s.close()
	print("PAQUETES MAL" if mal or lista.is_empty() else "PAQUETES BIEN")
	quit(1 if mal else 0)
