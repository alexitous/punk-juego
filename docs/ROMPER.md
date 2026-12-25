# Escenario que se rompe

Pedido por Alex el 24 de diciembre. Orden acordado: **primero se publica el pueblo de cinco barrios; después, la parte 1; después, la parte 2.** Entre una y otra se publica y se mide en su móvil.

## Parte 1: objetos, fachadas y suelo
- **Objetos** (barriles, cajas, puestos, vallas, farolas, bancos): saltan en pedazos y dejan el paso libre.
- **Fachadas:** grietas, boquetes y cascotes donde pega cada ataque. El edificio sigue en pie y su pared sigue parando lo mismo.
- **Suelo:** cráteres dibujados. El suelo sigue siendo plano y en y = 0: no hay agujeros de verdad, porque las habilidades, los enemigos y los caminos cuentan con ello.
- **El destrozo va con el nivel de la fruta:** una de nivel 1 rompe cajas; una de nivel 10 revienta fachadas.
- **Todo se recompone** pasado un rato y sin que se vea.

Por dónde entrar, sin tocar las habilidades una a una:
- **Paredes:** `Muralla` es una `Barrera`, y `Barrera.detiene(...)` llama a su `impacto(punto, fuerza)` cada vez que un ataque da en una casa (98 llamadas en 76 archivos). Falta la normal, que da `corta`.
- **Objetos:** cada ataque con ficha (`Choque.Ataque`) dice en cada paso por dónde acaba de pasar (tramo, frente, disco o arco) y con qué `poder`. Basta cruzarlo con los objetos cercanos. Las habilidades sin ficha no están en `Frutas.ATAQUES`: hay que ver cuáles deberían romper.
- **Suelo:** `Explosion.estalla()` y los discos de mucho poder.
- **Generador** (`/root/punk-escenario`): los objetos van hoy pegados a la malla de detalle. Hay que sacarlos como piezas sueltas, con su choque y su luz. Los edificios ya salen numerados (`casa` en `malla.npz`).
- Al romper algo con choque hay que quitarlo de `_cajas` o `_cilindros`, del cuerpo de física y de la cuadrícula de caminos, y ponerlo otra vez al recomponerse (nunca con alguien encima).

## Cómo está hecho: los objetos
- **Generador** (`/root/punk-escenario/objetos.py`): vuelve a colocar cada barrio apuntando qué triángulos pone cada función de su tabla `ROMPE` (barril, puesto, farola...), corta lo largo en tramos y reparte cada objeto en piezas. No cambia ni el dibujo ni la luz. `junta.py` escribe `guiones/escenario/villa_rompible.gd` y mete el número de pieza en la malla (`CUSTOM0.z = capa + 64 * (pieza + 1)`).
- **Una fila de cosas con un solo choque** se reparte: uno para cada una. Lo que se puso encima de otra cosa sin función propia (la caja pequeña sobre el cajón, las matas de un bancal) está en `ADOPTA` y se rompe con ella: si no, se queda en el aire. `/root/punk-escenario/flotan.py` busca lo que falte por apuntar.
- **No hay nodos por objeto.** Todo sigue en la malla del pueblo. `Destrozos` guarda en una imagen pequeña cuándo y hacia dónde se rompió cada uno, y `villa_piezas.gdshaderinc` mueve sus piezas con una fórmula cerrada: vuelan, botan una vez y se quedan tumbadas; las de planta se encogen al caer, y una copa queda en hojas. Ni una llamada de dibujo más.
- Solo los trozos con algo roto cambian a `villa_rota.gdshader`, que dibuja las piezas por los dos lados. Los demás no pagan nada.
- **Fuerza** (`Destrozos.fuerza`): `(1,5 + poder) * (0,35 + 0,45 * log10(puntuación))`. Un puñetazo de raso, 1; una fruta 10 en manos de un dios, 23. Cada objeto tiene su aguante: una maceta 1, un barril 2, un puesto 3,4, una farola 5, un cañón 8, el monumento 10. Los golpes se suman.
- **De un solo toque** (Alex, 25-12: «las frutas o ataques con temple o espada o arma de fuego de nivel alto deben tirarlas de un solo toque»). Esa fuerza va con el logaritmo y a nivel 100 no llega al doble que a nivel 1: vale para lo que se hunde el suelo, no para esto. Contra lo construido se multiplica por `Destrozos.crece(nivel)`, `1 + 9,4 * (nivel / 40)²`, con el nivel de quien pega o su puntuación entre 8, lo que sea más. **Cuenta lo que se aprende:** frutas, Temple, espadas y armas de fuego (`Destrozos.sabe`). No cuentan los puños de raso, pasar corriendo ni los piratas corrientes, que siguen como antes: si no, cada pelea arrasaría la isla. Los de renombre y los rivales con fruta, sí.
  - **Una casa aguanta 60,** y contra ella ningún golpe de esos vale menos de 7,5 antes de multiplicar (`Derrumbes.MINIMO`). Salen de 6 a 8 golpes a nivel 1, de 3 a 6 al 10, de 1 a 3 al 20, 1 o 2 al 30 y **uno desde el 40, sea con lo que sea**. Lo muy grande (faro, noria, murallas) tiene que aguantar 150: uno desde el 60.
  - `PARTES=toque FRUTA=todas pruebas/seco.sh derrumbe` lanza todas las habilidades contra la casa, con los botones y sin nadie delante, a nivel 40 y a nivel 1. `FRUTA=armas`, las armas y el Temple.
- **Avisan** `Choque` (lo que vuela, en cada paso; lo que hiere de golpe, en `ahora()`), `Muralla.encaja` (lo que da en una pared) y `Explosion`. Con 1,6 veces la fuerza justa, el ataque rompe lo que tiene delante y sigue. Lo que no pasa por ahí avisa a mano: `Destrozos.sacude(...)` si hiere sin ficha y `Destrozos.topa(...)` si busca por su cuenta dónde está la pared.
- **Al romperse** se van su choque, su forma de física y sus celdas de los caminos, al acabar el paso. **Vuelve** a los 40 s si nadie lo mira ni está encima; a los 62, a la vista, con las piezas volviendo por donde se fueron.
- Lo que abriría el pueblo por donde no se anda no se rompe. Las vistas (`villa_vistas.gd`) se calculan como si lo rompible no tapase.

## Cómo está hecho: paredes y suelo
- **Nada cambia de sitio:** la pared sigue parando lo mismo y el suelo sigue en y = 0. Boquetes, grietas y cráteres los pinta el sombreador siguiendo el rayo de la cámara hacia dentro (`villa_heridas.gdshaderinc`, `villa_crateres.gdshaderinc`).
- `Heridas.pared(punto, normal, radio, hacia)`: hasta 0,45 m, solo grietas; más, boquete con la habitación detrás. En los muros macizos y las torres de piedra, un mordisco. `Heridas.suelo(punto, radio)`: en piedra, losas levantadas; en hierba, tierra; en el agua, nada. Dos golpes en el mismo sitio hacen crecer la herida en vez de sumar otra.
- **Topes:** 14 boquetes y 8 cráteres a la vez por barrio. Se curan a los 45 s sin mirarlos; si se miran mucho rato, a la vista.
- **Cuánto:** `Destrozos.boquete(fuerza, grosor)` y `Destrozos.crater(fuerza)` (0,32 m por punto). `Destrozos.HUNDE` dice qué habilidades hunden el suelo y cuánto; cortes, viento, luz y sonido no lo tocan.
- **Cascotes** (`cascotes.gd`): un solo `MultiMesh` reutilizado en anillo para todo el pueblo.
- Un trozo con piezas sueltas y con heridas lleva el mismo material, `villa_rota.gdshader`. Lo pone y lo quita `Heridas.aparta_trozo(i, motivo)` / `devuelve_trozo(i, motivo)`: se va cuando no queda ningún motivo.

## Pruebas
- `pruebas/seco.sh romper` (cuentas, golpes, caminos, ataques, reparación) y `pruebas/seco.sh heridas`.
- `pruebas/seco.sh rompen`: qué rompe cada habilidad (`FRUTA=<una>`). Las que no tienen por qué romper están en su lista `NADA`, con el porqué. Una habilidad nueva sale ahí si no rompe nada.
- Con dibujo: `ROMPE=fotos COSAS=barril,puesto pruebas/corre.sh romper <carpeta>` (cada cosa, en cinco momentos) y `QUE=menhir,palma PUNTOS=900 pruebas/corre.sh escena <carpeta> 960x540` (la habilidad entera, vista por quien juega).
- En la web, `?puntos=900` da al jugador esa puntuación de poder: para ver lo que rompe un almirante o un dios sin tener los talentos.

## Parte 2: casas que se caen enteras
Hay una, la florista de Albada (25 de diciembre). Aguanta 60, avisa a la mitad, tiembla 0,85 s, cae en segundo y medio y deja una ruina por la que se pasa de la plaza al callejón. Vuelve a los 90 s si nadie la mira ni hay nadie dentro; a los 150, a la vista. Para verla: `?sitio=casa&puntos=900`.

**Cómo está hecho**
- **Es un objeto más de `villa_rompible.gd`,** de tipo 8, con dos fichas por pieza: dónde está y dónde acaba. La parte en piezas `/root/punk-escenario/derrumbe.py`: paños de pared con su grueso, ventanas, tejado en doce cascos, forjados, vigas, tabiques, muebles y cascotes. De pie no cambia ni el dibujo ni la luz.
- **Lo que no se ve con la casa en pie** (cantos, forros, muebles, cascotes, y el suelo y las medianeras que tapaba) va en un trozo aparte, encogido bajo el suelo, que no se dibuja hasta que cae.
- **La caída** es una fórmula cerrada en `villa_piezas.gdshaderinc` (`casa_cae`): tiembla inclinándose, sale primero la planta baja y lo de arriba baja casi a plomo, cada pieza a su sitio del montón. **Las mismas cuentas están en `pose`, en `derrumbe.py`:** si se cambia una, se cambia la otra.
- **La luz:** no se hornea dos veces el mapa. Cada pieza lleva el sol y la oclusión del sitio donde acaba, y el suelo y las medianeras, los suyos. La sombra de la casa cae casi toda en su propio solar y en las dos medianeras, que se tapan con paredes nuevas: con otra casa hay que mirarlo.
- **`Derrumbes`** (`derrumbes.gd`) lleva lo demás: lo encajado, el aviso, los choques de la casa y los de la ruina, los caminos, a quién pilla debajo, el polvo y la vuelta. `Destrozos` le pasa los golpes. Por debajo de 3 de fuerza, nada. Lo de un mismo atacante en 12 pasos es un solo golpe, y de todo lo que dé en 80 (una ráfaga, ocho tentáculos, un rayo) cuenta como mucho 1,5 veces lo más fuerte. El primer golpe cuenta siempre entero. Cuántos hacen falta, en «De un solo toque».

- **La gente:** los paisanos a menos de 14 m echan a correr en cuanto tiembla (`Vecino.se_asusta`) y los piratas que van a lo suyo se vuelven a mirar. Que se caiga no es pegarles: solo se enfadan si les da, y con quien la ha tirado. Nadie acaba en los escombros ni dentro de la casa cuando vuelve: a los que pelean los saca `Escenario`; a los paisanos y a los piratas que duermen de lejos, `_aparta`. Una cuadrilla que se había parado pegada a ella se va a otra parte.

**Hacer otra** (las órdenes, en `/root/punk-escenario`)
1. **Elegirla.** Sin girar, de dos aguas, en esquina o exenta, que al caer se gane un paso y sin nadie con nombre a menos de 1,2 m. `python candidatas.py florista=16,-8,25,-2 …` dice cuántos triángulos se verían de más sin cada una; la del sureste de la plaza se descartó por eso (un 5,7 % más en la peor vista).
2. **Su ficha en `CAEN`,** en el módulo del barrio (`barrios/villa.py`, la florista es el ejemplo): qué paredes dan a la calle, los muñones, qué hay dentro (`dentro`), qué tapaba (`detras`), la forma del montón (`monton`), el paso (`paso`), dónde acaba cada trozo de tejado (`tejado`), los choques de la ruina (`ruinas`) y los huecos entre casas que hay que tapar para no abrir el pueblo por donde no se anda (`tapones`).
3. **Mirarla sin abrir el juego:** `python objetos.py villa` y `python derrumbe.py villa florista t=0.8,1.4,9 en:6.2,-3.4,83,2.9,-1`. Son segundos: aquí se arregla casi todo.
4. `python junta.py conserva=<los otros cuatro barrios>`: así solo cambia la malla del suyo. Unos 20 minutos la primera vez; si después solo se tocan las piezas, con `reusa` son 25 segundos. Con `rapido` salen menos triángulos en la peor vista de los que son: vale para probar, no para medir. Se mide con `python peor_vista.py <copia del juego> <x>,<z> 42 <x0,z0,x1,z1>`, antes y después.
5. Importar y `pruebas/seco.sh derrumbe`. Con dibujo, `PARTES=fotos pruebas/corre.sh derrumbe <carpeta> 780x1688`: la caída cuadro a cuadro, la ruina desde cuatro sitios y lo que cuesta cada foto. Y con la web exportada, `node pruebas/casa.mjs - <carpeta>`: la tira a golpes en un navegador y mira que no se compile nada mientras cae.

**Lo que costó esta**
- 4.575 triángulos más en la malla de Albada (de 83.477 a 88.052) y 142 KB más de descarga: 129 el juego y 13 los sonidos.
- **Dibujos:** en la peor vista con el móvil de pie, uno menos que antes; tumbado, tres más en pie y cuatro más caída. En el juego, delante de la casa, 125 en pie y hasta 131 mientras cae. Se pedían dos como mucho: para las demás casas, ni uno más en pie.
- La peor vista a menos de 42 m, con el móvil de pie: de 58.107 triángulos y 37 dibujos a 55.958 y 36, porque al volver a repartir la malla en trozos salió algo mejor. Tumbado: de 71.121 y 48 a 70.592 y 51 en pie, y 74.102 y 52 caída (un 4,2 % más).
- Unas tres horas, con la máquina llena. `derrumbe.py`, `Derrumbes` y las pruebas ya están hechos y valen para la siguiente: a esa le tocan su ficha y mirarla.
