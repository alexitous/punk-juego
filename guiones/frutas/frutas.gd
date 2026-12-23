class_name Frutas
extends RefCounted
## Todas las frutas prohibidas del juego. Un personaje solo puede tener una; en el entrenamiento se cambia para probarlas.

const TODAS := ["panal", "forja", "tinta", "zarza", "pendulo", "nimbo", "geoda"]

## nombre, color de sus botones y color con la habilidad en marcha
const FICHAS := {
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
const PODER := {"panal": 10, "pendulo": 9, "tinta": 8, "nimbo": 7, "zarza": 5, "forja": 4, "geoda": 4}

## Habilidades que chocan con los ataques del enemigo: de que fruta son y lo que suman o restan a su poder.
## -1 lo que se repite sin parar; 0 lo normal; +1 lo que tarda en recargarse; +2 lo mas fuerte de la fruta. Las que no estan aqui no chocan.
## El Filo va a 0 y no a -1: con menos no podria partir un disparo suelto, que es su gracia
const ATAQUES := {
	"ariete": ["panal", 0], "tenaza": ["panal", 1],
	"filo": ["forja", 0], "rafaga": ["forja", -1], "bombarda": ["forja", 2], "torbellino": ["forja", 1], "arpon": ["forja", 0],
	"trazo": ["tinta", -1], "marea": ["tinta", 2], "buceo": ["tinta", 1],
	"latigo": ["zarza", -1], "vaina": ["zarza", -1], "cepo": ["zarza", 1], "fauces": ["zarza", 2],
	"aguja": ["pendulo", -1], "campanada": ["pendulo", 2],
	"chispazo": ["nimbo", -1], "vendaval": ["nimbo", 0], "centella": ["nimbo", 0], "nube": ["nimbo", 0], "tormenta": ["nimbo", 2],
	"punos": ["geoda", -1], "grieta": ["geoda", 0], "prisma": ["geoda", 1], "menhir": ["geoda", 2],
}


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
		_:
			return FrutaPanal.tecnicas()


static func datos(id: String) -> Dictionary:
	var f: Array = FICHAS[id]
	return {"nombre": f[0], "color": f[1], "activa": f[2], "tecnicas": tecnicas(id)}
