# El mundo de las tres lunas caídas

**La idea.** Este mundo era un solo mar que no pasaba de la rodilla, y tenía tres lunas. Las tres cayeron, cada una más tarde y con más fuerza que la anterior, y cada una abrió un océano redondo cuya agua sigue girando alrededor de la luna que tiene dentro.

![El mundo entero](../mundo/mapa_mundo.png)

De ahí sale todo lo demás: por qué hay tres mares, por qué cada uno es más peligroso, dónde están las fronteras y por qué el mapa se acaba donde se acaba. El detalle de cada isla (contorno en metros, lugares, tropa, vecinas) está en `mundo/mundo.json`, que es la fuente de verdad; este documento lo explica.

- **Tamaño:** 24 x 14,2 km. 57 islas con nombre y 235 islotes de adorno. Agua: más del 90 %.
- **Tiempo de mar:** con un barco a 16 m/s (dos veces y media lo que corre el protagonista), de una isla a la siguiente se tarda entre uno y tres minutos y medio; lo normal, 1 min 45 s. La ruta principal son 39 km, unos 41 minutos de navegación en total.
- **En el dibujo** las islas salen 3,5 veces mayores de lo que son respecto a las distancias. Los metros de las tablas son los reales.

## Los tres mares

**Mar de Nácar · zona inicial · niveles 1–20 · 20 islas.** El cráter más viejo. El borde está gastado y es todo playas; el agua, clara, con vetas rosas. Sol, brisa y chubascos cortos. Pueblos, ferias, salinas y una luna blanca cubierta de flores en el centro, que se ve desde cualquier sitio. La corriente gira despacio y se puede remontar.

**Mar de Cobre · zona intermedia · niveles 25–50 · 19 islas.** Agua verde de cardenillo con vetas naranjas. Otoño perpetuo, rachas y tormentas secas que se ven venir. Es el mar de los oficios: fraguas, telares, canteras, desguaces. En medio, media luna de cobre con andamios. La corriente gira al revés que en Nácar y ya empuja de verdad.

**Mar de Tizón · zona extrema · niveles 70–100 · 18 islas.** El cráter más joven: treinta metros más bajo que los otros, con el borde de vidrio cortante y el agua morada y caliente. Ceniza, bruma y noches rojas. Su luna sigue ardiendo al este, al final del surco que abrió, y tiñe de rojo medio mar.

Dentro de cada mar el nivel sube al alejarse de la entrada. La comprobación lo mide: correlación de orden entre distancia navegada y nivel, de 0,8 para arriba en los tres.

## Fronteras y pasos

| Frontera | Qué es |
|---|---|
| **El Lomo** | El borde del segundo cráter, montado sobre el del primero: un arco de bajíos y rocas rojas a medio metro de agua. |
| **El Filo** | El borde del tercer cráter: un escalón curvo de vidrio negro de treinta metros, con el Mar de Cobre arriba y el de Tizón abajo. |
| **La Somera** | Todo lo que las lunas no rompieron: un mar que no pasa de la rodilla sobre fango blando. No flota un bote ni se puede andar. También cierra el mapa por fuera. |

| Paso | Une | Por qué no se pasa al principio | Cómo se cruza |
|---|---|---|---|
| **La Bisagra** | Nácar y Cobre (los dos) | Un bote sin quilla no puede saltar de una corriente a la otra: la de Nácar lo recoge y lo devuelve. Además, Fuerte Cerrojo tiene echada la cadena. | Carta de mareas (Luna Nácar), quilla (Quilla Vieja) y cadena bajada (Fuerte Cerrojo). Desde entonces se cruza siempre, en los dos sentidos. |
| **El Tragadero** | Cobre y Tizón (solo de Cobre a Tizón) | Nada lo cierra: cualquiera puede caer. Pero el agua de abajo abrasa la madera y la corriente no deja volver, así que quien entra pronto pierde el barco y la pelea. | Casco forrado (cobre de Luna Cobre, trabajo de Yunque) y nivel de Tizón. Para volver, La Sirga. |
| **La Sirga** | Cobre y Tizón (solo de Tizón a Cobre) | Está parado hasta que se toma la isla desde arriba. | Se pone en marcha en La Sirga. Después sube cualquier barco desde Tizón en un minuto. |
| **Los Rebotes** | Nácar y Tizón (los dos, solo con marea viva) | Casi siempre falta agua en el surco y el barco encalla. Se abre unos minutos con la marea viva. | La dueña de La Última Taza avisa de la próxima marea viva y el calendario de Perigeo dice todas. Hay que pasar de poza en poza antes de que baje. Acaba en Ojo Hondo, sin base segura cerca. |

**El atajo conviene, y es una trampa honrada.** Los Rebotes salen al lado de la zona inicial y meten al jugador en la extrema. Sirve para dos cosas: ver muy pronto, a un paso de casa, lo que espera al final (agua negra, enemigos de nivel 70 en Tropezón), y volver más tarde con nivel a por un cofre que nadie espera ahí. Por el atajo, con nivel 20 contra nivel 70: hacen falta 24 golpes para tumbar a un raso, se aguantan 2 disparos y el golpe fuerte de una fruta 8 quita el 202 % de la vida. Quien entra antes de tiempo, pierde.

## Escala de poder

Una sola escala, del 1 al 100. **Cada nivel multiplica por 1,03 la vida y el daño**, los del enemigo y los del jugador. El nivel 1 es exactamente lo que hay hoy en el juego: jugador con 100 de vida y combo de 6, 8, 6 y 14; raso con 45 de vida, fusil de 12 y cadena de sable de 5, 5 y 9. Así, a igual nivel, una pelea se siente como las de ahora, y lo que decide es la diferencia de nivel.

|  | Mar de Nácar (1–20) | Mar de Cobre (25–50) | Mar de Tizón (70–100) |
|---|---|---|---|
| Vida del raso | 45 – 79 | 91 – 192 | 346 – 840 |
| Disparo de fusil | 12 – 21 | 24 – 51 | 92 – 224 |
| Cadena de sable (3 tajos) | 19 – 33 | 39 – 81 | 146 – 355 |
| Enemigos a la vez | 2 – 4 | 4 – 5 | 5 – 6 |
| Nivel de las frutas | 1 – 3 | 4 – 7 | 8 – 10 |
| Tipo de mando | cabo sin fruta; tres dueños de isla con fruta | capitán o dueño con fruta | mariscal o dueño con fruta en cada grupo |
| Vida del mando con fruta | 150 – 263 | 305 – 851 | 1153 – 4665 |
| Golpe normal y golpe fuerte del mando | 2 y 8 → 7 y 32 | 12 y 61 → 38 y 170 | 77 y 354 → 261 y 1157 |
| **A tu nivel**: golpes para tumbar a un raso / disparos que aguantas | 6 / 9 | 6 / 9 | 6 / 9 |
| **Con el jugador de hoy** (nivel 1) | 6 – 10 / 9 – 5 | 12 – 24 / 5 – 2 | 41 – 100 / 2 – 1 |
| **Recién llegado** de la zona anterior | nivel 1: 6 / 9 | nivel 20: 7 / 8 | nivel 50: 10 / 5 |
| Lo que duras quieto ante un grupo, recién llegado | 10,7 s | 4,6 s | 2,4 s |

- De Nácar a Cobre hay 5 niveles de hueco: los enemigos salen un 16 % más fuertes de golpe. De Cobre a Tizón hay 20: **un 81 % más de vida y un 81 % más de daño de golpe**, el doble de gente que al principio y un mando con fruta de 8 a 10 en cada grupo.
- Quien llega a Tizón con lo justo (nivel 50) aguanta la mitad de disparos que en casa, y un solo golpe fuerte de una fruta 8 le quita el 83 % de la vida. Lo sensato es entrar con 55 o 60, que se consiguen repitiendo encargos en Pararrayos, Abrojo y La Sirga.
- **Seis a la vez es el tope** que acepta hoy el código (`principal.gd`), así que ninguna isla pasa de ahí; la dificultad de Tizón viene del nivel y de los mandos, no de llenar la pantalla del móvil.
- Las 17 frutas tienen dueño en una isla de su nivel: 1 a 3 en Nácar, 4 a 7 en Cobre, 8 a 10 en Tizón. El rival con fruta ya está programado: cada dueño es ese rival con su nivel y su ropa.
- La última fila supone medio grupo con sable y medio con fusil, y que no te mueves ni te cubres: es el peor caso, no una pelea normal.

**Existe ya:** marines con sable o fusil, rival con cualquiera de las 17 frutas. **Es propuesta:** los niveles, el barco, la marea, los contrabandistas (las mismas armas y la misma cabeza que el raso, con otra ropa) y los cargos (cabo, capitán, mariscal). La energía de voluntad que se añadirá más adelante no entra en estas cuentas.

## Ruta de progresión

- **Nácar:** Albada (1–2) → Las Migas (2–3) → Cascabel (5–7) → Luna Nácar (9–11) → Cuartilla (12–14) → Quilla Vieja (13–15) → Fuerte Cerrojo (17–20).
- **Cobre:** Candil (25–27) → Ovillo (28–31) → Cubilete (31–34) → Yunque (33–36) → Luna Cobre (40–43) → Fuerte Aldaba (46–49) → Víspera (47–49).
- **Tizón:** Rescoldo (70–72) → Cenizal (73–76) → Borrón (77–80) → Ayer (85–88) → Fuerte Candado (88–91) → Mascarón (93–96) → Penúltima (95–97) → Luna Tizón (97–100).

Bifurcaciones que llevan al mismo sitio:

- **Nácar, por el norte:** Tendal → Alfar → Tirabuzón → Quilla Vieja. Más peleas de contrabandistas y la vela antes.
- **Nácar, por el sur:** Las Comadres → Modorra → Regadera → Cuartilla. Más frutas y mejores precios. Aquí cuelgan Barbecho y La Última Taza, la puerta del atajo.
- **Cobre, por el norte:** Hojarasca → Campana Ahogada → Escaque → Drusa → Luna Cobre. Cuatro frutas fuertes; se sale con mejores armas.
- **Cobre, por el sur:** Costillar → Trompo → Desguace. Más corta y con más dinero.
- **Tizón, por el norte:** Vidriera → Hervidero → Mediasombra → Celdilla. **Por el sur:** Ojo Hondo → La Ola Parada → Mascarón. Hacen falta las dos: Celdilla y Mascarón guardan cada una media llave de Luna Tizón.

Bases seguras: Socaire (Nácar), Candil y Víspera (Cobre), Rescoldo y Penúltima (Tizón).

## Las islas

### Mar de Nácar

![Mar de Nácar](../mundo/zona_1.png)

| Isla | Nivel | Metros | Se reconoce por | Manda | Para qué ir |
|---|---|---|---|---|---|
| **Albada** ✔ | 1–2 | 210 x 265 | El monte verde al norte y los árboles gigantes al sur, con las casas de colores en medio | sin mando | Aquí empieza la partida: aprender a moverse y a pelear, y conseguir el primer bote. |
| **Socaire** | 1–3 | 170 x 160 | Una posada hecha con el casco de un barco volcado, con farolillos en la quilla | **base segura**, sin enemigos | Base segura, sin enemigos. En el tablón de la posada esperan los encargos. |
| **Las Migas** | 2–3 | 190 x 135 | Pasarelas de tablas de un islote a otro y una caseta con bandera | sin mando | Primer cofre y primeros saltos de isla en isla, con peleas de dos en dos. |
| **Sombrilla** | 2–4 | 130 x 122 | Un solo pino con la copa tan ancha que da sombra a toda la isla | sin mando | Desde la copa se ve medio Mar de Nácar: de aquí sale el catalejo. |
| **Tendal** | 3–5 | 185 x 128 | Telas teñidas de veinte metros, tendidas entre dos peñas | sin mando | La velera te cose la primera vela: el bote deja de ir a remo y llega a todo el mar. |
| **Faro Tuerto** | 4–5 | 78 x 92 | Un faro a rayas, torcido, con un solo ojo de cristal | sin mando | Encenderlo descubre en la carta las islas del norte. |
| **Salobral** | 4–6 | 220 x 135 | Montones de sal rosa en fila, como un campamento | sin mando | Escoltar la sal hasta el puerto da el primer dinero serio. |
| **Cascabel** | 5–7 | 205 x 198 | Una noria de colores que no para | La pregonera de la feria, Verbena 1 | Primer rival con fruta, la Verbena: hace reír y enseña a leer las habilidades de un rival. |
| **Alfar** | 6–8 | 165 x 190 | Tres hornos con forma de botella, siempre con humo | Un cabo que cobra el horno | Primer encargo contra un cabo; las tinajas dejan llevar más provisiones. |
| **Las Comadres** | 7–9 | 165 x 118 | Dos peñas que se inclinan la una hacia la otra, como si cuchichearan, con un puente colgante | sin mando | El eco de la cueva repite dónde hay enterrados tres cofres del sur. |
| **Modorra** | 8–10 | 205 x 160 | Una hamaca gigante entre dos palmeras | El sereno, Siesta 2 | El sereno tiene dormido al pueblo con la fruta Siesta; despertarlo abre las tiendas del sur. |
| **Luna Nácar** | 9–11 | 252 x 248 | Una cúpula blanca con brillo rosa y verde que se ve desde todo el mar | El cabo de la excavación | En la grieta está la carta de mareas que explica cómo cruzar La Bisagra. |
| **Peineta** | 9–11 | 240 x 118 | Un abanico de columnas de piedra clavado en la cresta | sin mando | Una subida con tiradores apostados: enseña a cubrirse del fusil. |
| **Tirabuzón** | 10–12 | 150 x 152 | Un cerro de bancales en espiral con un molinillo de colores arriba | sin mando | Una subida contra reloj, con un grupo en cada vuelta. |
| **Regadera** | 11–13 | 185 x 178 | Una mesa de roca que suelta agua por cuatro agujeros | La jefa del contrabando | Detrás de la cascada mayor esconden lo que roban; al limpiarla, las tiendas bajan los precios. |
| **Cuartilla** | 12–14 | 195 x 158 | Un barco de papel del tamaño de una casa, en lo alto | La encuadernadora, Pliego 3 | La encuadernadora guarda las cartas robadas: vencer a su fruta Pliego da el mapa del Mar de Cobre. |
| **Quilla Vieja** | 13–15 | 240 x 150 | El costillar de un barco enorme a medio hacer, con su grúa | El encargado de la grada | Aquí ponen quilla al barco. Sin ella, La Bisagra te devuelve a tu mar. |
| **Barbecho** | 14–16 | 285 x 215 | Un espantapájaros de quince metros | El capataz de las tierras | Los contrabandistas se han quedado las tierras; quien las recupera tiene provisiones gratis. |
| **La Última Taza** | 16–18 | 96 x 92 | Una casa con forma de tetera, humeando | sin mando | Desde el mirador se ve la primera poza negra. La dueña avisa de la marea viva, la única que abre el atajo. |
| **Fuerte Cerrojo** | 17–20 | 250 x 236 | Un fuerte en estrella con una cadena que cierra el paso | La comandante del Cerrojo | Final del Mar de Nácar: bajar la cadena que cierra La Bisagra. |

✔ Es el pueblo que ya se está construyendo. Su contorno sigue los cinco barrios: monte y cuartel al norte, puerto en una ensenada al oeste, dos canales al este, huertas con molinos y árboles gigantes al sur.

### Mar de Cobre

![Mar de Cobre](../mundo/zona_2.png)

| Isla | Nivel | Metros | Se reconoce por | Manda | Para qué ir |
|---|---|---|---|---|---|
| **Candil** | 25–27 | 260 x 232 | Un candil del tamaño de una torre que no se apaga nunca | **base segura**, sin enemigos | Base segura del Mar de Cobre: taller, encargos grandes y noticias de cada isla. |
| **Hojarasca** | 27–29 | 250 x 222 | Una colina de árboles rojos que nunca se quedan sin hojas | sin mando | Emboscadas bajo las hojas: aquí se aprende que en este mar vienen de cuatro en cuatro. |
| **Ovillo** | 28–31 | 205 x 205 | Un ovillo de hilo rojo más alto que las casas, con su aguja clavada | La sastra mayor, Hilván 4 | La fruta Hilván sujeta: aquí se aprende a soltarse. De premio, velas que aguantan el temporal. |
| **Lagar** | 30–32 | 225 x 205 | Un tonel tan grande que dentro hay una taberna | El recaudador del vino | Quien limpia la bodega se cura gratis en todas las tabernas de este mar. |
| **Cubilete** | 31–34 | 205 x 210 | Un cubilete volcado y dos dados del tamaño de casas | sin mando | Aquí se pierden los zapatos. En la plaza hay una fila de dominó, y la primera ficha es roja: a ver quién no le da. |
| **Costillar** | 32–35 | 250 x 145 | El costillar de una bestia marina, con arcos de treinta metros | El raquero viejo | Dentro de la calavera hay un cofre, y todos los raqueros lo saben. |
| **Yunque** | 33–36 | 280 x 215 | Una meseta con forma de yunque y cuatro chimeneas encendidas | La herrera, Forja 5 | Vencida, la herrera acepta forrar tu casco. Falta traerle el metal de Luna Cobre. |
| **Campana Ahogada** | 35–37 | 165 x 150 | Un campanario torcido que sale del agua y toca solo cuando va a haber temporal | La campanera | Arreglar la campana marca los temporales en la carta antes de que lleguen. |
| **Escaque** | 36–39 | 240 x 225 | Una torre de ajedrez de piedra sobre un suelo a cuadros | El maestro cantero, Gambito 6 | Un duelo sobre un tablero de verdad contra la fruta Gambito. |
| **Trompo** | 37–40 | 160 x 165 | Una peña con forma de peonza, de puntillas sobre el agua | El barquero del remolino | Entrar bien en su remolino da un empujón hacia el este: el camino más rápido del mar. |
| **Drusa** | 38–41 | 235 x 222 | Un monte partido, lleno de cristales morados | El capataz de la grieta, Geoda 6 | De aquí salen los cristales para mejorar las armas, si puedes con la fruta Geoda. |
| **Desguace** | 39–42 | 250 x 145 | Una grúa sobre medio barco partido | El tasador | Piezas de barco baratas y cartas robadas, si consigues salir con ellas. |
| **Luna Cobre** | 40–43 | 290 x 285 | Media esfera de cobre verde y naranja, con andamios | El capitán de la mina, fruta cualquiera de 4 a 7 | Su cobre no se deshace con el calor. Con él se forra el casco para bajar por El Tragadero. |
| **Perigeo** | 42–45 | 195 x 190 | Una esfera de anillos de bronce que gira sobre un observatorio | La astrónoma, Órbita 7 | Aquí se calculan las mareas: su calendario dice cuándo se abren Los Rebotes. |
| **Pararrayos** | 43–46 | 230 x 245 | Un bosque de agujas de hierro y un rayo que no cesa | El farero de la tormenta, Nimbo 7 | La pelea más rápida del Mar de Cobre; de premio, la vela que aguanta el rayo. |
| **Abrojo** | 44–47 | 250 x 225 | Tallos con pinchos que hacen arcos sobre la isla y una flor roja enorme | La jardinera, Zarza 7 | De la flor sale el remedio contra la ceniza del Mar de Tizón. |
| **Fuerte Aldaba** | 46–49 | 225 x 212 | Un portón con una aldaba de bronce más alta que un barco | El capitán de la Aldaba, fruta cualquiera de 4 a 7 | Final del Mar de Cobre: quien lo toma manda en El Tragadero y en La Sirga. |
| **Víspera** | 47–49 | 120 x 92 | Cientos de remos clavados de pie, cada uno con su trapo de color | **base segura**, sin enemigos | Último amarre seguro: dejas una carta, clavas tu remo y guardas la partida. Desde aquí se ve arder el horizonte. |
| **La Sirga** | 48–50 | 190 x 140 | Un cabrestante del tamaño de una plaza, con cables que bajan al otro mar | La capitana de los cables, fruta cualquiera de 4 a 7 | Ponerlo en marcha es la única vuelta desde el Mar de Tizón: sube los barcos con cables. |

### Mar de Tizón

![Mar de Tizón](../mundo/zona_3.png)

| Isla | Nivel | Metros | Se reconoce por | Manda | Para qué ir |
|---|---|---|---|---|---|
| **Rescoldo** | 70–72 | 240 x 222 | Una hoguera en lo alto que se ve entre la ceniza | **base segura**, sin enemigos | Base segura del Mar de Tizón, a la vista de quien baja por El Tragadero. |
| **Tropezón** | 70–73 | 140 x 118 | Un pedrusco negro, como un tropezón en la sopa, con un velero encajado encima | El náufrago, fruta cualquiera de 8 | Un cofre excelente a un paso del mar inicial, guardado por enemigos de nivel 70: el aviso de lo que hay al otro lado. |
| **Vidriera** | 71–74 | 270 x 175 | Un puñado de agujas negras que cantan con el viento | Una mariscal de paso, fruta cualquiera de 8 | Vidrio de luna para el filo de las armas: el primer motivo para salir de Rescoldo. |
| **Cuenco Negro** | 72–75 | 165 x 150 | Un cuenco de piedra negra con un barco colgado del borde | La guardesa del pozo, fruta cualquiera de 8 | El barco colgado guarda una mejora que no está en ningún otro sitio. |
| **Cenizal** | 73–76 | 320 x 240 | Miles de troncos blancos | El mariscal del bosque, fruta cualquiera de 8 | Las notas de la tripulación perdida cuentan cómo pelea cada mariscal. |
| **Ojo Hondo** | 75–78 | 290 x 262 | Una luz verde que cuelga sobre una sima redonda | La buza mayor, Abismo 8 | Lo que vive abajo sube a mirar. La buza mayor pelea con la fruta Abismo. |
| **Borrón** | 77–80 | 300 x 285 | Un tintero de roca que se desborda en cascadas negras | El escribano, Tinta 8 | En la imprenta están las cartas de este mar. El escribano las defiende con la fruta Tinta. |
| **Hervidero** | 78–81 | 260 x 235 | Tres chorros de vapor que salen por turnos | El mariscal del vapor, fruta cualquiera de 8 | Los chorros llevan un ritmo fijo: pelear entre ellos es la única ventaja que vas a tener. |
| **La Varada** | 79–82 | 340 x 190 | Una flota entera tumbada en seco | La mariscal de la flota, fruta cualquiera de 8 o 9 | El buque insignia guarda las órdenes que dicen dónde está cada mariscal. |
| **La Ola Parada** | 80–83 | 300 x 215 | La ola que levantó la luna al caer, convertida en vidrio | El mariscal del cristal, fruta cualquiera de 8 o 9 | Dentro del vidrio se ven barcos enteros. Uno todavía se puede abrir. |
| **Mediasombra** | 83–86 | 285 x 280 | Un anillo negro con el borde de oro, de pie, que le tapa el sol | La guardesa del anillo, Eclipse 9 | La mitad oscura solo se cruza con las velas encendidas. Manda la fruta Eclipse. |
| **Pico Grajo** | 84–87 | 185 x 190 | Cinco pilares con nidos del tamaño de barcas | El mariscal de los grajos, fruta cualquiera de 9 | Los grajos se llevan lo que brilla: en los nidos está lo que perdieron otros barcos. |
| **Ayer** | 85–88 | 250 x 262 | Un péndulo enorme bajo un arco de piedra, parado a medio camino | El relojero, Péndulo 9 | Aquí siempre es ayer: lo que rompes vuelve a estar entero. El relojero manda en el tiempo con la fruta Péndulo. |
| **Fuerte Candado** | 88–91 | 330 x 300 | Una ciudadela con forma de candado, con el ojo de la cerradura por puerta | Los dos mariscales de la llave, fruta cualquiera de 9 | El último cuartel de los marines. Cuando cae, sus patrullas dejan de cerrar el paso a la luna. |
| **Celdilla** | 90–93 | 300 x 285 | Una colmena de cúpulas de vidrio de seis lados | La vidriera mayor, Panal 10 | La mejor defensa del mundo: la fruta Panal en su casa. Quien la vence se lleva la mitad de la llave de la luna. |
| **Mascarón** | 93–96 | 375 x 320 | Una cara de piedra del tamaño de un monte, con lava en los ojos | El tallista, Ídolo 10 | La fruta más destructiva, Ídolo, en manos de quien talló la cara. Aquí está la otra mitad de la llave. |
| **Penúltima** | 95–97 | 108 x 98 | Una taberna diminuta con un farol, al borde de la luna ardiendo | **base segura**, sin enemigos | Se llama así porque nadie de por aquí dice «la última». Descanso antes del final. |
| **Luna Tizón** | 97–100 | 430 x 330 | Una luna negra agrietada, con el fuego dentro | Quien vive en la luna; cambia de fruta a mitad de pelea, fruta cualquiera de 8 a 10 | El final del mapa. Se entra con las dos mitades de la llave, la de Celdilla y la de Mascarón. |

## En qué orden las construiría

1. **Primer trozo jugable:** Socaire, Las Migas, Faro Tuerto, Cascabel, Luna Nácar. Cuatro son pequeñas (de 78 a 205 m) y entre las cinco prueban todo: base, ir de isla en isla, subir a un emblema, el primer dueño con fruta y una luna.
2. **Cerrar la zona inicial y enseñar la última:** Tendal, Cuartilla, Quilla Vieja, La Última Taza, Fuerte Cerrojo, Tropezón. Con esto hay principio, final de zona y un primer susto de nivel 70.
3. **Resto de Nácar** (Sombrilla, Salobral, Alfar, Las Comadres, Modorra, Peineta, Tirabuzón, Regadera, Barbecho) y **ruta principal de Cobre** (Candil, Ovillo, Cubilete, Yunque, Luna Cobre, Fuerte Aldaba, Víspera, La Sirga).
4. **Desvíos de Cobre:** Hojarasca, Lagar, Costillar, Campana Ahogada, Escaque, Trompo, Drusa, Desguace, Perigeo, Pararrayos, Abrojo.
5. **Ruta principal de Tizón:** Rescoldo, Cenizal, Ojo Hondo, Borrón, Ayer, Fuerte Candado, Mascarón, Penúltima, Luna Tizón.
6. **Lo que queda de Tizón:** Vidriera, Cuenco Negro, Hervidero, La Varada, La Ola Parada, Mediasombra, Pico Grajo, Celdilla.

Los tres fuertes (Cerrojo, Aldaba y Candado) comparten piezas: muralla, torre, portón y garita. Las bases y los pueblos pueden salir de las casas de Albada con otros colores.

## Para llevarlo al juego

- Cada isla es una escena con su propio origen: Godot recomienda que un juego en tercera persona no pase de unos 8 km del origen, y este mundo llega a 12. El mar abierto se dibuja alrededor del barco.
- `contorno` son puntos en metros respecto a `pos`, con x al este, y al sur. `recto` dice si las esquinas son vivas. `alto` y `pisos` dan la altura de los cortados y de las mesetas.
- `escala_islas` es solo del dibujo. En el juego las islas van a su tamaño, así que entre ellas queda más mar del que parece.

## Archivos

- `mundo/mundo.json`: todos los datos. Si se cambia, se vuelve a pintar y a comprobar.
- `mundo/pinta_mundo.py` (con `mundo/emblemas.py`): pinta los cinco mapas, o los que se le pidan: `/root/rl-venv/bin/python mundo/pinta_mundo.py mapa_mundo zona_2`.
- `mundo/comprueba_mundo.py`: dice OK o FALLO de cada cosa. Con `--tabla` vuelve a calcular la tabla de poder.
- `mundo/letra/`: Merienda y Overlock, las dos con licencia OFL.
- `mundo/.gdignore`: Godot no importa ni exporta la carpeta.

## Confirmado por Alex (24 de diciembre)

1. **El jugador también sube de nivel**, del 1 al 100, con los talentos.
2. **Se puede caer en El Tragadero sin estar preparado.** Puede dejar a alguien en Rescoldo hasta que una derrota lo devuelva a la última base de Cobre.
3. **Los nombres** se quedan como están: Albada, Mar de Nácar, Mar de Cobre y Mar de Tizón. Los vio en el mapa y contestó «Déjalo así» a esta pregunta y a la anterior juntas.
