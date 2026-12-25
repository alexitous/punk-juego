class_name Frutas
extends RefCounted
## Todas las frutas prohibidas del juego. Un personaje solo puede tener una; en el entrenamiento se cambia para probarlas.

const VIEJAS := ["panal", "forja", "tinta", "zarza", "pendulo", "nimbo", "geoda"]

## nombre, color de sus botones y color con la habilidad en marcha
const _FICHAS := {
	"panal": ["Panal", Color(0.16, 0.55, 0.50), Color(0.76, 0.86, 0.36)],
	"forja": ["Forja", Color(0.70, 0.30, 0.13), Color(1.0, 0.72, 0.24)],
	"tinta": ["Tinta", Color(0.13, 0.12, 0.22), Color(0.66, 0.64, 0.96)],
	"zarza": ["Zarza", Color(0.20, 0.42, 0.19), Color(0.96, 0.58, 0.70)],
	"pendulo": ["Péndulo", Color(0.60, 0.46, 0.16), Color(0.62, 0.80, 0.96)],
	"nimbo": ["Nimbo", Color(0.22, 0.38, 0.66), Color(1.0, 0.83, 0.27)],
	"geoda": ["Geoda", Color(0.49, 0.25, 0.61), Color(0.96, 0.68, 0.95)],
}

## Lo fuerte que es cada fruta, de 1 a 10. No estan equilibradas a proposito: se puede cambiar a mano.
## Sale del torneo de bots (pruebas/torneo.sh) y de lo facil que es de usar para una persona
const _PODER := {"panal": 10, "pendulo": 9, "tinta": 8, "nimbo": 7, "zarza": 7, "geoda": 6, "forja": 5}

## Habilidades que chocan con los ataques del enemigo: de que fruta son y lo que suman o restan a su poder.
## -1 lo que se repite sin parar; 0 lo normal; +1 lo que tarda en recargarse; +2 lo mas fuerte de la fruta. Las que no estan aqui no chocan.
## El Filo va a 0 y no a -1: con menos no podria partir un disparo suelto, que es su gracia
const _ATAQUES := {
	"ariete": ["panal", 0], "tenaza": ["panal", 1],
	"filo": ["forja", 0], "rafaga": ["forja", -1], "bombarda": ["forja", 2], "torbellino": ["forja", 1], "arpon": ["forja", 0],
	"trazo": ["tinta", -1], "marea": ["tinta", 2], "buceo": ["tinta", 1],
	"latigo": ["zarza", -1], "vaina": ["zarza", -1], "cepo": ["zarza", 1], "fauces": ["zarza", 2],
	"aguja": ["pendulo", -1], "campanada": ["pendulo", 2],
	"chispazo": ["nimbo", -1], "vendaval": ["nimbo", 0], "centella": ["nimbo", 0], "nube": ["nimbo", 0], "tormenta": ["nimbo", 2],
	"punos": ["geoda", -1], "grieta": ["geoda", 0], "prisma": ["geoda", 1], "menhir": ["geoda", 2],
}


## Cada fruta nueva lleva sus datos en su propio archivo (guiones/frutas/<fruta>/fruta_<fruta>.gd): aqui solo se juntan
enum { LISTA, FICHA, NIVEL, CHOCAN, PLAN }
const NUEVAS := {
	"verbena": [FrutaVerbena.LISTA, FrutaVerbena.FICHA, FrutaVerbena.PODER, FrutaVerbena.ATAQUES, FrutaVerbena.PLAN],
	"siesta": [FrutaSiesta.LISTA, FrutaSiesta.FICHA, FrutaSiesta.PODER, FrutaSiesta.ATAQUES, FrutaSiesta.PLAN],
	"pliego": [FrutaPliego.LISTA, FrutaPliego.FICHA, FrutaPliego.PODER, FrutaPliego.ATAQUES, FrutaPliego.PLAN],
	"hilvan": [FrutaHilvan.LISTA, FrutaHilvan.FICHA, FrutaHilvan.PODER, FrutaHilvan.ATAQUES, FrutaHilvan.PLAN],
	"azar": [FrutaAzar.LISTA, FrutaAzar.FICHA, FrutaAzar.PODER, FrutaAzar.ATAQUES, FrutaAzar.PLAN],
	"gambito": [FrutaGambito.LISTA, FrutaGambito.FICHA, FrutaGambito.PODER, FrutaGambito.ATAQUES, FrutaGambito.PLAN],
	"orbita": [FrutaOrbita.LISTA, FrutaOrbita.FICHA, FrutaOrbita.PODER, FrutaOrbita.ATAQUES, FrutaOrbita.PLAN],
	"abismo": [FrutaAbismo.LISTA, FrutaAbismo.FICHA, FrutaAbismo.PODER, FrutaAbismo.ATAQUES, FrutaAbismo.PLAN],
	"eclipse": [FrutaEclipse.LISTA, FrutaEclipse.FICHA, FrutaEclipse.PODER, FrutaEclipse.ATAQUES, FrutaEclipse.PLAN],
	"idolo": [FrutaIdolo.LISTA, FrutaIdolo.FICHA, FrutaIdolo.PODER, FrutaIdolo.ATAQUES, FrutaIdolo.PLAN],
	# las veinte de docs/FRUTAS_NUEVAS_2.md
	"macedonia": [FrutaMacedonia.LISTA, FrutaMacedonia.FICHA, FrutaMacedonia.PODER, FrutaMacedonia.ATAQUES, FrutaMacedonia.PLAN],
	"derribo": [FrutaDerribo.LISTA, FrutaDerribo.FICHA, FrutaDerribo.PODER, FrutaDerribo.ATAQUES, FrutaDerribo.PLAN],
	"caracol": [FrutaCaracol.LISTA, FrutaCaracol.FICHA, FrutaCaracol.PODER, FrutaCaracol.ATAQUES, FrutaCaracol.PLAN],
}

static var FICHAS: Dictionary = _junta(_FICHAS, FICHA)
static var PODER: Dictionary = _junta(_PODER, NIVEL)
static var ATAQUES: Dictionary = _los_que_chocan()
static var TODAS: Array = _las_que_salen()      ## las que se pueden jugar, de mas a menos nivel


static func _junta(viejas: Dictionary, dato: int) -> Dictionary:
	var r := viejas.duplicate()
	for id: String in NUEVAS:
		r[id] = NUEVAS[id][dato]
	return r


static func _los_que_chocan() -> Dictionary:
	var r := _ATAQUES.duplicate()
	for id: String in NUEVAS:
		for h: String in NUEVAS[id][CHOCAN]:
			r[h] = [id, NUEVAS[id][CHOCAN][h][0]]
	return r


static func _las_que_salen() -> Array:
	var r: Array = VIEJAS + NUEVAS.keys().filter(func(id: String) -> bool: return NUEVAS[id][LISTA])
	r.sort_custom(func(a: String, b: String) -> bool: return a < b if PODER[a] == PODER[b] else PODER[a] > PODER[b])
	return r


## Como usa un bot una habilidad de las frutas nuevas; vacio si no es de ninguna
static func plan(habilidad: String) -> Dictionary:
	for id: String in NUEVAS:
		if NUEVAS[id][PLAN].has(habilidad):
			return NUEVAS[id][PLAN][habilidad]
	return {}


## Poder de una habilidad de ATAQUES
static func poder(habilidad: String) -> int:
	var a: Array = ATAQUES[habilidad]
	return PODER[a[0]] + int(a[1])


static func tecnicas(id: String) -> Array[Tecnica]:
	match id:
		"forja":
			return FrutaForja.tecnicas()
		"tinta":
			return FrutaTinta.tecnicas()
		"zarza":
			return FrutaZarza.tecnicas()
		"pendulo":
			return FrutaPendulo.tecnicas()
		"nimbo":
			return FrutaNimbo.tecnicas()
		"geoda":
			return FrutaGeoda.tecnicas()
		"verbena":
			return FrutaVerbena.tecnicas()
		"siesta":
			return FrutaSiesta.tecnicas()
		"pliego":
			return FrutaPliego.tecnicas()
		"hilvan":
			return FrutaHilvan.tecnicas()
		"azar":
			return FrutaAzar.tecnicas()
		"gambito":
			return FrutaGambito.tecnicas()
		"orbita":
			return FrutaOrbita.tecnicas()
		"abismo":
			return FrutaAbismo.tecnicas()
		"eclipse":
			return FrutaEclipse.tecnicas()
		"idolo":
			return FrutaIdolo.tecnicas()
		"macedonia":
			return FrutaMacedonia.tecnicas()
		"derribo":
			return FrutaDerribo.tecnicas()
		"caracol":
			return FrutaCaracol.tecnicas()
		_:
			return FrutaPanal.tecnicas()


static func datos(id: String) -> Dictionary:
	var f: Array = FICHAS[id]
	return {"nombre": f[0], "color": f[1], "activa": f[2], "tecnicas": tecnicas(id)}
