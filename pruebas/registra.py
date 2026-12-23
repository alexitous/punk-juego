#!/usr/bin/env python3
# Apunta en .godot las clases (class_name) nuevas o cambiadas, sin abrir el editor: un segundo en vez de los veinte de --import.
# Antes de guardar en git haz una importacion de verdad, que ademas escribe los .uid. uso: pruebas/registra.py
import os, re
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
clases = {}
for base in ("guiones", "pruebas"):
    for d, _, fs in os.walk(base):
        for f in fs:
            if f.endswith(".gd"):
                p = os.path.join(d, f); t = open(p, encoding="utf-8").read()
                m = re.search(r"^class_name\s+(\w+)", t, re.M)
                if m:
                    e = re.search(r"^(?:class_name\s+\w+\s+)?extends\s+([\w.]+)", t, re.M)
                    if m[1] in clases: print("REPETIDA", m[1], p, clases[m[1]][1])
                    clases[m[1]] = (e[1] if e else "RefCounted", p)
filas = ['{\n"base": &"%s",\n"class": &"%s",\n"icon": "",\n"is_abstract": false,\n"is_tool": false,\n"language": &"GDScript",\n"path": "res://%s"\n}' % (b, c, p) for c, (b, p) in sorted(clases.items())]
open(".godot/global_script_class_cache.cfg", "w").write("list=[" + ", ".join(filas) + "]\n")
print(len(clases), "clases")
