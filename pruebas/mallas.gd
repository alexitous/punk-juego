extends SceneTree
## Saca a un archivo todas las mallas de una fruta, para mirarles la silueta sin dibujar el juego (pruebas/mallas.sh). Las busca en su <fruta>_piezas.gd: cada
## funcion sin argumentos que devuelva una ArrayMesh, y las que se piden por numero, con 0, 1, 2...


func _init() -> void:
	var fruta := OS.get_environment("FRUTA")
	var piezas: Script = load("res://guiones/frutas/%s/%s_piezas.gd" % [fruta, fruta])
	var l := {}
	for f: Dictionary in piezas.get_script_method_list():
		if f["return"]["class_name"] != &"ArrayMesh":
			continue
		if (f["args"] as Array).is_empty():
			l[f["name"]] = piezas.call(f["name"])
		elif f["args"].size() == 1 and f["args"][0]["type"] == TYPE_INT:
			for i in 5 if f["name"] == "fruta" else 1:
				l["%s%d" % [f["name"], i]] = piezas.call(f["name"], i)
	var sale := {}
	for k: String in l:
		var a: Array = (l[k] as ArrayMesh).surface_get_arrays(0)
		var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		sale[k] = {"i": Marshalls.raw_to_base64(i.to_byte_array())}
		for q: Array in [["v", Mesh.ARRAY_VERTEX], ["n", Mesh.ARRAY_NORMAL], ["c", Mesh.ARRAY_COLOR], ["u", Mesh.ARRAY_TEX_UV], ["q", Mesh.ARRAY_TEX_UV2]]:
			sale[k][q[0]] = Marshalls.raw_to_base64(a[q[1]].to_byte_array())
		print("MALLA %-14s %5d triangulos, mide %s" % [k, i.size() / 3, (l[k] as ArrayMesh).get_aabb().size.snappedf(0.01)])
	var f := FileAccess.open(OS.get_environment("SALE"), FileAccess.WRITE)
	f.store_string(JSON.stringify(sale))
	f.close()
	quit()
