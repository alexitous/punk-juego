# Veinte frutas nuevas

Siete bajas, diez medias y tres altas. El nombre, el nivel y **lo que solo hace cada una** vienen del encargo; las cinco habilidades, de aquí. La tabla de lo que da cada nivel es la de `docs/FRUTAS_NUEVAS.md`: ataque básico y golpe más fuerte, de 2 y 8 en el nivel 1 a 14 y 62 en el 10. Si al probar una idea no funciona, se cambia sin perder lo que la hace única, y se apunta.

**Cómo se lee cada habilidad:** nombre, `id`, gesto, recarga. «Toques» es el ataque que se repite; «mantener», mientras el dedo está puesto; «apuntar», mantener para elegir el sitio y soltar.

**Se montan con los moldes** de `guiones/frutas/comun/` (`docs/HACER_UNA_FRUTA.md`, «Los moldes»): aquí queda lo que cada una tiene de suyo. **Tandas:** 1, Macedonia, Caracol, Carambola y Derribo; 2, Gallinero, Ratonera, Expreso y Galeón; 3, Hojalata, Hipo, Imán y Cerbero; 4, Colada, Puchero, Charanga y Laberinto; 5, Cresta, Tinaja, Géiser y Vidriera.

---

# Bajas

## Caracol (`caracol`), nivel 1
Concha caramelo y crema, baba pistacho. **La más lenta del juego:** quien la lleva anda al 55 % y solo corre, y un tercio más que nadie, por encima de su baba.
- **Babazo** `babazo`, toques. Escupe un pegote en parábola, 7 m: 2 de daño y el rival anda al 60 % durante 1,2 s.
  Donde cae deja un charco de 1,1 m que dura 12 s: es el camino por el que luego corre.
- **Reptar** `reptar`, mantener 2,5 s, 5 s. Se tumba y patina a 9 m/s hacia donde diga el joystick, dejando una calle de baba de 1,5 m.
  El rival que pisa la baba, toda, anda al 50 %. No hiere: es la manera de ir a los sitios.
- **Concha** `concha`, mantener 4 s, 8 s. Se mete entero en su concha y nada le hace daño, pero cada golpe lo manda rodando 6 m por donde venía.
  Rebota en las paredes y, si rueda por encima de alguien, 5 de daño. Sale mareado si ha rodado mucho.
- **Carrera** `carrera`, un toque, 9 s. Tres caracoles con dorsal salen a la vez hacia el rival, cada uno a su paso (de 1,2 a 2,6 m/s), y nunca gana el mismo.
  El que llega se le sube encima: 2 de daño y un 18 % más lento durante 3 s; si se le suben varios, se apilan y pesan todos. Dejan su baba por el camino, y alguno se para a echar la siesta.
- **Ya viene** `yaviene`, un toque, 16 s. Un caracol de 4,5 m sale del suelo a 3,4 m a un lado del rival y le cruza por encima a 1,5 m/s, sin prisa y sin parar, durante 11 m.
  A quien no se aparte lo aplasta: 8 de daño y 1,6 s aturdido, y sigue plano hasta 1,3 s después de que le pase la cola: debajo del caracol no lo vería nadie. También a quien lo ha llamado (4), si se queda en medio. *Cambiado: iba a salir detrás de él, pero ahí está la cámara y tapaba la pantalla; de lado se le ve entero.*

## Hipo (`hipo`), nivel 1
Limón y turquesa, burbujas gordas que revientan. **Los saltos no los controla del todo y el hipo se contagia:** el rival con hipo suelta lo que esté haciendo a cada brinco.
- **Hipido** `hipido`, toques. Un brinco de 1 m, hasta 35° torcido, y sale una burbuja gorda que flota 5 m: 2 de daño y un empujón.
  Uno de cada cinco le sale tan fuerte que cae sentado, y la burbuja es el doble de grande.
- **Contagio** `contagio`, un toque, 7 s. Una burbuja limón de 1,4 m va flotando 8 m hasta el rival y le pega el hipo durante 5 s: un brinco cada 1,1 s.
  Si se acerca a otro a menos de 2,5 m, también se lo pega. Dos contagios como mucho.
- **Vaso de agua** `vaso`, un toque, 10 s. Un vaso de 2 m se le vuelca en la cabeza: se cura 12 y se le pasa el hipo al que esté al lado.
  Deja un charco de 2 m en el que los rivales resbalan 4 s.
- **Aguantar** `aguanta`, mantener 3 s, 9 s. Contiene la respiración y se hincha dentro de su burbuja, de 1,2 a 2,2 m: los disparos rebotan en ella.
  Al soltar sale despedido hacia atrás 5 m y los de alrededor, hacia fuera: 4 de daño en 3 m.
- **Ataque de hipo** `hipazo`, un toque, 13 s. Tres saltos gigantes seguidos hacia el rival, cada uno torcido a su manera, con onda de 2,2 m al caer.
  8 de daño cada caída, y quien la reciba se queda con hipo 3 s.

## Colada (`colada`), nivel 2
Sábanas a rayas azules, pinzas de madera, espuma. **Quien queda bajo la sábana pega a ciegas y anda para donde no es;** las pinzas lo cuelgan de la cuerda.
- **Toallazo** `toallazo`, toques, dos golpes. Latigazo con una toalla mojada, 2,6 m: 3 de daño, y con la punta, 4.
  Salpica, y el rival chorrea y anda al 80 % durante 1 s.
- **Sábana** `sabana`, un toque, 8 s. Una sábana de 3 m vuela 7 m y se le queda encima 2,5 s: es un fantasma a rayas que tropieza.
  Debajo anda al revés de lo que quiere y sus ataques salen hacia cualquier lado. Un golpe se la quita.
- **Pinzas** `pinzas`, un toque, 10 s. Dos postes y una cuerda brotan detrás del rival y dos pinzas de 1 m lo cuelgan por los hombros 1,3 s: 5 de daño.
  Colgado se balancea y los golpes le hacen la mitad más.
- **Espuma** `espuma`, mantener 2,5 s, 8 s. Un barreño del que crece una nube de espuma de 3 m: dentro no lo ven y se cura 4 por segundo.
  Quien entra resbala y cae sentado, 2 de daño.
- **Centrifugado** `centrifugado`, un toque, 14 s. Un tambor de lavadora de 3,4 m se cierra sobre el rival y le da vueltas 1,3 s.
  Lo escupe 5 m, mareado 0,8 s: 14 de daño.

## Macedonia (`macedonia`), nivel 2
Sandía, plátano, coco, uva y piña. **Cada lanzamiento es una fruta distinta con su efecto, y la que toca se ve antes en la mano** (y en el botón).
- **Frutazo** `frutazo`, toques, 10 m en parábola. Salen las cinco antes de repetir. Sandía: 4 en 1,6 m. Plátano: 2, y deja la cáscara. Coco: 5, y le bota en la cabeza, 0,7 s (con 0,4 no se notaba: cualquier golpe ya para 0,55).
  Uvas: un racimo que se abre en cinco, 1 cada una. Piña: se clava y a los 0,7 s revienta, 4 y empuja 3 m.
- **Cáscaras** `cascaras`, un toque, 7 s. Tres cáscaras de plátano en abanico que se quedan 9 s en el suelo.
  Quien pisa una patina 3 m hacia donde iba y cae sentado: 3 de daño y 0,8 s. A él también le pasa si pisa la suya.
- **Media sandía** `mediasandia`, mantener 4 s, 9 s. Se pone media sandía de sombrero, con los pies fuera, y se la va comiendo por dentro: se cura 4 por segundo y anda despacio.
  Cada golpe le arranca un gajo; con el tercero revienta y salen pepitas alrededor: 1 cada una, seis por rival como mucho.
- **Cocotero** `cocotero`, un toque, 10 s. Una palmera de 5 m brota junto al rival, se cimbrea y le suelta tres cocos en la cabeza.
  4 de daño cada uno, y el último aturde 1 s. Los que fallan se quedan rodando.
- **Ensaladera** `ensaladera`, apuntar, 14 s. Una ensaladera de loza de 3 m cae boca abajo: 6 de daño, y el que pille queda dentro 1,1 s.
  Entonces un cucharón de madera la golpea como un gong: 8 más, sale volando y él queda 0,9 s aturdido. *Cambiado: iba a ser de cristal; de loza se lee mejor sobre el fondo claro.*

## Gallinero (`gallinero`), nivel 2
Crema, cresta roja, paja. **Las gallinas se quedan sueltas y cada una va a lo suyo;** si alguien les da, se enfadan con ese, sea quien sea.
- **Gallinazo** `gallinazo`, toques. Lanza una gallina aleteando 8 m: 3 de daño. Luego se queda por allí, picotea, se sienta y se cruza. Seis como mucho.
  La que reciba un golpe persigue 4 s a quien se lo dio: 2 por picotazo.
- **Huevos** `huevos`, un toque, 6 s. Cada gallina suelta pone uno, y él dos. Duran 10 s.
  Quien pisa uno resbala en la yema: 3 de daño y 0,5 s. Los de él no se rompen: los recoge y se cura 2.
- **Grano** `grano`, apuntar, 8 s. Un puñado de maíz de 2,5 m: todas las gallinas van corriendo y lo picotean todo 3 s.
  2 de daño por picotazo a quien esté encima, 10 como mucho.
- **Clueca** `clueca`, mantener 3 s, 9 s. Una gallina de 2,4 m se le sienta encima: aguanta cuatro golpes y él se cura 3 por segundo.
  Al soltar se levanta ofendida, aleteando: empuja 3 m y 4 de daño.
- **Quiquiriquí** `quiquiriqui`, un toque, 14 s. Un gallo de 4,5 m se asoma detrás de él y canta: aro de 7 m que levanta la paja, 14 de daño de cerca y 7 de lejos.
  Todas las gallinas sueltas se enfadan a la vez con el rival más cercano.

## Ratonera (`ratonera`), nivel 3
Madera, muelle de acero, queso. **Todo son trampas: nada hiere hasta que alguien lo pisa,** y el queso atrae a los rivales hacia ellas.
- **Resorte** `resorte`, toques. Una ratonera de 0,8 m que cae a 4 m y se queda armada 12 s; cinco como mucho.
  Salta al pisarla: 4 de daño y 0,35 s sujeto por el pie. Un disparo también la hace saltar.
- **Queso** `queso`, apuntar, 7 s. Una cuña de queso de 1 m con agujeros: durante 2,6 s los rivales a menos de 7 m van hacia ella; a una persona le tira de los pies un tercio.
  Quien llega le da un bocado y se cura 4: si no hay trampas alrededor, se le ha hecho un regalo.
- **Trampilla** `trampilla`, un toque, 9 s. Dos hojas de madera de 2 m en el suelo, a 3 m. Se abren al pisarlas y se lo tragan 0,9 s.
  Sale por el aire empujado por un muelle: 9 de daño.
- **Madriguera** `madriguera`, un toque, 10 s. Dos portezuelas redondas, aquí y a 8 m: entra por una y sale por la otra.
  Se quedan 6 s. Él puede volver; el rival que se asome recibe un portazo: 5.
- **La grande** `granratonera`, apuntar, 14 s. Una ratonera de 4,4 m con la barra levantada. Se arma en 0,6 s y espera 8 s.
  Al pisarla cae la barra: 18 de daño y 0,9 s atrapado. Si nadie la pisa, se dispara sola y no da a nadie.

## Hojalata (`hojalata`), nivel 3
Juguetes de lata pintada con su llave a la espalda. **Se les da cuerda: cuanto más tiempo aprietas, más lejos llegan y más hacen.** La llave gira mientras se carga y mientras andan.
- **Cochecito** `cochecito`, toques, o hasta 1 s de cuerda. Un coche de 0,8 m, de 4 a 12 m: de 3 a 7 de daño.
  Con la cuerda entera hace un trompo al final y vuelve.
- **Rana** `rana`, hasta 1 s de cuerda, 6 s. De tres a siete saltos hacia el rival, y aplasta lo que haya debajo: 3 cada uno.
  Entre salto y salto se para a hacer clic-clac.
- **Peonza** `peonza`, hasta 1,2 s de cuerda, 8 s. Una peonza de 1,5 m que da vueltas de 2 a 6 s y va derivando: 3 por roce, y aparta los disparos sueltos.
  Al acabársele la cuerda se tambalea y cae de lado: 5 a quien pille.
- **Tiovivo** `tiovivo`, mantener 3 s, 9 s. Cuatro caballos de lata giran a 1,6 m de él bajo un toldo: paran los golpes hasta que caen los cuatro.
  Cuanto más se ha mantenido, más lejos salen al soltarlo: 6 cada uno.
- **Elefante** `elefante`, hasta 1,5 s de cuerda, 13 s. Un elefante de 3,4 m sobre ruedas embiste de 5 a 15 m: de 8 a 18 de daño.
  Al acabar levanta la trompa, suelta un pito y se le cae una oreja.

# Medias

## Puchero (`puchero`), nivel 4
Cobre, hierro negro, tomate. **La olla guarda los golpes y disparos que le echan y luego los sirve.** Lo guardado se ve asomar por el borde.
- **Cucharonazo** `cucharon`, toques, tres golpes. Un cucharón de 1,9 m: 6, 6 y 9; el tercero salpica caldo y frena 1 s.
  Con algo en la olla, cada golpe hace 1 más.
- **Olla** `olla`, mantener 3 s, 8 s. Una olla de hierro de 1,8 m entre él y el rival, con la tapa en la otra mano: se traga lo que llegue por delante.
  Cada golpe o disparo es una albóndiga en el caldo; seis como mucho, y duran hasta que se sirven.
- **Servir** `albondigas`, un toque, 4 s. Saca con el cucharón todo lo guardado: una albóndiga por cada cosa, en parábola y buscando al rival, 8 cada una.
  Con la olla vacía sale una sola, de 5.
- **A presión** `alapresion`, apuntar, 10 s. Una olla exprés cae, pita 1,2 s y revienta: 20 en 3 m, y la tapa sube y cae otra vez, 8.
  El pitido avisa: se ve crecer el vapor.
- **Cocido** `cocido`, un toque, 15 s. Un caldero de cobre de 3,6 m sale del suelo con el rival dentro y hierve 1,6 s entre garbanzos: 30.
  Se vuelca, y el charco de caldo lo cura a él 4 por segundo durante 4 s.

## Cresta (`cresta`), nivel 4
La cresta plateada del protagonista, con mechas fucsia. **Le crece el pelo con cada golpe que da y todo le llega más lejos;** el golpe final la corta y vuelve a empezar. Ocho tallas.
- **Cabezazo** `cabezazo`, toques, tres golpes. Baja la cabeza y siega con la cresta, de 1,7 m a 3,6 según lo crecida que esté: 5, 5 y 8.
  Cada golpe que da es una talla más; a los 12 s sin pegar, pierde una.
- **Melenazo** `melenazo`, un toque, 6 s. Gira y la melena barre todo alrededor, de 2 a 4 m: 11 y aparta.
  Devuelve los disparos sueltos.
- **Trenza** `trenza`, un toque, 8 s. Una trenza sale de la cresta de 5 a 11 m, se enrosca en el rival y tira de él: 8 de daño.
  Llega frenado al 50 % 1 s, a tiro de cabezazo.
- **Laca** `laca`, mantener 3 s, 9 s. La cresta se eriza y se endurece delante de él como un abanico de púas: para dos golpes, y uno más por cada dos tallas.
  Quien le pegue de cerca se pincha: 4.
- **Corte** `corte`, un toque, 14 s. Se la corta de un tajo y sale girando como una guadaña de plata, 12 m y vuelve: 14 más 2 por talla, 30 como mucho.
  Se queda con la cabeza pelada y tiene que volver a empezar.

## Tinaja (`tinaja`), nivel 4
Barro cocido con dibujos blancos y añiles. **Mete al rival en una tinaja y la echa a rodar: se rompe contra lo primero que encuentra.**
- **Cantarazo** `cantarazo`, toques. Un cántaro en parábola, 9 m: 6 de daño, y los añicos se quedan 3 s en el suelo.
  Quien los pisa, 1 y frenado al 70 %.
- **Tinajón** `tinajon`, un toque, 9 s. Una tinaja de 2 m se cierra sobre el rival, se tumba y rueda 10 m hacia donde mira la cámara.
  Se rompe contra una pared, una casa u otro rival: 12 a él, 8 más si ha chocado con algo, y 12 al otro.
- **Barro** `barro`, apuntar, 8 s. Un charco de barro de 2,6 m: los rivales andan al 45 %. A los 2 s se cuece de golpe.
  A quien siga dentro le deja los pies cocidos: clavado 0,8 s y 8 de daño.
- **Horno** `horno`, mantener 3 s, 10 s. Se mete en un horno de alfarero de 2,2 m: recibe el 40 % del daño y el horno se pone al rojo.
  Al soltar abre la puerta y sale una lengua de fuego de 4,5 m: de 8 a 14 según lo que haya estado.
- **Alfar** `alfar`, un toque, 15 s. El suelo se vuelve un torno de 6 m con el rival encima: gira 1,8 s, lo lleva al centro y dos manos de barro lo suben como una vasija.
  Se cierran: 30 de daño, y queda un jarrón con su forma que se cae y se rompe.

## Charanga (`charanga`), nivel 5
Latón, cuero de tambor, granate. **Va a compás: un aro se cierra a sus pies cada 0,6 s y quien aprieta a tiempo pega el doble.**
- **Bombo** `bombo`, toques. Un bombo de 1,6 m delante de él: onda en cono de 3,6 m, 5 de daño; a compás, 10 y el doble de lejos el empujón.
  Cuatro a compás seguidos y el siguiente suena en todas direcciones.
- **Trompeta** `trompeta`, un toque, 6 s. Una trompeta de 3 m sopla un chorro de notas de latón de 8 m: 9, o 18 a compás.
  A compás, además, lo deja sordo: 1,5 s sin poder usar la habilidad que tenía a medias.
- **Platillos** `platillos`, un toque, 7 s. Dos platillos de 2,4 m se cierran a los lados del rival: 11, o 22 a compás, y 0,6 s aturdido.
  Tardan justo dos compases en llegar: se ve el aro cerrarse sobre él.
- **Redoble** `redoble`, mantener 4 compases, 9 s. Cada compás que toca a tiempo levanta un muro de sonido de 2 m alrededor que devuelve los disparos.
  El que falla lo deja al descubierto hasta el siguiente.
- **Pasacalles** `pasacalles`, un toque, 16 s. Cinco instrumentos gigantes desfilan en fila 12 m, y cada uno pisa a compás: 6 cada pisada.
  Si va dando toques a tiempo, doblan: 34 como mucho.

## Carambola (`carambola`), nivel 5
Billar: bolas de colores lisos, tiza y taco. **Las bolas se quedan en el suelo y rebotan en paredes, rivales y otras bolas: el daño crece con cada rebote.** Ocho a la vez.
- **Tacada** `tacada`, toques. Un taco de 2,6 m le da a la bola que tenga a mano; si no hay ninguna, saca una nueva. Rueda a 15 m/s y busca al rival.
  5 de daño y 2 más por cada rebote que lleve, hasta 15. Al rival le rebota también.
- **Triángulo** `triangulo`, un toque, 9 s. Seis bolas en su triángulo de madera a 2,5 m, y la blanca las abre: salen en todas direcciones.
  6 cada una, más sus rebotes; tres por rival como mucho.
- **Tiza** `tiza`, un toque, 9 s. Muele un cubo de tiza azul: nube de 3 m en la que no lo ven 1,4 s, y los rivales tosen 0,5 s.
  Durante 8 s sus bolas salen con efecto, tuercen hacia el rival y cuentan un rebote de más.
- **Tronera** `tronera`, apuntar, 11 s. Se abre en el suelo una tronera de 1,5 m con su aro de latón, 7 s. Se traga al rival que la pisa 0,8 s y lo escupe: 12 de daño.
  La bola que cae en ella sale disparada hacia el rival contando tres rebotes.
- **Tapete** `tapete`, un toque, 16 s. Alrededor del rival se levanta una mesa de 11 × 7 m, con sus bandas de madera y paño verde. Todas las bolas, y cinco más, ruedan sin parar 4,5 s.
  Rebotan en las bandas y no salen de ella: 33 de daño por rival como mucho. Al acabar, se cuelan por las esquinas.

## Imán (`iman`), nivel 5
Herradura roja, gris y acero. **Pone signo a los rivales: los contrarios chocan entre sí y los iguales salen despedidos.** El signo se ve encima, en rojo o en gris, 8 s.
- **Chapas** `chapas`, toques. Una chapa de acero de 0,5 m que tuerce hacia el rival: 6 y le deja el signo. Una roja y otra gris.
  Con tres chapas pegadas anda al 70 %.
- **Polos** `polos`, un toque, 8 s. Levanta una herradura de 2,4 m. Los rivales con signo contrario a menos de 8 m vuelan uno contra otro: 15 a los dos.
  Los iguales salen despedidos 5 m: 9. Con uno solo, lo atrae o lo repele según su signo.
- **Limaduras** `limaduras`, mantener 3 s, 9 s. Una bola de limaduras de 2 m que se eriza hacia cada golpe: para seis.
  Al soltar, las púas salen hacia fuera: 10 en 3,4 m.
- **Contrapolo** `contrapolo`, un toque, 6 s. Se repele del suelo: sale lanzado 8 m a un palmo del suelo y aparta a los que pilla: 8.
  Si pasa junto a alguien con signo contrario, se lo lleva con él.
- **Chatarra** `chatarra`, apuntar, 15 s. Un electroimán de 3 m baja del cielo, tira durante 1,2 s de todo lo que haya a 6 m y hace con ello una bola de chatarra.
  La suelta: 33 en 3 m.

## Derribo (`derribo`), nivel 6
Amarillo y negro, acero, cascote. **Recoge lo que rompe del pueblo y pega con ello: cuanto más tira, más fuerte.** Lleva el cascote pegado a la espalda y a los hombros, diez trozos como mucho, y cada uno suma un 5 % de daño. Una casa los da todos.
- **Cazo** `cazo`, toques, tres golpes. Un cazo de excavadora en el brazo: 8 de lado, 8 hacia arriba y 12 aplastando, 2,6 m.
  El tercero arranca un trozo del suelo si no lleva ninguno.
- **Bola de derribo** `demoledora`, un toque, 8 s. Una bola de acero de 2,2 m colgada de una grúa entra por un lado, por encima de él, y barre 9 m hacia delante. *Cambiado: iba a cruzar de lado a lado, y con el móvil de pie eso no cabe.*
  20 de daño y sale despedido 6 m. Al volver, la mitad.
- **Martillo** `martillo`, mantener 2,4 s, 7 s. Martillo neumático: cada 0,3 s un golpe que agrieta el suelo en 2,6 m: 4 de daño, y frena al 55 %.
  Cada dos golpes saca un trozo. Anda despacio y tiembla todo.
- **Parapeto** `parapeto`, mantener 3 s, 9 s. Una valla de obra con el cascote amontonado delante de él: para tres golpes, y uno más por cada dos trozos.
  Al soltar, la empuja y sale hecha pedazos 7 m: 10, y 1 más por trozo.
- **Fachada** `fachada`, apuntar, 16 s. La fachada de una casa vieja, de 6 m, sale del suelo detrás del rival, se le ven las grietas y se le cae encima entera.
  30 de daño en lo que ocupa, 5,2 × 6 m, más lo que sume el cascote: gasta todo el que lleve. Con diez trozos, 45, y 0,8 s aturdido.

## Géiser (`geiser`), nivel 6
Turquesa, ocre azufre, vapor con contorno. **Deja bocas abiertas en el suelo y elige cuándo soplan; mantiene al rival en el aire.**
- **Respiradero** `respiradero`, toques. Se abre una boca de 1,2 m bajo el rival, o a 5 m: 8 de daño con el primer soplo. Se quedan 14 s, cinco como mucho.
  Quien pasa por encima sube medio metro.
- **Que soplen** `soplan`, un toque, 4 s. Soplan todas a la vez, columnas de 3 m: 10 cada una y arriba.
  A quien ya esté en el aire no lo deja caer.
- **Fumarola** `fumarola`, mantener 3 s, 8 s. Una columna de vapor lo sube a 3 m, donde no llegan los golpes, y se mueve despacio con ella.
  Al soltar cae de golpe: 12 en 2,6 m y deja allí una boca.
- **Azufre** `azufre`, apuntar, 9 s. Una costra amarilla de 3 m que humea 5 s: 3 cada medio segundo y anda al 60 %.
  Las bocas que coja dentro soplan amarillo: la mitad más de daño.
- **Caldera** `caldera`, un toque, 16 s. El suelo se hincha 1 s bajo el rival y revienta una columna de 8 m: 36, y lo tiene arriba 1,2 s.
  Alrededor se abren cuatro bocas nuevas.

## Vidriera (`vidriera`), nivel 7
Cristales de color con plomo negro. **Sus propios ataques cambian al atravesar sus cristales:** rojo quema, azul hiela, amarillo se abre en tres.
- **Trazaluz** `trazaluz`, toques. Rayo de luz de borde duro, 11 m: 9 de daño. Por el rojo, 4 más en 2 s; por el azul, frena al 50 % 1,5 s; por el amarillo, tres rayos de 6.
  El rayo toma el color, y se ve cambiar justo en el cristal.
- **Vitral** `vitral`, un toque, 3 s. Planta delante un panel de 2,6 m, cada vez del color siguiente; tres a la vez, 12 s.
  Para el paso a los rivales y se rompe al cuarto golpe.
- **Esquirlas** `esquirlas`, un toque, 7 s. Revienta todos sus vitrales a la vez: de cada uno salen ocho esquirlas hacia el rival, 12 por vitral, con el efecto de su color.
  Sin vitrales, un puñado de cristal blanco: 9.
- **Rosetón** `roseton`, mantener 3 s, 10 s. Una rosa de cristal de 3 m delante de él: cada golpe que para enciende un pétalo, y aguanta ocho.
  Al soltar, los pétalos encendidos salen como discos: 6 cada uno.
- **Ábside** `abside`, un toque, 18 s. Cinco vidrieras de 6 m se levantan en corro alrededor del rival y la luz lo cruza una vez por cada color.
  8, 8, 8, 8 y, al caer todas hacia dentro, 14.

## Expreso (`expreso`), nivel 7
Locomotora negra, granate y latón. **Tiende la vía primero, y después pasa el tren por donde la haya puesto.**
- **Palada** `palada`, toques, tres golpes. La pala del fogonero: 9, 9 y una paletada de brasas de 5 m, 13.
  Las brasas se quedan 2 s en el suelo: 2 a quien las pise.
- **Tender** `tendido`, mantener 3 s, 5 s. Corre a 9 m/s y va dejando la vía detrás, con sus traviesas: 28 m como mucho, y se queda 20 s.
  Por su vía corre un tercio más. Sin rivales que la pisen no pasa nada, pero la oyen vibrar.
- **Silbato** `silbato`, un toque, 9 s. La locomotora y dos vagones salen de un túnel en la punta de la vía y la recorren a 20 m/s: 26, y se lo lleva por delante hasta el final.
  Sin vía, tiende doce metros rectos y pasa igual.
- **Purga** `purga`, mantener 3 s, 9 s. Vapor a chorro por los dos lados y el morro de la locomotora delante, como un escudo: para siete golpes y aparta a quien se acerque.
  Al soltar, un topetazo de 4 m: 12.
- **Descarrilo** `descarrilo`, un toque, 17 s. El tren pasa, se sale de la vía donde está el rival y los vagones se amontonan uno a uno: 12, 12 y 18.
  Lo que hay 3 s después es un montón de chatarra que no deja pasar.

# Altas

## Galeón (`galeon`), nivel 8
Madera vieja, velas rotas color hueso, cobre verde. **Un barco fantasma sale del suelo por partes** (ancla, andanada, mascarón) **y al final cruza entero.** Por donde asoma, el suelo se abre como el agua.
- **Anclote** `anclote`, toques, tres golpes. Un ancla de 2,4 m con su cadena, que sale del suelo y vuelve a él: 10, 10 y 16 cayendo de plano.
  El tercero abre el suelo en 2 m.
- **Andanada** `andanada`, un toque, 8 s. A su lado asoma el costado del barco, 7 m, con cinco portas que se abren de una en una y disparan.
  9 cada bala, tres por rival como mucho.
- **Mascarón** `mascaron`, apuntar, 10 s. La proa sale del suelo bajo el rival con su mascarón por delante, 5 m: 26 y por los aires.
  Se queda un segundo clavada, crujiendo, y se hunde.
- **Velamen** `velamen`, mantener 3 s, 10 s. Dos velas rotas se cierran a su alrededor y paran nueve golpes, hinchándose con cada uno.
  Al soltar se abren de golpe: 14 en 4 m y empuja 6.
- **Travesía** `travesia`, un toque, 20 s. El galeón entero, 13 m de eslora, sale del suelo detrás de él, lo cruza todo 18 m y vuelve a hundirse de proa.
  46 de daño y arrastra a los que pilla. Tumba las casas que encuentre.

## Laberinto (`laberinto`), nivel 9
Piedra marfil, almagre, bronce. **Levanta muros de verdad que se quedan un rato: encierra al rival con un toro de piedra que recorre los pasillos.**
- **Sillar** `sillar`, toques. Un bloque de 1,3 m brota y avanza 7 m a golpes: 12. Al parar se queda 5 s de obstáculo.
  Cada tres, uno doble: 20.
- **Tabique** `tabique`, un toque, 4 s. Un muro de 5 × 3 m con su greca, delante de él. Se quedan 10 s, cuatro como mucho: ni pasan ni disparan a través.
  Si brota debajo de alguien, 14 y arriba.
- **Hilo de oro** `hilodeoro`, un toque, 10 s. Clava un ovillo; al volver a tocar, en los 6 s siguientes, regresa por el hilo a toda velocidad atravesando sus propios muros.
  Mientras vuelve nada lo toca, y quien esté en el camino, 16.
- **Toro** `toro`, un toque, 9 s. Un toro de piedra de 2,6 m con cuernos de bronce embiste, y al dar en un muro se vuelve: tres carreras.
  26 cada una; contra un muro suyo sale más deprisa.
- **Dédalo** `dedalo`, apuntar, 26 s. Un laberinto de 13 m se levanta con el rival en medio, tres corros de muros con su puerta, y dentro anda el toro 8 s.
  18 cada vez que lo encuentra, 54 como mucho. Al final los muros se derrumban hacia fuera.

## Cerbero (`cerbero`), nivel 10
Pelaje negro, ojos de brasa, collares de bronce. **Tres cabezas gigantes a su alrededor, cada una con su oficio y su recarga; la transformación las suelta a las tres.** Hocico ancho, orejas rotas y el cuello deshecho en humo negro: nada de perro de caricatura.
- **Dentellada** `dentellada`, toques, tres golpes. La cabeza del medio muerde 3,6 m por delante: 14, 14 y 22, y el tercero zarandea.
  La mandíbula se cierra de verdad, y se ve venir.
- **Aliento** `aliento`, mantener 2,5 s, 9 s. La de la izquierda abre la boca y echa un cono de brasas de 7 m: 5 por toque, 55 como mucho.
  El suelo queda ardiendo 3 s.
- **Aullido** `aullido`, un toque, 12 s. La de la derecha aúlla: anillo de 9 m, 16 de daño y 1 s aturdidos; después echan a correr hacia fuera 1 s.
  Rompe los disparos que pille en el aire.
- **Guarda** `guarda`, mantener 3 s, 10 s. Las tres se cierran a su alrededor: no entra nada, y a quien pegue de cerca le muerde la que tenga más a mano, 18.
  Al soltar, gruñen a la vez: empuja 5 m.
- **Sueltos** `sueltos`, un toque, 30 s. Se rompen los tres collares: 9 s con las cabezas sueltas, que muerden, queman y aúllan ellas solas a menos de 12 m, 20 cada 1,1 s.
  Él recibe el 40 % del daño. Al final se juntan las tres y muerden a la vez: 62.
