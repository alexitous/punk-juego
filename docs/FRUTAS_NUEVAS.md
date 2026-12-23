# Diez frutas nuevas, una por nivel

El autor del juego las quiere calificadas del 1 al 10 **según lo destructivos que sean sus ataques o su capacidad defensiva**. Las de nivel 1 son poderes ridículos o poco útiles; las de nivel 10 son las mejores: fuerzas de la naturaleza o transformaciones mitológicas. **Pide que sean originales.**

Una persona se encarga de cada una. Los datos de cada fruta (nombre, colores, nivel, qué choca y cómo la usan los bots) están en su propio archivo, `guiones/frutas/<fruta>/fruta_<fruta>.gd`; no hay que tocar ningún archivo común.

## Lo que da cada nivel
Todos tienen 100 de vida. Son puntos de partida: ajústalos si al probar no se siente como su nivel, y dilo en el informe.

| Nivel | Fruta | Ataque básico, por golpe | Golpe más fuerte | Además |
|---|---|---|---|---|
| 1 | Verbena | 2 | 8 | a veces le sale mal a quien la usa |
| 2 | Siesta | 3 | 14 | molesta más que hiere |
| 3 | Pliego | 4 | 18 | ligera y escurridiza |
| 4 | Hilván | 6 | 30 | buena sujetando a uno solo |
| 5 | Azar | de 3 a 10 | de 8 a 48 | la media es de nivel 5; nadie sabe qué va a salir |
| 6 | Gambito | 8 | 36 | golpes previsibles pero grandes |
| 7 | Órbita | 9 | 40 | ataca y defiende a la vez |
| 8 | Abismo | 10 | 46 | domina una zona entera |
| 9 | Eclipse | 12 | 54 | casi todo alcanza a varios |
| 10 | Ídolo | 14 | 62 | la más grande en pantalla y la mejor defensa |

Las de nivel 1 a 3 tienen que **hacer gracia**: el humor está en la silueta, el ritmo y lo que le pasa al rival, no en textos. Las de 8 a 10 tienen que **imponer**: grandes, con anuncio claro y suelo que lo nota.

## Orden de trabajo
1. Las cinco habilidades, jugables aunque sean feas, con un guardado en git por cada una. El autor prefiere jugar antes a que esté pulido.
2. Bots, choque y cambio de fruta: las tres pruebas comunes.
3. Aspecto: una vuelta de capturas y arreglos por habilidad.

---

## 1. Verbena (`verbena`)
La fiesta del pueblo en el bolsillo. Magenta, amarillo y turquesa; rayas, lunares y banderines. Ridícula a propósito.
- **Matasuegras** `matasuegras`, toques seguidos. Se lo lleva a la boca y se desenrolla de golpe 2,6 m, a rayas; se recoge en espiral. 2 de daño y un empujoncito.
- **Confeti** `confeti`, un toque, 6 s. Cañón de cartón que escupe papelitos grandes en un cono de 5 m: 3 de daño y 0,6 s sin poder hacer nada. Una de cada cuatro veces dispara al revés y es a él a quien le pasa.
- **Globos** `globos`, mantener. Cinco globos lo suben despacio hasta 4 m, donde no llegan los golpes, y puede ir de lado; cada golpe que recibe pincha uno. Sin globos, cae sentado.
- **Piñata** `pinata`, un toque, 12 s. Una estrella de siete picos cuelga de una cuerda que baja del cielo, con 20 de vida. Distrae a los rivales cercanos; al romperse suelta seis caramelos que curan 6 a **quien** los coja, también al rival.
- **Tarta** `tarta`, apuntar y soltar, 10 s. Tarta de tres pisos en parábola: 8 de daño y un charco de nata en el que se resbala 3 s.

## 2. Siesta (`siesta`)
Sueño que se contagia. Azul noche, lavanda y crema; almohadones, cuadros de manta, zetas grandes.
- **Almohadazo** `almohada`, toques seguidos, dos golpes. Almohadón de 1,6 m: 3 de daño, el doble de empujón que un golpe normal y cuatro plumas grandes.
- **Bostezo** `bostezo`, un toque, 6 s. Un aro grueso en forma de «O» avanza despacio 8 m. A quien toca lo frena al 45 % durante 2,5 s y, a los 0,8 s, bosteza él: sale otro aro más pequeño que puede contagiar a otro. Dos contagios como mucho.
- **Manta** `manta`, mantener. Se sienta tapado hasta la cabeza con una manta de cuadros: se cura 5 por segundo y recibe el 60 % del daño, pero no se mueve; al tercer golpe se le cae.
- **Ovejas** `ovejas`, un toque, 9 s. Una valla de madera y cinco ovejas que la saltan en fila y siguen botando 9 m: 3 de daño cada una. A quien le dan tres, se duerme 1,2 s.
- **Despertador** `despertador`, apuntar y soltar, 12 s. Despertador de dos campanas de 1,4 m: anda solo dos segundos haciendo tictac, tiembla y estalla en un timbrazo de 3 m: 14 de daño y 0,8 s aturdidos.

## 3. Pliego (`pliego`)
Papel que se dobla solo. Bermellón, papel de estraza y azul; **caras planas con pliegues marcados y sombra distinta en cada una**, que es lo que mejor sabe hacer este dibujo. Todo aparece plegándose desde una hoja y termina arrugado o desplegado. Nada de alas de papel en el personaje.
- **Avión** `avion`, toques seguidos. Avión de 0,6 m que sale de la mano y busca un poco al rival: 4 de daño. Uno de cada tres riza el rizo y tarda más.
- **Abanico** `abanico`, un toque, 4 s. Abanico de 2,4 m que se abre de golpe y barre media vuelta: 7 de daño, aparta 4 m y devuelve los disparos sueltos.
- **Caja** `caja`, mantener. Le cae encima una caja de cartón. Debajo anda despacio y los rivales no lo ven; si le dan un golpe, se aplasta y se acaba.
- **Grulla** `grulla`, mantener, 8 s. Se pliega una grulla de 3 m de ala y planea sobre ella hasta 10 m dirigiéndola; al soltar, él baja y la grulla sigue hasta chocar: 10 de daño.
- **Tigre de papel** `tigre`, un toque, 12 s. El suelo se dobla y se levanta un tigre de 4 m que ruge y embiste 8 m. Da mucho miedo y hace poco daño: 18, pero los rivales a menos de 5 m salen despedidos hacia atrás y sueltan lo que estén haciendo. Al acabar, se desinfla y queda una hoja arrugada.

## 4. Hilván (`hilvan`)
Costura. Hilo rojo grueso, aguja de acero, tela vaquera. El hilo siempre se ve: es su firma.
- **Puntada** `puntada`, toques seguidos, tres golpes. Estocadas con una aguja de coser de 1,8 m que deja puntadas rojas en el aire: 6, 6 y 9.
- **Enhebrado** `enhebra`, un toque, 8 s. Lanza la aguja con el hilo detrás, 11 m. Al primero que toca lo cose al suelo: durante 3 s no puede alejarse más de 2,5 m; el hilo se tensa y tira de él. Si hay otro rival a menos de 6 m, los cose uno al otro.
- **Remiendo** `remiendo`, un toque, 12 s. Tres parches de tela se le cosen al cuerpo. Cada uno para un golpe entero de hasta 15 y se descose; duran 10 s.
- **Acerico** `acerico`, apuntar y soltar, 9 s. Un alfiletero redondo de 1,6 m cae y a los 0,4 s dispara 16 alfileres de cabeza de color a ras de suelo, en todas direcciones: 5 de daño, tres por rival como mucho.
- **Tijera** `tijera`, un toque, 10 s. Unas tijeras de sastre de 5 m se abren a los lados del rival y a los 0,6 s se cierran: 30 de daño; la mitad más si está cosido.

## 5. Azar (`azar`)
Dados, naipes y ruleta: tan buena como la suerte de quien la lleva. Verde tapete, oro, rojo y marfil. **El resultado tiene que verse** en el propio objeto, grande, no en un texto.
- **Dados** `dados`, un toque, 1,2 s. Un dado de marfil de 0,9 m rueda 7 m por el suelo y rebota en el rival; hace el daño de la cara que queda arriba: 1, 3, 5, 8, 12 o 18.
- **Naipes** `naipes`, toques seguidos. Tres cartas de 0,7 m en abanico: 3 cada una. La cuarta tirada es una escalera: cinco cartas que van y vuelven.
- **Ruleta** `ruleta`, apuntar y soltar, 10 s. Ruleta de 6 m en el suelo que gira 2,5 s con los rivales encima. La bola se para: a quien esté sobre rojo, 24; sobre negro, 6; en el cero, a todos 24 y él se cura 20.
- **Cambiazo** `cambiazo`, un toque, 9 s. Dos cartas gigantes, boca abajo, tapan a los dos a la vez, se dan la vuelta… y están cambiados de sitio. El rival queda de espaldas y 0,5 s sin poder hacer nada.
- **Bote** `bote`, un toque, 14 s. Una tragaperras de 3 m cae detrás de él y sus tres rodillos se paran uno a uno. Tres iguales: lluvia de monedas gigantes, 48 en 5 m. Dos: 24. Ninguna: 8, y una moneda le cae a él en la cabeza.

## 6. Gambito (`gambito`)
Piezas de ajedrez gigantes de ébano y marfil con filo granate. Siluetas de torno, limpias, con la base ancha. Bajo cada movimiento se encienden las casillas del suelo.
- **Peón** `peon`, toques seguidos. Un peón de 1,3 m brota y se desliza 7 m en línea recta: 8. Si llega al final sin chocar, corona: se vuelve dama y revienta, 14 en 2,5 m.
- **Alfil** `alfil`, un toque, 5 s. Se lanza él, en diagonal, y vuelve por la otra: una uve de 5 m por lado que pasa dos veces por el rival. 12 cada pasada.
- **Caballo** `caballo`, apuntar y soltar, 8 s. Un caballo de 2,6 m salta por encima de todo y cae en ele: 24 en 2,2 m y 0,6 s aturdidos. La cabeza, de perfil recortado con grosor; que se reconozca a la primera.
- **Torre** `torre`, mantener, 10 s. Una torre de 3,5 m crece bajo sus pies: arriba no llegan los golpes de cerca y recibe la mitad del daño. Al soltar baja de un salto y la torre embiste recta 10 m: 24.
- **Jaque mate** `jaque`, un toque, 16 s. Se dibuja un tablero de 10 m bajo el rival, que se mueve al 40 %. Alfil, torre y dama gigantes caen una tras otra sobre la casilla donde está: 10, 10 y 36.

## 7. Órbita (`orbita`)
Lunas con cráteres y rocas que giran a su alrededor. Azul cobalto, naranja y crema. Todo describe curvas: nada va recto.
- **Satélite** `satelite`, toques seguidos. Tres lunas de 0,5 m dan vueltas en torno a él mientras usa la fruta; cada toque lanza una en arco contra el rival y vuelve a su órbita en 1,4 s: 9. Las que quedan dando vueltas hacen 4 a quien se acerque.
- **Anillo** `anillo`, mantener, 8 s. Un anillo de rocas inclinado, de 2,4 m, para disparos y golpes hasta aguantar 60 de daño, con las rocas que se van partiendo. Al soltar sale despedido hacia fuera: 14.
- **Honda** `honda`, un toque, 7 s. Su gravedad agarra al rival, le hace dar una vuelta entera a su alrededor y lo lanza hacia donde mira la cámara: 16, y 8 más si choca con otro.
- **Ingravidez** `ingravidez`, apuntar y soltar, 10 s. Zona de 4 m donde todo flota: los rivales suben 1,5 m girando despacio, sin poder andar, y los disparos se quedan quietos en el aire. A los 2 s la gravedad vuelve de golpe: 20 al caer.
- **Colapso** `colapso`, un toque, 16 s. Un punto negro con un disco naranja tira durante 2,6 s de todo lo que hay a 9 m; se cierra y estalla: 40 en 4 m.

## 8. Abismo (`abismo`)
Lo que vive en el fondo del mar. Verde petróleo casi negro y luz verdosa de bicho luminoso. Formas gordas y lentas. No repitas la ola de Tinta ni las raíces finas de Zarza.
- **Medusas** `medusas`, toques seguidos. Medusas de 0,8 m que flotan y persiguen despacio: 10 y frenan 1,2 s. Cinco vivas como mucho; hacen también de mina.
- **Presión** `presion`, un toque, 8 s. Una esfera de agua oscura encierra al rival y se encoge en tres pulsos: 8, 8 y 14. Preso 1,6 s.
- **Tentáculos** `tentaculos`, apuntar y soltar, 10 s. De un charco negro de 5 m salen cinco tentáculos de 4 m, gordos y con ventosas, que azotan el suelo durante 3 s: 12 por golpe, tres por rival como mucho.
- **Burbuja** `burbuja`, mantener, 9 s. Burbuja de aire de 2 m que absorbe hasta 70 de daño y se va hinchando; al soltar, o al llenarse, revienta y devuelve la mitad de lo que ha guardado, con 12 de mínimo, en 4 m.
- **Ballena** `ballena`, un toque, 18 s. Una sombra enorme crece bajo el rival; una ballena de 9 m sale del suelo en vertical (20 y los levanta), se arquea y cae de costado: 46 en 5 m, con una corona de agua. Es el momento de la fruta: que quepa en pantalla.

## 9. Eclipse (`eclipse`)
El sol y la luna. Disco negro con corona dorada, filo carmesí. La luz se dibuja con formas de borde duro, no con brillos: el fondo es claro.
- **Fulgor** `fulgor`, toques seguidos. Lanza de luz de 14 m: 12. Cada tres, una más gruesa: 20.
- **Menguante** `menguante`, un toque, 5 s. Media luna negra de 3 m con filo dorado que sale girando 10 m y vuelve: 16 a la ida y 16 a la vuelta.
- **Aureola** `aureola`, mantener 3 s como mucho, 9 s. Un disco negro con corona se planta delante de él, siempre hacia el rival. Todo ataque que llega por ese lado se queda en el disco y vuelve convertido en un rayo: 10 cada uno.
- **Mediodía** `mediodia`, apuntar y soltar, 10 s. Baja un sol de 2,4 m y se posa: 34 en 4 m. Deja el suelo ardiendo 4 s, 3 cada medio segundo.
- **Totalidad** `totalidad`, un toque, 25 s. Un disco tapa el sol y el mundo se oscurece 8 s: él se mueve más rápido y sus habilidades hacen la mitad más de daño. Termina con el anillo de diamante, un destello que barre 10 m alrededor: 54.

## 10. Ídolo (`idolo`)
Un dios de piedra volcánica que despierta. **No tiene cuerpo:** una máscara colosal tallada y manos gigantes sueltas, de basalto con vetas de lava y remates de oro, que imitan los gestos del personaje. Manos de bloques tallados, con dedos que se cierran de verdad. No lo parezcas a ningún gigante de esqueleto, buda dorado ni estatua de mil brazos.
- **Manotazo** `manotazo`, toques seguidos, tres golpes. Mano derecha, mano izquierda y las dos juntas; miden 2,4 m y barren 5 m por delante: 14, 14 y 22.
- **Palma** `palma`, apuntar y soltar, 8 s. Una mano de 5 m cae del cielo: 40 en 3,4 m. Deja su huella con grietas de lava 4 s: 4 cada medio segundo.
- **Plegaria** `plegaria`, mantener 3 s como mucho, 10 s. Las dos manos se cierran a su alrededor como una capilla y no entra nada. Al abrirse, onda de choque: 18 en 5 m.
- **Mirada** `mirada`, mantener 2,5 s como mucho, 12 s. La máscara, de 4 m, aparece detrás y abre los ojos: dos chorros de lava que se juntan y barren el suelo hacia donde mira la cámara: 6 por toque, 60 como mucho.
- **Despertar** `despertar`, un toque, 30 s. Transformación de 9 s: se eleva 1,2 m con la máscara a la espalda y seis manos en rueda. Recibe el 40 % del daño, cada 1,2 s sale un puño de basalto bajo cada rival a menos de 12 m (20) y sus otras habilidades se recargan al triple. Al final la máscara cae de cara contra el suelo: 62 en 6 m.
