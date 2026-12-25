class_name Charlas
extends RefCounted
## Quienes son los vecinos y lo que cuentan. Cada uno tiene varias charlas, por orden: se dice la primera que venga a cuento (`si`), asi que lo ultimo es lo que se dice
## al principio de todo. Entre todos llevan de la mano hasta el segundo mar: la carta de mareas, la quilla y la cadena.
## No hay jefes: quienes mandaban en las islas (la pregonera, el cabo, la encuadernadora, la comandante, la sastra) son vecinos como los demas.
## `si`: condiciones unidas con « y »; cada una, `llave:`, `dueno:`, `faro:` o `cofre:` y la isla, o `nivel:` y el numero; con `no ` delante, al reves.
## `pasa:` y la isla: lo que ocurre en ella ahora mismo y se olvida al irse (Modorra, despierta). Lo dice su vivo.gd.

const LARGO := 96              ## letras que caben en un bocadillo, como mucho

static var pasa := {}          ## las islas en las que esta pasando lo suyo (`pasa:`)

const QUIENES := {
	"barquero": {"nombre": "Tobías, barquero", "ropa": "vecino_3", "tinte": Color(0.27, 0.45, 0.50), "saluda": "¡Eh, el de los pelos!", "charlas": [
		{"si": "llave:fuerte_cerrojo", "dice": ["Dicen que han bajado la cadena. Y que has sido tú.", "Cuarenta años remando y nunca he pasado de La Bisagra. Cuéntame cómo es."]},
		{"si": "nivel:5", "dice": ["Te has puesto fuerte. Aquí ya solo vas a aburrirte.", "Cascabel, al este: una feria que no cierra ni para barrer."]},
		{"dice": ["¿Buscas barco? Ese es tuyo: su dueño lo dejó sin pagar.", "Socaire queda al noroeste, a un paso. Cama, sopa y un tablón con trabajo.", "Los piratas van a lo suyo. Si no les das, no te dan. Y si le das a uno, vienen sus amigos.", "Toca «Embarcar» y elige isla en la carta. El barco ya sabe ir solo."]},
	]},
	"posadera": {"nombre": "Casilda, posadera", "ropa": "vecina_2", "tinte": Color(0.86, 0.36, 0.22), "saluda": "¡Pasa, que se enfría!", "charlas": [
		{"si": "cofre:cascabel", "dice": ["¿Vienes de la feria? ¡La pregonera me debe tres cenas!", "Hoy invita la casa. Mañana, no."]},
		{"dice": ["Esto es el Casco. Se volcó hace treinta años y no hay mejor tejado en todo el mar.", "En el tablón hay trabajo. Se cobra solo: no hace falta que vuelvas a decírmelo.", "Y si te tumban por ahí, despertarás en el muelle. Siempre hay quien recoge."]},
	]},
	"pescador": {"nombre": "Nicanor, pescador", "ropa": "vecino_3", "tinte": Color(0.90, 0.72, 0.28), "saluda": "Hoy no pican.", "charlas": [
		{"si": "llave:fuerte_cerrojo", "dice": ["He oído caer la cadena desde aquí. ¡Treinta años sin ver ese paso abierto!", "Al otro lado, Candil. No se apaga nunca. Di que vas de mi parte: me deben un farol."]},
		{"si": "llave:quilla_vieja", "dice": ["Con quilla ya no te devuelve el agua. Pero la cadena sigue echada.", "Se baja desde Fuerte Cerrojo, al sudeste del astillero.", "Los piratas de allí rondan el nivel veinte. Si no vas fuerte, ni los mires."]},
		{"si": "llave:luna_nacar", "dice": ["¡La carta de mareas! Entonces es verdad: se puede cruzar.", "Ahora, una quilla. Las ponen en Quilla Vieja, al norte de Luna Nácar."]},
		{"si": "nivel:8", "dice": ["Al este, donde el agua hace dos ríos, está La Bisagra. Y detrás, otro mar.", "Para cruzar: la carta de mareas, una quilla y que alguien baje la cadena.", "La carta está en Luna Nácar. Es la cúpula blanca: se ve de todas partes."]},
		{"dice": ["¿Ves el faro del norte? Está apagado. Con él encendido se ve lo que esconde cada isla.", "Y al sudeste de Albada, Las Migas: seis bancos de arena y un cofre."]},
	]},
	"mariscador": {"nombre": "Eliseo, mariscador", "ropa": "vecino_2", "tinte": Color(0.55, 0.62, 0.30), "saluda": "¡Cuidado con las tablas!", "charlas": [
		{"si": "cofre:migas", "dice": ["Así que lo abriste tú. Yo lo usaba de mesa.", "Al nordeste está Cascabel. Lleva algo para los oídos."]},
		{"dice": ["Seis islotes y ni una sombra. Pero hay un cofre, y pesa.", "Por las tablas se llega a todos. A todos.", "Los piratas van de dos en dos. Si los juntas, un solo golpe les da a los dos."]},
	]},
	"globera": {"nombre": "Berta, globera", "ropa": "vecina_1", "tinte": Color(0.93, 0.42, 0.56), "saluda": "¡Globos! ¡Socorro! ¡Globos!", "charlas": [
		{"si": "cofre:cascabel", "dice": ["¡Encontraste el cofre! Yo lo tenía delante y vendía globos encima.", "Al norte está Luna Nácar. Allí cavan de noche y no dicen qué buscan."]},
		{"dice": ["La feria no cierra porque nadie sabe dónde está la llave. Llevo despierta desde el martes.", "Hay un cofre al oeste del muelle, siguiendo la orilla. Yo no he dicho nada.", "Si sueltas un globo, vuelve. No sé de qué los hacen."]},
	]},
	"farera": {"nombre": "Eulalia, farera", "ropa": "vecina_3", "tinte": Color(0.92, 0.70, 0.20), "saluda": "¡Sin luz estamos!", "charlas": [
		{"si": "faro:faro_tuerto", "dice": ["¡Qué gusto de luz! Abre tu carta: ahora dice dónde hay cofres.", "El faro sigue torcido. Eso es de nacimiento."]},
		{"dice": ["Me lo apagaron unos piratas: decían que no les dejaba dormir.", "Son noventa y dos escalones, y yo tengo dos rodillas. Se enciende al pie de la torre.", "Con luz, la carta dice lo que esconde cada isla."]},
	]},
	"arqueologa": {"nombre": "Domitila, arqueóloga", "ropa": "vecina_3", "tinte": Color(0.62, 0.56, 0.78), "saluda": "¡No pises las flores!", "charlas": [
		{"si": "llave:luna_nacar", "dice": ["Ya tienes la carta. Te falta una quilla: solo las hacen en Quilla Vieja, al norte.", "Cuartilla pilla de camino, al este. Pregunta por mis cartas: no me llega ni una."]},
		{"dice": ["Cuatro mil años tenía esta luna, y se nos ha tenido que caer a nosotros.", "La carta de mareas está al fondo de la sala, en la piedra. Sin ella nadie cruza La Bisagra.", "Léela con cuidado: no hay copia. Y saluda al capataz, que está muy solo."]},
	]},
	"cartero": {"nombre": "Fermín, cartero", "ropa": "vecino_1", "tinte": Color(0.25, 0.42, 0.66), "saluda": "¿Alguna carta?", "charlas": [
		{"si": "cofre:cuartilla", "dice": ["He recuperado cuatro sacas. Hay una de amor de hace nueve años. ¿La entrego?", "El mapa del Mar de Cobre lo tiene la encuadernadora. Pídeselo con cariño."]},
		{"dice": ["Traigo cartas a esta isla y no sale ninguna: la encuadernadora las cose sin querer.", "Pregúntale por el mapa del Mar de Cobre. Venía en una de mis sacas.", "Yo ya no le pido nada. La última vez me encuadernó la gorra."]},
	]},
	"maestra": {"nombre": "Jacinta, maestra de ribera", "ropa": "vecina_2", "tinte": Color(0.45, 0.30, 0.18), "saluda": "¡Ojo con la brea!", "charlas": [
		{"si": "llave:quilla_vieja", "dice": ["Esa quilla aguanta lo que le echen. Tú, ya veremos.", "Queda la cadena, en Fuerte Cerrojo, al sudeste. Se baja con el cabrestante de la torre."]},
		{"dice": ["Hago barcos. El tuyo tiene buen casco y nada debajo.", "Sin quilla, la corriente te lleva donde quiere ella. Con quilla, donde quieras tú.", "El hueco está junto al taller. Acércate y te la pongo: son dos martillazos."]},
	]},
	"desertor": {"nombre": "Blas, desertor", "ropa": "vecino_1", "tinte": Color(0.50, 0.50, 0.46), "saluda": "Chist. Aquí.", "charlas": [
		{"si": "llave:fuerte_cerrojo", "dice": ["La cadena está en el fondo y yo, de vacaciones.", "Cruza cuando quieras. El primer pueblo del otro lado es Candil."]},
		{"dice": ["Yo era de los suyos. Me fui cuando me mandó limpiar la cadena, eslabón a eslabón.", "El cabrestante está en la torre. Suéltalo y la cadena baja sola.", "¿La comandante? Se ha quedado sola con los piratas. Juegan a las cartas. Gana ella."]},
	]},
	"tendero": {"nombre": "Gervasio, tendero", "ropa": "vecino_2", "tinte": Color(0.58, 0.46, 0.74), "saluda": "Zzz… cerrado… zzz…", "charlas": [
		{"si": "pasa:modorra", "dice": ["¿Ya es de día? ¿De qué año?", "Me quedé frito a media venta. La clienta tampoco se ha ido: está ahí detrás.", "Date prisa, si quieres huevos. Esto nos dura lo que un café."]},
		{"dice": ["Zzz… a dos reales la docena… zzz…", "…no, mamá, que hoy no han tocado… la campana… zzz…", "…cinco minutitos más… zzz…"]},
	]},
	"sereno": {"nombre": "Crisanto, sereno", "ropa": "sereno", "farol": true, "saluda": "Buenas noches. O lo que sean.", "charlas": [
		{"si": "pasa:modorra", "dice": ["Míralos, qué contentos. Y mañana todos con ojeras.", "No, si a mí también me gusta verlo así. Pero no se lo cuentes a nadie.", "En cuanto se me escape un bostezo, caen uno detrás de otro. Es muy contagioso."]},
		{"dice": ["Chist. Aquí la siesta empezó un martes y nadie se acuerda de cuál.", "Yo doy la vuelta al pueblo y canto las horas. Alguien tendrá que saber qué hora es.", "¿El cartel de la campana? Eso es porque una vez la tocaron. ¡Se levantaron todos!"]},
	]},
	"farolera": {"nombre": "Amparo, farolera", "ropa": "vecina_1", "tinte": Color(0.90, 0.48, 0.16), "saluda": "¡De Nácar, seguro!", "charlas": [
		{"dice": ["Venís todos igual: limpios y sin saber dónde os metéis.", "Aquí las islas empiezan donde acaban las vuestras. Coge encargos y no corras.", "El candil no se apaga. Si un día lo ves apagado, date la vuelta."]},
	]},
	"pastora": {"nombre": "Quiteria, pastora", "ropa": "vecina_3", "tinte": Color(0.72, 0.20, 0.22), "saluda": "¡Ojo con las ovejas!", "charlas": [
		{"si": "cofre:ovillo", "dice": ["¿Había un cofre? ¡Y yo peinando ovejas al lado!", "Te debemos un jersey. De los que no pican."]},
		{"dice": ["Toda la lana de la isla acaba en ese ovillo. La mía también.", "La sastra mayor iba a hacerse unos calcetines. No encontró el momento de parar.", "Las ovejas, cuando la ven, se abrazan."]},
	]},
	"apostador": {"nombre": "Ramiro, sin blanca", "ropa": "vecino_2", "tinte": Color(0.42, 0.56, 0.34), "saluda": "Me quedan los calcetines.", "charlas": [
		{"si": "pasa:cubilete", "dice": ["¡Míralos cómo vuelan! ¡No debo nada! ¡A nadie!", "Déjame disfrutarlo. Luego vuelven todos al armario, y yo a los calcetines."]},
		{"si": "cofre:cubilete", "dice": ["¿Había un cofre con el trile? ¿Y zapatos? ¿Del cuarenta y tres?", "Da igual. En calcetines se anda más callado."]},
		{"dice": ["Vine a por agua. De eso hace tres años.", "Esos zapatos de ahí son los míos. Mirarlos todavía es gratis.", "En ese armario duermen los pagarés de todos. El gordo es el mío.",
			"El dominó llega hasta sus puertas. Si alguien le diera un golpe a la ficha roja, arriba…"]},
	]},
	"crupier": {"nombre": "Hilario, crupier", "ropa": "crupier", "tinte": Color(0.10, 0.46, 0.30), "saluda": "¡Pasa, que reparto!", "charlas": [
		{"si": "pasa:cubilete", "dice": ["¿Has sido tú? Si preguntan, ha sido el viento.", "Tranquilo, que se levantan solas. Y los pagarés, lo mismo: vuelven a casa a dormir."]},
		{"si": "cofre:cubilete", "dice": ["¿Abriste el cofre del trile? Pues ya eres el único que se va de aquí con algo.", "Te guardo sitio en la mesa. Y unos zapatos, por si acaso."]},
		{"dice": ["Yo solo reparto. Aquí no gana nadie: se van cambiando los zapatos.", "¿Ves la ficha roja, junto a la boca del cubilete? Dale un golpe. Anda, que nadie mira.",
			"Caen las cincuenta y seis, una tras otra, hasta el muelle. ¡Y las deudas echan a volar!", "Al rato vuelven. Las deudas siempre vuelven."]},
	]},
	"damista": {"nombre": "Filomena, damista", "ropa": "vecina_3", "tinte": Color(0.46, 0.30, 0.66), "saluda": "¡Chist! Me toca a mí.", "charlas": [
		{"si": "pasa:cubilete", "dice": ["¿Has tirado el dominó? Me has despistado. Ya no sé si me tocaba a mí o a mí."]},
		{"si": "cofre:cubilete", "dice": ["Yo también me jugué un cofre. Contra mí. Lo perdí y me lo quedé.", "No le digas a la otra que voy ganando."]},
		{"dice": ["Juego contra mí misma. Voy perdiendo.", "Las rojas hacen trampas. Las blancas también, pero con más educación.", "¿Te sientas? Se juegan los zapatos. Yo ya tengo once, y todos del pie izquierdo."]},
	]},
	"trilera": {"nombre": "Adela, trilera", "ropa": "vecina_2", "tinte": Color(0.84, 0.24, 0.28), "saluda": "¿Dónde está la bolita?", "charlas": [
		{"si": "cofre:cubilete", "dice": ["¿Has vaciado el de atrás y no estaba la bolita? Entonces me la han robado.", "Dos veranos moviendo cubiletes para nada. Uno más y lo dejo."]},
		{"dice": ["¿Has visto una bolita? Roja. Así de grande. Llevo dos veranos buscándola.", "He mirado en este cubilete y en ese otro. En el de atrás no, que está lleno de cofre.", "Si la ves, avisa. Y no la pises, que es muy pequeña."]},
	]},
	"picador": {"nombre": "Fulgencio, picador", "ropa": "vecino_3", "tinte": Color(0.78, 0.42, 0.20), "saluda": "¡Cuidado con la cabeza!", "charlas": [
		{"si": "llave:luna_cobre", "dice": ["¿La rama la cortaste tú? Buen corte. Algo torcido, pero buen corte.", "Quédate a ver los faroles. Se encienden uno a uno hasta el borde de la luna."]},
		{"dice": ["Esta luna se cayó y se partió. Media se la tragó el mar. La otra media es esa.", "Vivimos de ella: el tejado, la cuchara y el orinal. Todo es luna.", "Sigue el camino. Dentro está la plaza del pozo y, al fondo, la veta viva."]},
	]},
	"minero": {"nombre": "Crispín, capitán de mina", "ropa": "minero", "tinte": Color(0.16, 0.50, 0.42), "saluda": "¡Agacha, que hay techo!", "charlas": [
		{"si": "llave:luna_cobre", "dice": ["Ya llevas tu rama. Ni se nota: esta luna echa brotes como una higuera.", "Te la clava en el casco Engracia, la herrera de Yunque, al sudoeste. Dile que vas de mi parte."]},
		{"dice": ["Capitán de mina, sí. Mando en el pozo. Y en el pozo no hay nadie.", "Abro las galerías con la cabeza. El médico dice que no. La galería dice que sí.", "¿Es para tu barco? Pues corta una rama, ahí al fondo. El cobre de luna no se quema."]},
	]},
	"cantinera": {"nombre": "Rosenda, cantinera", "ropa": "vecina_2", "tinte": Color(0.24, 0.52, 0.46), "saluda": "¡Hay sitio en el banco!", "charlas": [
		{"dice": ["Sopa de luna. Lleva de todo menos luna, que rompe los dientes.", "Los picadores comen a las doce, a las doce y cuarto y a las doce y media.", "Si has quedado dentro, es todo recto: la plaza del pozo. No tiene pérdida, es naranja."]},
	]},
	"cribadora": {"nombre": "Hermelinda, cribadora", "ropa": "vecina_3", "tinte": Color(0.26, 0.60, 0.66), "saluda": "¡Aparta, que salpico!", "charlas": [
		{"si": "cofre:luna_cobre", "dice": ["¿Dabas tú esos golpes, ahí detrás? Me lo figuraba.", "¿Y había algo bueno? No me lo digas. Sí, dímelo."]},
		{"dice": ["Aquí se lava el mineral. El agua sale turquesa. Las manos, también.", "El tren no para nunca. Quien lo puso en marcha se jubiló sin decir dónde está el freno.", "Detrás de la luna, en la loma, hay un casco cerrado como una almeja. Yo no digo nada."]},
	]},
	"mulero": {"nombre": "Eladio, mulero", "ropa": "vecino_2", "tinte": Color(0.80, 0.52, 0.20), "saluda": "¡So!", "charlas": [
		{"si": "llave:sirga", "dice": ["¡Las ocho a la vez y sin una mala palabra! A mi cuñado no le hacen caso ni dos.", "Rufina ha preguntado por ti. Bueno, ha movido una oreja. En ella es mucho."]},
		{"dice": ["Diez mulas: ocho trabajan y dos descansan. Los turnos los hacen ellas. Yo solo apunto.", "A Micaela no le hables de cuestas. A Pura, háblale de usted.", "Se cepillan mejor que la gente. No lo digo por nadie. Pero ahí hay un cepillo."]},
	]},
	"capitana": {"nombre": "Violante, capitana de los cables", "ropa": "capitana", "saluda": "¡Ja, ja! ¡Aparta, que pesa!", "charlas": [
		{"si": "llave:sirga", "dice": ["¡Ja, ja, ja! ¿Has visto cómo sube? ¡Y con la sopa puesta!", "De Tizón sube cualquiera que sepa sentarse y no mirar abajo. Lo demás lo ponen ellas.", "Esto ya no se para. Si oyes un crujido, es el cable. Si oyes dos, es el otro cable."]},
		{"dice": ["¡Paca! ¡Rufina! ¡Torcuata! ¿Quién falta? ¡Celedonia! ¡Ja, ja! Siempre Celedonia.", "¿Ves la palanca? Tira tú, que de tanto reírme no me queda brazo.", "De Tizón sube cualquiera que sepa sentarse y no mirar abajo. ¿Tú sabes sentarte?"]},
	]},
	"siguiente": {"nombre": "Hortensia, la siguiente", "ropa": "vecina_1", "tinte": Color(0.58, 0.34, 0.56), "saluda": "¡Eh, que yo iba antes!", "charlas": [
		{"si": "cofre:sirga", "dice": ["¿El cajón de «No es nada»? ¡Ese era el 4181! Entonces ya voy yo.", "No, no. Que hay que coger número otra vez. Será posible."]},
		{"si": "llave:sirga", "dice": ["¿Ya andan los cables? Pues ahora hace falta el papel que diga que andan.", "Ese se pide en la otra ventanilla. No hay otra ventanilla. Por eso tardan."]},
		{"dice": ["Tengo el 4182. Van por el 7. Con suerte, hoy llegan al 8.", "Estoy aquí desde el martes. No me han dicho cuál.", "Detrás de los bultos hay un cajón que pone «No es nada». Y eso solo se pone si es algo."]},
	]},
	"engrasadora": {"nombre": "Casta, engrasadora", "ropa": "vecina_2", "tinte": Color(0.32, 0.44, 0.40), "saluda": "¡No te apoyes ahí!", "charlas": [
		{"si": "llave:sirga", "dice": ["¿Oyes eso? No se oye nada. Pues eso soy yo.", "Seis poleas y ni un chirrido. Aquí ya solo chirría el mulero."]},
		{"dice": ["Si algo chirría, grasa. Si no chirría, más grasa, por si acaso.", "¿Eso rojo de ahí detrás? El otro mar, que está hirviendo. Hoy menos que ayer.", "No te apoyes ahí. Ni ahí. Tú, en general, no te apoyes."]},
	]},
	"guardesa": {"nombre": "Práxedes, guardesa", "ropa": "vecina_3", "tinte": Color(0.34, 0.44, 0.58), "saluda": "¿Vas o vuelves?", "charlas": [
		{"si": "llave:vispera", "dice": ["Buen sitio has escogido. Desde ahí se ve volver a la gente.", "La carta te la guardo yo. Si vuelves, la lees tú. Da mucha vergüenza, ya verás."]},
		{"dice": ["Cada remo es de uno que bajó. Los que vuelven se lo llevan. Quedan muchos, sí.", "Eso rojo del fondo es Tizón. Arde siempre. El día que no arda, preocúpate.", "Clava el tuyo junto al banco y átale un trapo, que si no luego no hay quien lo encuentre."]},
	]},
	"cocinera": {"nombre": "Benita, cocinera", "ropa": "vecina_2", "tinte": Color(0.80, 0.30, 0.24), "saluda": "¡Límpiate los pies!", "charlas": [
		{"si": "llave:fuerte_aldaba", "dice": ["¿Has sido tú, lo de los golpes? Se me han caído dos pucheros. Y un cabo, de la litera.", "Ya que está abierto, a ver si baja alguien a devolverme las cucharas."]},
		{"dice": ["Desde que hago lentejas no nos ataca nadie. No sé si es por eso.", "El capitán se toma la sopa fría. Dice que la caliente le empaña el tablero.", "La cesta sube con pan y baja con calcetines. Un día se van a confundir."]},
	]},
	"capitan": {"nombre": "Eleuterio, capitán", "ropa": "alcaide", "saluda": "Un momento. Estoy pensando.", "charlas": [
		{"si": "llave:fuerte_aldaba", "dice": ["Tres golpes y sin prisa. Da gusto. El último aporreó como si hubiera fuego.", "Si allá abajo ves a alguien delante de un tablero, dile que le toca. Desde hace tres años."]},
		{"dice": ["Tres años jugando por carta con uno del otro mar. No contesta. O el correo va muy lento…", "Tú que vienes de fuera: ¿moverías el alfil? Sin prisa. Yo lo estoy pensando desde marzo.", "¿La puerta? Se llama tres veces, despacito. A la cuarta se enfadan y echan el cerrojo."]},
	]},
	"centinela": {"nombre": "Ambrosio, centinela", "ropa": "vecino_1", "tinte": Color(0.72, 0.25, 0.22), "saluda": "¿Quién va? ¡Ay, qué ilusión!", "charlas": [
		{"si": "llave:fuerte_aldaba", "dice": ["¡La han abierto! Once años diciendo que esa puerta no se abre. Y ahora, ¿qué digo yo?", "El Tragadero queda al sur. No tiene pérdida: es donde se acaba el mar."]},
		{"dice": ["Dame el alto tú a mí, anda. Yo ya me lo sé y no viene nadie a quien decírselo.", "Los piratas han venido a ver quién se atreve a llamar. Llevan un mes mirándose.", "Al portón, por el camino. Los muros se rompen con nada. Yo no he visto nada."]},
	]},
	"artillera": {"nombre": "Brígida, artillera", "ropa": "vecina_3", "tinte": Color(0.28, 0.44, 0.48), "saluda": "¡Baja la voz, que anidan!", "charlas": [
		{"si": "cofre:fuerte_aldaba", "dice": ["¿Detrás de la poterna? ¡Si la dejé yo abierta para que corriera el aire!", "Bueno. Por lo menos ya sabemos que alguien mira detrás de las puertas."]},
		{"dice": ["Siete cañones, y en tres hay nidos. Hasta que no vuelen, aquí no dispara nadie.", "Con las balas jugamos a los bolos. Pesan, pero no se las lleva el viento.", "Hay una poterna en la punta de poniente que no cierra bien. Y con esto no digo nada."]},
	]},
	"aprendiza": {"nombre": "Remedios, aprendiza", "ropa": "vecina_1", "tinte": Color(0.90, 0.45, 0.14), "saluda": "¡Quieto, que está caliente!", "charlas": [
		{"si": "llave:yunque", "dice": ["¡Qué bien te ha quedado el barco! Las planchas de popa las clavé yo. Casi todas.", "La maestra dice que ya puedo coger el martillo bueno. Los martes."]},
		{"si": "llave:luna_cobre", "dice": ["¡Traes cobre de luna! Llévalo al dique, que la maestra ya ha sacado los clavos.", "Es todo recto y, pasado el patio de la fragua, a la derecha."]},
		{"dice": ["Cada poco se abren las compuertas y el metal llena los moldes. No metas el pie. Yo lo metí.", "La maestra está en el patio de la fragua, dándole al yunque. Pregúntale por tu barco."]},
	]},
	"herrera": {"nombre": "Engracia, herrera", "ropa": "herrera", "tinte": Color(0.38, 0.46, 0.58), "saluda": "¡Ojo con las chispas!", "charlas": [
		{"si": "llave:yunque", "dice": ["¿Aguanta el forro? Claro que aguanta. Lo he puesto yo.", "Si oyes que algo chisporrotea, es el agua de Tizón, que se queja. Tú, ni caso."]},
		{"si": "llave:luna_cobre", "dice": ["Eso es cobre de luna. Huele a tormenta, ¿a que sí?", "Vete al dique, al este del patio. Un rato de martillo y tu barco no se quema."]},
		{"dice": ["Aquí se cuela hierro desde siempre. El martillo grande lo colgó mi abuela.", "¿Vas a bajar por El Tragadero? El agua de Tizón quema la madera. Hay que forrar el casco.", "Con cobre de luna, que ese no arde. Lo cortan en Luna Cobre, al nordeste. Tráelo y te lo clavo."]},
	]},
	"quincallera": {"nombre": "Obdulia, quincallera", "ropa": "vecina_3", "tinte": Color(0.72, 0.42, 0.20), "saluda": "¡Campanas, cazos, faroles!", "charlas": [
		{"dice": ["Todo lo que ves en el mostrador era un clavo la semana pasada.", "Esa campana suena a cazo y ese cazo suena a campana. Por eso van rebajados.", "¿Lo del barco? Eso, con Engracia. Yo solo vendo lo que no flota."]},
	]},
	"carbonero": {"nombre": "Saturio, carbonero", "ropa": "vecino_1", "tinte": Color(0.34, 0.33, 0.42), "saluda": "¡No te arrimes, que tizno!", "charlas": [
		{"si": "cofre:yunque", "dice": ["¿Así que había algo en el ramal? Doce años pasando por delante. Doce.", "Bueno. Yo ya tengo mi carbón."]},
		{"dice": ["De la mina al patio, del patio al horno y del horno a mi camisa. Así viaja el carbón.", "Ese golpe de cada poco es el martillo de la fragua. Al segundo día ni lo oyes.", "En la mina hay un ramal que no lleva a nada. Eso dicen los que no han mirado bien."]},
	]},
	"pregonera": {"nombre": "Rosaura, pregonera", "ropa": "pregonera", "saluda": "¡Pasen y vean!", "charlas": [
		{"dice": ["¡Pasen, pasen! Que ya lo han visto todo, pero aquí se está muy bien.", "Grito de sol a sol. Si un día me callo, llama a un médico.", "Los piratas vienen a la tómbola. Mientras no les pises, son muy buena clientela."]},
	]},
	"cabo": {"nombre": "Ceferino, capataz", "ropa": "cabo", "saluda": "¡Ojo con la zanja!", "charlas": [
		{"dice": ["Vine a vigilar la zanja y acabé cavándola. Aquí se asciende así.", "Ella dice que es una luna. Yo digo que es un huevo. Ya veremos quién se ríe.", "La carta esa está ahí, en la piedra. Mirar es gratis. Limpiarse los pies, también."]},
	]},
	"encuadernadora": {"nombre": "Leocadia, encuadernadora", "ropa": "encuadernadora", "saluda": "¡No dobles las esquinas!", "charlas": [
		{"dice": ["¿Cartas? Creía que eran capítulos. Llevo cosidos once tomos de correo ajeno.", "Esto sí es un mapa: el Mar de Cobre, entero. Quédatelo, que no cabe en ningún libro.", "Míralo en tu carta de navegar. Y ve por la sombra, que se arruga."]},
	]},
	"encargado": {"nombre": "Saturnino, encargado", "ropa": "contrabandista", "saluda": "¡Que hay brea caliente!", "charlas": [
		{"dice": ["Aquí se trabaja o se mira. Yo miro, que también cansa.", "Ese barco lleva once años a medias. Le falta la mitad que flota.", "Si ves a alguien parado, no está parado. Está pensando."]},
	]},
	"comandante": {"nombre": "Olvido, comandante", "ropa": "comandante", "saluda": "¡Firmes! Perdón. La costumbre.", "charlas": [
		{"si": "llave:fuerte_cerrojo", "dice": ["¿Has bajado mi cadena? Treinta años oyéndola chirriar. Qué alivio.", "Ahora pasarán barcos. Habrá que poner un café."]},
		{"dice": ["Treinta años mandando aquí y nunca nos atacó nadie. ¿Sabes lo que aburre eso?", "Luego vinieron los piratas. Al menos saben jugar a las cartas.", "¿La cadena? El cabrestante está ahí. Yo miro para otro lado, que se me da muy bien."]},
	]},
	"sastra": {"nombre": "Casimira, sastra mayor", "ropa": "sastra", "saluda": "¡Quieto, que te mido!", "charlas": [
		{"dice": ["Un hombro más alto que otro. No te apures: eso lo arregla una hombrera.", "El ovillo empezó siendo un jersey. Luego creció el niño.", "Y no tires de ningún hilo suelto. La última vez perdimos media calle."]},
	]},
}

## Lo que dice la gente sin nombre en el reparto (Paisano), una cosa cada vez: en cualquier isla, y solo en esa
const DE_PASO := [
	"¿Has visto una cabra? Da igual. Ya volverá.", "Hoy hay menos viento que ayer y más que mañana.", "Los piratas, a lo suyo. Yo, a lo mío. Y así todos.", "Decían que el mar era azul. Pues hoy está verde.",
	"Se me ha perdido un botón. Si lo pisas, es mío.", "¡Qué pelos! Lo digo con cariño.", "Llevo media hora andando y he vuelto al mismo sitio.", "Dicen que hay una puerta en el mar. Yo ni las de casa cierro.",
	"Si vas a pegarte con alguien, aparta primero mi cesta.", "Los de ese corro hablan mucho y trabajan poco. Como nosotros.", "Mi cuñado tiene un barco. Bueno, medio.", "No corras, que se te cae la suela.",
	"Esta mañana he estornudado y me han contestado tres.", "¿Vienes del muelle? ¿Ha llegado ya el de las naranjas?", "Al que va de dorado, ni mirarlo. Ese sí que sabe.", "Se comen mis higos y encima dan las gracias. ¿Qué piratas son esos?",
	"Ayer casi me toca la lotería. Fallé todos los números.", "Huele a lluvia. O a mi primo.", "Un cofre es como un melón: hasta que no lo abres…", "De joven yo también saltaba tejados. Ahora salto charcos.",
	"Estoy esperando a que se me ocurra algo.", "Si le das a uno de una cuadrilla, te vienen todos. Avisado quedas.", "Salí a por pan y vuelvo con tres noticias.", "La sopa, siempre con cuchara. De nada.",
	"Tú no eres de aquí. Se te nota en que preguntas.", "Me han dicho que descanse. Estoy buscando dónde.", "¿Eso de la ceja te lo has hecho tú?", "¡Bonito pañuelo! Mi abuela tenía uno igual. De mantel.",
	"He contado las gaviotas. Sobra una.", "El que se cae al agua, friega. Es la norma.", "No es que vaya despacio. Es que disfruto.", "Anoche soñé que trabajaba. Me he levantado cansadísimo.",
	"Cuando acabes de pegarte, ¿me ayudas con un mueble?", "Mi vecino ronca en do mayor. Se afina con él la banda.", "Si te tumban, no pasa nada: te despiertas en el muelle. A mí me lo han contado.", "Hay quien viene a la isla a descansar. No sé de qué.",
]
const DE_ALLI := {
	"albada": ["En la plaza se está bien hasta que alguien rompe algo.", "¿Vas a romper esas cajas? Son del ayuntamiento, así que adelante.", "Albada es la primera que se despierta. Yo, el último de Albada."],
	"socaire": ["El Casco es un barco del revés. Por eso la sopa sabe a quilla.", "Aquí se descansa. Hasta los piratas se descalzan al entrar.", "¿Has mirado el tablón? Hay un papel que lleva ahí más que yo."],
	"migas": ["A las seis sube la marea y me quedo sin jardín.", "El mío es el islote que tiene sombra. La traigo yo.", "De noche se mueven los islotes. O me muevo yo, no sé."],
	"cascabel": ["¡He ganado un pez en la tómbola! Ahora tengo que darle de cenar.", "La noria no para. Mi hermano lleva arriba desde el lunes.", "Algodón de azúcar no queda. Queda algodón."],
	"faro_tuerto": ["O el faro está torcido, o lo estamos todos los demás.", "Noventa y dos escalones. Los conté bajando. Rodando.", "Con el faro apagado se ven más estrellas. Y más chichones."],
	"luna_nacar": ["Cavan de noche para que la luna no se entere.", "Me pagan por apartar tierra. No me han dicho adónde.", "Le pedí un deseo a la luna. Luego se cayó. Me siento responsable."],
	"cuartilla": ["He recibido una carta mía. Me contesté regular.", "Aquí todo es de papel. Con la lluvia lo pasamos fatal.", "No soples fuerte, que eso de ahí es mi casa."],
	"quilla_vieja": ["Once años a medias lleva ese barco. Once.", "Si hueles a brea, eres de aquí. Si no, acércate un poco.", "Aquí el que no clava, sujeta el clavo. Yo prefiero clavar."],
	"fuerte_cerrojo": ["La comandante les pasa revista a las gaviotas. Van mejorando.", "Fuerte, fuerte… La puerta la abre un gato.", "¿Sabes jugar a las cartas? Pues no juegues con ella."],
	"candil": ["Aquí no se hace de noche. Compramos las cortinas gordas.", "¿De Nácar? ¡Anda! ¿Y cómo está la cadena?", "Si te pierdes, ve hacia la luz. Aquí es buena idea."],
	"ovillo": ["No tires de ese hilo. Es la casa de mi tía.", "Las ovejas van sin abrigo. Ironías.", "Todo el mundo va conjuntado. Es la ley."],
	"cubilete": ["Vine con zapatos. Eso es todo lo que recuerdo.", "En el dado blanco vive mi suegra. Por el punto de en medio se la oye.", "Le debo tres al que me debe cuatro. Vamos ganando."],
	"yunque": ["Aquí se cuecen hasta las ideas. Las mías salen duras.", "El martillo grande da la hora. Cada cuatro segundos, eso sí.", "Se me cayó un anillo en la colada. Ahora es parte de un ancla."],
	"luna_cobre": ["Esta luna ya no sale. Con lo que costó sentarla.", "Aquí todo suena a cazo. Hasta el silencio.", "Los faroles se encienden solos. Será la costumbre."],
	"sirga": ["Aquí todo cuelga de algo. Yo, de la nómina.", "No te pongas debajo de nada. Y si te pones, no silbes.", "Las mulas cobran más que yo. Y tienen razón."],
	"fuerte_aldaba": ["Once años sin que nos ataque nadie. Ya ni nos peinamos.", "El correo sale los martes que hay barco. Barco no hay.", "¿Vas a llamar? Espera, que aparto la sopa del fuego."],
}
const NOMBRES := [      ## ellos y ellas
	["Abel", "Basilio", "Damián", "Eusebio", "Fabián", "Gonzalo", "Hilario", "Isidro", "Justo", "Leandro", "Macario", "Néstor", "Onofre", "Pascual", "Rómulo", "Severino", "Teófilo", "Valentín"],
	["Adela", "Balbina", "Celia", "Delfina", "Elvira", "Flora", "Gloria", "Herminia", "Irene", "Josefa", "Lucía", "Manuela", "Norberta", "Paulina", "Rosario", "Soledad", "Teresa", "Virtudes"],
]
const OFICIOS := [["panadero", "panadera"], ["redero", "redera"], ["carpintero", "carpintera"], ["alfarero", "alfarera"], ["frutero", "frutera"], ["tejedor", "tejedora"], ["zapatero", "zapatera"], ["calderero", "calderera"], ["hortelano", "hortelana"], ["cestero", "cestera"], ["de paso", "de paso"], ["jubilado", "jubilada"], ["relojero", "relojera"], ["músico", "música"]]


## Primero, lo de esa isla; lo demas, revuelto
static func de_paso(isla: String) -> Array:
	var l := DE_PASO.duplicate()
	l.shuffle()
	return DE_ALLI.get(isla, []) + l



## Lo que toca contar: cual de sus charlas, por su sitio en la lista. Se guarda contando desde el final, para que anadir una charla nueva no cambie las viejas
static func toca(quien: String, p: Progreso) -> int:
	var l: Array = QUIENES[quien]["charlas"]
	for i in l.size():
		if viene_a_cuento(l[i].get("si", ""), p):
			return i
	return l.size() - 1


static func frases(quien: String, cual: int) -> Array:
	return QUIENES[quien]["charlas"][cual]["dice"]


## Su numero para la partida
static func numero(quien: String, cual: int) -> int:
	return (QUIENES[quien]["charlas"] as Array).size() - cual


static func viene_a_cuento(si: String, p: Progreso) -> bool:
	for parte: String in si.split(" y ", false):
		var no := parte.begins_with("no ")
		var x := parte.trim_prefix("no ").split(":")
		if _cumple(x[0], x[1], p) == no:
			return false
	return true


static func _cumple(que: String, cual: String, p: Progreso) -> bool:
	match que:
		"llave":
			return p.llaves.has(cual)
		"dueno":
			return p.duenos.has(cual)
		"faro":
			return p.faros.has(cual)
		"cofre":
			return p.cofres.has(cual)
		"nivel":
			return p.talentos.nivel >= int(cual)
		"pasa":
			return pasa.has(cual)
	push_error("Charlas: no se que es «%s»" % que)
	return false
