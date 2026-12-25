class_name Islas
## Las islas a las que se puede ir y por donde se entra en cada una. El mundo entero (nombres, sitios, niveles y contornos de las 57) sale de mundo/mundo.json;
## una isla esta hecha cuando tiene aqui su ficha y sus mallas (IslaDatos).
## muelle: donde se embarca y se desembarca, en metros de la isla; mira: hacia donde queda el mar, en radianes, como Jugador.rumbo.
## bote y proa: donde espera el bote y hacia donde apunta; si no se dicen, junto al muelle y a lo largo (Amarre).
## tablon: donde esta el de los encargos, si es una base, y tablon_ante, donde se pone uno para leerlo (Tablon). cofre: donde esta, si tiene (Cofre).
## piratas: los que hay en cada visita, y juntos, los que van como mucho en una cuadrilla (Poblacion); nivel: entre cuales. Vector2i.ZERO, algo por debajo de quien juega (Pirata)

## gente: los vecinos con quien se habla (Gente): quien (Charlas.QUIENES), donde y mira; pose, si no esta de pie sin mas; ronda, los sitios por los que pasea, en redondo.
## paisanos: cuantos andan por ella ademas, si no son los que salen de lo grande que es. arma: la que llevan todos los piratas ("sable" o "fusil"); sin ella, se sortea.
## pista: la plaza, con trece metros libres alrededor. faro: donde se pone uno para encenderlo; linterna: la luz, con su altura (Faro).
## No hay jefes: quien mandaba en cada una es ahora un vecino mas (guiones/duenos/ se conserva, pero no se usa).

const PRIMERA := "albada"
const HECHAS := {
	"albada": {"nombre": "Albada", "muelle": Vector3(-64.6, 0.0, -7.4), "mira": -PI * 0.5, "bote": Vector3(-71.7, 0.0, -7.6), "piratas": 10, "juntos": 3, "nivel": Vector2i.ZERO,
		"gente": [{"quien": "barquero", "donde": Vector3(-59.3, 0.0, -2.1), "mira": 1.96}]},
	"socaire": {"nombre": "Socaire", "muelle": Vector3(7.0, 0.0, -23.4), "mira": 0.0, "piratas": 3, "juntos": 2, "nivel": Vector2i(1, 3), "tablon": Vector3(10.6, 0.0, -49.6), "tablon_ante": Vector3(8.4, 0.0, -47.0),
		"gente": [{"quien": "pescador", "donde": Vector3(-0.5, 0.0, -23.4), "mira": -0.79}, {"quien": "posadera", "donde": Vector3(-1.8, 0.0, -56.2), "mira": 0.1}]},
	"migas": {"nombre": "Las Migas", "muelle": Vector3(-70.0, 0.0, -77.6), "mira": PI, "piratas": 7, "juntos": 2, "nivel": Vector2i(2, 3), "cofre": Vector3(24.2, 0.0, 59.2),
		"gente": [{"quien": "mariscador", "donde": Vector3(-70.0, 0.0, -70.1), "mira": -1.57}]},
	"cascabel": {"nombre": "Cascabel", "muelle": Vector3(7.5, 0.0, 36.5), "mira": 0.16, "bote": Vector3(7.5, 0.0, 40.4), "proa": PI * 0.5, "piratas": 9, "juntos": 3, "nivel": Vector2i(5, 7),
		"pista": Vector3(39.0, 0.0, -21.0), "cofre": Vector3(-38.3, 0.0, 35.9), "cofre_mira": -0.39,
		"gente": [{"quien": "pregonera", "donde": Vector3(34.7, 0.0, -13.1), "mira": -0.50}, {"quien": "globera", "donde": Vector3(2.2, 0.0, 31.2), "mira": -1.96}]},
	"faro_tuerto": {"nombre": "Faro Tuerto", "muelle": Vector3(4.0, 0.0, 55.6), "mira": 0.0, "piratas": 6, "juntos": 2, "arma": "fusil", "nivel": Vector2i(4, 5), "cofre": Vector3(11.5, 0.0, -28.1), "cofre_mira": -PI * 0.5, "faro": Vector3(3.3, 0.0, -7.9), "linterna": Vector3(5.5, 27.7, -16.7),
		"gente": [{"quien": "farera", "donde": Vector3(4.0, 0.0, 46.6), "mira": -1.96}]},
	"luna_nacar": {"nombre": "Luna Nácar", "muelle": Vector3(4.0, 0.0, 126.6), "mira": 0.0, "bote": Vector3(8.0, 0.0, 124.6), "proa": 0.0, "piratas": 10, "juntos": 3, "nivel": Vector2i(9, 11), "pista": Vector3(0.0, 0.0, -9.5), "carta": Vector3(0.0, 0.0, 1.9),
		"cofre": Vector3(30.3, 0.0, -63.8), "cofre_mira": -0.44,
		"gente": [{"quien": "cabo", "donde": Vector3(-7.5, 0.0, -6.0), "mira": 0.90}, {"quien": "arqueologa", "donde": Vector3(7.9, 0.0, 106.3), "mira": -0.79}]},
	"cuartilla": {"nombre": "Cuartilla", "muelle": Vector3(0.0, 0.0, 91.0), "mira": 0.0, "piratas": 9, "juntos": 3, "nivel": Vector2i(12, 14), "pista": Vector3(0.0, 0.0, 25.0), "cofre": Vector3(-60.4, 0.0, 1.6), "cofre_mira": 0.0,
		"gente": [{"quien": "encuadernadora", "donde": Vector3(5.5, 0.0, 31.0), "mira": 0.0}, {"quien": "cartero", "donde": Vector3(2.9, 0.0, 65.2), "mira": -0.39}]},
	"modorra": {"nombre": "Modorra", "muelle": Vector3(0.0, 0.0, 88.0), "mira": 0.0, "piratas": 8, "juntos": 3, "paisanos": 0, "nivel": Vector2i(8, 10), "cofre": Vector3(-55.8, 0.0, 10.3), "cofre_mira": PI,
		"gente": [{"quien": "tendero", "donde": Vector3(-7.2, 0.0, 0.62), "mira": 0.55}, {"quien": "sereno", "donde": Vector3(0.0, 0.0, -9.6), "mira": 0.0,
			"ronda": [Vector3(0.0, 0.0, -9.6), Vector3(7.5, 0.0, -12.8), Vector3(10.4, 0.0, -20.0), Vector3(7.5, 0.0, -27.2), Vector3(-0.7, 0.0, -30.4), Vector3(-8.2, 0.0, -26.4), Vector3(-10.4, 0.0, -19.3), Vector3(-7.2, 0.0, -12.5)]}]},
	"quilla_vieja": {"nombre": "Quilla Vieja", "muelle": Vector3(-2.6, 0.0, 17.4), "mira": 0.0, "piratas": 10, "juntos": 3, "nivel": Vector2i(13, 15), "pista": Vector3(-20.0, 0.0, -32.0),
		"quilla": Vector3(43.0, 0.0, 49.4), "quilla_mira": Vector3(52.0, 0.0, 50.6), "cofre": Vector3(-87.2, 0.0, 15.9), "cofre_mira": -2.34,
		"gente": [{"quien": "encargado", "donde": Vector3(-17.2, 0.0, -24.0), "mira": 0.33}, {"quien": "maestra", "donde": Vector3(44.6, 0.0, 25.2), "mira": -1.57}]},
	"fuerte_cerrojo": {"nombre": "Fuerte Cerrojo", "muelle": Vector3(0.0, 0.0, 110.6), "mira": 0.0, "bote": Vector3(4.2, 0.0, 108.6), "proa": 0.0, "piratas": 12, "juntos": 4, "nivel": Vector2i(17, 20), "pista": Vector3(0.0, 0.0, 8.0),
		"cadena": Vector3(8.8, 0.0, 20.1), "cadena_mira": Vector3(74.2, 2.0, 113.2), "cofre": Vector3(-67.0, 0.0, -13.8), "cofre_mira": 1.25,
		"gente": [{"quien": "comandante", "donde": Vector3(-6.0, 0.0, 14.0), "mira": 0.0}, {"quien": "desertor", "donde": Vector3(-8.2, 0.0, 88.6), "mira": 0.6}]},
	"candil": {"nombre": "Candil", "muelle": Vector3(-41.1, 0.0, 18.1), "mira": -0.749, "piratas": 5, "juntos": 2, "nivel": Vector2i(25, 27), "tablon": Vector3(-13.9, 0.0, 15.0), "tablon_ante": Vector3(-16.3, 0.0, 15.8),
		"taller": Vector3(-15.5, 0.0, 57.5), "cofre": Vector3(-97.6, 0.0, -41.4), "cofre_mira": 0.0,
		"gente": [{"quien": "farolera", "donde": Vector3(-25.3, 0.0, 7.9), "mira": -1.0}]},
	"ovillo": {"nombre": "Ovillo", "muelle": Vector3(-13.0, 0.0, 71.4), "mira": 0.0, "piratas": 12, "juntos": 4, "nivel": Vector2i(28, 31), "pista": Vector3(-9.0, 0.0, 9.5), "cofre": Vector3(-61.6, 0.0, -39.6), "cofre_mira": 0.785,
		"gente": [{"quien": "sastra", "donde": Vector3(-3.5, 0.0, 16.0), "mira": -0.10}, {"quien": "pastora", "donde": Vector3(-31.0, 0.0, 45.0), "mira": 0.8}]},
	"cubilete": {"nombre": "Cubilete", "muelle": Vector3(-26.0, 0.0, 93.6), "mira": 0.0, "piratas": 12, "juntos": 4, "nivel": Vector2i(31, 34), "pista": Vector3(-14.0, 0.0, 14.0), "cofre": Vector3(40.6, 0.0, -57.3), "cofre_mira": 2.583,
		"gente": [{"quien": "crupier", "donde": Vector3(-24.79, 0.0, 11.38), "mira": 1.33}, {"quien": "damista", "donde": Vector3(1.3, 0.0, 9.0), "mira": 1.88},
			{"quien": "trilera", "donde": Vector3(31.2, 0.0, -56.4), "mira": -0.14}, {"quien": "apostador", "donde": Vector3(-23.8, 0.0, 75.4), "mira": -0.25}]},
	"yunque": {"nombre": "Yunque", "muelle": Vector3(0.0, 0.0, 112.6), "mira": 0.0, "bote": Vector3(0.0, 0.0, 117.6), "proa": PI * 0.5, "piratas": 12, "juntos": 4, "nivel": Vector2i(33, 36), "pista": Vector3(0.0, 0.0, -22.0),
		"forro": Vector3(45.6, 0.0, -25.4), "forro_mira": Vector3(53.6, 0.0, -21.4), "forro_proa": -2.283, "cofre": Vector3(-15.2, 0.0, -81.9), "cofre_mira": 0.35,
		"gente": [{"quien": "herrera", "donde": Vector3(-12.6, 0.0, -27.0), "mira": PI * 0.5}, {"quien": "aprendiza", "donde": Vector3(-13.6, 0.0, 41.6), "mira": 0.5},
			{"quien": "quincallera", "donde": Vector3(12.0, 0.0, -29.8), "mira": -1.2}, {"quien": "carbonero", "donde": Vector3(-29.4, 0.0, 9.4), "mira": 1.1}]},
	"luna_cobre": {"nombre": "Luna Cobre", "muelle": Vector3(0.0, 0.0, 152.4), "mira": 0.0, "bote": Vector3(6.4, 0.0, 146.4), "proa": 0.0, "piratas": 12, "juntos": 4, "nivel": Vector2i(40, 43), "pista": Vector3(0.0, 0.0, -12.0),
		"cobre": Vector3(1.2, 0.0, -28.0), "cobre_mira": Vector3(3.3, 4.7, -31.6), "cofre": Vector3(-9.0, 0.0, -57.1), "cofre_mira": PI,
		"gente": [{"quien": "minero", "donde": Vector3(-6.4, 0.0, -4.2), "mira": 0.35}, {"quien": "picador", "donde": Vector3(3.6, 0.0, 117.4), "mira": -0.4},
			{"quien": "cantinera", "donde": Vector3(-14.0, 0.0, 101.4), "mira": 1.2}, {"quien": "cribadora", "donde": Vector3(-63.6, 0.0, 12.6), "mira": 0.8}]},
	"fuerte_aldaba": {"nombre": "Fuerte Aldaba", "muelle": Vector3(0.0, 0.0, 119.0), "mira": 0.0, "piratas": 12, "juntos": 4, "paisanos": 8, "nivel": Vector2i(46, 49), "pista": Vector3(0.0, 0.0, -19.0),
		"aldaba": Vector3(3.0, 0.0, -39.2), "aldaba_mira": Vector3(5.0, 8.85, -43.35), "cofre": Vector3(-90.3, 0.0, -17.6), "cofre_mira": 0.53,
		"gente": [{"quien": "capitan", "donde": Vector3(9.4, 0.0, -28.6), "mira": -0.77}, {"quien": "cocinera", "donde": Vector3(23.6, 0.0, 41.6), "mira": -0.91},
			{"quien": "centinela", "donde": Vector3(-5.0, 0.0, 69.4), "mira": 0.40}, {"quien": "artillera", "donde": Vector3(-22.3, 0.0, 15.0), "mira": 0.90}]},
	"sirga": {"nombre": "La Sirga", "muelle": Vector3(-72.61, 0.0, -45.1), "mira": -PI * 0.75, "piratas": 11, "juntos": 4, "paisanos": 8, "nivel": Vector2i(48, 50), "pista": Vector3(-21.7, 0.0, 14.3),
		"marcha": Vector3(-14.49, 0.0, 24.62), "marcha_mira": Vector3(-2.61, 3.5, 33.39), "cofre": Vector3(-60.31, 0.0, 6.8), "cofre_mira": -PI * 0.75,
		"gente": [{"quien": "capitana", "donde": Vector3(-11.8, 0.0, 22.79), "mira": -2.06}, {"quien": "mulero", "donde": Vector3(-0.63, 0.0, -36.19), "mira": 0.24},
			{"quien": "siguiente", "donde": Vector3(-42.63, 0.0, 40.6), "mira": 2.6}, {"quien": "engrasadora", "donde": Vector3(-8.19, 0.0, 34.59), "mira": -2.55}]},
}

## Las cubiertas de los barcos que andan por el mar y a los que se puede abordar (Trafico, Abordaje). Se montan como una isla, con lo suyo en islas/<id>/, pero no lo son: no salen en la carta
## ni en los encargos, `hecha` dice que no y en la partida no queda que se haya estado en ellas. asoma: lo que se dice al verlo de lejos; vencido: y al volver al mar despues de ganarle.
## corros: sus dos cuadrillas, cada una con su sitio y cuantos son; el ultimo de la segunda es quien manda. Son piratas al azar (Pirata) o, si es de la `marina`, van de uniforme. aguanta: por cuanto se
## multiplica la vida de todos, que son pocos.
## botin: su cofre y hacia donde se abre; bandera: la driza de la suya; muelle: la plancha; pisa: donde se cae al abordarlo, ya dentro, y hacia: a donde se mira entonces
const CUBIERTAS := {
	"patrullera": {"nombre": "La patrullera", "asoma": "Una patrullera de la Marina, a lo suyo", "vencido": "Se va a pique. Los marines, al bote", "marina": true,
		"corros": [[Vector3(-2.4, 0.0, -4.2), 3], [Vector3(0.6, 0.0, -10.8), 3]], "aguanta": 1.3, "nivel": Vector2i.ZERO, "paisanos": 0,
		"muelle": Vector3(-3.9, 0.0, 9.0), "pisa": Vector3(-2.8, 0.0, 7.4), "hacia": Vector3(0.6, 0.0, -15.0), "mira": -PI * 0.5, "bote": Vector3(-7.9, 0.0, 8.0), "proa": PI,
		"bandera": Vector3(0.06, 0.0, -15.48), "botin": Vector3(3.2, 0.0, -13.4), "botin_mira": -0.35},
	"pirata": {"nombre": "El barco pirata", "asoma": "Un barco pirata, a lo suyo", "vencido": "Se va a pique. Los piratas, a remar",
		"corros": [[Vector3(2.9, 0.0, -2.6), 3], [Vector3(-0.6, 0.0, -10.8), 3]], "aguanta": 1.3, "nivel": Vector2i.ZERO, "paisanos": 0,
		"muelle": Vector3(-3.9, 0.0, 9.0), "pisa": Vector3(-2.8, 0.0, 7.4), "hacia": Vector3(0.6, 0.0, -15.0), "mira": -PI * 0.5, "bote": Vector3(-7.9, 0.0, 8.0), "proa": PI,
		"bandera": Vector3(0.06, 0.0, -15.48), "botin": Vector3(3.0, 0.0, -13.4), "botin_mira": -0.35},
}

static var a_bordo := {}       ## lo que cambia de un abordaje a otro: `nivel`, el de quien haya, y `zona`, en que mar es
static var prueba := {}        ## pruebas: isla -> lo que se le cambia a su ficha


static func hecha(id: String) -> bool:
	return HECHAS.has(id) and Paquetes.existe(id)


static func ficha(id: String) -> Dictionary:
	var f: Dictionary = (CUBIERTAS[id] as Dictionary).merged(a_bordo, true) if CUBIERTAS.has(id) else HECHAS.get(id, HECHAS[PRIMERA])
	return f if prueba.is_empty() else f.merged(prueba.get(id, {}), true)


## Los que hay en cada visita
static func piratas(id: String) -> int:
	return int(ficha(id).get("piratas", 0))


## Hacia donde queda el mar desde su muelle
static func al_mar(id: String) -> Vector3:
	var a: float = ficha(id)["mira"]
	return Vector3(sin(a), 0.0, cos(a))
