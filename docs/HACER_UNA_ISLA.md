# Hacer una isla

Una isla es una carpeta del generador, `islas/<id>/`, con dos archivos de Python: `plano.py` (medidas) y `<id>.py` (qué hay). De ahí salen la malla, la luz, el suelo con su playa, el mar, los choques, lo que se rompe y el mapa, y todo cae en `islas/<id>/` del juego. No se abre Blender ni el editor de Godot. El contorno, el nombre y el nivel ya están en `mundo/mundo.json`: no se inventan.

Antes, lee `HACER_UN_BARRIO.md` (en el generador): estilo, piezas y cómo se juega. Sigue mandando salvo en lo que aquí cambia. El ejemplo es `islas/socaire/`.

## Órdenes
```
cd <copia del generador>
export ISLA=<id> VILLA_JUEGO=<copia del juego>/       # sin ISLA, todo es Albada: no se te olvide
PY="nice -n 10 /root/habitacion-3d/venv/bin/python"
$PY genera.py boceto          # 10 a 20 s. Coloca, hornea deprisa y avisa de pasarelas sueltas y sitios a los que no se llega
$PY comprueba.py              # 5 s. Caminos, agua, paredes fantasma, choques que no se ven, gasto. Deja sal/<id>/<id>/plano.png
$PY foto.py aerea,planta      # y las VISTAS de tu módulo; foto.py en:x,z,angulo en:x,z,angulo (0 norte, 90 este). Con 960x540 al final, a ese tamaño
$PY flotan.py                 # tras objetos.py: qué se quedaría en el aire al romper lo de debajo
RAPIDO=1 ./isla.sh boceto     # todo, deprisa, hasta el juego: un minuto
./isla.sh                     # todo, con la luz buena: 3 minutos. Para entregar
cd $VILLA_JUEGO && nice -n 10 godot --headless --import --path .      # siempre después: si no, el juego carga lo de antes
YA=1 TMPDIR=<temporal> pruebas/seco.sh isla                   # con ISLA puesta
YA=1 pruebas/corre.sh isla <carpeta> 780x1688                 # con dibujo: además, coste y fotos
```
La prueba en seco tarda un minuto. `PARTES=carga,lugares,orilla,paredes,camara,romper,pelea,coste,olas,fotos` elige partes; `VISTA=a,b`, fotos sueltas; `PELEA=<segundos>`. Si el módulo tiene una vista `playa` que mire a la orilla, `olas` comprueba que se mueve.

Con `ISLA` puesta no se escribe nada en la carpeta común del pueblo (`/root/punk-escenario-comun`). Para probar Albada sin tocarla: `VILLA_COMUN=<otra carpeta>`.

## `plano.py`
Solo lo que cambie; lo demás sale solo.

| Nombre | Si no se dice | Qué es |
|---|---|---|
| `LUGARES` | obligatorio | `dict(muelle=(x, z), ...)`: sitios a los que hay que llegar andando. **El primero, el muelle**: por donde se anda es lo que se alcanza desde él |
| `MIRAN` | `{}` | hacia qué punto se mira en cada lugar, para las fotos |
| `SUELO` | `('hierba', 'arena')` | dos texturas de `escenario/`: adoquin, hierba, losa, tierra, arena. **La segunda es la de la orilla** |
| `PLAYA` | 6 | metros de arena desde el agua |
| `RUGOSA` | 0.5 | lo que se come la orilla, para que no sea una curva de regla |
| `NIVEL` | -0.25 | altura del mar |
| `PASARELAS` | `[]` | tablas sobre el agua: `((x0, z0), (x1, z1), ancho[, opciones])` |
| `ESPESURA` | `None` | `f(X, Z, d)`: lo que se ve y no se pisa (abajo) |
| `MARGEN` | 12 | metros de mar alrededor dentro de la zona. Súbelo si dice que la costa toca el borde |
| `AFINA` | `(.55, .15, 1.0)` | lo que se separa el choque del borde en orilla, tablas y espesura: **más, menos cajas** |
| `PUNTOS` | 8 | puntos por metro del mapa de luz del suelo |
| `TAPIADO` | `None` | `f(p)`, con `p` = (x, z): donde ya cierra otra cosa, las murallas de un fuerte, y la costa no pone sus choques |
| `CONTORNO`, `NOMBRE` | los de `mundo.json` | varios polígonos hacen fosos y lagunas: el de Fuerte Cerrojo es una C con otra tierra dentro |

Ejes: x al este, z al sur, metros, y el (0, 0) de la isla es el de su contorno. Se anda siempre a y = 0.

## La costa
Todo sale de un mapa de distancias a la orilla, así que da igual cuántos polígonos haya o qué forma tengan.
- **0 m**: el agua toca la arena. **1,5 m** tierra adentro la arena llega a y = 0; ahí, y un poco más, está el choque que para al que anda (0,9 m de alto: pasan disparos y cámara). Mar adentro, la arena baja 1,4 m más y el agua se va oscureciendo en 10.
- La espuma, la arena mojada, la ola que viene y el vaivén los pone `villa_agua.gdshader` con el mapa del suelo. No hay que hacer nada.
- En el módulo, `import costa`: `costa.dist(x, z)` da los metros hasta la orilla (negativos en el mar); `costa.libre(x, z)`, los metros por dentro de donde se llega (negativos donde no: el mar y la espesura); `costa.altura(x, z)`, a qué altura está la arena. Valen con números y con matrices.
- Rocas en el agua: `penasco(..., choque=False, hondo=1.0)`; con el `hondo` de tierra se les ve la base. Muelle: una pasarela. Un bote a flote: `barca(..., y=plano.NIVEL + .03)`.

**Varias islas o bancos** se unen con pasarelas. Cada punta, **3 m tierra adentro** por lo menos (`costa.dist`): si no, el paso se estrecha o se cierra, y `genera.py` avisa. Ancho, 3 m o más donde se pelee. Opciones en un `dict`: `postes='todos'` o los números de los que sobresalen, `cada` (metros entre pilotes), `col`, `y`. Una pasarela puede salir de otra (un muelle en T).
```
PASARELAS = [((-59, -36), (-29, -16), 3.0, dict(postes='todos', cada=3.0)), ...]
```
Está probado con el contorno de Las Migas, de una copia limpia al juego: seis bancos y seis pasarelas, 128 cajas de costa. Quedan solo 32 choques para todo lo demás. Con el primer número de `AFINA` a 0,8 salen 120; a 1,1, 105; a 1,4, 93 (36 son de las pasarelas). El choque se corre hacia dentro la mitad de ese número, así que nadie se acerca más al agua; solo sigue peor la curva.

**Espesura.** Un bosque cerrado, un monte o una duna que se ve y no se pisa: devuelve los metros que se está por dentro (positivo, no se pasa). `d` es la distancia a la orilla. Sirve para que no se vea todo desde todas partes y para no gastar choques en la costa de atrás. Tápalo con `costa.borde(paso, fuera)`, que da sitios por ese borde, donde está el choque: `espesura()` de Socaire lo hace con matas y rocas, y encoge las que asomarían por el otro lado de una franja estrecha. Lo que pongas dentro va sin choque (`choque=False`). Los claros y las sendas se abren restando (`PLAYAS` y `SENDAS` de su plano). No dejes franjas de menos de 3 m entre dos caminos.

## El módulo
```python
from enseres import *          # colocar.py, y las piezas de los barrios que valen en cualquier sitio
import costa

def mascara(X, Z): return senderos(X, Z, [(puntos, medio_ancho), ...])     # 0, primera textura; 1, segunda. La playa sale sola
VISTAS = dict(llegada=((x, y, z), (mira_x, mira_y, mira_z), 62), ...)      # diez por lo menos; en vertical se ve más estrecho
def monta(): ...                                                           # coloca todo
```
- `enseres.py` trae además `senderos` y `corros` (máscaras de caminos y claros), `pino`, `penasco`, `matojos`, `florido`, `farolillos`, y `letras` y `tablero`: **rótulos a trazos, con cualquier texto en mayúsculas y sin hoja propia**. **No importes `barrios/villa.py`**: al cargarse cambia por dentro cómo se hacen muros y huecos.
- Hoja propia (rótulos, puertas y carteles tuyos): `islas/<id>/<id>_hoja.py`, y en el plano `HOJAS = ['villa', 'cuartel', 'puerto', 'canales', 'huertas', 'comun', '<id>']`. `isla.sh` la pinta y la pasa al juego. Entonces la isla lleva su `capas.png`, que son **2,2 MB más** en el paquete. Sin hoja usa la de Albada y no pesa nada: es lo que conviene.
- Se rompe lo que esté en la tabla `ROMPE` de `objetos.py`, por el nombre de la función. También una ayuda tuya que se llame igual que algo de la tabla (`cadena`, `farola`, `bolardo`): se vuelve un objeto y se queda con el choque que tenga cerca, aunque sea el de la orilla. Ponle otro nombre. `NO_SE_ROMPE = ('pino',)` en el módulo quita algo. Tiene que romperse al menos una cosa. Las vallas y demás cosas largas se cortan en tramos y **cada tramo es un choque más** en el juego: `TRAMOS = dict(valla=4.2)` los alarga. Si `flotan.py` saca cosas encima de un objeto, `ADOPTA = dict(bancal='hu_d')` (objeto → grupo de la malla) las hace caer con él. Si una función tuya junta varias piezas, dale nombre y se romperán a la vez: `SE_ROMPE = dict(mostrador=(1, 2.4), premios=(6, .8))` en el módulo, con el número de `Destrozos.De` y lo que aguanta.
- **Lo que se mueve** (la noria de Cascabel) no va en la malla: `islas/<id>/vivo.gd` del juego, `extends Node3D`, sin `class_name`. `principal.pon_isla` lo cuelga y se va con la isla. Menos de 4 dibujos, ningún nodo nuevo por cuadro y ningún choque que se mueva. Sus mallas se hacen con las mismas piezas: `islas/cascabel/noria.py` escribe un `noria.glb` que se pinta con `villa.gdshader`, y en `UV2` pone cuánto sol y cuánto cielo le toca a cada vértice, para no necesitar mapa de luz. Va con huesos (la rueda y las doce cabinas): un solo dibujo, y el mismo programa que ya usa la isla. Un `MultiMesh` pediría otra versión del sombreador, y en la web se compilaría al llegar. Las cabinas están todas en el origen de la malla y las coloca su hueso: así, comprimidas, pesan como una. Si algo redondo gira, un aro quieto escondido dentro del que gira da la sombra. `huesos.py`, en el generador, lo hace para cualquier cosa: `exporta(archivo, HUESOS, gira, tiras)`. Con él, `mueve.py` de Cuartilla mete en una malla la rueda, los mazos y el humo, y en otra los molinillos y las cintas, con un hueso en cada nudo; el de Quilla Vieja, la grúa con su carga, el humo de cinco sitios y cinco velas rotas, en una sola. Si la isla cambia al tumbar a su dueño, que tenga `libre(ya)`: lo llama `Duelo`, con `ya` si se llega con él ya tumbado y no hay que verlo cambiar.
- `AGUANTA = dict(pilar=14)` en el módulo hace más dura una cosa solo en esa isla. Un golpe de menos del 28 % del aguante no le hace nada: con 14, las balas de un marine de nivel 5 (2,9) ni la tocan, y un ataque de fruta la rompe. Sin eso, unos sillares que hacen de parapeto duran dos balazos.

## Todo se rompe
Alex, 25-12: «Todo el entorno debe ser destruible, las frutas o ataques con temple o espada o arma de fuego de nivel alto deben tirarlas de un solo toque». Un programa parte solo cada edificio (`docs/ROMPER.md`). Para que pueda, en la isla:
- Cada casa, torre, muro, árbol o máquina la pone su propia función, con su propio choque, sin compartirlo con otra cosa, y con lo que cuelga de ella dentro.
- Cerrada por todos los lados, también los que no se ven: se verán cuando caiga lo de delante.
- No caen el suelo, la roca, el muelle con su campana, el tablón, el cofre ni el sitio de cada llave. Que ninguno dependa de una pared que sí.

## En el juego
1. Ficha en `guiones/mundo/islas.gd`, `HECHAS`: `nombre`, `muelle` (`Vector3` en metros de la isla, con 0,6 m libres), `mira` (radianes hacia el mar, como `Jugador.rumbo`: 0 mira a +z, el sur; `PI / 2`, a +x, el este), `piratas` (cuántos hay en cada visita), `juntos` (los que van en la cuadrilla más grande) y `nivel` (el suyo, de uno a otro).
   **Ninguna isla tiene jefe** (Alex, 25-12: «No hagas jefes en islas, deben estar pobladas por NPCs normales y piratas al azar»; «Tampoco deben atacar por defecto al personaje, y no deben salir NPCs infinitos»). Los piratas salen al azar, van a lo suyo, solo se defienden y el que cae no vuelve hasta otra visita. Lo llevan `Poblacion`, `Cuadrilla` y `Pirata`.
   Lo que solo llevan algunas (en metros de la isla; donde se pone alguien, con 0,6 m libres):
   - `cofre` y, si no mira al sur, `cofre_mira`: un punto de talento. Que haya que buscarlo un poco.
   - `arma`: la que llevan todos los piratas, `"sable"` o `"fusil"`; sin ella, cada uno la suya.
   - `paisanos`: cuántos pasean por ella; sin él, según lo que se pueda andar. 0, ninguno (Modorra duerme).
   - `pista`: un claro llano, donde se junta la gente y una de las cuadrillas.
   - `faro`, donde se pone uno para encenderlo, y `linterna`, la luz con su altura (`Faro`). Su `vivo.gd` tiene `enciende(si)`.
   - `gente`, los vecinos con quien se habla (`Gente`): `[{"quien": "farera", "donde": Vector3(...), "mira": 0.0}]`. Quiénes son y qué cuentan, en `Charlas.QUIENES`. **Cada vecino nuevo que vista como otros (`vecino_1`, `vecina_3`…) va también en `Uniforme.CADA_UNO`,** con algo encima que no lleve nadie de los de esa ropa: si no, falla `prueba_vestuario` (ha pasado en dos islas seguidas). Con sitio delante, algo detrás o al lado y a más de 6 m del punto donde se embarca. Los sitios los busca `ISLA=<id> HACIA="muelle;x,z" pruebas/seco.sh sitios`, y se mira con `ISLA=<id>` y `prueba_gente`.
   - `carta`, donde se pone uno para leer la de mareas (`Llave`): lo que hace falta para cruzar a otro mar. No hay que ganar a nadie. Lo mismo `quilla` (Quilla Vieja) y `cadena` (Fuerte Cerrojo), que además se ven: `quilla_mira`, el centro del hueco en el agua, de 10 x 5 m, y `cadena_mira`, donde la cadena entra en el mar. La cadena la mueve `vivo.gd` con `baja(si)`: la primera vez que se llama, al llegar, se pone como esté y sin moverse; con `true` después, cae en cuatro segundos. Se prueba con `prueba_cadena`.
   - Para bajar por El Tragadero, otras tres. `cobre` (Luna Cobre): se mira 4 s desde donde se pone uno, a unos 9 m de `cobre_mira`, y llama a `saca(si)`. `aldaba` (Fuerte Aldaba): 5 s y de más lejos, que caben 26 m de lado a lado; llama a `llama(si)`. Las dos funciones, como `baja(si)`. `forro` (Yunque): pide haber traído antes el cobre (`pide`, en `Llave.QUE`); el barco sale en el dique con la proa hacia `forro_proa` (radianes, como la `proa` del bote; sin él, de `forro` a `forro_mira`), con su línea de flotación a 6 cm por encima de `forro_mira`, y se mira de costado por la banda en la que está uno. Los calzos, a 1,08 m por debajo de ese punto. En vertical la cámara se va a unos 22 m del dique y 9 de alto: que por ese lado no haya una casa. Todas se prueban con `ISLA=<id> pruebas/seco.sh llave`.
   - `marcha` (La Sirga): 6 s, a 24 m de `marcha_mira` y 10 de alto, y caben 24 m de lado a lado; llama a `marcha(si)`. `remo` (Víspera): 4 s, a 8 m de `remo_mira`, 8 m de lado a lado; llama a `clava(si)`. No abre ningún paso, así que al acabar no sale la carta. Las dos, como `baja(si)`.
   - `tablon` y `tablon_ante`, en las bases seguras.
   - Añade tu isla a `pruebas/arranca.sh`: una línea con los piratas que hay al llegar (lo mismo que `piratas`) y otra con `&sitio=cofre`.
   - Para verla sin ir andando: `?isla=<id>&sitio=plaza` (la `pista`), `cofre`, `faro`, `carta`, `quilla`, `cadena` o `12,-30`. En seco, lo mismo con `PIDE="isla=<id>&sitio=cofre"`.
2. `isla.sh` deja en `islas/<id>/` los `.gd`, el `.glb`, los `.png` y sus `.import`, copiados de los de Albada. Godot les pone el `uid` al importar: guárdalos en git después.
3. `pruebas/isla_<id>.json` (lugares, vistas, contorno) también lo escribe `junta.py`; lo lee `prueba_isla.gd`. En `datos.gd` va además `LUGARES`, para cuando el juego quiera saber dónde está cada cosa (`IslaDatos` todavía no lo lee).
4. `python sonidos/taller/suelos.py` apunta qué se pisa en cada sitio y dónde está el mar, para los pasos y la orilla (`docs/SONIDO.md`).

## Límites
- 60.000 triángulos, 160 choques contando los de la costa, mapa de luz de 2048 x 1024 con la luz buena, 4 MB en el paquete (Socaire, unos 2,7: la malla importada, 1,5; el suelo, 0,6; el mapa, 0,4).
- En la peor vista, 66.000 triángulos y 100 dibujos.
- Lo que pesa el paquete: `godot --headless --path . -s islas/empaqueta.gd -- <carpeta>`. Deja `islas/paquetes.json`, que no va en git: bórralo. Una isla grande lleva más suelo y más mapa: a Cascabel (205 x 198 m) se le bajó `compress/lossy_quality` de `mapa.png.import` a 0,75. Y si lo que pesa es el mapa del suelo (surcos, muchas sombras finas), `PASO_SUELO = 3` en el plano redondea sol y sombra a pasos que no se ven: en Ovillo bajó de 744 a 609 KB, y el paquete, 114 KB.
- El suelo a franjas o a corros sin gastar un triángulo (la hierba segada de Cubilete): `matiz(X, Z)` en el módulo de la isla dice cuánto cielo le llega a cada sitio, de 0 a 1. Con 0,5 ya se nota; con 0,7, solo desde lo alto.
- Un claro de 9 m de radio y otros dos de 6, aunque no haya enemigos.
- Ningún sombreador nuevo: cada uno alarga la carga.

## Trampas
- Si `comprueba.py` dice que a un lugar no se llega, mira `plano.png`: lo verde es lo que se anda y lo rojo, los choques.
- La costa se lleva de 60 a 130 choques. Antes de quitar muebles, sube `AFINA` o cierra la costa de atrás con `ESPESURA`.
- Los árboles suman un choque cada uno: los que están donde no se llega, sin choque.
- Lo que vuela no se ve en una hoja de fotos: `ISLA=<id> python vuelan.py`, en el generador, saca en medio minuto los trozos que no tocan nada que llegue al suelo y las cuerdas con un cabo sin atar. En Cascabel eran veinte cuerdas y el rótulo de la carpa.
- Mira el contorno antes de plantar en una playa: la orilla no está donde uno cree, y `costa.dist` lo dice. Tres cosas de Socaire nacieron en el agua.
- Un poste o un farol en medio de un muelle tapa la vista al llegar. Lo primero que se ve de la isla es lo que hay desde el muelle hacia tierra: cuídalo.
- `barca` en seco: su choque no sigue la punta. Usa `varada`, del módulo de Socaire.
- En una hoja de fotos no se ve si la espuma se mueve: el reloj de los sombreadores solo corre mientras se dibuja.
- Una figura plana entera del color de la línea: todos sus vértices tienen el canto en 0 o 1. Hazla en abanico desde un punto de dentro con el canto en `.5` (`silueta()` de Cascabel).
- La textura de hojas es verde: teñida de rosa sale marrón. La flor de los almendros de Cascabel es `bola(...)` sin `hojas`.
- `TABLA` en una pared parece ladrillo si las tablas van tumbadas: dale las UV giradas (`plancha(..., pie=True)` de Cascabel) o usa `PARED`.
- Una costa larga no sale cara si `ESPESURA` es un polígono de lados largos (`LIMITE` de Cascabel): 27 choques en una isla de 205 x 198 m.
- Una cara que falta casi siempre es que sus vértices van al revés (antihorario visto desde fuera). Se ve en las fotos, no en las pruebas.
- `junta.py` sin `rapido` antes de entregar: con `rapido` hay cosas que parpadean al andar.
- El cielo del sur de Albada es una arboleda; en las islas es luz de tarde sobre el mar. `Escenario.cielo()` da el que toca según la isla en la que se esté: hay que volver a pedirlo al cambiar.
- Cada mar tiene su luz: cielo, sol, sombras, aire y agua, en `Escenario.MARES`, y a la isla le toca la de su `zona` del mundo sin decir nada. En Cobre el sol es naranja y tiñe todo lo que no luce: las fotos de `foto.py` salen con la luz de Nácar mientras el plano no diga `LUZ`, así que los colores se miran en el juego (`pruebas/corre.sh isla`). Lo que arde en `vivo.gd` lleva `solea` a uno y el aire del color del fuego, o de lejos se apaga.
- Una isla puede tener **su propia luz**, por encima de la de su mar: `Escenario.SUYAS` en el juego (cielo, sol, sombras, `tinte` de la hierba, agua) y, en su plano del generador, `SOL` (de dónde viene; los mismos grados que `sol`) y `LUZ` (los mismos colores, para que `foto.py` los enseñe sin abrir el juego). Es Modorra, un atardecer lila y melocotón.
- `pinta_suelo(X, Z, sol, o)` en el módulo de una isla dibuja en el mapa horneado del suelo: bajando la oclusión, la arena se tiñe del color de `hueco`. La plaza de Modorra es así una colcha de rombos en dos lilas, y hacía falta: la luz del farol del sereno es amarilla y sobre la arena clara no se veía. Si en tu pista se pinta algo en el suelo, míralo en foto antes de darla por buena.
- **Lo mullido** (las lomas de Modorra, `almohadon()`): cada bollo es una tapa llana y cuatro faldones, 10 triángulos; en pirámide, con 8, parece una peña. La costura, clara: la oclusión ya la oscurece, y pintada de morado eran grietas. Con `k=4` se sombrea como una curva y la oclusión cuenta la mitad: sin eso, el lado de la sombra sale casi negro. Y un canto a rayas con su cordón, con las normales de abajo mirando abajo y las de arriba, arriba, parece un rollo de tela con un solo cuadro por raya.
- **Un campo de flor** se lee por las cabezas, repartidas por toda la mata y no en un manojo en medio. Si solo se puede mirar desde fuera, cada espiga es un rombo de una cara vuelta hacia fuera: dos triángulos. Con la textura de hojas teñida de lila salía parda; con la de corteza, basalto.
- Si la isla tiene algo que ninguna prueba común mira, escríbele la suya, corta: `prueba_modorra.gd` comprueba que los toldos no tapen a quien juega, que el sereno haga su ronda sin estorbar y que el pueblo despierte con la campana y se vuelva a dormir.
- **Lo que cuelga de una fachada y se mueve** (los toldos de Modorra) va en `VUELOS` en todas sus posturas, con `_vuela()`: con una pared detrás, la cámara entra en la casa y no dibuja hasta donde diga `VUELOS`; lo que quede fuera sale delante de quien juega. Las cajas no giran: en una casa en diagonal, a trozos. `PARTES=camara` no lo ve, porque solo mira la malla de la isla; `prueba_modorra.gd` (`PARTES=toldos`), sí.
- **Que la isla haga algo cuando quien juega la toca** (la campana que despierta a Modorra, `islas/modorra/vivo.gd`): `Destrozos.actual.alcanza` avisa de por dónde pasa cada ataque, rompa algo o no, y de quién es; `vivo.gd` mira si pasa cerca de lo suyo. Mientras dura, `Charlas.pasa[<isla>] = true`, y los vecinos pueden contar otra cosa con `"si": "pasa:<isla>"`; bórralo en `_exit_tree`. `juego.gente.suelta(<quien>, <frase>)` hace que uno diga algo por su cuenta, si se le oye.
- **Un vecino que pasea:** `"ronda": [Vector3, ...]` en su ficha. Va de sitio en sitio en línea recta, así que entre uno y otro no puede haber nada; se para solo cuando tiene cerca a quien juega. `prueba_modorra.gd` (`PARTES=ronda`) le hace dar la vuelta entera.
- Lo que cierra la linde se coloca **desde el límite** (`_tras()` del plano de Modorra), no a ojo: con el canto 60 cm por detrás, `prueba_isla` encuentra veinte choques que no se ven.
- Un edificio que no se rompe, por muy grande que sea, va con **cajas finas**: por encima de 1,8 m de grueso el juego lo toma por una casa y un golpe abre una habitación con sus muebles. Con 1,7 m le saca un mordisco (la luna de Luna Nácar son dos anillos de cajas).
- Lo mismo con un cilindro de más de 0,9 m de radio y entre 1,5 y 40 m de alto: a una colina se le abriría un cuarto por dentro. Dale 41 m y el juego la toma por un tronco gigante, al que no se le abre nada (las colinas y el ovillo de Ovillo).
- Animales en un redil: `NO_SE_ROMPE = ('valla',)`. Si la valla cae, se entra, se les atraviesa y `prueba_isla` avisa («ni a donde no se llega»).
- Campos, surcos y corros pisados: píntalos en `mascara` (`surcos_` de `ovillo.py`), que no cuestan un triángulo. Hechos con tiras de malla parecen tablones tirados en la hierba.
- Cuerda, hilo y madejas: la capa `CORT` teñida, con la `v` a lo largo, da hebras sin gastar triángulos. Un cabo trenzado barato, `maroma` de `ovillo.py`: seis caras que giran una por tramo.
- Lo que se rompe pegado a una pared fina abre camino al otro lado: el juego mira lo que hay bajo la caja y hasta 3 m más allá. `prueba_isla` lo dice («ni a donde no se llega»). Se arregla con una caja maciza detrás de la fina.
- Una función tuya que se llame como algo de la tabla `ROMPE` de `objetos.py` (`arriate`, `murete`, `cabo`...) se apunta sola como cosa que se rompe: 264 matas de Luna Nácar lo fueron un rato. Al revés, lo que está donde no llega nadie, por un alias (`_abedul = abedul`) no se apunta.
- Lo que cierra el borde de donde se anda no se rompe aunque esté en `SE_ROMPE`: abriría la isla. Mételo un metro hacia dentro.
- Las flores se leen desde 10 m si miden 25 cm de radio o más y se abren hacia fuera; las manchas planas en el prado no se ven a ras de suelo. Para llenar el horizonte, lomas de color fuera de donde se anda: 150 triángulos cada una.
- Pintar sobre una malla irregular (vetas, sombras, prado que trepa): apoya cada punto en su triángulo de verdad (`sobre()` de `luna.py`) y no en la fórmula de la curva, o los bordes salen dentados.
- Un vértice con `k` 9 da luz propia aunque sus vecinos la tengan horneada: así alumbran los cristales de Luna Nácar la pared en la que están, sin costuras ni sombreador nuevo.
- En las fotos `vista_*` de `prueba_isla` puede faltar media isla en un sitio cerrado: lo que se dibuja se decide con la cámara de quien juega, que en ese momento está en otra parte. En las `juega_*` no pasa.
- El nodo de la malla no puede llamarse como uno de sus huesos: Godot le cambia el nombre al hueso y `find_bone` da -1. En `mueve.py` se llama `malla`.
- Lo que mueve `vivo.gd` no se rompe. No lo apoyes en nada que se rompa, o se queda en el aire: los molinillos de Cuartilla van en su propio palo, al lado de la valla.
- Papel menudo (grullas, barquitos, hojas sueltas): la cara que da la espalda al sol sale gris y la figura no se lee. `papel_()` de Cuartilla les pone la normal medio hacia arriba.
- Una mata alta de tallos finos necesita pie, una `bola(..., hojas=True)` baja: sin él hay choque donde no se ve nada.
- Un cercado como el de Cuartilla, con 13 m libres y dos entradas de 5 m, son 17 tramos de 4,4 m puestos a 15 m del centro (`pista()` de Cuartilla). Cada tramo es un choque, se rompe entero y abre paso.
- Quien juega se orienta por lo que sobresale: una seña distinta y alta a cada lado (en Cuartilla, chimenea, cintas, cometa y muelle) y la grande en medio.
- `duna()` de Las Migas está hecha para montes de 3 m. En una de 6 o 7, con los valores de siempre, el choque y lo que se ve no coinciden en las esquinas: `rug=.3, cuad=6, justo=.95`.
- Mide el choque (`ajusta`) antes de ponerle puntales, cabos o lo que sobresalga, o saldrá una caja ancha que no se ve. Algo que se estrecha, como la proa cortada de Quilla Vieja, son dos o tres cajas a lo largo (`de=`).
- Un cartel sobre dos palos lleva un listón a media altura: sin él, el choque de en medio no se ve.
- Un llano de arena parece vacío aunque tenga cosas. Un camino de tablas a ras de suelo (`camino_de_tablas` de Quilla Vieja, 500 triángulos para 110 m) lo arregla mejor que cincuenta matas, y dice por dónde se va.
- Por dentro de algo grande se pelea bien si cada costilla es un choque fino y entre dos caben 2,5 m libres: el barco de Quilla Vieja son 26, se entra y se sale por donde se quiera y cortan las balas.
- El hueco de `quilla_mira` va a unos 9 m de donde se pone uno y con su centro a más de 4 m de la orilla: el barco mide 7 x 3 y se pone en diagonal. Se mira con `ISLA=<id> pruebas/corre.sh llave <carpeta>`.
- `AFINA` tercero (el de `ESPESURA`) es lo que el choque puede cortar una esquina: con 1,2 sale un muro invisible delante de cada fachada que hace ángulo. Con 0,3 y el `LIMITE` 0,7 m por detrás de las paredes no se nota, y las cajas de orilla que quedan dentro del choque de una casa sobran: Candil quita así 25 (`_sin_las_de_detras`).
- Fuego que se vea desde cualquier lado sin transparencias: capas una dentro de otra, las de fuera con las caras del revés, así cada una se ve por detrás de la siguiente (`llama_` de `islas/candil/mueve.py`). Un hueso por anillo y una onda que nace abajo bastan para que lama.
- Una ladera en rejilla pasa por encima de lo que se anda si solo se recortan sus vértices: baja la altura en cuesta hacia la linde, con valores negativos y sin tope, y la malla se mete bajo el suelo justo donde debe.
- Lo primero que se ve, míralo a 780x1688: de pie, el móvil abarca 33 grados a lo ancho. El candil se giró para que su llama cupiera al desembarcar.
- Un fuerte (Fuerte Cerrojo) sale barato: cada lado de la muralla es una cara de 12 a 15 m con su mapa de luz (`pano()` de `muralla.py`), molduras de lado a lado (`faja()`) y **un** choque de 1,7 m de grueso por la cara de dentro. Diez lados de 50 m, con sus almenas, son 5.000 triángulos y siete choques.
- Un muro largo se hace pesado si no pasa nada en él: cada 6 o 7 m, un arco ciego (enlucido, ladrillo, portón, reja), un contrafuerte, un pendón o un farol de pared, que no gastan choques.
- Al salir de una puerta, delante hay que ver por dónde se sigue: si lo que hay es otro muro, un letrero con flecha.
- Los pilares de una pista tapan la cámara de la pelea si pasan de 2,5 m. `_lejos` busca por dónde se sale de un cercado (`_lejos`) y un lado sin nada detrás (`_despejado`).
- Lo que mueve `vivo.gd` no sale en `foto.py`. `VIVO=1 python genera.py boceto` lo pone quieto en su sitio para verlo (`previa()` de Fuerte Cerrojo); luego hay que volver a pasar `genera.py` sin ello, o acaba en la malla.
- `caballete` y `portico` también están en `ROMPE`: el soporte de la cadena se rompía de un puñetazo.
- Con `TMPDIR` en una carpeta que ya no existe, `xvfb-run` se va sin decir nada y la prueba parece que no ha hecho nada.
- Un remate que vuela sobre un muro (losa de almena, alero, chapitel) enseña el cielo si se mira desde abajo, porque por debajo no tiene cara: se sube el muro por detrás hasta tocarlo, y sale gratis.
- Las banderas van en la malla de `vivo.gd` (`cabrestante.py` de Fuerte Cerrojo) con pocos huesos: uno por columna de tela, y los mismos para todas las de un juego, porque solo se trasladan. Cada vértice va entre dos columnas (`PESOS`). Todas al mismo viento.
- Con muchas paredes grandes, el mapa de luz se come el paquete de 3 MB: fachadas a 8 puntos por metro, tejados a 4,5 y a la mitad lo que no se ve de cerca (`c.esc` de `CARTAS`, al final de `monta()`). Y `lossy_quality=0.7` en `mapa.png.import`.
- **Todo lo construido se puede caer** (Alex, 25-12). Cada casa, muro, árbol o máquina es una llamada a su propia función, con su propio choque, cerrada por los cuatro lados y por arriba, y con lo que le cuelga puesto en la misma función. Esas llamadas se hacen desde el módulo de la isla (`islas/<id>/<id>.py`): `objetos.py` solo apunta lo que se llama por su nombre desde ahí, así que las funciones pueden estar en otro fichero (`pueblo.py` de Fuerte Aldaba), pero no quien las coloca.
- Lo que mide más de 7 m no se rompe y `objetos.py` no avisa: mira el recuento que saca por nombre. Los muros, en tramos de 6,9 m con un hueco entre uno y otro.
- Una pared larga a columnas: la última, en `L` justo (`[L * i / n for i in range(n)] + [L]`). `L * n / n` no siempre da `L`, la columna se queda sin la normal que comparte con el tramo de al lado y en la esquina se abre una rendija de cielo.
- Donde ya cierra otra cosa (un acantilado, una muralla), `TAPIADO(x, z)` en el `plano.py` quita los choques de la costa.
- Para llenar suelo sin gastar choques, lo que no pasa de medio metro: esterillas, botas, flores y pintura (`raya()` de Fuerte Aldaba, a 3 cm del suelo y a 6 de unas losas). En la arena, pintura roja: la clara no se ve.
- El abecedario de `letras()` no tiene coma, dos puntos ni cifras.
