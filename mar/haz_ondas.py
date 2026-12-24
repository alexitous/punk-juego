"""La textura del agua: escribe mar/ondas.png, 512 x 512 y sin costuras.
r: trazos alargados, los brillos de las olas; g: vetas largas y finas; b: red de espuma; a: manchas grandes y suaves. El sombreador corta cada canal a la altura que quiere.
uso: /root/habitacion-3d/venv/bin/python mar/haz_ondas.py"""
import os, struct, zlib
import numpy as np

N = 512; r = np.random.default_rng(11); fx = np.fft.fftfreq(N)[None] * N; fy = np.fft.fftfreq(N)[:, None] * N


def ruido(f):
    """ruido liso que casa por los bordes: f(kx, ky) dice cuanto pesa cada frecuencia"""
    q = np.fft.ifft2(np.fft.fft2(r.normal(size=(N, N))) * f(fx, fy)).real; return (q - q.mean()) / q.std()


def norma(q): o = np.sort(q.ravel()); return np.interp(q, o, np.linspace(0, 1, o.size))      # cada valor, su puesto: asi un corte en 0,8 pinta justo el 20 %


def tuerce(q, dx, dy):
    y, x = np.mgrid[0:N, 0:N].astype(float); x, y = (x + dx) % N, (y + dy) % N; i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; k = lambda a, b: q[b % N, a % N]
    return (k(i, j) * (1 - u) + k(i + 1, j) * u) * (1 - v) + (k(i, j + 1) * (1 - u) + k(i + 1, j + 1) * u) * v


banda = lambda k0, a: lambda x, y: np.exp(-((np.hypot(x, y) - k0) / a) ** 2)
T = ruido(lambda x, y: np.exp(-(x / 5.) ** 2 - ((np.abs(y) - 13.) / 6.) ** 2)); T = tuerce(T, 14 * ruido(banda(2, 1.5)), 10 * ruido(banda(3, 1.5)))
V = ruido(banda(3, 1.6)); V = tuerce(V, 28 * ruido(banda(2, 1.2)), 28 * ruido(banda(2, 1.2))); V = -np.abs(V)
P = r.uniform(0, N, (70, 2)); y, x = np.mgrid[0:N, 0:N]; d = np.sort(np.array([np.hypot((x - a + N / 2) % N - N / 2, (y - b + N / 2) % N - N / 2) for a, b in P]), 0); W = -(d[1] - d[0]); W = tuerce(W, 6 * ruido(banda(5, 2)), 6 * ruido(banda(5, 2)))
M = ruido(banda(2.4, 1.5))
I = (np.stack([norma(q) for q in (T, V, W, M)], -1) * 255 + .5).astype(np.uint8)
b = b''.join(b'\0' + f.tobytes() for f in I); t = lambda n, q: struct.pack('>I', len(q)) + n + q + struct.pack('>I', zlib.crc32(n + q))
s = os.path.dirname(os.path.abspath(__file__)) + '/ondas.png'; open(s, 'wb').write(b'\x89PNG\r\n\x1a\n' + t(b'IHDR', struct.pack('>IIBBBBB', N, N, 8, 6, 0, 0, 0)) + t(b'IDAT', zlib.compress(b, 9)) + t(b'IEND', b'')); print(os.path.getsize(s) // 1024, 'KB')
