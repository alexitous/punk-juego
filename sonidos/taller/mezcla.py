"""Mide lo que ha mezclado pruebas/mezcla.mjs: que no sature, cuanto queda la musica por debajo de los golpes, y cuanto rato hay de verdad ruido y cuanto respiro.
`mezcla.py <carpeta> <nombre> [adonde.mp3]`: con el tercero, lo guarda ademas en MP3"""
import subprocess, sys
import numpy as np
from base import _fuerza, db, lee, lufs_medio

FR = 44100


def ratos(x, seg=0.1):
    """LUFS de cada decima"""
    y = _fuerza(x, FR)
    n = int(seg * FR)
    return -0.691 + 10 * np.log10(np.maximum(y[:len(y) // n * n].reshape(-1, n).mean(1), 1e-9))


if __name__ == "__main__":
    d, nombre = sys.argv[1:3]
    todo, ef, mu = (lee("%s/%s%s.wav" % (d, nombre, z), FR, 2) for z in ("", "_efectos", "_musica"))
    a, b, m = ratos(todo), ratos(ef), ratos(mu)
    suena = mu.any()
    # los golpes: las decimas en que los efectos suben de pronto y mandan
    sube = np.r_[False, (b[1:] > b[:-1] + 6)] & (b > -30)
    golpes = np.median(np.maximum(b[sube], np.r_[b[1:], -99][sube])) if sube.any() else -99
    print("%s: %.0f s, %.1f LUFS de media, pico %.1f dBFS" % (nombre, len(todo) / FR, lufs_medio(todo), db(np.abs(todo).max())))
    print("  golpes y demas subidas: %d, de %.1f LUFS la de en medio y %.1f la mas fuerte" % (sube.sum(), golpes, b.max()))
    if suena:
        q = np.median(m[m > -60])
        print("  musica: %.1f LUFS; %.1f dB por debajo de los golpes" % (q, golpes - q))
    print("  rato en que los efectos pasan de -30 LUFS: %.0f %%; de -20: %.0f %%; casi callados (menos de -40): %.0f %%" % ((b > -30).mean() * 100, (b > -20).mean() * 100, (b < -40).mean() * 100))
    print("  una decima de cada diez pasa de %.1f, la mitad de %.1f y nueve de cada diez de %.1f: %.0f dB de los golpes al fondo" % (*np.percentile(b, [90, 50, 10]), np.percentile(b, 90) - np.percentile(b, 10)))
    s = np.where(b > -30, 1, 0)
    r = [len(q) for q in "".join(map(str, s)).split("0") if q]
    print("  lo mas largo sin parar por encima de -30: %.1f s; tramos de medio minuto: %s" % (max(r or [0]) / 10, " ".join("%.0f" % lufs_medio(q) for q in np.array_split(todo, max(1, int(len(todo) / FR / 10))))))
    mal = db(np.abs(todo).max()) > -1.0
    if len(sys.argv) > 3:
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "%s/%s.wav" % (d, nombre), "-c:a", "libmp3lame", "-b:a", "128k", sys.argv[3]], check=True)
    sys.exit(1 if mal else 0)
