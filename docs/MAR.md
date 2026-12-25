# El mar, el barco y la carta

Lo que hay entre isla e isla. `Viaje` (`guiones/mundo/viaje.gd`) quita la isla, crea `Mar`, espera a oír `llega` y pone la otra isla. Todo lo de aquí vive en `guiones/mar/`.

## Quién hace qué
| Archivo | Qué es |
|---|---|
| `mar.gd` | El contrato con `Viaje`, el manejo del barco, el rumbo solo, la cámara |
| `islas_mar.gd` | Las islas vistas desde el barco, por dónde no se pasa, dónde se atraca y por dónde se va |
| `barco.gd`, `estela_mar.gd` | El barco (balanceo, escora, vela, espuma de proa) y su estela |
| `agua_mar.gd` | El agua, el cielo y sus colores, que salen de cada zona |
| `taller_mar.gd` | Hace mallas con color en los vértices: cajas, torneados, suelos, emblemas |
| `carta.gd`, `carta_dibujo.gd` | La carta de navegar y su dibujo, una sola malla |
| `mandos_mar.gd` | Destino, flecha, velocidad, botón de la carta y de atracar |
| `bisagra.gd` | El paso entre el Mar de Nácar y el de Cobre: sus corrientes, por dónde se cruza y lo que se ve |
| `chubasco.gd` | El reloj y las gotas del chubasco |
| `gaviotas.gd`, `delfines.gd` | Compañía |

Sombreadores, cuatro: `mar_agua` (agua, orillas, estela, corrientes y remolinos), `mar_pieza` (todo lo macizo), `mar_cielo` y `mar_bruma` (la de los remolinos). Los cuatro se dibujan una vez en `Mar.muestra()`.

## Desde fuera
```gdscript
var mar := Mar.new()
mar.jugador = jugador; mar.camara = camara; mar.entrada = entrada; mar.capa = capa
mar.llega.connect(_llega)      # una sola vez, y solo en islas hechas
add_child(mar)
mar.zarpa("albada", "socaire") # el rumbo se puede dejar en ""
mar.abre_carta()               # al levantarse el telón, si se sale sin rumbo
mar.acaba()                    # deja jugador, cámara y pantalla como estaban

Mar.bote()                     # el barco amarrado: vela recogida, origen en la flotación, proa a -Z

var carta := Carta.new()       # también sirve sola, en tierra
carta.elige.connect(func(isla: String) -> void: rumbo = isla)
carta.abre("albada", nivel)    # detiene el juego; con carta.para = false, no
```

## Lo siguiente del camino, en la carta
Quien abre la carta le pone `carta.sigue = Rumbo.siguiente(progreso)`. Esa isla lleva una estrella dorada que late; al abrir, la hoja se mueve lo justo para que se vean ella y uno mismo sin que las tapen la leyenda, los botones ni la ficha (`_encuadra`); y su ficha dice a qué se va y qué nivel pide. Sin estrella si ya se está en ella o si la isla no está hecha. En el mar, el mismo renglón que en tierra (`MandosMar.pon_lo_siguiente`), menos delante de un paso, donde solo se habla del paso.

La ficha de una isla se mide antes de pintarla: `Carta._cuenta` reparte lo que va a decir y `caja_ficha` crece lo que haga falta (en vertical; en apaisado va de arriba abajo). Si le añades un renglón, ponlo en `_cuenta` y no tendrás que tocar nada más. La prueba `estrella` mira las 54 islas y los 4 pasos: nada cortado, nada fuera y ningún texto encima de otro.

El último paso de `Rumbo.CAMINO` es cruzar a Candil. Cuenta como hecho al desembarcar: `Progreso.pisadas` guarda todas las islas en las que se ha estado.

## La Bisagra
Se cruza con las tres llaves que piden sus datos (`Bisagra.se_puede`); en la web, `?llaves=bisagra`. `Mar.llaves` sale de `Progreso.llaves`, o se pone antes de `zarpa`.

- **Medidas.** Todo va en `u` (metros que se ha pasado de la raya: negativos en Nácar, positivos en Cobre) y `v` (a lo largo de ella, hacia el sur). `Bisagra.uv` y `Bisagra.mundo` van y vienen. `mar_agua.gdshader` hace la misma cuenta con las mismas constantes (`RIO`, `DIENTE`, `REMOLINO`, `CORRE`): si cambias una, cambia la otra.
- **El agua que empuja.** `corriente(p)` devuelve lo que arrastra, lo que zarandea y lo que hace girar. Aguas abajo del todo se abre y te suelta en tu mar: quien falla el hueco vuelve a empezar sin perder nada. Cerrada, la raya entera devuelve.
- **Yendo solo.** `Bisagra.camino` da los puntos y `Mar._sigue_el_paso` apunta contando con lo que lo va a llevar el agua. La carta suma los dos tramos.
- **Los dos mares a la vez.** A 1700 m del paso, `Mar` empieza a montar las islas del otro (`_otras`), 2,5 ms por cuadro; a 2600 las suelta. Al pasar la raya se cambian `islas` y `_otras` y se emite `cambia_de_mar`. Las del otro mar salen del horizonte según te acercas (`asoma`).
- **La bruma tapa el cambio.** Entre 32 y 7 m de la raya sube hasta comerse el fondo: ahí cambian el cielo, el aire y las olas (`_entre`, `_pon_el_aire`).
- **La cadena** está mientras falte la llave de Fuerte Cerrojo. **La quilla** la pone `Barco.pon_quilla(si)`, y cambia también los botes ya amarrados.

- **Va justa de dibujos:** 59 de los 60 permitidos con el rótulo del otro mar puesto (73.000 triángulos; con la cadena echada, 57 y 77.000). Lo que se añada a los mandos, que se esconda aquí, como hace el renglón del rumbo. Se mide con `MAR=cuesta`.

El paso de Tizón (`CartaDatos.PASOS[1]`) no está hecho: el tercer mar sigue siendo solo para verlo. Cuando se haga, dos de sus islas, Tropezón y Cuenco Negro, caen fuera del polígono del mar en `mundo.json` (a 3,8 y 1 km de donde se navega) y el barco no llega: hay que ensancharlo. `IslasMar.alcanza(id)` lo dice.

## El chubasco
Uno cada cuatro a nueve minutos, 54 segundos, y luego 26 de arco iris enfrente del sol. No empieza a menos de 1700 m de La Bisagra, para que se vea bien. No tiene sombreador propio: las gotas son una malla de `mar_pieza`, y el agua, lo macizo y el cielo llevan `nublado` y `arco`, que pone `Mar._pon_el_aire`. Para verlo ya: `mar._chubasco.empieza()`.

## Cuando se hace una isla nueva
1. Basta con su ficha en `Islas.HECHAS`: en la carta sale entera y con un ancla, en el mar aparece su embarcadero y el barco atraca frente a `muelle`, saliendo hacia `mira`.
2. El muelle puede estar dentro de una cala. La boca necesita unos 15 m de agua en el `contorno` de `mundo.json`; si no, el barco no cabe.
3. Pasa `MAR=idas,rumbos pruebas/seco.sh mar`: va de cada isla hecha a la primera de su mar y a la siguiente, ida y vuelta, y a cada una desde 14 sitios al azar.
4. Alrededor del muelle no se ponen árboles ni casas en la silueta (`_estorba`): ahí van el barco y la cámara.

La silueta sale de `mundo.json` (contorno, alto, playa, bioma, adornos) y de su emblema. Albada es la excepción: su emblema es un mapa visto desde arriba, y la suya se hace a mano en `_albada`.

## Los datos
`/root/rl-venv/bin/python mundo/al_juego.py` escribe `guiones/mundo/carta_datos.gd` (101 KB) a partir de `mundo/mundo.json`, que es la fuente de verdad. No lo edites a mano. Los emblemas se graban forma a forma mientras los pinta `mundo/emblemas.py`.

Las mallas y la textura del agua: `/root/habitacion-3d/venv/bin/python mar/haz_barco.py` y `mar/haz_ondas.py`.

## Lo que ha costado aprender
- **La orilla pegajosa.** A miles de metros del cero, `is_point_in_polygon` falla por un centímetro. El barco lento quedaba siempre «dentro» y se le quitaba la velocidad de salida. Por eso `aparta` mide desde el centro de cada isla y deja dos centímetros de aire, y `_navega` no toca la posición si no ha habido contacto.
- **Los muelles no caben en un mapa de casillas grandes.** El general es de 32 m y se aparta 24 m de la costa; cerca de cada punta se busca con casillas de 8 m hasta mar abierto (`ruta`).
- **`Geometry2D.is_point_in_polygon` se equivoca** unas tres veces por millón: cuando su raya pasa justo por una esquina la cuenta dos veces o ninguna. Una sola bastaba para creer que el barco se había salido del mar y llevarlo al borde, a dos kilómetros. Pregunta con `IslasMar.esta_en`, que lo confirma y cuesta lo mismo. La prueba `saltos` guarda cinco puntos en los que falla.
- **El borde del mar hace recodos.** `libre` también mira que la línea no se salga de él; si no, el rumbo solo atajaba por fuera y el barco se quedaba empujando.
- **Una casilla libre no es mar abierto.** Entre una isla y sus islotes quedan charcas de dos o tres casillas. El trazado salía a una, no encontraba por dónde seguir y tiraba en línea recta contra el islote. `_es_charca` las descarta.
- **Los islotes, por casillas.** En una sola malla se dibujaban los de todo el mar aunque no se viera ninguno: 17.000 triángulos en Cobre. Partidos en nueve, unos 4.000.
- **Godot normaliza `NORMAL`** al guardar la malla: no sirve para llevar metros. Los datos sueltos, en `UV2`.
- **El agua se repite cada 480 m.** El origen solo se cambia a múltiplos de eso; así ni las olas ni el dibujo saltan.
- **El timonel era lo más caro.** A quince metros le sobran el contorno, los accesorios menudos y la sombra: de 82.000 triángulos a 28.000. `acaba()` se los devuelve.
- **La carta apaga el 3D** (`disable_3d`) mientras está abierta, porque lo tapa todo.

## Probarlo
```bash
pruebas/seco.sh mar                                     # lo de siempre, en unos tres minutos
MAR=viaje,mano YA=1 TMPDIR=... pruebas/seco.sh mar      # partes sueltas, y a fondo: más sitios y más rato
MAR=fotos YA=1 pruebas/corre.sh mar <carpeta> 780x1688
MAR=retratos ISLAS=faro_tuerto LEJOS=1500,500,80 YA=1 pruebas/corre.sh mar <carpeta> 780x1688
```
Si tocas `islas_mar.gd` o `mundo.json`, pasa además `MAR=rumbos,idas,todas,deriva`: `todas` no va en la tanda de siempre.

Partes: `datos`, `saltos`, `bordes` (caminos desde la orilla de cada mar), `viaje`, `mano`, `idas`, `rumbos`, `todas` (solo, por las islas de los tres mares), `choca`, `carta`, `estrella` (la del rumbo), `deriva`, `cruza` (La Bisagra, 16 veces en cada sentido), `cruza_a_mano`, `cerrada`, `otro_mar` (de Albada a Candil y vuelta con un toque), `llueve`, `real` (con `Viaje` y las islas cargadas); y con dibujo, `cuesta`, `fotos`, `bisagra`, `quilla`, `retratos` y `carta_fotos`.
