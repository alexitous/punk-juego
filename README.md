# Punk

Prototipo de juego Android en tercera persona hecho con Godot 4.7. De momento: un pueblo de cinco barrios por el que pelear, joystick en pantalla,
cámara libre, minimapa, diecisiete frutas con cinco habilidades cada una y marines rasos con sable o fusil.

**Jugar en el navegador:** <https://alexitous.github.io/punk-juego/>

**Android:** [punk.apk](https://github.com/alexitous/punk-juego/releases/latest/download/punk.apk) (arm64)

## Controles
- **Mitad izquierda:** joystick. Un poco, anda; hasta el borde, trota; más allá del borde, corre.
- **Resto de la pantalla:** arrastra para girar la cámara. Con dos dedos, acerca o aleja.
- **Auto**, abajo en el centro: mientras se mantiene pulsado, el personaje va a por los rivales y pelea solo. Los dedos siguen mandando: el joystick lleva los pies, una habilidad pulsada sale y la cámara arrastrada se queda un rato donde se deje. Al soltarlo, se para.
- **Minimapa**, arriba a la derecha: al tocarlo se abre el mapa entero y con otro toque se cierra.
- En ordenador: WASD, Mayúsculas para correr, M para el mapa y la barra espaciadora para Auto.

## Combate
- El selector cambia entre ataques **físicos** y de **fruta** (solo si el personaje ha comido una fruta prohibida).
- **Fruta Panal:** barreras de vidrio liso. *Domo* y *Muro* (cuadrado) duran mientras se mantiene pulsado; *Muro lanzado* sale al instante de un toque; *Domo aplastante* encierra al enemigo elegido, encoge 3 s y lo aplasta; *Tenaza* cierra dos barreras cuadradas a los lados del enemigo elegido.
- **Elegir enemigo:** tocándolo (o con F). Sin elegir, vale el que quede más centrado delante.
- **Temple:** la voluntad. Se aprende con los talentos, en tres ramas: Armadura, Observación y Conquistador (`docs/TEMPLE.md`).
- `guiones/combate/`: vida, golpes, enemigos y barreras. `guiones/frutas/`: una carpeta por fruta. `guiones/interfaz/`: botones y barras de vida.
- El mundo, los nombres y los personajes son propios.

## Talentos y puntuación de poder
Pelear da experiencia; la experiencia, niveles, y cada nivel un punto para gastar en cuatro ramas: **Temple**, **Armas de fuego**, **Espadas** y **Fruta prohibida**. El botón de al lado de la fruta (tecla T) abre la pantalla y para el juego. Todo, en `docs/TALENTOS.md`: la fórmula, los grados, las ramas, cómo se añade una quinta y el equilibrio.
- **Puntuación de poder**, de 1 a 1000 (`Luchador.poderio()`): resume lo que cada personaje sabe hacer, con la misma fórmula para todos. Un raso, 7; el jugador al empezar, entre 24 y 69 según su fruta; al máximo, 803. Se ve junto a la barra de cada rival. No multiplica el daño: solo la usan los destrozos y el choque de ataques.
- El primer talento de Espadas da el **sable** y el primero de Armas de fuego, el **fusil**, cada uno con su postura en el selector.
- **Sin nivel ni talentos el juego es el de siempre**, y así corren las pruebas: ni leen ni escriben la partida. La que la necesite llama a `juego.empieza_carrera()` y cambia antes `Partida.archivo`.
- La partida se guarda sola en `user://partida.json` (en la web, IndexedDB, y lo último en `localStorage` al cerrar) y sobrevive a recargar la página.
- **Vida, fuerza y velocidad** (`guiones/progreso/estadisticas.gd`): suben con cada nivel, y más la que más se use peleando. La velocidad llega a diez veces la del principio (66 m/s): a más de 13 se lleva por delante puestos, vallas y toneles. Se ven en la pantalla de talentos y en el aviso de subir de nivel. Prueba: `estadisticas`; peleando, `pruebas/equilibrio_cuerpos.gd`.
- En la web: `?nivel=40` empieza con ese nivel y sus puntos, `?velocidad=10` corre esas veces más sea cual sea el nivel, `?talentos=libre` deja aprender y quitar sin límite, `?llaves=bisagra` (o `todas`) da lo que hace falta para cruzar a otro mar (ninguno de los cuatro toca la partida guardada) y `?borra=1` empieza de cero.
- `guiones/progreso/` (cuentas, experiencia, partida y `ramas/`, un archivo por rama), `guiones/armas/` (sable, fusil y habilidades nuevas) e `interfaz/pantalla_talentos.gd`.
- Pruebas: `talentos`, `efectos` (cada talento, uno a uno), `poderio`, `ventaja`, `autoria`, `armas`, `pantalla` y `pantalla_villa`; `pruebas/equilibrio.sh <carpeta>` enfrenta las ramas con bots, y `node pruebas/partida.mjs` comprueba el guardado en un navegador.

## El pueblo
Escenario propio con aire de fondo de dibujo animado. Todo lo que se pisa es plano y está en y = 0; el agua queda a -1,1 m y no se entra en ella. x crece hacia el este y z hacia el sur.
- **La villa** (centro, donde empieza la partida): plaza en el origen, calle de casas altas al norte, dos callejones y una arboleda al sur. **El cuartel** (norte): el fuerte de los marines, su plaza, la batería del mar y un arrabal. **El puerto** (oeste): muelles, lonja, astillero, faro y mar abierto. **Los canales** (este): puentes, mercado cubierto, soportales y talleres. **Las huertas** (sur): molinos, cultivos, invernadero y casas de labor.
- Entre un barrio y otro hay ocho pasos, y todos los sitios tienen al menos dos salidas.
- **Cómo se carga:** cada barrio es una malla, un mapa de luz y un mapa del suelo (`escenario/<barrio>.glb`, `_luz.png`, `_suelo.png`). En la web, la villa va primero y los demás entran con el juego ya en marcha.
- **Qué se dibuja:** cada malla va partida en trozos, y `villa_vistas.gd` dice cuáles se ven desde cada casilla de 4 m a tres alturas de cámara. Lo demás se apaga. Así cuesta parecido estar en un pueblo de un barrio que de cinco.
- **Minimapa** (`guiones/interfaz/minimapa.gd`): gira con la cámara y marca a los rivales; los lejanos, en el borde. No se repinta al andar: el fondo es un sombreador. Prueba: `pruebas/corre.sh minimapa`.
- Todo sale de un generador que no está en este repositorio (`/root/punk-escenario`: un archivo por barrio, y `todo.sh` los junta, calcula lo que se ve y pinta el mapa).
- `guiones/escenario/escenario.gd`: monta los barrios, el agua, el cielo y las pompas, mueve lo que se mueve (aspas, barcas) y responde por las paredes. Se pide con `Escenario.actual`, que es `null` en el plano vacío:
  - `corta(a, b, radio)`: primer punto en que un ataque toca una pared, con el mismo formato que `Barrera.corta`. `tapa(a, b)`: si hay pared en medio.
  - `libre(p, radio)`, `sitio_libre(p, radio)` y `camino(desde, hasta)`, que devuelve el punto hacia el que andar en línea recta (la siguiente esquina). `barrio(p)`: en cuál cae.
  - Quien acaba dentro de una casa sale solo al sitio libre más cercano.
- `guiones/escenario/muralla.gd`: las paredes vistas como una barrera más, para que los ataques no las atraviesen. Prueba: `pruebas/seco.sh tapias`.
- `sombreadores/villa*.gdshader`: casas, suelo, agua, cielo y pompas. `villa_datos.gd` (barrios, choques, por dónde se anda) y `villa_vistas.gd` los escribe el generador: no se tocan a mano.
- **Se rompe:** barriles, puestos, farolas o árboles saltan en pedazos y dejan el paso libre; en las paredes se abren boquetes y en el suelo, cráteres. Cuánto, según el nivel de la habilidad y la puntuación de poder de quien ataca. Todo vuelve al rato. `destrozos.gd`, `heridas.gd` y `cascotes.gd`; explicado en `docs/ROMPER.md`. Para probarlo con otra puntuación, `?puntos=900` en la web.
- **Cámara:** con una pared detrás se acerca un poco y, si no basta, entra en la casa, que por dentro no se ve, y no dibuja lo que hay hasta la pared (`camara_tercera.gd`). Nunca se pega al jugador: dentro de un cuerpo solo se ve su contorno de tinta. Prueba: `pruebas/corre.sh ojo`.
- Las pruebas siguen en el plano vacío. En la web, `?plano=1` quita el pueblo y deja los bots.
- `pruebas/corre.sh villa`: paredes, cámara, caminos de un barrio a otro, 100 s de pelea y lo que cuesta dibujarlo desde los peores sitios de cada barrio (`VILLA=cuentas,paredes,camara,pelea,coste` elige partes; `BARRIO=puerto`, uno solo). `pruebas/corre.sh villa_fotos`: cámaras fijas (`SOLO=puerto,villa_calle`).

## El mundo
Islas a las que se va en barco sin recargar el juego. El mapa entero (57 islas, tres mares, niveles) está en `mundo/mundo.json` y se explica en `docs/MUNDO.md`; el mar y la carta, en `docs/MAR.md`; cómo se hace una isla, en `docs/HACER_UNA_ISLA.md`.
- `guiones/mundo/islas.gd`: la ficha de cada isla hecha: muelle, enemigos, nivel, cofre, quién manda en ella, faro, tablón.
- `guiones/mundo/viaje.gd`: el botón del muelle, el telón y el cambio de isla. `paquetes.gd`: en la web cada isla es una descarga aparte, que se pide al ponerle rumbo.
- `guiones/mundo/derrota.gd`: cuando tumban a quien juega. Despierta en el muelle y no pierde nada. `cofre.gd`: un punto de talento por isla.
- `guiones/progreso/encargos.gd`, `guiones/mundo/tablon.gd` y `guiones/interfaz/pantalla_encargos.gd`: los encargos de Socaire, que pagan una parte de lo que pide subir de nivel.
- `guiones/mundo/faro.gd`: al encenderlo, la carta enseña qué cofres quedan por abrir y a qué dueños no se ha tumbado.
- `guiones/duenos/`: quien manda en una isla. `duelo.gd` lleva la pelea (empieza al entrar en su pista y los demás se apartan); `dueno.gd` y `cabeza_dueno.gd` valen para cualquiera; `pregonera.gd` es la de Cascabel. Canta cada ataque antes de hacerlo, con un color por ataque. Con media vida miente con la palabra; el color nunca miente. Sin color, en blanco, es solo charla.
- Pruebas: `viaje`, `isla` (con `ISLA=<id>`), `mar`, `derrota`, `encargos`, `duelo`, `faro`, `cofre`. `pruebas/arranca.sh` arranca como quien juega, en cada isla: por ahí salen los fallos de la carga, que las demás no ven. En un navegador, `viaje.mjs`, `derrota.mjs` y `duelo.mjs`.
- Lo que cuesta ganarle a un dueño: `pruebas/equilibrio_dueno.gd` (en su cabecera, la orden).
- Para probar sin ir andando: `?isla=cascabel&nivel=7&sitio=dueno` (o `cofre`, `faro`, `12,-30`). `?sitio=casa&puntos=900`, delante de la casa que se cae y con fuerza para tirarla en tres golpes. `?barco=5`, en el mar el tiempo pasa cinco veces más deprisa.

## Rivales
En cada partida, tres **marines rasos**, que al morir vuelven a los 3 s en otro sitio con el arma que les toque. El **rival con fruta** está hecho, pero de momento no sale ninguno (`RIVALES` en `principal.gd`); vuelve con otra fruta cada vez.
- `guiones/bots/bot.gd`: el rival con fruta. Hereda de `Jugador`, así que usa las mismas habilidades. Su cabeza (`cabeza.gd`; la de los marines, `guiones/marines/cabeza_marine.gd`) elige a quién atacar y con qué, y mueve un joystick y unos botones de mentira. De cuerpo, la malla sencilla del personaje teñida del color de su fruta.
- Rodean las paredes, no atacan a través de ellas y aparecen siempre en sitio libre.
- `guiones/bots/tacticas.gd`: a qué distancia y cómo usa cada habilidad. Una habilidad nueva necesita ahí su línea.
- En la web, `?bots=1` (de 0 a 6) pone esos rivales con fruta y ningún marine; `?marines=3` (de 0 a 6), esos marines. `?entrena=1` pone los dos muñecos de entrenamiento, que son los que usan las pruebas.
- Antes de que salgan se preparan siete frutas, para que no haya tirones en plena pelea.
- `pruebas/corre.sh bots`: las frutas en manos de un bot, muerte y vuelta, y 100 s de pelea libre. `node pruebas/bots.mjs`: la partida de verdad en un navegador.

## Botón Auto
Para cuando el personaje corre tanto que con el joystick no hay quien lo lleve. Lo pone `principal.pon_auto()`; en las pruebas de siempre y con `?entrena=1` no existe (`jugador.piloto` es `null`).
- `guiones/bots/piloto.gd`: la cabeza de los rivales puesta en el jugador. Va al elegido o al que tenga más a mano, por las calles si hace falta, y pelea con todo lo que sepa cambiando de postura. Al soltar vuelve a la que había.
- Los pies no pasan por el joystick: `Piloto.mps` son los metros por segundo a los que quiere ir. Cuánto antes frena y hasta dónde mira salen de `Jugador.velocidad`, sin dar por hecho ningún tope.
- De 1 a 5 veces la velocidad del principio cambia de manera de pelear (`_rayo()`): acaba plantándose delante, da un combo y sale a por otro. Lo que le queda a una habilidad que ya ha dado pasa entonces hasta cinco veces más deprisa (`cola()`).
- Apunta con su propia guiñada durante el paso de física; la cámara de verdad gira poco a poco (`CamaraTercera.busca`) y, a la carrera, se abre y se queda atrás (`lanzado`). El polvo y los trazos: `guiones/combate/polvareda.gd` y `trazos.gd`.
- Prueba: `pruebas/seco.sh piloto`; con `PILOTO=pueblo`, `carreras`, `colas` (en qué se le va el tiempo con cada fruta) o `fotos`, solo esa parte. En un navegador, `node pruebas/auto.mjs`.

## Marines
Nunca tienen fruta y no se pegan entre ellos. Un raso tiene 45 de vida; un rival, 100. `guiones/marines/`:
- `escalafon.gd`: de qué nivel viene cada uno. Los que vuelven están a la altura de quien juega: los rasos, al 80 % de su nivel; y desde el nivel 6 uno de los tres puede ser un mando, al 60 %, con cuerpo de jugador, su arma aprendida (remolino, perdigonada, petardo...), el pañuelo dorado y su grado escrito encima. Sin experiencia, los rasos de siempre. Prueba: `escalafon`; peleando, `equilibrio_cuerpos.gd` con `relevos`.
- `marine.gd`: hereda de `Bot` y cambia el cuerpo, las armas y cómo se mueve con cada una. Lleva siempre las dos y se ve una. Nunca salen los tres con la misma.
- **Sable** (`tecnica_sable.gd`, `tecnica_carga.gd`): hasta tres tajos seguidos y una embestida para acortar distancia.
- **Fusil de cerrojo** (`tecnica_fusil.gd`, `bala.gd`): se planta, apunta 0,95 s y dispara a donde va a estar su presa. Una línea (`mira_marine.gd`) avisa al jugador: a rayas mientras lo sigue, entera cuando ya no; quien cambia de rumbo entonces se libra. Un golpe de 8 o más le quita la puntería. Entre tiro y tiro acciona el cerrojo. De cerca, culatazo (`tecnica_culatazo.gd`).
- `armeria.gd`: las dos armas, construidas por código; una sola malla y una sola pintura cada una.
- `poses_fusil.gd`: la biblioteca de animaciones no tiene ninguna de fusil, así que se calculan: cada toma dice dónde está el arma y cómo se vuelve el pecho, y de ahí salen los codos.
- `uniforme.gd`: la ropa. Una sola malla (`personaje/marine.glb`, 6.000 triángulos) sobre el esqueleto y las animaciones de `punk.glb`. En `marine.png`, el pañuelo, la borla y la cinta de la gorra son grises y con un cuarto de opacidad: el sombreador los tiñe de `color_zona`.
- Pruebas: `marines` (cómo pelean), `marines_frutas` (cada fruta contra tres), `marine` (el cuerpo), `poses`, `tiro`, `armeria` y `enpelea` (fotos).

## Fruta Forja
Partes del cuerpo que se vuelven armas de metal al rojo. En el entrenamiento se cambia de fruta con el botón «Fruta: …» (tecla E) o con `?fruta=forja` en la web.
- `guiones/frutas/frutas.gd`: registro de frutas (nombre, colores y habilidades).
- `guiones/frutas/forja/forjado.gd`: construye las armas por código (`caja`, `torno`, `placa`, `suma`).
- `guiones/frutas/forja/transforma.gd`: cambia un hueso por un arma: `jugador.transforma.pon("lowerarm_r", arma)` y `quita(...)`.
- `jugador.apunta`, `vuelta`, `blanco()`, `postura(si, aleja, toma)`, `en_aire(si, toma)`, `gesto()`; `camara.sacude()`.
- `pruebas/corre.sh transforma`: comprueba todo lo anterior y saca capturas.

## Frutas
Siete, con cinco habilidades cada una (`guiones/frutas/frutas.gd`). Se eligen con el botón «Fruta: …», con la tecla E o con `?fruta=tinta` en la web. Para hacer o cambiar habilidades: `docs/HACER_UNA_FRUTA.md`.

- **Panal:** arriba, en Combate.
- **Forja:** *Filo* (hasta tres tajos seguidos; parte proyectiles), *Ráfaga* (cañón giratorio mientras se mantiene), *Bombarda* (se apunta manteniendo y al soltar sale la bola), *Torbellino* (gira con dos hojas mientras se mantiene) y *Arpón* (engancha a un enemigo y lo trae).
- **Tinta:** *Trazo* (pinceladas; la tercera es mayor), *Charco* (se apunta y al soltar frena y mancha), *Buceo* (nada bajo el suelo y sale de golpe), *Doble* (deja una copia a la que atacan) y *Marea* (una ola que arrastra).
- **Zarza:** *Látigo* (tres golpes de liana), *Vaina* (planta que dispara sola; dos como mucho), *Cepo* (raíces que sujetan), *Jardín* (corro que cura y frena) y *Fauces* (planta carnívora donde se apunte).
- **Péndulo:** *Aguja* (se clava y repite el golpe), *Remanso* (burbuja donde el tiempo casi no corre), *Rebobina* (vuelve tres segundos atrás, con la vida que tenía), *Pausa* (congela a uno y el daño le llega junto) y *Campanada* (se carga hasta tres).
- **Nimbo:** *Chispazo* (rayo que salta entre enemigos), *Vendaval* (viento que empuja y devuelve proyectiles), *Centella* (cruza 9 m hecho rayo; dos cargas), *Nube* (persigue a un enemigo) y *Tormenta* (rayos alrededor y uno enorme al soltar).
- **Geoda:** *Puños* (tres golpes de cristal), *Grieta* (fila de púas), *Coraza* (aguanta y, con otro toque, devuelve lo parado), *Prisma* (rayo que se reparte) y *Menhir* (cristal que cae y se queda clavado; otro toque lo revienta).

### Comprobar una fruta
- `pruebas/corre.sh <habilidad>`: la juega con toques y saca capturas. `pruebas/corre.sh estados`: lo que comparten todas.
- `pruebas/repaso.sh`: todas las pruebas sin pantalla.
- `node pruebas/tirones.mjs - tinta 1`: lanza las cinco en un navegador y falla si alguna no sale, da error o compila un sombreador en pleno combate. Si falla por eso, falta algo en su `muestra()`.
- `node pruebas/cambia.mjs - <carpeta> [semilla]`: cambia a las 17 frutas en plena pelea, tocando la lista y con una habilidad recién lanzada. Falla si alguna no llega, si algo da error o si el juego se cuelga.
- `SEMILLA=3 pruebas/seco.sh trabado`: seis minutos de pelea vigilando que nadie se quede trabado: preso, aturdido, agachado, invisible, con una habilidad que no acaba, con la cámara apartada o sin la fruta que ha pedido. Con `PLANO=1`, también que pueda andar.

### Que vaya fluido en el móvil
- **Interfaz:** cada botón, barra y texto es una pieza que solo se repinta cuando cambia (`botonera.gd`, `marcador.gd`, `seleccion.gd`). `pruebas/seco.sh repinta` falla si algo vuelve a repintarse en cada cuadro.
- **Web:** `exporta_web.sh` cambia una línea del `index.js` del motor para pintar directamente en la página, sin una copia de más ni esperar a la tarjeta gráfica al final de cada cuadro. Con `?copia=1` va como venía, para comparar en un móvil.
- **Solo se compila lo que se usa, y sin parar el juego:** Godot compila de entrada cuatro variantes de cada sombreador que luego no usa. De 332 programas solo dibujaban 95. `web_pereza.js`, que `exporta_web.sh` mete en la página, los apunta y los compila la primera vez que se dibuja con ellos. En la carga, en el momento. Ya jugando (`_a_jugar` en `principal.gd`), los de los materiales van a una cola: en paralelo si el navegador sabe y, si no, un rato en cada cuadro. Lo que los necesita no se dibuja hasta que están, y como las frutas se preparan en un hueco que no se ve, cambiar de fruta no para el juego. `_enfria` espera a que no falte ninguno. Con `?sinpereza=1` va como venía; con `?revisa=1` avisa si se le escapa algún uniforme.
  - Depende de cómo pregunta el motor. Al cambiar de versión de Godot o tocarlo: `node pruebas/programas.mjs`, que compara programa a programa, y otra vez con `CHROME_ARGS="--enable-angle-features=enableParallelCompileAndLink"`, que compila en paralelo como casi todos los móviles. Después, `JUGANDO=1 node pruebas/tirones.mjs - <fruta> 1`, que elige la fruta ya jugando.
- **Pantalla de carga:** `web/portada.js`, que `exporta_web.sh` mete en la página: un dibujo, lo que falta y un consejo; se funde con el juego al arrancar. Los dibujos y el icono salen del propio juego (`web/haz_portada.sh`). El botón de pantalla completa solo está ahí, y lo elegido se recuerda. `web/manifest.webmanifest` permite ponerlo en la pantalla de inicio del móvil como una aplicación. Prueba: `node pruebas/portada.mjs -`. Con `?sinportada=1`, la de Godot.
- **Sonido:** en la web no lo mezcla el motor, que lo haría en el mismo hilo que el juego, sino la página: `web_sonido.js`, que `exporta_web.sh` mete en ella. Por eso `driver/driver.web` sigue en `Dummy` en `project.godot`; si alguien lo quita, la exportación se para y lo dice. Los sonidos van al lado del juego, no dentro, y se bajan cuando ya se está jugando. Con `?sonido=0`, callado. Cómo se le pone sonido a algo: `docs/SONIDO.md`. Pruebas: `sonido`, `altavoz`, `momentos` (qué suena en cada habilidad) y `node pruebas/sonido.mjs`, con la página de verdad.
- **Medir:** `node pruebas/perfil.mjs <carpeta web>` dice en qué se va el procesador del navegador en una pelea; `QUITA=mente,hud pruebas/seco.sh gasto`, lo que ahorra quitar cada cosa. Sirven para comparar versiones, no son los tiempos de un móvil.

### Manchas negras
Tres causas, todas arregladas. Para buscar más: `node pruebas/negro.mjs <carpeta web> <minutos> <carpeta>`, que mira todos los cuadros de una pelea.
- **El navegador dibuja un `MultiMesh` con los datos de otra cosa.** Lo evita `web_refresco.js`, que `exporta_web.sh` mete en la página. Con `?sinrefresco=1` va como venía.
- **Lo que se prepara antes de usar una fruta se veía un instante a tamaño enorme.** Ahora se dibuja aparte, en un hueco que no sale en pantalla (`_caja_tibia` en `principal.gd`). Prueba: `pruebas/corre.sh tibia`. Tiene que dibujar igual que el juego (misma escala 3D y el sol en su capa): si no, Godot compila otra variante de cada sombreador y hay un tirón en cada lanzamiento. Eso solo lo ve `node pruebas/tirones.mjs - <fruta> 1`; hay que pasarla siempre que se toque.
- **La cámara acababa dentro del jugador** con una pared detrás. Prueba: `pruebas/corre.sh ojo`.
- La rama `caza17` lleva un buscador: con `?caza=1`, al ver negro para el juego y va apagando piezas hasta dar con la culpable.

## Pendiente
- **Nombre del personaje:** no tiene uno fijo. Lo elegirá el jugador al crear una partida nueva; hasta entonces, no ponerle nombre en pantalla ni en los textos.

## Archivos
- `guiones/principal.gd`: monta la escena (pueblo o plano, luz, jugador, controles).
- `guiones/jugador.gd`: movimiento y mezcla de animaciones.
- `guiones/camara_tercera.gd`, `guiones/entrada_tactil.gd`: cámara y joystick.
- `guiones/aspecto.gd` y `sombreadores/`: sombreado de dibujo y contorno de tinta.
- `personaje/`: modelo, texturas y velocidad de cada animación. Cambiar el modelo es sustituir estos archivos.
- `exporta.sh`: genera los APK. `publica_web.sh`: exporta y publica la versión web. `pruebas/publica_sola.sh`: lo repasa todo y publica solo si pasa. `pruebas/`: prueba automática en el servidor, en un navegador y en un emulador de Android.

## Créditos
- Animaciones: Universal Animation Library de Quaternius (CC0).
- Sonidos: grabaciones de dominio público (CC0) de rubberduck, qubodup, Kenney, StarNinjas, Rango Mango, Luckius, AntumDeluge, bart y BMacZero, retocadas y mezcladas con otras hechas por ordenador. Una por una, en `sonidos/CREDITOS.md`.
- Música: Komiku (Loyalty Freak Music), CC0. Las cuatro, en el mismo sitio.
- Malla base generada con TRELLIS.2 a partir del diseño de Alex; accesorios modelados en Blender.
