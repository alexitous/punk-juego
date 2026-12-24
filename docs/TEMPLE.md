# Temple: tres ramas

Temple es la voluntad. En la pantalla de talentos es una sola pestaña con tres ramas a la vista: **Armadura** a la izquierda, **Observación** a la derecha y **Conquistador** en medio, que empieza más abajo y cuelga de las otras dos. Los tres nombres los eligió Alex; todo lo demás es de este mundo: el bronce de las campanas, el pulso y el lacre de los sellos.

- **Armadura: la voluntad que endurece el cuerpo.** Pelear acelera el pulso. Con cada latido pegas más fuerte y la piel se te va haciendo de bronce, tus puños rompen las habilidades del rival y, más arriba, la dureza pasa al sable y a las balas. El daño que atraviesa guardias y corazas es de aquí.
- **Observación: la voluntad que se adelanta.** Oyes el corazón de los demás a través de las paredes, una marca en el suelo te avisa de por dónde viene cada golpe desde que el rival se decide a darlo, y te apartas: primero solo, de uno cada varios segundos; después, con una habilidad que premia hacerlo en el último momento. Tras esquivar, el rival enseña el punto flaco.
- **Conquistador: la voluntad que cae sobre los demás**, como un sello sobre el lacre. Lo decide la relación entre las dos puntuaciones de poder. Quien es mucho más débil que tú cae sin que lo toques; quien se te acerca se arrodilla; a quien es más fuerte apenas lo mueves.

## Cómo se abren

- Las filas de cada rama se abren con los puntos gastados **en esa misma rama**, no en todo Temple.
- Conquistador pide además **4 puntos en Armadura y 4 en Observación**.
- Llenar las tres son 63 puntos, casi el doble que otra rama. Por eso su `PESO` es 243 y el de las demás 140–150: un punto gastado en cualquier sitio sube parecido.
- Con Temple así, los 99 puntos de quien juega llenan menos parte del árbol, y al máximo se quedaba en 746 de puntuación. En `FichaPoder` el cuerpo pesa ahora más (`CUERPO` 680, `FRUTA` 70, `NOVATO` 3,2). Los cuatro grados de Alex siguen en sus márgenes, se empieza con los mismos 24–69 y se llega a 803.
- `"de"` en un talento dice con qué habilidad sirve. Los mandos de la marina, que con el arma en la mano no lanzan las de los puños, no gastan ahí sus puntos (`Escalafon`).
- En la postura Físico caben cinco botones: el puñetazo y cuatro habilidades. Plantar cara y Pisotón se cierran el uno al otro, así que nunca hay más.

#### Armadura (21 puntos)

| Puntos | Talento | Rangos | Qué hace | Hace falta | Da por rango |
|---|---|---|---|---|---|
| 0 | **Pulso** | 1 | Cada golpe que das o que recibes te sube un latido, hasta 5. Cada latido da más daño a tus puños, y tus puñetazos ya chocan con los ataques del rival. Sin pelear, se pierden. | — | `latido_dano` 0,055, `temple` 2 |
| 1 | **Nudillos** | 4 | Todo lo que haces con el cuerpo hace más daño: puñetazos, ganchos y pisotones. | Pulso | `dano_cuerpo` 0,13 |
| 1 | **Piel de bronce** | 4 | Con cada latido se te endurece la piel: te llega menos daño y tus puños rompen ataques cada vez más fuertes. | Pulso | `menos_dano` 0,03, `temple` 1,5 |
| 3 | **Sangre caliente** | 1 | Cada latido pega el doble y tarda 6 s en enfriarse. Con menos de media vida, los latidos suben de dos en dos. *Cierra Sangre fría.* | Nudillos o Piel de bronce | `latido_dano` 0,055 |
| 3 | **Sangre fría** | 1 | Con todos los latidos, el siguiente golpe que recibas te hace solo la mitad. Gasta los latidos y tu próximo puñetazo pega el doble. *Cierra Sangre caliente.* | Nudillos o Piel de bronce | `fria` 1 |
| 5 | **Gancho hondo** | 1 | Habilidad nueva en la postura Físico: un gancho que levanta al rival del suelo y lo deja vendido. | Sangre caliente o Sangre fría | la habilidad |
| 5 | **Yunque** | 2 | Los golpes te empujan y te aturden menos, y quien te pega de cerca se hace daño: parte del golpe le vuelve. | Sangre caliente o Sangre fría | `firme` 0,25, `yunque` 0,045 |
| 8 | **Pisotón** | 1 | Habilidad nueva en la postura Físico: el suelo tiembla a tu alrededor. Hiere, frena y corta lo que estuvieran haciendo. *Cierra Plantar cara.* | Gancho hondo o Yunque | la habilidad |
| 8 | **Plantar cara** | 1 | Habilidad nueva en la postura Físico: cruzas los brazos y casi nada de lo que viene de frente te duele. Cada golpe que paras es un latido, y al acabar apartas a quien tengas encima. *Cierra Pisotón.* | Gancho hondo o Yunque | la habilidad |
| 11 | **Dureza prestada** | 3 | La dureza pasa a lo que llevas en la mano: los latidos suben también el daño del sable y de las balas, que chocan con más fuerza. | Pisotón o Plantar cara | `contagio` 0,33, `poder_espadas` 1, `poder_fuego` 1 |
| 11 | **Punta de cincel** | 3 | Parte de todo tu daño, sea con lo que sea, atraviesa guardias, corazas y cualquier otra defensa del rival. | Pisotón o Plantar cara | `atraviesa` 0,1, `dano_cuerpo` 0,08 |
| 15 | **Ni un paso atrás** (cumbre) | 1 | El golpe que te iba a tumbar no te tumba: recuperas vida, apartas a todos y te vuelves de bronce 2,5 s. Nada te aturde, te llega la mitad y pegas más. Una vez cada 60 s. | Dureza prestada o Punta de cincel | `nimuerto` 1 |

#### Conquistador (20 puntos)

| Puntos | Talento | Rangos | Qué hace | Hace falta | Da por rango |
|---|---|---|---|---|---|
| 0 | **Presencia** | 3 | Quien se te acerca nota quién eres: anda más despacio y pega menos, más cuanto más lo superes en puntuación. Con los tres rangos, quien no llega a la octava parte de la tuya cae redondo. | — | `presencia` 1 |
| 0 | **Mandato** | 1 | Habilidad nueva en la postura Físico: mantén para cargar y suelta. Tu voluntad cae alrededor: quien vale la cuarta parte que tú se desploma, quien se te acerca se arrodilla y a quien es más fuerte apenas lo mueve. | — | la habilidad |
| 2 | **Sin tocar** | 3 | Tus puñetazos llegan a donde no llega el brazo: a 4,6 m, con parte de su daño. | Presencia o Mandato | `lejos` 0,27 |
| 2 | **De rodillas** | 3 | Tu voluntad pesa más y dura más: frena, afloja y aturde con más fuerza. | Presencia o Mandato | `rodillas` 0,15 |
| 5 | **Que retumbe** | 1 | El Mandato llega 5 m más lejos y, al momento, suelta una segunda onda con la mitad de fuerza. *Cierra Sin avisar.* | Sin tocar o De rodillas | `eco` 1 |
| 5 | **Sin avisar** | 1 | El Mandato se carga entero en un tercio de segundo y se recarga un tercio antes. *Cierra Que retumbe.* | Sin tocar o De rodillas | `seco` 1 |
| 8 | **Quien sangra, cede** | 2 | Para tu voluntad, un rival herido vale menos: cuanta menos vida le queda, menos cuenta su puntuación. | Que retumbe o Sin avisar | `herido` 0,4 |
| 8 | **Aire de plomo** | 3 | A quien está bajo tu voluntad todo lo tuyo le hace más daño. | Que retumbe o Sin avisar | `aire` 0,07 |
| 12 | **Tributo** | 3 | Por cada rival que se dobla ante tu Mandato recuperas parte de tu vida. | Quien sangra, cede o Aire de plomo | `tributo` 0,025 |
| 12 | **El sello** (cumbre) | 1 | Con la carga entera, el Mandato deja tu sello en el suelo 7 s. Dentro mandas tú: los demás siguen bajo tu voluntad, y tú pegas más y nada te aturde. | Quien sangra, cede o Aire de plomo | `sello` 1 |

#### Observación (22 puntos)

| Puntos | Talento | Rangos | Qué hace | Hace falta | Da por rango |
|---|---|---|---|---|---|
| 0 | **Oído fino** | 1 | Oyes el pulso de los demás: ves latir a los enemigos a través de las paredes, los escondidos salen en el mapa y una marca en el suelo te avisa de por dónde viene cada golpe. | — | `oido` 1 |
| 1 | **Paso al lado** | 4 | Sin que hagas nada, te apartas de un golpe cada pocos segundos. Cuanta más velocidad tienes, antes vuelve. | Oído fino | `reflejo` 1 |
| 1 | **Pies ligeros** | 3 | Corres más y, mientras te mueves, los golpes te cogen peor: te hacen menos daño. | Oído fino | `ligero` 0,05, `enmovimiento` 0,02 |
| 3 | **Punto flaco** | 2 | Cada vez que esquivas a un rival, durante 2,5 s enseña el punto flaco: todo lo tuyo le hace más daño. | Paso al lado o Pies ligeros | `flaco` 0,13 |
| 3 | **Ya te lo sé** | 3 | Cada vez que un rival te da con la misma habilidad, la siguiente vez te hace menos daño. Se suma hasta 4 veces con cada una. | Paso al lado o Pies ligeros | `sabido` 0,012 |
| 5 | **Quiebro** | 1 | Habilidad nueva en la postura Físico: te apartas de un salto y, mientras dura, nada te da. Si lo haces en el último momento, el rival te enseña el punto flaco y vuelve antes, aunque no dos veces seguidas. | Punto flaco o Ya te lo sé | la habilidad |
| 5 | **Ojos en la nuca** | 1 | Nada te pilla de sorpresa: lo que viene por la espalda te hace menos daño, y los aturdimientos te duran la mitad. | Punto flaco o Ya te lo sé | `espalda` 0,35, `nuca` 1 |
| 8 | **Golpe de vuelta** | 1 | Cada vez que esquivas a alguien que tienes cerca, el puño contesta solo: le da y le corta lo que estuviera haciendo. *Cierra Dejar el hueco.* | Quiebro o Ojos en la nuca | `contra` 1 |
| 8 | **Dejar el hueco** | 1 | Cada vez que esquivas corres la mitad más durante 3 s, y todas tus habilidades adelantan 3,5 s de recarga. *Cierra Golpe de vuelta.* | Quiebro o Ojos en la nuca | `estela` 1 |
| 11 | **A contrapié** | 3 | Quien está en medio de un ataque no puede cubrirse, y tú sabes cuándo es: le haces más daño, sea con lo que sea. | Golpe de vuelta o Dejar el hueco | `contrapie` 0,08 |
| 11 | **Pulso bajo** | 2 | Esquivar te cuesta menos: el paso al lado y el quiebro vuelven antes. | Golpe de vuelta o Dejar el hueco | `calma` 0,2 |
| 15 | **El instante** (cumbre) | 1 | Al esquivar 3 golpes, o al clavar un quiebro en el último momento, los demás se quedan a cámara lenta 2,5 s. Tú no. Una vez cada 15 s. | A contrapié o Pulso bajo | `instante` 1 |

## Cuánto pesa la voluntad de uno sobre otro

`Voluntad.pesa(mía, suya)` va por dobles, como el choque de ataques: de 7 a 14 hay lo mismo que de 500 a 1000.

    peso = (log2(mía / suya) + 1) / 3, entre 0 y 1

| Tu puntuación frente a la suya | Peso | El Mandato con la carga entera |
|---|---|---|
| la mitad o menos | 0 | un golpe flojo y nada más |
| la misma | 0,33 | aturdido 0,73 s, anda al 80 %, pega al 83 %, pierde 23 de vida |
| el doble | 0,67 | entre lo de un igual y lo de quien vale el triple: aturdido 1,50 s, anda al 48 %, pega al 57 %, pierde 42 de vida |
| cuatro veces o más | 1 | se desploma |

Medido en `pruebas/seco.sh temple`, sin ningún otro talento:

| Quien lo lanza | contra 7 | contra 60 | contra 300 | contra 900 |
|---|---|---|---|---|
| **69** | se desploma | aturdido 0,83 s, anda al 76 %, pega al 80 %, pierde 25 de vida | aturdido 0,00 s, anda al 100 %, pega al 100 %, pierde 11 de vida | aturdido 0,00 s, anda al 100 %, pega al 100 %, pierde 11 de vida |
| **300** | se desploma | se desploma | aturdido 0,73 s, anda al 80 %, pega al 83 %, pierde 23 de vida | aturdido 0,00 s, anda al 100 %, pega al 100 %, pierde 11 de vida |
| **900** | se desploma | se desploma | aturdido 1,50 s, anda al 48 %, pega al 57 %, pierde 42 de vida | aturdido 0,73 s, anda al 80 %, pega al 83 %, pierde 23 de vida |

La Presencia con sus tres rangos, a tres metros:

| Quien lo lanza | contra 7 | contra 60 | contra 300 | contra 900 |
|---|---|---|---|---|
| **69** | se desploma | anda al 76 % y pega al 80 % | anda al 100 % y pega al 100 % | anda al 100 % y pega al 100 % |
| **300** | se desploma | anda al 40 % y pega al 50 % | anda al 80 % y pega al 83 % | anda al 100 % y pega al 100 % |
| **900** | se desploma | se desploma | anda al 48 % y pega al 57 % | anda al 80 % y pega al 83 % |

- Un toque corto hace menos de la mitad y pide que el otro valga todavía menos para tumbarlo.
- La **Presencia** actúa sola a los que tienes cerca. Con los tres rangos, quien no llega a la octava parte de tu puntuación se desploma al segundo de estar a tu lado.
- **Quien sangra, cede** descuenta puntuación a los heridos: así se remata.
- A quien juega nadie lo tumba con la voluntad: se arrodilla y le cuesta un cuarto de la vida.
- Las paredes y las barreras la paran.

## Qué parte de los golpes se esquiva

Al menos un minuto contra tres marines y contra rivales con fruta, todos de nivel 30, sin moverse del sitio. El quiebro lo lanza la prueba en el último cuadro posible, mejor que una persona:

| | contra tres marines | contra forja | contra nimbo |
|---|---|---|---|
| Quieto | 0 % (0 de 87); le dan 87 por minuto | 0 % (0 de 146); le dan 146 por minuto | 0 % (0 de 90); le dan 90 por minuto |
| Con el quiebro en el último momento | 5 % (3 de 60); le dan 52 por minuto | 3 % (3 de 115); le dan 112 por minuto | 15 % (14 de 93); le dan 79 por minuto |
| Con toda Observación, quieto | 20 % (14 de 70); le dan 56 por minuto | 22 % (13 de 60); le dan 37 por minuto | 17 % (16 de 92); le dan 76 por minuto |
| Con toda Observación y el quiebro | 32 % (19 de 60); le dan 31 por minuto | 33 % (20 de 60); le dan 18 por minuto | 35 % (22 de 63); le dan 41 por minuto |
| Con todo eso y la velocidad al máximo | 40 % (24 de 60); le dan 16 por minuto | 46 % (24 de 52); le dan 7 por minuto | 42 % (25 de 60); le dan 33 por minuto |

El tope es la mitad, y lo cuida la prueba. Para eso el quiebro clavado vuelve antes, **pero no dos veces seguidas**, y saltar gasta la mitad de la espera del paso al lado: con la primera versión, que se recargaba casi entera siempre, quien los clavaba todos evitaba el 95 %; y cuando saltar gastaba la espera entera, usar el quiebro era peor que estarse quieto. Lo que dura el salto no entra ningún golpe, así que de una ráfaga se evitan varios de una vez. Lo que sangra o quema no se esquiva.

## A diez veces la velocidad

La velocidad llega a 66 m/s, y esto se mide con esa y con 46:

- **El paso al lado** vuelve antes según la presteza (`Jugador.presteza()`, hasta 1,5), no según lo que se corre: a diez veces saltaría cada segundo y no habría quien le diera.
- **El quiebro** no quita la carrera: a 66 m/s recorre unos 29 m mientras nada le da (corriendo sin más, 20) y sale igual de deprisa hacia el otro lado.
- **Dejar el hueco** sale de golpe, sin coger carrera: en un segundo desde parado, 55 m en vez de 31.
- **Los avisos** cuentan con lo que corren los dos y con lo que el rival ha decidido hacer (`Cabeza._idea`), no solo con el ataque ya empezado. Con un rival de sable, a cualquier velocidad, la marca lleva puesta al menos 0,7 s cuando llega el golpe.

## Equilibrio

Duelos entre rivales llevados por el juego, con el mismo nivel, la misma fruta y todos los puntos en un sitio: 313 duelos, de 14 s de media. Entre paréntesis, cuántos hay detrás de cada porcentaje.

| Puntos en | Gana | Nivel 13 | Nivel 25 | Nivel 37 |
|---|---|---|---|---|
| Armadura | 54 % (90) | 53 % (30) | 63 % (30) | 45 % (30) |
| Observación | 57 % (90) | 68 % (30) | 52 % (30) | 50 % (30) |
| Conquistador | 52 % (180) | 53 % (60) | 43 % (60) | 58 % (60) |
| Temple repartido | 49 % (90) | 57 % (30) | 35 % (30) | 57 % (30) |
| Armas de fuego | 48 % (89) | 33 % (30) | 50 % (30) | 62 % (29) |
| Espadas | 47 % (89) | 52 % (30) | 53 % (30) | 34 % (29) |
| Fruta | 57 % (88) | 48 % (30) | 63 % (30) | 59 % (28) |

Con noventa duelos, un porcentaje puede bailar unos diez puntos arriba o abajo solo por azar. La fila de Conquistador es posterior, con el Mandato en 32 de daño y 9 s de recarga (`pruebas/equilibrio.sh <carpeta> 10 1 conquistador`). Con los 27 y 11 s de antes ganaba el 47 % de 180: la diferencia cabe en el azar, y subirlo más (36 y 8 s) dio lo mismo, el 53 %. Depende de abrir antes las otras dos y luce contra quien vale menos, y aquí todos valen lo mismo.

Con el doble de puntuación gana el fuerte: 39 de 40 duelos (contra uno de nivel 4, 10 de 10, contra uno de nivel 10, 10 de 10, contra uno de nivel 20, 9 de 10, contra uno de nivel 35, 10 de 10).

## Lo que cambia respecto al Temple de una sola rama

- Siguen los latidos, Nudillos, Sangre caliente y Sangre fría, las tres habilidades (Gancho hondo, Plantar cara, Pisotón) y «Ni un paso atrás», que ahora además te vuelve de bronce unos segundos.
- Se han quitado Aguante, Pies firmes, Voluntad, Segundo resuello, Remate de campana, Lluvia de puños, Cabezonería, Pulso contagioso, Pulso hondo y Corazonada. Quien los tuviera recupera esos puntos al cargar la partida.
- Los latidos ya no suben el daño de la fruta: solo el de los puños y, con Dureza prestada, el del sable y las balas.

## Dónde está cada cosa

- `guiones/progreso/ramas/rama_temple.gd`: datos, textos y números (`N`). `GRUPOS` dice de cada rama su nombre, su tono, sus columnas, los puntos de cada fila y lo que pide.
- `guiones/progreso/dotes.gd`: Armadura (latidos, bronce, yunque, lo que atraviesa).
- `guiones/progreso/voluntad.gd`: Observación y Conquistador.
- `guiones/armas/tecnica_quiebro.gd`, `tecnica_mandato.gd` y `sello_temple.gd` (la onda, el sello que se queda y el aire de los puñetazos que no tocan).
- `guiones/interfaz/percepcion.gd`: los corazones a través de las paredes y las marcas del suelo. Solo la tiene quien juega.
- `sombreadores/temple.gdshader` dibuja las cuatro cosas del suelo; el bronce es el parámetro `bronce` de `personaje.gdshader`.
- Los rivales y el botón que pelea solo las usan por `Tacticas`: `golpelejos` (el puñetazo con Sin tocar), `quiebro` y `mandato`. Lo automático (paso al lado, presencia, bronce) funciona para cualquiera que lo tenga aprendido.

## Otra rama con varios grupos

Una rama puede traer `COLUMNAS` y `GRUPOS`. La pantalla, los puntos por fila y las pruebas lo leen de ahí; sin ellos, son las cinco columnas de siempre.

## Pruebas

- `SOLO=temple pruebas/seco.sh efectos`: el efecto de cada talento, medido en la pelea.
- `pruebas/seco.sh temple`: la tabla del Mandato, la Presencia, los avisos, las velocidades altas, los mandos de la marina, lo que se esquiva y que nada se queda puesto. `SOLO=esquiva CONTRA=forja CASO=3` afina una sola casilla.
- `pruebas/seco.sh talentos`: datos, filas, y una partida guardada con el Temple de antes.
- `pruebas/equilibrio.sh <carpeta> <rondas> <procesos> voluntad`: duelos de las tres contra todas.
