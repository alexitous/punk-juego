class_name Islas
## Las islas a las que se puede ir y por donde se entra en cada una. El mundo entero (nombres, sitios, niveles y contornos de las 57) sale de mundo/mundo.json;
## una isla esta hecha cuando tiene aqui su ficha y sus mallas (IslaDatos).
## muelle: donde se embarca y se desembarca, en metros de la isla; mira: hacia donde queda el mar, en radianes, como Jugador.rumbo.
## bote y proa: donde espera el bote y hacia donde apunta; si no se dicen, junto al muelle y a lo largo (Amarre).
## tablon: donde esta el de los encargos, si es una base, y tablon_ante, donde se pone uno para leerlo (Tablon). cofre: donde esta, si tiene (Cofre). marines: cuantos hay a la vez; nivel: entre cuales. Vector2i.ZERO, los que le toquen a quien juega (Escalafon)

const PRIMERA := "albada"
const HECHAS := {
	"albada": {"nombre": "Albada", "muelle": Vector3(-64.6, 0.0, -7.4), "mira": -PI * 0.5, "bote": Vector3(-71.7, 0.0, -7.6), "marines": 3, "nivel": Vector2i.ZERO},
	"socaire": {"nombre": "Socaire", "muelle": Vector3(7.0, 0.0, -23.4), "mira": 0.0, "marines": 0, "nivel": Vector2i(1, 3), "tablon": Vector3(10.6, 0.0, -49.6), "tablon_ante": Vector3(8.4, 0.0, -47.0)},
	"migas": {"nombre": "Las Migas", "muelle": Vector3(-70.0, 0.0, -77.6), "mira": PI, "marines": 2, "nivel": Vector2i(2, 3), "cofre": Vector3(24.2, 0.0, 59.2)},
	"cascabel": {"nombre": "Cascabel", "muelle": Vector3(7.5, 0.0, 36.5), "mira": 0.16, "bote": Vector3(7.5, 0.0, 40.4), "proa": PI * 0.5, "marines": 3, "nivel": Vector2i(5, 7), "pista": Vector3(39.0, 0.0, -21.0)},
}


static func hecha(id: String) -> bool:
	return HECHAS.has(id) and Paquetes.existe(id)


static func ficha(id: String) -> Dictionary:
	return HECHAS.get(id, HECHAS[PRIMERA])


## Hacia donde queda el mar desde su muelle
static func al_mar(id: String) -> Vector3:
	var a: float = ficha(id)["mira"]
	return Vector3(sin(a), 0.0, cos(a))
