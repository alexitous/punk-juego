class_name Islas
## Las islas a las que se puede ir y por donde se entra en cada una. El mundo entero (nombres, sitios, niveles y contornos de las 57) sale de mundo/mundo.json;
## una isla esta hecha cuando tiene aqui su ficha y sus mallas (IslaDatos).
## muelle: donde se embarca y se desembarca, en metros de la isla; mira: hacia donde queda el mar, en radianes, como Jugador.rumbo.
## marines: cuantos hay a la vez; nivel: entre cuales. En Albada van con quien juega (Escalafon)

const PRIMERA := "albada"
const HECHAS := {
	"albada": {"nombre": "Albada", "muelle": Vector3(-73.4, 0.0, -29.4), "mira": -PI * 0.5, "marines": 3, "nivel": Vector2i(1, 2)},
	"socaire": {"nombre": "Socaire", "muelle": Vector3(7.0, 0.0, -23.4), "mira": 0.0, "marines": 0, "nivel": Vector2i(1, 3)},
	"migas": {"nombre": "Las Migas", "muelle": Vector3(-70.0, 0.0, -77.6), "mira": PI, "marines": 2, "nivel": Vector2i(2, 3), "cofre": Vector3(24.2, 0.0, 59.2)},
}


static func hecha(id: String) -> bool:
	return HECHAS.has(id) and IslaDatos.hay(id)


static func ficha(id: String) -> Dictionary:
	return HECHAS.get(id, HECHAS[PRIMERA])
