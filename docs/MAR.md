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
| `gaviotas.gd`, `delfines.gd` | Compañía |

Sombreadores, tres: `mar_agua` (agua, orillas y estela), `mar_pieza` (todo lo macizo) y `mar_cielo`. Los tres se dibujan una vez en `Mar.muestra()`.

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

## Cuando se hace una isla nueva
1. Basta con su ficha en `Islas.HECHAS`: en la carta sale entera y con un ancla, en el mar aparece su embarcadero y el barco atraca frente a `muelle`, saliendo hacia `mira`.
2. El muelle puede estar dentro de una cala. La boca necesita unos 15 m de agua en el `contorno` de `mundo.json`; si no, el barco no cabe.
3. Pasa `MAR=idas,rumbos pruebas/seco.sh mar`: va de cada isla hecha a todas las demás, y a cada una desde 14 sitios al azar.
4. Alrededor del muelle no se ponen árboles ni casas en la silueta (`_estorba`): ahí van el barco y la cámara.

La silueta sale de `mundo.json` (contorno, alto, playa, bioma, adornos) y de su emblema. Albada es la excepción: su emblema es un mapa visto desde arriba, y la suya se hace a mano en `_albada`.

## Los datos
`/root/rl-venv/bin/python mundo/al_juego.py` escribe `guiones/mundo/carta_datos.gd` (101 KB) a partir de `mundo/mundo.json`, que es la fuente de verdad. No lo edites a mano. Los emblemas se graban forma a forma mientras los pinta `mundo/emblemas.py`.

Las mallas y la textura del agua: `/root/habitacion-3d/venv/bin/python mar/haz_barco.py` y `mar/haz_ondas.py`.

## Lo que ha costado aprender
- **La orilla pegajosa.** A miles de metros del cero, `is_point_in_polygon` falla por un centímetro. El barco lento quedaba siempre «dentro» y se le quitaba la velocidad de salida. Por eso `aparta` mide desde el centro de cada isla y deja dos centímetros de aire, y `_navega` no toca la posición si no ha habido contacto.
- **Los muelles no caben en un mapa de casillas grandes.** El general es de 32 m y se aparta 24 m de la costa; cerca de cada punta se busca con casillas de 8 m hasta mar abierto (`ruta`).
- **El agua se repite cada 480 m.** El origen solo se cambia a múltiplos de eso; así ni las olas ni el dibujo saltan.
- **El timonel era lo más caro.** A quince metros le sobran el contorno, los accesorios menudos y la sombra: de 82.000 triángulos a 28.000. `acaba()` se los devuelve.
- **La carta apaga el 3D** (`disable_3d`) mientras está abierta, porque lo tapa todo.

## Probarlo
```bash
MAR=viaje,mano YA=1 TMPDIR=... pruebas/seco.sh mar      # partes sueltas; sin MAR, todas
MAR=fotos YA=1 pruebas/corre.sh mar <carpeta> 780x1688
MAR=retratos ISLAS=faro_tuerto LEJOS=1500,500,80 YA=1 pruebas/corre.sh mar <carpeta> 780x1688
```
Partes: `datos`, `viaje`, `mano`, `idas`, `rumbos`, `choca`, `carta`, `deriva`, `cuesta` y `fotos` (con dibujo), `real` (con `Viaje` y las islas cargadas), `retratos` y `carta_fotos`.
