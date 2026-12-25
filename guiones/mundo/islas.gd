class_name Islas
## Las islas a las que se puede ir y por donde se entra en cada una. El mundo entero (nombres, sitios, niveles y contornos de las 57) sale de mundo/mundo.json;
## una isla esta hecha cuando tiene aqui su ficha y sus mallas (IslaDatos).
## muelle: donde se embarca y se desembarca, en metros de la isla; mira: hacia donde queda el mar, en radianes, como Jugador.rumbo.
## bote y proa: donde espera el bote y hacia donde apunta; si no se dicen, junto al muelle y a lo largo (Amarre).
## tablon: donde esta el de los encargos, si es una base, y tablon_ante, donde se pone uno para leerlo (Tablon). cofre: donde esta, si tiene (Cofre). marines: cuantos hay a la vez; nivel: entre cuales. Vector2i.ZERO, los que le toquen a quien juega (Escalafon)

## gente: los vecinos con quien se habla (Gente): quien (Charlas.QUIENES), donde y mira; pose, si no esta de pie sin mas.
## cabo: como se llama el mando que viene entre su tropa, si lo hay.
## tropa: quienes son sus enemigos de a pie (TROPAS); sin ella, marines. arma: la que llevan todos ("sable" o "fusil"); sin ella, se sortea. dueno: quien manda en ella, si alguien: es (Duelo.CLASES), quien, fruta y nivel; y pista,
## el centro del sitio donde pelea, que ha de tener trece metros libres alrededor. faro: donde se pone uno para encenderlo; linterna: la luz, con su altura (Faro).

const PRIMERA := "albada"
const TROPAS := {"marine": "marines", "contrabandista": "contrabandistas"}
const HECHAS := {
	"albada": {"nombre": "Albada", "muelle": Vector3(-64.6, 0.0, -7.4), "mira": -PI * 0.5, "bote": Vector3(-71.7, 0.0, -7.6), "marines": 3, "nivel": Vector2i.ZERO,
		"gente": [{"quien": "barquero", "donde": Vector3(-59.3, 0.0, -2.1), "mira": 1.96}]},
	"socaire": {"nombre": "Socaire", "muelle": Vector3(7.0, 0.0, -23.4), "mira": 0.0, "marines": 0, "nivel": Vector2i(1, 3), "tablon": Vector3(10.6, 0.0, -49.6), "tablon_ante": Vector3(8.4, 0.0, -47.0),
		"gente": [{"quien": "pescador", "donde": Vector3(-0.5, 0.0, -23.4), "mira": -0.79}, {"quien": "posadera", "donde": Vector3(-1.8, 0.0, -56.2), "mira": 0.1}]},
	"migas": {"nombre": "Las Migas", "muelle": Vector3(-70.0, 0.0, -77.6), "mira": PI, "marines": 2, "nivel": Vector2i(2, 3), "cofre": Vector3(24.2, 0.0, 59.2),
		"gente": [{"quien": "mariscador", "donde": Vector3(-70.0, 0.0, -70.1), "mira": -1.57}]},
	"cascabel": {"nombre": "Cascabel", "muelle": Vector3(7.5, 0.0, 36.5), "mira": 0.16, "bote": Vector3(7.5, 0.0, 40.4), "proa": PI * 0.5, "marines": 3, "nivel": Vector2i(5, 7),
		"tropa": "contrabandista", "pista": Vector3(39.0, 0.0, -21.0), "dueno": {"es": "pregonera", "quien": "La pregonera de la feria", "fruta": "verbena", "nivel": 7}, "cofre": Vector3(-38.3, 0.0, 35.9), "cofre_mira": -0.39,
		"gente": [{"quien": "globera", "donde": Vector3(2.2, 0.0, 31.2), "mira": -1.96}]},
	"faro_tuerto": {"nombre": "Faro Tuerto", "muelle": Vector3(4.0, 0.0, 55.6), "mira": 0.0, "marines": 2, "arma": "fusil", "nivel": Vector2i(4, 5), "cofre": Vector3(11.5, 0.0, -28.1), "cofre_mira": -PI * 0.5, "faro": Vector3(3.3, 0.0, -7.9), "linterna": Vector3(5.5, 27.7, -16.7),
		"gente": [{"quien": "farera", "donde": Vector3(4.0, 0.0, 46.6), "mira": -1.96}]},
	"luna_nacar": {"nombre": "Luna Nácar", "muelle": Vector3(4.0, 0.0, 126.6), "mira": 0.0, "bote": Vector3(8.0, 0.0, 124.6), "proa": 0.0, "marines": 3, "nivel": Vector2i(9, 11), "pista": Vector3(0.0, 0.0, -9.5), "carta": Vector3(0.0, 0.0, 1.9),
		"cofre": Vector3(30.3, 0.0, -63.8), "cofre_mira": -0.44,
		"dueno": {"es": "cabo", "quien": "El cabo de la excavación", "nivel": 11, "ropa": "cabo", "llama": ["¡Alto! ¡Zona de obras!", "¡Aquí no pasa nadie!", "¡Esa luna ya tiene dueño!", "¡Largo de mi zanja!"]},
		"gente": [{"quien": "arqueologa", "donde": Vector3(7.9, 0.0, 106.3), "mira": -0.79}]},
	"cuartilla": {"nombre": "Cuartilla", "muelle": Vector3(0.0, 0.0, 91.0), "mira": 0.0, "marines": 3, "nivel": Vector2i(12, 14), "pista": Vector3(0.0, 0.0, 25.0), "cofre": Vector3(-60.4, 0.0, 1.6), "cofre_mira": 0.0,
		"dueno": {"es": "encuadernadora", "quien": "La encuadernadora", "fruta": "pliego", "nivel": 14},
		"gente": [{"quien": "cartero", "donde": Vector3(2.9, 0.0, 65.2), "mira": -0.39}]},
	"quilla_vieja": {"nombre": "Quilla Vieja", "muelle": Vector3(-2.6, 0.0, 17.4), "mira": 0.0, "marines": 3, "nivel": Vector2i(13, 15), "tropa": "contrabandista", "pista": Vector3(-20.0, 0.0, -32.0),
		"quilla": Vector3(43.0, 0.0, 49.4), "quilla_mira": Vector3(52.0, 0.0, 50.6), "cofre": Vector3(-87.2, 0.0, 15.9), "cofre_mira": -2.34,
		"dueno": {"es": "cabo", "quien": "El encargado de la grada", "nivel": 15, "ropa": "contrabandista", "llama": ["¡Eh! ¡Fuera de mi grada!", "¡Aquí se trabaja o se cobra!", "¡Ese casco no se toca!", "¡Ojo, que hay brea caliente!"]},
		"gente": [{"quien": "maestra", "donde": Vector3(44.6, 0.0, 25.2), "mira": -1.57}]},
	"fuerte_cerrojo": {"nombre": "Fuerte Cerrojo", "muelle": Vector3(0.0, 0.0, 110.6), "mira": 0.0, "bote": Vector3(4.2, 0.0, 108.6), "proa": 0.0, "marines": 4, "nivel": Vector2i(17, 20), "cabo": "El sargento de llaves", "pista": Vector3(0.0, 0.0, 8.0),
		"cadena": Vector3(8.8, 0.0, 20.1), "cadena_mira": Vector3(74.2, 2.0, 113.2), "cofre": Vector3(-67.0, 0.0, -13.8), "cofre_mira": 1.25,
		"dueno": {"es": "comandante", "quien": "La comandante del Cerrojo", "nivel": 20},
		"gente": [{"quien": "desertor", "donde": Vector3(-8.2, 0.0, 88.6), "mira": 0.6}]},
	"candil": {"nombre": "Candil", "muelle": Vector3(-41.1, 0.0, 18.1), "mira": -0.749, "marines": 0, "nivel": Vector2i(25, 27), "tablon": Vector3(-13.9, 0.0, 15.0), "tablon_ante": Vector3(-16.3, 0.0, 15.8),
		"taller": Vector3(-15.5, 0.0, 57.5), "cofre": Vector3(-97.6, 0.0, -41.4), "cofre_mira": 0.0,
		"gente": [{"quien": "farolera", "donde": Vector3(-25.3, 0.0, 7.9), "mira": -1.0}]},
}

## Las cubiertas de los barcos que andan por el mar y a los que se puede abordar (Trafico, Abordaje). Se montan como una isla, con lo suyo en islas/<id>/, pero no lo son: no salen en la carta
## ni en los encargos, `hecha` dice que no y en la partida no queda que se haya estado en ellas. asoma: lo que se dice al verlo de lejos; vencido: y al volver al mar despues de ganarle.
## puestos: donde esta cada uno de la tripulacion, por el orden en que entran a pelear; el ultimo es quien manda, que se llama `manda` y viste `viste_manda`. a_la_vez: cuantos pelean, como mucho,
## si no se molesta a los demas. aguanta: por cuanto se multiplica la vida de todos, que son pocos y caidos no vuelven.
## botin: su cofre y hacia donde se abre; bandera: la driza de la suya; muelle: la plancha; pisa: donde se cae al abordarlo, ya dentro, y hacia: a donde se mira entonces
const CUBIERTAS := {
	"patrullera": {"nombre": "La patrullera", "asoma": "Una patrullera de la Marina, a lo suyo", "vencido": "Se va a pique. Los marines, al bote",
		"muelle": Vector3(-3.9, 0.0, 9.0), "pisa": Vector3(-2.8, 0.0, 7.4), "hacia": Vector3(0.6, 0.0, -15.0), "mira": -PI * 0.5, "bote": Vector3(-7.9, 0.0, 8.0), "proa": PI, "marines": 0, "nivel": Vector2i.ZERO, "a_la_vez": 3, "aguanta": 1.7,
		"puestos": [Vector3(-2.2, 0.0, 0.4), Vector3(2.4, 0.0, -0.8), Vector3(-0.4, 0.0, -4.8), Vector3(2.4, 0.0, -7.6), Vector3(-2.6, 0.0, -9.8), Vector3(0.5, 0.0, -12.6)],
		"manda": "Cabo", "viste_manda": "cabo", "bandera": Vector3(0.06, 0.0, -15.48), "botin": Vector3(3.2, 0.0, -13.4), "botin_mira": -0.35},
	"pirata": {"nombre": "El barco pirata", "asoma": "Un barco pirata, a lo suyo", "vencido": "Se va a pique. Los piratas, a remar",
		"muelle": Vector3(-3.9, 0.0, 9.0), "pisa": Vector3(-2.8, 0.0, 7.4), "hacia": Vector3(0.6, 0.0, -15.0), "mira": -PI * 0.5, "bote": Vector3(-7.9, 0.0, 8.0), "proa": PI, "marines": 0, "nivel": Vector2i.ZERO, "a_la_vez": 3, "aguanta": 1.7,
		"puestos": [Vector3(-2.4, 0.0, 1.0), Vector3(2.9, 0.0, 3.0), Vector3(2.8, 0.0, -3.0), Vector3(-2.7, 0.0, -5.6), Vector3(2.4, 0.0, -8.4), Vector3(-0.8, 0.0, -12.4)],
		"tropa": "contrabandista", "manda": "Contramaestre", "viste_manda": "contrabandista", "bandera": Vector3(0.06, 0.0, -15.48), "botin": Vector3(3.0, 0.0, -13.4), "botin_mira": -0.35},
}

static var a_bordo := {}       ## lo que cambia de un abordaje a otro: `nivel`, el de quien haya, y `zona`, en que mar es
static var prueba := {}        ## pruebas: isla -> lo que se le cambia a su ficha


static func hecha(id: String) -> bool:
	return HECHAS.has(id) and Paquetes.existe(id)


static func ficha(id: String) -> Dictionary:
	var f: Dictionary = (CUBIERTAS[id] as Dictionary).merged(a_bordo, true) if CUBIERTAS.has(id) else HECHAS.get(id, HECHAS[PRIMERA])
	return f if prueba.is_empty() else f.merged(prueba.get(id, {}), true)


## Como se llama a sus enemigos de a pie, en plural
static func tropa(id: String) -> String:
	return TROPAS[ficha(id).get("tropa", "marine")]


## Hacia donde queda el mar desde su muelle
static func al_mar(id: String) -> Vector3:
	var a: float = ficha(id)["mira"]
	return Vector3(sin(a), 0.0, cos(a))
