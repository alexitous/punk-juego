# Talentos, experiencia y puntuación de poder

Pelear da experiencia, la experiencia sube el nivel, y cada nivel da un punto para gastar en un árbol de cuatro ramas: **Temple**, **Armas de fuego**, **Espadas** y **Fruta prohibida**. Todo lo que un personaje sabe hacer se resume en un número de 1 a 1000, su **puntuación de poder**, con la misma fórmula para el jugador, los marines y cualquier mando que venga.

## La puntuación

Se calcula en `FichaPoder` (`guiones/progreso/ficha_poder.gd`) y se pide con `Luchador.poderio()`:

    poder = 478 · cuerpo + 171 · temple + 98 · espadas + 98 · armas de fuego + 49 · fruta/10 + 105 · dominio · (0,5 + fruta/20)

- **cuerpo:** `corpulencia · (nivel + 3,2) / 103,2`. La corpulencia es 1 en quien juega y 0,24 en un marine raso, que tiene menos de la mitad de vida y de pegada.
- **temple, espadas, armas de fuego y dominio** (de la fruta): parte de su rama que tiene aprendida, de 0 a 1.
- **fruta:** su nivel, de 1 a 10. Llevarla sin saber usarla vale 50 puntos como mucho; lo demás es dominarla.

La puntuación **resume, no multiplica**. Los talentos mejoran el daño, el aguante o las recargas y por eso sube; si además multiplicara el daño, se contaría dos veces. Solo la usan directamente el choque de ataques y los destrozos del escenario. Nunca se escribe a mano.

| Grado | Puntuación | Ejemplo, con esta fórmula |
|---|---|---|
| Raso | 5–10 | el marine de hoy, con sable o con fusil: **7** |
| Cabo | 11–70 | nivel 6 y algo de sable: **45** · el jugador al empezar: **24** con Verbena, **54** con Zarza, **69** con Panal |
| Sargento | 71–150 | nivel 15: **114** · el jugador a nivel 10: **119** |
| Capitán | 151–300 | nivel 32 con fruta 5: **277** · el jugador a nivel 25: **228** |
| Comandante | 301–499 | nivel 55 con fruta 6: **497** · el jugador a nivel 50: **409** |
| Mariscal | 500–699 | nivel 72 con fruta 7: **690** · el jugador a nivel 75: **585** |
| Almirante | 700–799 | nivel 80 con fruta 8: **778** |
| Emperador pirata | 800–949 | nivel 95 con fruta 9: **927** · el jugador al máximo con fruta 10: **803** |
| Dios | 950–1000 | todo lleno, con fruta 10: **1000** |

Los cuatro grados que manda Alex (raso, almirante, emperador pirata y dios) no se tocan; los de en medio son relleno. **El jugador no llega a dios:** tiene 99 puntos y las cuatro ramas suman 172. Los grados sin personaje en el juego son fichas inventadas en `pruebas/prueba_poderio.gd`.

## Nivel y experiencia

- Cada nivel da **un punto** de talento y mejora el cuerpo (`Estadisticas`, abajo). El tope es 100.
- La experiencia (`Experiencia`) sale del daño hecho (60 %), de tumbar al rival (40 %) y de ganar choques de ataques. Un rival más fuerte que tú da hasta 2,5 veces más; uno mucho más flojo, hasta un tercio. Los muñecos y los señuelos no dan nada.
- Los puntos se devuelven gratis con **Reiniciar**.
- Sin nivel ni talentos el juego es el de siempre: `Jugador.dotes` es `null` y no se toca ningún daño. Las pruebas corren así.

Subir del nivel 1 al 2 pide 170 puntos de experiencia y cada nivel pide más que el anterior (`PRIMERO`, `SUMA` y `CURVA` en `Experiencia`): los diez primeros talentos suman 3.176 y llegar al nivel 100, unos 302.000. Los marines del pueblo suben con quien juega (`guiones/marines/escalafon.gd`), así que las peleas aprietan parecido a cualquier nivel.

**Medido con un bot** que pelea sin descansar, tres tandas de dos minutos por nivel (`equilibrio_cuerpos.gd`, `relevos`). Una persona con el móvil irá más despacio; con nadie jugando no se ha medido. Si se queda lento, basta con bajar `SUMA`.

| Nivel | Rasos por minuto | Mandos por minuto | Veces que cae por minuto | Experiencia por minuto | Minutos por nivel |
|---|---|---|---|---|---|
| 1 | 15,3 | — | 0,0 | 162 | 1,0 |
| 4 | 17,0 | — | 0,0 | 201 | 1,3 |
| 7 | 10,8 | 3,5 | 0,2 | 328 | 1,1 |
| 12 | 11,5 | 3,5 | 0,5 | 405 | 1,5 |
| 20 | 10,8 | 3,2 | 0,3 | 474 | 2,1 |
| 32 | 10,8 | 4,0 | 0,3 | 680 | 2,5 |
| 50 | 9,8 | 3,0 | 0,8 | 742 | 3,9 |
| 75 | 13,0 | 4,7 | 1,0 | 1311 | 3,6 |
| 100 | 14,2 | 4,0 | 0,2 | — | — |

### Vida, fuerza y velocidad

Las tres empiezan en 100 y crecen con cada nivel (`guiones/progreso/estadisticas.gd`). Un nivel reparte tres puntos: el 70 % por igual y el 30 % según lo que se haya hecho para llegar a él.

| Estadística | Cada punto | Crece más si | Nivel 100, por igual | El tope, 150 puntos |
|---|---|---|---|---|
| **Vida** | 3,6 % más de la vida del principio | encajas golpes | 456 | 640 |
| **Fuerza** | 1 % más de todo el daño | pegas | 199 | 250 |
| **Velocidad** | 6 % más de carrera, y un 0,35 % más deprisa al pegar, apuntar y recargar | te mueves con un rival a menos de 14 m | 694 (45,8 m/s) | 1000 (66 m/s) |

- La suma depende solo del nivel, así que el reparto no cambia la puntuación de poder.
- **La velocidad llega a diez veces la del principio**, y así no hay quien lleve el joystick; para eso está el botón Auto. A mano se maneja igual que siempre con el dedo dentro del anillo (8,1 m/s como mucho). Fuera, a 1,6 veces su radio, coge carrera y tarda 1,15 s en ir a fondo. Con Auto sale disparado. Frena siempre en 0,38 s: 11,8 m desde 66 m/s.
- A más de 13 m/s se lleva por delante lo que se puede romper (`Destrozos.arrolla`): a 25, vallas, toneles y puestos; los animales se libran. A 66 m/s contra 60 casas, el cuerpo no entra nunca en una pared.
- Las tienen todos los que lleven `Talentos`, también los mandos: `talentos.cuerpo.reparte(nivel, {&"fuerza": 1.0})` hace uno que pega fuerte y corre poco.
- Una partida guardada de antes de que existieran las recibe a partes iguales.
- Pruebas: `pruebas/seco.sh estadisticas`, y peleando, `pruebas/equilibrio_cuerpos.gd`. Con 81 duelos por fila entre personajes iguales en todo lo demás, el que lo ha llevado todo a la vida gana el 63 %; a la fuerza, el 51; por igual, el 47; a la velocidad, el 40. Los bots no usan la velocidad para esquivar, y una persona sí.

## Las ramas

Reglas comunes: cada fila pide llevar gastados en la rama 0, 1, 4, 8, 13, 18 y 24 puntos (Temple, que son tres ramas en una, tiene las suyas). Una línea entera en la pantalla es un requisito; una a trazos, que basta con uno de los que llegan. En cada bifurcación se elige un camino y el otro se cierra hasta reiniciar. El primer talento de Espadas da el sable y el primero de Armas de fuego, el fusil, con su postura nueva en el selector.

- **Temple** es la voluntad, y son tres ramas en una pestaña: **Armadura** (endurece el cuerpo), **Observación** (se adelanta al golpe) y **Conquistador** (cae sobre los demás). Son 34 talentos y 63 puntos, casi el doble que otra rama, y pesa en proporción. Todo, en `docs/TEMPLE.md`.
- **Armas de fuego** va de qué metes en la recámara: balas que atraviesan o que rebotan, tres de golpe o una enorme.
- **Espadas** va de ritmo: mano ligera que hace sangrar o mano pesada que aturde, y media luna que vuela o remolino.
- **Fruta prohibida** es la planta que te crece dentro, y vale para las 17 frutas porque no toca ninguna: fruta madura (esperar y pegar más) o verde (recargar antes), y doble fruto o injerto.

Las tablas salen de los datos: `godot --headless --path . -s pruebas/tabla_talentos.gd`.

### Armas de fuego

Lo importante no es disparar: es qué metes en la recámara. 19 talentos, 37 puntos para llenarla. Postura: **Fusil**.

| Puntos | Talento | Rangos | Qué hace | Hace falta | Da por rango |
|---|---|---|---|---|---|
| 0 | **Fusil** | 1 | Te da el fusil y una postura nueva en el selector, Fusil: te plantas, apuntas y disparas a donde va a estar el rival. Después hay que accionar el cerrojo. | — | `dano_fuego` 3,6, `apunta` 0,6, `poder_fuego` 1 |
| 1 | **Puntería** | 5 | Todas tus armas de fuego hacen más daño, y tus balas pueden con más ataques del rival. | Fusil | `dano_fuego` 0,28, `poder_fuego` 0,5 |
| 1 | **Culatazo** | 1 | Habilidad nueva en la postura Fusil: a quien se te eche encima lo apartas de un golpe y lo dejas aturdido. | Fusil | la habilidad |
| 1 | **Cerrojo engrasado** | 4 | Apuntas antes y recargas antes. | Fusil | `prisa_fuego` 0,1, `apunta` 0,14 |
| 4 | **Bala de punta** | 1 | La bala atraviesa a 2 rivales más y sigue, pega más fuerte y puede con ataques mejores. *Cierra Bala rebotona.* | Puntería | `perfora` 1, `dano_fuego` 0,6, `poder_fuego` 1,5 |
| 4 | **Bala rebotona** | 1 | Al dar, la bala salta a otro rival que haya a 8 m, hasta dos veces. Si no hay nadie más, vuelve al mismo con menos fuerza. *Cierra Bala de punta.* | Puntería | `rebota` 1 |
| 4 | **Recámara llena** | 3 | Cada pocos disparos sale uno con el doble de pólvora. | Culatazo o Cerrojo engrasado | `recamara` 1 |
| 8 | **Perdigonada** | 1 | Habilidad nueva en la postura Fusil: siete perdigones en abanico. De lejos hacen cosquillas; de cerca mandan a volar. | Bala de punta o Bala rebotona | la habilidad |
| 8 | **Pie quieto** | 3 | Más daño con el fusil si llevas medio segundo sin moverte. | Bala de punta o Bala rebotona | `quieto` 0,1 |
| 8 | **Tiro en marcha** | 1 | Puedes andar mientras apuntas, y los golpes ya no te quitan la puntería. | Recámara llena | `enmarcha` 1 |
| 8 | **Mala diana** | 3 | Mientras te mueves recibes menos daño. | Recámara llena | `diana` 0,1 |
| 13 | **Salva** | 1 | El fusil dispara 3 balas seguidas, cada una con el 38 % del daño. *Cierra Cañón largo.* | Perdigonada o Pie quieto | `salva` 1 |
| 13 | **Cañón largo** | 1 | Tardas algo más en apuntar, pero la bala pega mucho más y deja aturdido. *Cierra Salva.* | Perdigonada o Pie quieto | `dano_fuego` 1,3, `apunta` -0,25, `canon` 1 |
| 13 | **Metralla** | 4 | La bala revienta al dar: parte del daño alcanza también a los que haya a 2,2 m, y al que la recibe le duele más. | Tiro en marcha o Mala diana | `metralla` 0,1 |
| 18 | **Petardo** | 1 | Habilidad nueva en la postura Fusil: lanzas un petardo con la mecha encendida. Donde cae, revienta. | Salva o Cañón largo | la habilidad |
| 18 | **Recarga al vuelo** | 2 | Si das con el culatazo, los perdigones o el petardo, el fusil queda cargado al momento. Con el segundo rango, además, el tiro siguiente apenas necesita apuntar. | Salva o Cañón largo o Metralla | `alvuelo` 1 |
| 18 | **Presa marcada** | 4 | Cada tiro seguido que le das al mismo rival lo marca, y el siguiente pega más. Hasta 4 marcas; si cambias de blanco, se pierden. | Metralla | `presa` 0,04 |
| 24 | **Tormenta de plomo** (cumbre) | 1 | Habilidad nueva en la postura Fusil: durante dos segundos el cerrojo no para y las balas salen una detrás de otra. | Petardo o Recarga al vuelo | la habilidad |
| 24 | **La bala con nombre** (cumbre) | 1 | Cada 18 s hay una bala que ya sabe a quién va: persigue a su blanco y hace más del doble. | Recarga al vuelo o Presa marcada | `connombre` 1 |

### Espadas

El sable tiene su compás: quien lo encuentra no deja de cortar. 18 talentos, 36 puntos para llenarla. Postura: **Espada**.

| Puntos | Talento | Rangos | Qué hace | Hace falta | Da por rango |
|---|---|---|---|---|---|
| 0 | **Sable** | 1 | Te da el sable y una postura nueva en el selector, Espada: hasta tres tajos seguidos, y el último cae desde arriba. Con él en la mano paras parte de los golpes. | — | `dano_espadas` 3,8, `poder_espadas` 3, `guardia` 0,1 |
| 1 | **Afilar** | 5 | Todo lo que hagas con el sable hace más daño y puede con más ataques del rival. | Sable | `dano_espadas` 0,3, `poder_espadas` 0,5 |
| 1 | **Embestida** | 1 | Habilidad nueva en la postura Espada: te agachas, sales disparado hacia el rival y cortas al pasar. | Sable | la habilidad |
| 1 | **Juego de muñeca** | 4 | Tajos más rápidos y menos espera entre una cadena y otra. | Sable | `ritmo_espadas` 0,05, `prisa_espadas` 0,08 |
| 4 | **Mano ligera** | 1 | Cada tajo deja un corte abierto que sigue quitando vida durante 4 s. Se juntan hasta 3. *Cierra Mano pesada.* | Afilar | `corte` 0,62 |
| 4 | **Mano pesada** | 1 | Los tajos van algo más lentos, pero pegan y empujan mucho más, y el tercero deja aturdido. *Cierra Mano ligera.* | Afilar | `dano_espadas` 2, `ritmo_espadas` -0,08, `empuje_espadas` 0,5, `pesada` 1 |
| 4 | **Compás** | 3 | Si tocas el botón justo cuando el tajo da, el siguiente va a compás y corta más. | Embestida o Juego de muñeca | `compas` 0,1 |
| 8 | **Quite** | 1 | Habilidad nueva en la postura Espada: durante un instante, el golpe que te llegue no te hace nada, deja vendido a quien lo da y tu siguiente tajo pega el doble. | Mano ligera o Mano pesada | la habilidad |
| 8 | **Puntilla** | 4 | Más daño con el sable a quien le quede menos del 40 % de la vida. | Mano ligera o Mano pesada o Compás | `puntilla` 0,15 |
| 8 | **Guardia alta** | 3 | Con el sable en la mano recibes menos daño. | Compás | `guardia` 0,07 |
| 13 | **Media luna** | 1 | El tercer tajo suelta un corte que vuela 9 m, atraviesa a todos los que pilla y choca con otros ataques. *Cierra Remolino.* | Quite | `medialuna` 1 |
| 13 | **Remolino** | 1 | Habilidad nueva en la postura Espada: das tres vueltas con el sable por delante y cortas a todos los que haya alrededor. *Cierra Media luna.* | Quite | la habilidad |
| 13 | **Filo sediento** | 3 | Recuperas parte del daño que haces con el sable. | Puntilla o Guardia alta | `robo_espadas` 0,09 |
| 18 | **Desenvaine** | 1 | Tras 3 s sin usar el sable, el primer tajo pega el doble y llega de un salto. | Media luna o Remolino | `desenvaine` 1 |
| 18 | **Acero contra todo** | 3 | El sable choca con más fuerza: parte balas, bolas y ataques de fruta cada vez mejores. | Media luna o Remolino o Filo sediento | `poder_espadas` 1,2 |
| 18 | **Encadenar** | 3 | Cada tajo que da adelanta la recarga del resto de tus habilidades, también las de la fruta. | Filo sediento | `encadena` 1 |
| 24 | **Danza de acero** (cumbre) | 1 | Si das 7 tajos en 12 s, durante los 5 siguientes cortas más, más deprisa y sin esperar entre cadenas. | Desenvaine o Acero contra todo | `danza` 1 |
| 24 | **El último tajo** (cumbre) | 1 | Habilidad nueva en la postura Espada: cargas el sable y sueltas un corte enorme que cruza la calle. Se ve venir, pero casi nadie se levanta. | Acero contra todo o Encadenar | la habilidad |

### Fruta prohibida

Te la comiste un día. Desde entonces crece. 18 talentos, 36 puntos para llenarla. Postura: la de la fruta, que ya existe.

| Puntos | Talento | Rangos | Qué hace | Hace falta | Da por rango |
|---|---|---|---|---|---|
| 0 | **Hueso adentro** | 1 | Te tragaste hasta el hueso, y ha echado raíz: tu fruta pega más y se recarga antes. | — | `dano_fruta` 0,05, `prisa_fruta` 0,05 |
| 1 | **Pulpa** | 5 | Las cinco habilidades de tu fruta hacen más daño. | Hueso adentro | `dano_fruta` 0,04 |
| 1 | **Savia** | 4 | Las habilidades de tu fruta se recargan antes. | Hueso adentro | `prisa_fruta` 0,04 |
| 1 | **Cáscara** | 3 | Al lanzar una habilidad de la fruta te cubre una cáscara que para algo de daño durante 4 s. | Hueso adentro | `cascara` 0,015 |
| 4 | **Fruta madura** | 1 | La habilidad que lleve 3 s lista sin usar pega un 28 % más. Lo que espera, madura. *Cierra Fruta verde.* | Pulpa o Savia | `madura` 1 |
| 4 | **Fruta verde** | 1 | No esperas a que madure nada: las recargas van mucho más deprisa. *Cierra Fruta madura.* | Pulpa o Savia | `prisa_fruta` 0,25 |
| 4 | **Raíces hondas** | 3 | Tus ataques de fruta chocan como si fuera de un nivel más, y aguantas un poco mejor los golpes. | Savia o Cáscara | `poder_fruta` 1, `menos_dano` 0,015 |
| 8 | **Semilla** | 1 | Cada habilidad distinta que le das a un rival le deja una semilla. Con 3, brotan de golpe y hieren también a los de alrededor. | Fruta madura o Fruta verde | `semilla` 1 |
| 8 | **Cosecha** | 1 | Si tu ataque gana un choque, su habilidad se recarga al momento y a las demás les quita 3 s. | Raíces hondas | `cosecha` 1 |
| 8 | **Zumo** | 4 | Recuperas parte del daño que haces con la fruta. | Raíces hondas | `robo_fruta` 0,02 |
| 13 | **Doble fruto** | 1 | Una de cada 4 habilidades que lanzas no gasta su recarga: puedes repetirla en el acto. *Cierra Injerto.* | Semilla | `doble` 1 |
| 13 | **Injerto** | 1 | Después de una habilidad de la fruta, tu siguiente puñetazo, tajo o disparo lleva savia: mucho más daño y deja frenado. *Cierra Doble fruto.* | Semilla | `injerto` 1 |
| 13 | **Empacho** | 3 | A quien le das con la fruta se le revuelve el cuerpo: durante 4 s hace menos daño. | Cosecha o Zumo | `empacho` 0,04 |
| 18 | **Regusto** | 2 | Al segundo de darle, el golpe repite: vuelve a doler una parte de lo que dolió. | Doble fruto o Injerto | `regusto` 0,13 |
| 18 | **Racimo** | 4 | Parte del daño de la fruta salta a los rivales que haya a 3,5 m del que lo recibe. | Doble fruto o Injerto o Empacho | `racimo` 0,1, `dano_fruta` 0,06 |
| 18 | **Hambre** | 1 | Con menos del 40 % de la vida, las recargas de la fruta van casi el doble de rápido. | Empacho | `hambre` 1 |
| 24 | **Árbol entero** (cumbre) | 1 | Si usas las cinco habilidades en 22 s, se recargan todas a la vez y durante 6 s la fruta pega un 45 % más. | Regusto o Racimo | `arbol` 1 |
| 24 | **Lo prohibido** (cumbre) | 1 | Tu habilidad más lenta pega un 100 % más, pero cada vez que la lanzas te cuesta un 6 % de la vida. | Racimo o Hambre | `prohibida` 1 |

## Equilibrio, medido peleando

`pruebas/equilibrio.sh <carpeta> [duelos] [procesos] [ramas|doble|ritmo|islas] [usos]` enfrenta bots sin pantalla. Con `usos` dice también cuánto daño hace cada rama por segundo y qué lanza. Los personajes de una rama gastan en ella todos sus puntos; la mitad aprende fila a fila y la otra mitad a salto de mata, y en cada bifurcación tiran por un lado al azar.

**Con las tres ramas de Temple y la velocidad de hasta diez veces se ha vuelto a medir: está en `docs/TEMPLE.md`.** Lo que sigue es de antes, con el Temple de una sola rama; vale para ver cómo se comparan las otras tres entre sí.

**Misma puntuación, distinta rama.** 540 duelos, 90 por cruce: con esos, un porcentaje puede bailar unos 11 puntos arriba o abajo solo por azar. Niveles 13, 25, 37 (142, 231, 320 de puntuación), ocho frutas. Cada fila dice lo que gana esa rama.

| Rama | Contra todas | contra Temple | contra Armas de fuego | contra Espadas | contra Fruta prohibida | a nivel 13 | a nivel 25 | a nivel 37 |
|---|---|---|---|---|---|---|---|---|
| Temple | **58 %** de 270 | — | 68 % | 56 % | 49 % | 54 % de 90 | 52 % de 90 | 67 % de 90 |
| Armas de fuego | **43 %** de 270 | 32 % | — | 49 % | 48 % | 35 % de 90 | 44 % de 90 | 49 % de 90 |
| Espadas | **48 %** de 270 | 44 % | 51 % | — | 47 % | 51 % de 90 | 48 % de 90 | 44 % de 90 |
| Fruta prohibida | **52 %** de 270 | 51 % | 52 % | 53 % | — | 59 % de 90 | 56 % de 90 | 40 % de 90 |

Un duelo dura de media 10 s.

**El doble de puntuación.** Gana el 98 % de 120 duelos:

| Quien tiene el doble | El otro | Gana |
|---|---|---|
| 155 | 76 (nivel 4) | 92 % de 30 |
| 244 | 120 (nivel 10) | 100 % de 30 |
| 393 | 195 (nivel 20) | 100 % de 30 |
| 614 | 305 (nivel 35) | 100 % de 30 |

El cruce que se salía de lo pedido (Temple contra Armas de fuego, 68 a 32) era con el Temple anterior.

Dónde se ajusta: los números de cada rama (`N` y `da`) en su archivo, y lo que da el nivel. Lo aprendido al hacerlo:
- El sable y el fusil llevan de salida mucho daño de más (`dano_espadas` 3,8 y `dano_fuego` 3,6, sumados al ×1 de siempre): los de los marines pegan menos que los puños del jugador, y con menos no compensaba usarlos.
- También chocan con más fuerza desde el primer talento. Con la de los marines (1 y 2), cualquier ataque de fruta deshacía el tajo o la bala en el aire.
- Los porcentajes de Fruta prohibida son los más bajos porque mejoran cinco habilidades a la vez, y a distancia. Con los primeros números, esa rama ganaba el 97 % de los duelos.
- Una tanda corta engaña: con 30 duelos por rama los porcentajes bailaban diez puntos o más de una vez a otra.
- Un bot no juega como una persona: los porcentajes comparan ramas entre sí, no dicen lo fácil que es cada una con el dedo.

## El choque de ataques

Entre iguales manda el ataque, como siempre. Si uno es mucho más poderoso, el suyo pesa más: **tres niveles de fruta por cada vez que dobla en puntuación al otro** (`Choque.PESA`). Por debajo de 70 puntos no cuenta (`Choque.CORRIENTE`), para que los de hoy choquen igual que antes. Lo comprueba `pruebas/seco.sh ventaja`: el Arpón de Forja (5) pierde con el Trazo de Tinta (7) entre iguales y le gana si lo lanza alguien de 713 puntos contra uno de 59.

## Cómo se añade una rama

1. Un archivo `guiones/progreso/ramas/rama_<id>.gd` con las mismas constantes que las demás: `ID`, `NOMBRE`, `CORTO`, `COLOR`, `ACTIVA`, `PESO`, `LEMA`, `POSTURA`, `TECNICAS`, `N`, `TALENTOS` y la función `tecnica(id)`.
2. Una línea en `Ramas.TODAS`.

Con eso sale su pestaña, cuenta en la puntuación (los mil puntos se reparten entre todas según su `PESO`; repetir `pruebas/seco.sh poderio`), se guarda y entra en el banco de peleas. Si trae habilidades propias, `POSTURA` (`{"id", "nombre"}`) les da su sitio en el selector. Lo que haga falta en la pelea se lee en `Dotes`.

**Un talento** es una entrada de `TALENTOS`:

    "afilar": {"nombre": "Afilar", "sitio": Vector2i(0, 1), "rangos": 5, "icono": ["sable", "mas"], "pide": ["sable"], "da": {"dano_espadas": 0.30}, "texto": "…"}

- `sitio`: columna (0 a 4; la rama puede decir otra cosa con `COLUMNAS`) y fila (0 a 6). `pide`: hacen falta todos. `uno`: basta uno. `cierra`: el del otro lado de la bifurcación, y al revés en el otro. `cumbre` y `tecnica`, a `true` si lo es o si da una habilidad.
- `da`: lo que suma cada rango. `dano_`, `prisa_`, `robo_`, `poder_` y `empuje_` seguidos de una rama (`cuerpo`, `espadas`, `fuego`, `fruta`) funcionan solos; el resto son claves que lee alguien.
- `texto`: `{clave}` pone un número de `N` y `{%clave}`, en tanto por ciento.
- `icono`: una o dos figuras de `iconos_talentos.gd`.

`pruebas/seco.sh talentos` falla si algo está mal formado o no se puede alcanzar, y `pruebas/seco.sh efectos`, si no se ha medido qué hace.

## A quién se apunta cada golpe

`recibe(cantidad, direccion, fuerza)` no dice quién pega ni con qué, y son cien llamadas en sesenta archivos. `Autoria` lo sabe sin tocarlas: lo firman la ficha de choque de cada ataque, el jugador antes de mover cada habilidad y el repertorio al lanzarla. Lo que nadie firma (un charco, una planta) solo puede ser de alguien con fruta. `pruebas/seco.sh autoria` lanza las 85 habilidades de las 17 frutas: las 63 que hieren quedan a nombre de quien las lanza, también con otro rival con fruta al lado.

El daño que sale de un talento (sangrado, semillas, salpicaduras) no lo aumenta nada ni dispara otros talentos: si no, se encadenarían.

## La partida guardada

`Partida` escribe `user://partida.json`, con su versión: nivel, experiencia y talentos. En la web es IndexedDB y sobrevive a recargar la página (`node pruebas/partida.mjs`). Se guarda al aprender, al subir de nivel y, si solo ha cambiado la experiencia, cada 12 s. Al cerrar la página o pasar a otra aplicación Godot ya no llega a copiar el archivo, así que lo último se apunta en `localStorage` (`Partida.apunta`); al leer manda el que lleve la `vez` más alta. Un archivo roto se lee del apunte y, si tampoco vale, empieza de cero; un talento que ya no exista devuelve sus puntos.

En la dirección de la página: `?nivel=40` empieza con ese nivel y sus puntos, `?talentos=libre` deja aprender y quitar sin límite, y `?borra=1` empieza de cero. Con los dos primeros no se toca la partida guardada (y `?borra=1` no hace nada si va con ellos).

## Equivalencia con el mundo

Propuesta para `docs/MUNDO.md` (rama del mundo), donde cada isla tiene un nivel de 1 a 100 y vida y daño crecían un 3 % por nivel: **el nivel de la isla es el nivel de quien vive en ella**, y su fuerza sale de la misma ficha que la del jugador. Sustituye al 3 %.

| Mar | Nivel de isla | Tropa: rasos de ese nivel | Mando que va con ella | Dueño de isla, solo | Jugador que ha ido subiendo |
|---|---|---|---|---|---|
| Nácar | 1–20 | 7–24 · vida 45–76 · disparo 12–14 | nivel 1–13: 24–110 | 24–155 | 24–215 |
| Cobre | 25–50 | 28–50 · vida 84–124 · disparo 15–18 | nivel 17–33: 140–285 | 195–410 | 195–450 |
| Tizón | 70–96 | 68–91 · vida 157–199 · disparo 20–23 | nivel 46–63: 395–545 | 575–795 | 575–795 |
| Luna Tizón | 97–100 | 91–94 · vida 201–205 · disparo 24 | nivel 64–66: 530–570 | 950–1000, el dios | 775–825 |

Estas cifras son de antes de Temple en tres ramas. Con la fórmula de ahora, un raso de nivel 100 vale 117 en vez de 94 y el jugador al máximo 803 en vez de 825; lo demás se mueve menos de un 5 %.

- **El mando que va con tropa tiene dos tercios del nivel de la isla.** Con el nivel entero, y de tres a cinco rasos al lado, el jugador de ese nivel solo ganaba 3 de 15.
- **El dueño de una isla tiene el nivel de la isla y pelea solo.** El jugador, que recupera vida y aguanta más que un rival, lo gana más veces de las que lo pierde.
- La tropa crece menos que con el 3 % (un raso de nivel 100 tiene 205 de vida, y no 840): la dificultad de Tizón la ponen los mandos y el número de enemigos.
- Almirantes (700–800), emperadores piratas (800–950) y el dios de la luna (950–1000) saben más de lo que cabe en los 99 puntos de un jugador. Necesitan una ficha propia, y van solos. **El banco no los ha probado.**
- Un personaje de otro nivel se hace con `pon_talentos()`: un `Talentos` con su nivel y un plan (`sigue_plan`). Vale para marines, rivales y mandos.
- La fruta de la tabla es la de cada mar (1–3, 4–7 y 8–10); la cifra alta del jugador, con una de nivel 10.
- La experiencia sola lleva de un mar a otro: un rival con más puntuación que tú da hasta 2,5 veces más.

**Comprobado con el banco** (`islas`): un jugador del nivel de la isla, con lo aprendido repartido en dos ramas al azar, contra el grupo entero. Lo lleva un bot, con la vida que recupera y el aguante de quien juega; con una persona no se ha probado. Esta tabla se midió con ocho números de las ramas un poco distintos de los de ahora.

| Isla de nivel | Grupo | Jugador | Suma del grupo | Gana | Tarda |
|---|---|---|---|---|---|
| 3 | 2 rasos | 84 | 18 | 100 % de 12 | 8 s |
| 10 | 3 rasos | 109 | 45 | 100 % de 12 | 10 s |
| 19 | 3 rasos y un mando con Pliego | 178 | 186 | 75 % de 12 | 20 s |
| 20 | el dueño, solo, con Pliego | 183 | 165 | 100 % de 12 | 15 s |
| 27 | 4 rasos | 241 | 120 | 100 % de 12 | 15 s |
| 38 | 3 rasos y un mando con Forja | 324 | 336 | 75 % de 12 | 17 s |
| 48 | 4 rasos y un mando con Nimbo | 402 | 474 | 33 % de 12 | 17 s |
| 50 | el dueño, solo, con Forja | 409 | 394 | 83 % de 12 | 19 s |
| 72 | 5 rasos | 590 | 345 | 100 % de 12 | 11 s |
| 85 | 4 rasos y un mando con Eclipse | 687 | 804 | 92 % de 12 | 20 s |
| 96 | el dueño, solo, con Eclipse | 770 | 780 | 67 % de 12 | 16 s |
| 98 | 5 rasos y un mando con Panal | 803 | 1020 | 100 % de 12 | 26 s |

## Dónde está cada cosa

- `guiones/progreso/`: `ficha_poder.gd` (fórmula y grados), `talentos.gd` (nivel y lo aprendido), `dotes.gd` (lo que hacen en la pelea), `autoria.gd`, `experiencia.gd`, `progreso.gd`, `partida.gd`, `ramas.gd` y `ramas/`.
- `guiones/armas/`: `arsenal.gd` (el sable y el fusil, comunes a marines y jugador) y las habilidades nuevas.
- `guiones/interfaz/`: `pantalla_talentos.gd`, `boton_talentos.gd` e `iconos_talentos.gd`.
- Pruebas: `talentos` (datos, partida, reinicio, experiencia), `efectos` (cada talento, uno a uno), `poderio`, `ventaja`, `autoria`, `armas`, `pantalla` y `pantalla_villa` (capturas), `equilibrio.sh` y `partida.mjs`.
