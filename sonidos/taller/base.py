"""Lo que comparten los guiones del taller: leer y escribir audio con ffmpeg, medir (volumen LUFS, peso de graves, centro) y las piezas con que se hacen
los sonidos: ruido, tonos, golpes de materiales, campanas, filtros, colas y capas. Todo a 44100 Hz, un canal, en coma flotante."""
import os, subprocess
import numpy as np

FR = 44100
ORIG = os.environ.get("ORIG", "/root/.hermes/cache/scratch/sonido/orig")      # los originales, que baja trae.py: no van en el repositorio


def lee(f, fr=FR, canales=1):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-f", "f32le", "-ac", str(canales), "-ar", str(fr), "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(b, np.float32).astype(np.float64)
    return x if canales == 1 else x.reshape(-1, canales)


def escribe(f, x, fr=FR, bits="96k"):
    """MP3, sin el retraso del codificador: va en la cabecera y los navegadores lo quitan"""
    c = 1 if x.ndim == 1 else x.shape[1]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(fr), "-ac", str(c), "-i", "-", "-c:a", "libmp3lame", "-b:a", bits, "-map_metadata", "-1", f],
                   input=x.astype(np.float32).tobytes(), check=True)


# ---------------------------------------------------------------- medir

def db(v):
    return 20 * np.log10(max(float(v), 1e-9))


def _biquad(x, b, a):
    """Filtro de segundo orden por la transformada: para lo corto no se nota y sale rapido"""
    n = 1 << int(np.ceil(np.log2(len(x) + 4096)))
    z = np.exp(-2j * np.pi * np.arange(n // 2 + 1) / n)
    h = (b[0] + b[1] * z + b[2] * z * z) / (a[0] + a[1] * z + a[2] * z * z)
    return np.fft.irfft(np.fft.rfft(x, n) * h, n)[:len(x)]


def _k(x, fr=FR):
    """La curva con que se mide el volumen que se oye (BS.1770)"""
    def pone(f0, g, q, alto):
        w = 2 * np.pi * f0 / fr
        c, s = np.cos(w), np.sin(w)
        al = s / (2 * q)
        if alto:
            A = 10 ** (g / 40)
            r = 2 * np.sqrt(A) * al
            return ([A * ((A + 1) + (A - 1) * c + r), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - r)], [(A + 1) - (A - 1) * c + r, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - r])
        return ([(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + al, -2 * c, 1 - al])
    b, a = pone(1681.97, 4.0, 0.7071, True)
    x = _biquad(x, b, a)
    b, a = pone(38.13, 0, 0.5, False)
    return _biquad(x, b, a)


def _fuerza(x, fr):
    """Con dos canales se suman: es lo que llega al oido. Uno solo que suena por los dos a la vez ya se reparte al mezclarlo"""
    return _k(x, fr) ** 2 if x.ndim == 1 else sum(_k(x[:, c], fr) ** 2 for c in range(x.shape[1]))


def lufs(x, fr=FR, ventana=0.1):
    """Volumen del trozo mas fuerte de una decima: en un golpe, el medio de todo el archivo no dice nada. En lo largo, `ventana` de 0.4 y con puerta"""
    y = _fuerza(x, fr)
    n = max(1, int(ventana * fr))
    if len(y) < n:
        y = np.pad(y, (0, n - len(y)))
    s = np.concatenate([[0], np.cumsum(y)])
    m = (s[n:] - s[:-n]) / n
    return -0.691 + 10 * np.log10(max(m.max(), 1e-12))


def lufs_medio(x, fr=FR):
    """El de todo el trozo, con la puerta de -10 (musica y ambiente)"""
    y = _fuerza(x, fr)
    n, p = int(0.4 * fr), int(0.1 * fr)
    m = np.array([y[i:i + n].mean() for i in range(0, max(1, len(y) - n), p)])
    m = m[m > 10 ** (-6.93)]
    if not len(m):
        return -99.0
    m = m[m > m.mean() * 0.1]
    return -0.691 + 10 * np.log10(m.mean())


def graves(x, hasta=200.0, fr=FR):
    """Parte de la energia por debajo de esa frecuencia"""
    p = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / fr)
    return float(p[f < hasta].sum() / max(p.sum(), 1e-12))


def centro(x, fr=FR):
    p = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / fr)
    return float((p * f).sum() / max(p.sum(), 1e-12))


def altavoz(x, fr=FR):
    """Como sale por el altavoz de un movil: por debajo de 450 Hz, casi nada"""
    m = len(x) + fr // 4
    f = np.fft.rfftfreq(m, 1 / fr)
    r = (f / 450) ** 3
    return np.fft.irfft(np.fft.rfft(x, m) * r / np.sqrt(1 + r * r) / np.sqrt(1 + (f / 11000) ** 4), m)[:len(x)]


def empieza(x, parte=0.1, fr=FR):
    """Segundos hasta que llega a esa parte de su maximo"""
    m = np.abs(x).max()
    return float(np.argmax(np.abs(x) >= m * parte)) / fr if m > 0 else 0.0
