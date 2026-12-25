extends SceneTree
## Hace un paquete por isla con todo lo suyo (guiones, mallas, luz y mapas ya importados), otro con la gente que no sale en Albada (Uniforme.APARTE) y la lista que lee
## Paquetes. Lo llama exporta_web.sh, en su copia.
## godot --headless --path . -s islas/empaqueta.gd -- <carpeta de salida>

var _sale := ""
var _lista := {}
var _mal := false


func _initialize() -> void:
	_sale = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_sale)
	for isla in DirAccess.get_directories_at("res://islas"):
		var raiz := "res://islas/%s/" % isla
		if FileAccess.file_exists(raiz + "datos.gd"):
			_empaqueta(isla, Array(DirAccess.get_files_at(raiz)).map(func(f: String) -> String: return raiz + f))
	var gente := []
	for n: String in load("res://guiones/marines/uniforme.gd").APARTE:
		for f: String in ["res://personaje/%s.glb.import" % n, "res://personaje/%s.png.import" % n]:
			if FileAccess.file_exists(f):
				gente.append(f)
	_empaqueta("gente", gente)
	var s := FileAccess.open("res://islas/paquetes.json", FileAccess.WRITE)
	s.store_string(JSON.stringify(_lista))
	s.close()
	print("PAQUETES MAL" if _mal or _lista.size() < 2 else "PAQUETES BIEN")
	quit(1 if _mal else 0)


## Los guiones tal cual, y de lo importado, su ficha y lo que salio de ella
func _empaqueta(cual: String, archivos: Array) -> void:
	var p := PCKPacker.new()
	var a := _sale.path_join(cual + ".pck")
	_mal = p.pck_start(a) != OK or _mal
	var n := 0
	for f: String in archivos:
		if f.ends_with(".gd"):
			_mal = p.add_file(f, f) != OK or _mal
			n += 1
		elif f.ends_with(".import"):
			var c := ConfigFile.new()
			_mal = c.load(f) != OK or _mal
			_mal = p.add_file(f, f) != OK or _mal
			n += 1
			for d: String in c.get_value("deps", "dest_files", []):
				_mal = p.add_file(d, d) != OK or _mal
				n += 1
	_mal = p.flush() != OK or n == 0 or _mal
	_lista[cual] = {"bytes": FileAccess.get_file_as_bytes(a).size(), "huella": FileAccess.get_md5(a).left(12)}
	print("%s: %d archivos, %.2f MB" % [cual, n, _lista[cual]["bytes"] / 1e6])
