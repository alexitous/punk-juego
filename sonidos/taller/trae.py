"""Baja los originales a ORIG y las musicas a MUS (fuera del repositorio), y comprueba en la pagina de cada paquete que son de dominio publico (CC0) y nada mas: si no lo dice,
no se bajan. `trae.py [carpeta para todo]`. Hace falta curl y unzip; para dos paquetes .7z, el modulo py7zr."""
import glob, html, json, os, re, subprocess, sys, urllib.parse
from base import ORIG

AQUI = os.path.dirname(os.path.abspath(__file__))
SITIO = "https://opengameart.org/content/"
PAQUETES = """100-cc0-metal-and-wood-sfx 100-cc0-sfx 100-cc0-sfx-2 20-sword-sound-effects-attacks-and-clashes 25-cc0-bang-firework-sfx 25-cc0-mud-sfx 35-wooden-crackshitsdestructions
37-hitspunches 40-cc0-water-splash-slime-sfx 75-cc0-breaking-falling-hit-sfx 80-cc0-rpg-sfx clock-wind-sounds fantozzis-footsteps-grasssand-stone solo-seagull-sound-effects squeak-toy-sounds
tree-creaking various-paper-sound-effects 50-rpg-sound-effects 54-casino-sound-effects-cards-dice-chips interface-sounds sci-fi-sounds""".split()


def baja(u, f=None):
    return subprocess.run(["curl", "-sL", "-m", "240", "-A", "Mozilla/5.0", u] + (["-o", f] if f else []), capture_output=True, check=True).stdout


def ficha(s):
    t = baja(SITIO + s).decode("utf8", "ignore")
    titulo = re.search(r"<title>(.*?)(?: \| OpenGameArt.org)?</title>", t, re.S)
    autor = re.search(r'field-name-author-submitter.*?<a href="/users/[^"]+"[^>]*>(.*?)</a>', t, re.S)
    return {"slug": s, "titulo": html.unescape(titulo.group(1)), "lic": sorted(set(re.findall(r"license_images/([a-z0-9_.-]+)\.png", t))), "autor": html.unescape(re.sub("<.*?>", "", autor.group(1))) if autor else "?",
            "files": [html.unescape(x) for x in re.findall(r'<span class="file">.*?<a href="([^"]+)"', t, re.S)]}


def trae(s, carpeta):
    d = "%s/%s" % (carpeta, s)
    if os.path.exists(d + "/ficha.json"):
        return
    p = ficha(s)
    if p["lic"] != ["cc0"]:
        sys.exit("%s no es CC0 y solo CC0: %s" % (s, p["lic"]))
    os.makedirs(d, exist_ok=True)
    for u in p["files"]:
        f = d + "/" + urllib.parse.unquote(u.split("/")[-1])
        baja(u, f)
        if f.lower().endswith(".zip"):
            subprocess.run(["unzip", "-qo", f, "-d", d], check=True)
            os.remove(f)
        elif f.lower().endswith(".7z"):
            import py7zr
            with py7zr.SevenZipFile(f) as z:
                z.extractall(d)
            os.remove(f)
    json.dump(p, open(d + "/ficha.json", "w"), ensure_ascii=False)
    print("%s, de %s: %d archivos" % (p["titulo"], p["autor"], len(glob.glob(d + "/**/*.*", recursive=True)) - 1), flush=True)


if __name__ == "__main__":
    a = sys.argv[1] if len(sys.argv) > 1 else ORIG
    for s in PAQUETES:
        trae(s, a)
    for m in json.load(open(AQUI + "/musicas.json")).values():
        trae(m["pagina"].split("/")[-1], sys.argv[1] if len(sys.argv) > 1 else os.environ.get("MUS", os.path.dirname(ORIG) + "/mus"))
