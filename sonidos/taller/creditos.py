"""Escribe sonidos/CREDITOS.md: cada grabacion que se usa, de quien es, donde esta y en que sonidos va. Lo sabe por lo que hazlo.py ha ido apuntando y por la ficha de cada
paquete (ficha.json: titulo, autor y licencia, leidos de su pagina por trae.py)."""
import json, os
from base import ORIG

AQUI = os.path.dirname(os.path.abspath(__file__))


def escribe(S, hechos, musicas):
    paquetes, solos = {}, []
    for nombre, q in S.items():
        van = set()
        for i in range(q["tomas"]):
            van |= set(json.load(open("%s/%s_%d.de" % (hechos, nombre, i))))
        if not van:
            solos.append(nombre)
        for f in van:
            r = os.path.relpath(f, ORIG).split(os.sep)
            p = os.sep.join(r[:2]) if r[0] == "kenney" else r[0]
            paquetes.setdefault(p, {}).setdefault(os.path.basename(f), set()).add(nombre)
    s = "# De donde salen los sonidos\n\nLo escribe `sonidos/taller/creditos.py`: no se toca a mano. Todo lo grabado es de dominio público (CC0 1.0), comprobado en la página de cada paquete. "
    s += "Ninguno suena tal cual: van recortados, cambiados de tono, mezclados unos con otros y con sonidos hechos por ordenador (`sonidos/taller/recetas*.py`). ¡Gracias a quienes los dejaron para todos!\n\n"
    if musicas:
        s += "## Música\n\n| Dónde suena | Título | Autor | Página | Licencia |\n|---|---|---|---|---|\n"
        for k, m in musicas.items():
            s += "| %s | %s | %s | %s | CC0 |\n" % (m["donde"], m["titulo"], m["autor"], m["pagina"])
        s += "\n"
    s += "## Efectos\n"
    for p in sorted(paquetes):
        d = json.load(open("%s/%s/ficha.json" % (ORIG, p)))
        assert d["lic"] == ["cc0"], (p, d["lic"])
        s += "\n### %s, de %s\nhttps://opengameart.org/content/%s · CC0\n\n" % (d["titulo"], d["autor"], d["slug"])
        s += "".join("- `%s`: %s\n" % (f, ", ".join(sorted(v))) for f, v in sorted(paquetes[p].items()))
    s += "\n## Hechos aquí de principio a fin\n\n" + ", ".join(sorted(solos)) + ".\n"
    open(os.path.dirname(AQUI) + "/CREDITOS.md", "w").write(s)
    return {json.load(open("%s/%s/ficha.json" % (ORIG, p)))["autor"] for p in paquetes}
