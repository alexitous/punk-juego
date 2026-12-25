# Sonido

El juego pide las cosas por su nombre y no sabe quién las toca. Todo entra por `Sonido` (`guiones/sonido/sonido.gd`), que decide si algo se oye, con qué toma, a cuánto y de qué lado:

- `Sonido.toca("cofre", donde, fuerza)`: una vez. Sin `donde`, no viene de ningún sitio (la interfaz).
- `Sonido.musica("tierra")`: cambia fundiendo. Lo hace solo `SonidoDirector` según lo que pase: `tierra`, `mar`, `pelea` o `dueno`.
- `Sonido.ambiente("viento", volumen)`: lo que suena de continuo.

## Ponerle sonido a algo nuevo
- **Una habilidad:** una línea con su id en `SonidoHabilidades.TODAS`. Los momentos: `pulsa` (al lanzarla), `sale` (sale el ataque), `cae` (justo cuando va a herir), `da` (a quien le da), `acaba` y `cada` (lo que se repite mientras dura). Solo los que hagan falta. Lo gordo se oye antes de que caiga. El golpe en sí suena siempre, según la vida que quite: no hay que pedirlo.
- **Una fruta:** sus cinco habilidades, y en `CUBRE`, a qué suena darle a lo que levanta. Su timbre, en `sonidos/taller/recetas_frutas.py`: que se sepa cuál es con los ojos cerrados.
- **Un objeto que se rompe:** nada. Suena según su material y su tamaño. Si es de cristal o de papel, que su nombre empiece por uno de `DE_CRISTAL` o `DE_PAPEL`.
- **Un vecino o un dueño:** su voz, en `SonidoDirector.VOCES`: timbre, tono y segundos por palabra.
- **Una isla:** `sonidos/taller/suelos.py` lee su mapa y apunta qué se pisa en cada sitio y dónde está el mar. Sin eso, suena lo que digan sus barrios.
- **Cualquier otra cosa:** `Sonido.toca("nombre", global_position)` donde pase.

`YA=1 pruebas/seco.sh sonido` falla si una habilidad no tiene sonido o si se pide un nombre que no existe.

## Hacer un sonido
Están en `sonidos/taller/`, en Python (`numpy`, `ffmpeg`). Cada uno es una receta: `R(nombre, familia, volumen, tomas, cómo se hace)`, con piezas sueltas (`piezas.py`) y grabaciones.

1. `trae.py` baja las grabaciones, que no están en el repositorio. Solo CC0: lo comprueba en la página de cada una.
2. `hazlo.py nombre` hace ese y vuelve a juntarlos todos en `sonidos/efectos.bin`, con sus índices y `CREDITOS.md`. Las músicas, `musica.py`.
3. El altavoz de un móvil no da graves, y un golpe que solo es grave ahí no existe: `hazlo.py` le suma armónicos hasta que se oiga.
4. `mide.py` abre cada uno tal como va y falla si tarda en empezar, satura, no acaba en silencio, se sale del volumen de su familia, no pesa lo que debe, se pierde en un móvil o entre todos pasan de 1.450 KB. La tabla, en `sonidos/medidas.txt`.
5. `mide.py hojas <carpeta>` dibuja las frecuencias. Desde aquí nadie puede oírlos: hay que mirarlos.

## Quién lo mezcla
- **En la web, la página** (`web_sonido.js`), con WebAudio y fuera del hilo del juego. Un mensaje por cuadro como mucho; callado, ninguno. Los sonidos se bajan con el juego ya en marcha y se abren en los ratos libres. Despierta con el primer toque y se para con la página escondida. Con `?sonido=0` no existe.
- **En Android y en el escritorio,** `SonidoMotor`, con los mismos archivos. Una música nueva hay que importarla (`godot --headless --import --path .`) y guardar su `.import`.
- **Veinte voces.** Si no caben, fuera la más floja. Lo que hacen los demás entre ellos suena a menos de la mitad. Un golpe fuerte aparta lo demás un instante.

## Oír una pelea
El navegador del servidor va a trompicones, así que se graba lo que pide el juego y se mezcla aparte:

    QUE=pelea PIDE="bots=2&marines=2" YA=1 TMPDIR=<carpeta> pruebas/seco.sh graba      # o QUE=duelo, QUE=mar
    node pruebas/mezcla.mjs <carpeta>/seco-<copia>-graba pelea
    python sonidos/taller/mezcla.py <carpeta>/seco-<copia>-graba pelea pelea.mp3      # la mide: pico, música bajo los golpes, respiro

`node pruebas/sonido.mjs` prueba la página de verdad.
