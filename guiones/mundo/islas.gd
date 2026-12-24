class_name Islas
## Las islas a las que se puede ir y por donde se entra en cada una. El mundo entero (nombres, sitios, niveles y contornos de las 57) sale de mundo/mundo.json;
## una isla esta hecha cuando tiene aqui su ficha y sus mallas (IslaDatos).
## muelle: donde se embarca y se desembarca, en metros de la isla; mira: hacia donde queda el mar, en radianes, como Jugador.rumbo.
## cofre: donde esta, si tiene (Cofre). marines: cuantos hay a la vez; nivel: entre cuales. Vector2i.ZERO, los que le toquen a quien juega (Escalafon)

const PRIMERA := "albada"
const HECHAS := {
	"albada": {"nombre": "Albada", "muelle": Vector3(-67.6, 0.0, -7.4), "mira": -PI * 0.5, "marines": 3, "nivel": Vector2i.ZERO},
}


static func hecha(id: String) -> bool:
	return HECHAS.has(id) and IslaDatos.hay(id)


static func ficha(id: String) -> Dictionary:
	return HECHAS.get(id, HECHAS[PRIMERA])


## Hacia donde queda el mar desde su muelle
static func al_mar(id: String) -> Vector3:
	var a: float = ficha(id)["mira"]
	return Vector3(sin(a), 0.0, cos(a))
