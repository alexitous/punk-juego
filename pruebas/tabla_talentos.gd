extends SceneTree
## Escribe en Markdown las tablas de las ramas de docs/TALENTOS.md, con los textos y los numeros que hay ahora en sus archivos:
## godot --headless --path . -s pruebas/tabla_talentos.gd


func _initialize() -> void:
	for r: Script in Ramas.TODAS:
		print("\n### %s\n" % r.NOMBRE)
		print("%s %d talentos, %d puntos para llenarla. Postura: %s.\n" % [r.LEMA, r.TALENTOS.size(), Ramas.caben(r), "**%s**" % r.POSTURA["nombre"] if not r.POSTURA.is_empty() else "la de la fruta, que ya existe"])
		print("| Puntos | Talento | Rangos | Qué hace | Hace falta | Da por rango |")
		print("|---|---|---|---|---|---|")
		for id: String in r.TALENTOS:
			var f: Dictionary = r.TALENTOS[id]
			var falta: Array = f.get("pide", []).map(func(p: String) -> String: return r.TALENTOS[p]["nombre"])
			var uno: Array = f.get("uno", []).map(func(p: String) -> String: return r.TALENTOS[p]["nombre"])
			if uno:
				falta.append(" o ".join(uno))
			var otro: String = f.get("cierra", "")
			print("| %d | %s | %d | %s%s | %s | %s |" % [Ramas.FILAS[f["sitio"].y], ("**%s** (cumbre)" if f.get("cumbre", false) else "**%s**") % f["nombre"], f.get("rangos", 1), PantallaTalentos.texto(r, id),
				" *Cierra %s.*" % r.TALENTOS[otro]["nombre"] if otro != "" else "", " y ".join(falta) if falta else "—",
				", ".join(f.get("da", {}).keys().map(func(k: String) -> String: return "`%s` %s" % [k, PantallaTalentos._n(f["da"][k], 3)])) if f.has("da") else "la habilidad"])
	quit()
