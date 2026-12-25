class_name Charlas
extends RefCounted
## Quienes son los vecinos y lo que cuentan. Cada uno tiene varias charlas, por orden: se dice la primera que venga a cuento (`si`), asi que lo ultimo es lo que se dice
## al principio de todo. Entre todos llevan de la mano hasta el segundo mar: la carta de mareas, la quilla y la cadena.
## `si`: condiciones unidas con « y »; cada una, `llave:`, `dueno:`, `faro:` o `cofre:` y la isla, o `nivel:` y el numero; con `no ` delante, al reves.

const LARGO := 96              ## letras que caben en un bocadillo, como mucho

const QUIENES := {
	"barquero": {"nombre": "Tobías, barquero", "ropa": "vecino_3", "tinte": Color(0.27, 0.45, 0.50), "saluda": "¡Eh, el de los pelos!", "charlas": [
		{"si": "llave:fuerte_cerrojo", "dice": ["Dicen que han bajado la cadena. Y que has sido tú.", "Cuarenta años remando y nunca he pasado de La Bisagra. Cuéntame cómo es."]},
		{"si": "nivel:5", "dice": ["Te has puesto fuerte. Aquí ya solo vas a aburrirte.", "Cascabel, al este: una feria que no cierra. La que manda lleva fruta, como tú."]},
		{"dice": ["¿Buscas barco? Ese es tuyo: su dueño lo dejó sin pagar.", "Socaire queda al noroeste, a un paso. Cama, sopa y un tablón con trabajo.", "Toca «Embarcar» y elige isla en la carta. El barco ya sabe ir solo."]},
	]},
	"posadera": {"nombre": "Casilda, posadera", "ropa": "vecina_2", "tinte": Color(0.86, 0.36, 0.22), "saluda": "¡Pasa, que se enfría!", "charlas": [
		{"si": "dueno:cascabel", "dice": ["¿Que has tumbado a la pregonera? ¡Me debe tres cenas!", "Hoy invita la casa. Mañana, no."]},
		{"dice": ["Esto es el Casco. Se volcó hace treinta años y no hay mejor tejado en todo el mar.", "En el tablón hay trabajo. Se cobra solo: no hace falta que vuelvas a decírmelo.", "Y si te tumban por ahí, despertarás en el muelle. Siempre hay quien recoja a un náufrago."]},
	]},
	"pescador": {"nombre": "Nicanor, pescador", "ropa": "vecino_3", "tinte": Color(0.90, 0.72, 0.28), "saluda": "Hoy no pican.", "charlas": [
		{"si": "llave:fuerte_cerrojo", "dice": ["He oído caer la cadena desde aquí. ¡Treinta años sin ver ese paso abierto!", "Al otro lado, Candil. No se apaga nunca. Di que vas de mi parte: me deben un farol."]},
		{"si": "llave:quilla_vieja", "dice": ["Con quilla ya no te devuelve el agua. Pero la cadena sigue echada.", "La cierran desde Fuerte Cerrojo, al sudeste del astillero. Manda la comandante.", "Llega fuerte: allí todos rondan el nivel veinte."]},
		{"si": "llave:luna_nacar", "dice": ["¡La carta de mareas! Entonces es verdad: se puede cruzar.", "Ahora, una quilla. Las ponen en Quilla Vieja, al norte de Luna Nácar."]},
		{"si": "nivel:8", "dice": ["Al este, donde el agua hace dos ríos, está La Bisagra. Y detrás, otro mar.", "Para cruzar: la carta de mareas, una quilla y que alguien baje la cadena.", "La carta la guardan en Luna Nácar. Es la cúpula blanca: se ve de todas partes."]},
		{"dice": ["¿Ves el faro del norte? Está apagado. Con él encendido se ve lo que esconde cada isla.", "Y al sudeste de Albada, Las Migas: seis bancos de arena y un cofre."]},
	]},
	"mariscador": {"nombre": "Eliseo, mariscador", "ropa": "vecino_2", "tinte": Color(0.55, 0.62, 0.30), "saluda": "¡Cuidado con las tablas!", "charlas": [
		{"si": "cofre:migas", "dice": ["Así que lo abriste tú. Yo lo usaba de mesa.", "Al nordeste está Cascabel. Lleva algo para los oídos."]},
		{"dice": ["Seis islotes y ni una sombra. Pero hay un cofre, y pesa.", "Por las tablas se llega a todos. A todos.", "Los marines van de dos en dos. Si los juntas, un solo golpe les da a los dos."]},
	]},
	"globera": {"nombre": "Berta, globera", "ropa": "vecina_1", "tinte": Color(0.93, 0.42, 0.56), "saluda": "¡Globos! ¡Socorro! ¡Globos!", "charlas": [
		{"si": "dueno:cascabel", "dice": ["¡Has cerrado la feria! He dormido once horas seguidas.", "Si sigues al norte está Luna Nácar. Allí cavan de noche y no dicen qué buscan."]},
		{"dice": ["La feria no cierra porque ella no deja. Llevo despierta desde el martes.", "Cuando la pregonera grite, mira el color del bocadillo: siempre es verdad.", "La palabra… depende de lo que le duela."]},
	]},
	"farera": {"nombre": "Eulalia, farera", "ropa": "vecina_3", "tinte": Color(0.92, 0.70, 0.20), "saluda": "¡Sin luz estamos!", "charlas": [
		{"si": "faro:faro_tuerto", "dice": ["¡Qué gusto de luz! Abre tu carta: ahora dice dónde hay cofres y quién manda.", "El faro sigue torcido. Eso es de nacimiento."]},
		{"dice": ["Los marines me apagaron el faro y me echaron escaleras abajo. Son noventa y dos.", "Sube tú, que tienes piernas. Se enciende al pie de la torre.", "Con luz, la carta dice lo que esconde cada isla."]},
	]},
	"arqueologa": {"nombre": "Domitila, arqueóloga", "ropa": "vecina_3", "tinte": Color(0.62, 0.56, 0.78), "saluda": "¡No pises las flores!", "charlas": [
		{"si": "llave:luna_nacar", "dice": ["Ya tienes la carta. Te falta una quilla: solo las hacen en Quilla Vieja, al norte.", "Cuartilla pilla de camino, al este. Pregunta por mis cartas: no me llega ni una."]},
		{"si": "dueno:luna_nacar", "dice": ["¡Lo he oído desde aquí! La carta de mareas está al fondo de la sala, en la piedra.", "Léela con cuidado. Tiene cuatro mil años y ninguna copia."]},
		{"dice": ["Esa excavación era mía. Llegó un cabo con tres fusiles y ahora la luna es suya.", "Dentro está la carta de mareas. Sin ella nadie cruza La Bisagra.", "Cuando dé una orden, atúrdelo. A media frase no manda nada."]},
	]},
	"cartero": {"nombre": "Fermín, cartero", "ropa": "vecino_1", "tinte": Color(0.25, 0.42, 0.66), "saluda": "¿Alguna carta?", "charlas": [
		{"si": "dueno:cuartilla", "dice": ["Cuatro sacas he llenado. Hay una de amor de hace nueve años. ¿La entrego?", "Mira tu carta de navegar: el mapa del Mar de Cobre estaba entre los papeles."]},
		{"dice": ["Traigo cartas a esta isla y no sale ninguna. La encuadernadora se las queda todas.", "Se mete en una caja y la baraja con otras iguales. No pierdas de vista la suya.", "Entre lo robado hay un mapa del segundo mar. Entero."]},
	]},
	"maestra": {"nombre": "Jacinta, maestra de ribera", "ropa": "vecina_2", "tinte": Color(0.45, 0.30, 0.18), "saluda": "¡Ojo con la brea!", "charlas": [
		{"si": "llave:quilla_vieja", "dice": ["Esa quilla aguanta lo que le echen. Tú, ya veremos.", "Queda la cadena, en Fuerte Cerrojo, al sudeste. La comandante no se cansa: se aburre."]},
		{"si": "dueno:quilla_vieja", "dice": ["¡Por fin! El hueco está junto al taller. Son dos martillazos, no te vayas lejos."]},
		{"dice": ["Hago barcos. O los hacía, hasta que el encargado se quedó con la grada.", "El tuyo tiene buen casco y nada debajo. Sin quilla, la corriente te lleva donde quiere.", "Quítame a ese hombre de encima y te la pongo yo misma."]},
	]},
	"desertor": {"nombre": "Blas, desertor", "ropa": "vecino_1", "tinte": Color(0.50, 0.50, 0.46), "saluda": "Chist. Aquí.", "charlas": [
		{"si": "llave:fuerte_cerrojo", "dice": ["La cadena está en el fondo y yo, de vacaciones.", "Cruza cuando quieras. El primer pueblo del otro lado es Candil."]},
		{"si": "dueno:fuerte_cerrojo", "dice": ["¿La has tumbado? ¿A ella?", "El cabrestante está en la torre. Suéltalo y la cadena baja sola."]},
		{"dice": ["Yo era de los suyos. Me fui cuando me mandó limpiar la cadena, eslabón a eslabón.", "De frente es de bronce. Espera a que ataque ella, o búscale la espalda.", "Y cuando abra los brazos, detrás de un pilar. De uno que siga en pie."]},
	]},
	"tendero": {"nombre": "Gervasio, tendero", "ropa": "vecino_2", "tinte": Color(0.58, 0.46, 0.74), "saluda": "Zzz… cerrado… zzz…", "charlas": [
		{"si": "dueno:modorra", "dice": ["¿Ya es de día? ¿De qué año?", "Me quedé frito a media venta. La clienta tampoco se ha ido: está ahí detrás.", "Al noroeste, en Luna Nácar, un cabo se ha quedado con una excavación. Tú, que estás despierto…"]},
		{"dice": ["Zzz… a dos reales la docena… zzz…", "…el farol… si no me muevo, no me ve… zzz…", "…y cuando no ve a nadie, bosteza… entonces… zzz…"]},
	]},
	"farolera": {"nombre": "Amparo, farolera", "ropa": "vecina_1", "tinte": Color(0.90, 0.48, 0.16), "saluda": "¡De Nácar, seguro!", "charlas": [
		{"dice": ["Venís todos igual: limpios y sin saber dónde os metéis.", "Aquí las islas empiezan donde acaban las vuestras. Coge encargos y no corras.", "El candil no se apaga. Si un día lo ves apagado, date la vuelta."]},
	]},
	"pastora": {"nombre": "Quiteria, pastora", "ropa": "vecina_3", "tinte": Color(0.72, 0.20, 0.22), "saluda": "¡Ojo con las ovejas!", "charlas": [
		{"si": "dueno:ovillo", "dice": ["¡Le cortaste el hilo con sus propias tijeras! Años llevaba yo queriendo verlo.", "La lana vuelve a ser nuestra. Te debemos un jersey. De los que no pican."]},
		{"dice": ["Toda la lana de la isla acaba en ese ovillo. La mía también.", "Manda la sastra mayor. Te cose a un hilo y lo va recogiendo, despacito.", "¿Soltarse? Clava las tijeras al lado para que no te acerques. Pues son tijeras: cortan."]},
	]},
	"apostador": {"nombre": "Ramiro, sin blanca", "ropa": "vecino_2", "tinte": Color(0.42, 0.56, 0.34), "saluda": "Me quedan los calcetines.", "charlas": [
		{"si": "dueno:cubilete", "dice": ["¡Un uno! ¡Le sacaste un uno! He recuperado los zapatos.", "La gorra no. La gorra la perdí a las damas."]},
		{"dice": ["Vine a cambiar un billete. De eso hace tres años.", "El crupier echa un dado como un armario. Si lo dejas caer solo, sale seis. Siempre.", "Yo le di sin querer y salió un uno. Pagó él. ¡Se quedó sin blanca un buen rato!", "Y si echa uno rojo, ni te acerques: está cargado. De pólvora."]},
	]},
	"picador": {"nombre": "Fulgencio, picador", "ropa": "vecino_3", "tinte": Color(0.78, 0.42, 0.20), "saluda": "¡Cuidado con la cabeza!", "charlas": [
		{"si": "dueno:luna_cobre", "dice": ["¿Que se estampó él solito? Cuéntamelo otra vez, anda.", "Coge el cobre que quieras. Por una vez, que lo ponga la casa."]},
		{"dice": ["Aquí todos picamos con el pico. El capitán, con la cabeza.", "Cuando grita que le abran paso, embiste. Y no mira por dónde va.", "Ponte donde le quede una columna verde en el camino. Se la come. Siempre.", "Luego ve las estrellas un buen rato. Tú, a lo tuyo."]},
	]},
	"mulero": {"nombre": "Eladio, mulero", "ropa": "vecino_2", "tinte": Color(0.80, 0.52, 0.20), "saluda": "¡So!", "charlas": [
		{"si": "dueno:sirga", "dice": ["¿Le cayó el piano? Ese piano ha hundido más barcos que las rocas.", "Las mulas están contentas. A una le has dado las gracias, ¿verdad? Bien hecho."]},
		{"dice": ["Lo que cuelga, cuelga de la capitana. Y si le caes mal, te lo suelta encima.", "La carga te sigue a ti, no a ella. Así que arrímate, espera a que se pare y, ¡hala!, a un lado.", "Las mulas ya se lo saben. No hay mula tonta debajo de un cable."]},
	]},
	"guardesa": {"nombre": "Práxedes, guardesa", "ropa": "vecina_3", "tinte": Color(0.34, 0.44, 0.58), "saluda": "¿Vas o vuelves?", "charlas": [
		{"si": "llave:vispera", "dice": ["Buen sitio has escogido. Desde ahí se ve volver a la gente.", "La carta te la guardo yo. Si vuelves, la lees tú. Da mucha vergüenza, ya verás."]},
		{"dice": ["Cada remo es de uno que bajó. Los que vuelven se lo llevan. Quedan muchos, sí.", "Eso rojo del fondo es Tizón. Arde siempre. El día que no arda, preocúpate.", "Clava el tuyo junto al banco y átale un trapo, que si no luego no hay quien lo encuentre."]},
	]},
	"cocinera": {"nombre": "Benita, cocinera", "ropa": "vecina_2", "tinte": Color(0.80, 0.30, 0.24), "saluda": "¡Límpiate los pies!", "charlas": [
		{"si": "dueno:fuerte_aldaba", "dice": ["¿Lo esperaste en la torre? ¡Si eso se lo hago yo con la sopa!", "Ya ha pedido la revancha. Por carta. Tienes para tres años."]},
		{"dice": ["El capitán no pelea: juega al ajedrez. Y si va perdiendo, se cambia de sitio con una torre.", "Se enciende una y, ¡zas!, él sale allí y la torre te cae a ti encima.", "Yo, para que se tome la sopa, lo espero en la que se enciende. Sale mareadísimo."]},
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
}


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
	push_error("Charlas: no se que es «%s»" % que)
	return false
