class_name SonidoSuelos
extends RefCounted
## Que se pisa en un sitio de una isla, y a cuantos metros esta el mar. Sale de SuelosDatos, que escribe sonidos/taller/suelos.py; en una isla que aun no este alli,
## de la textura del suelo de sus barrios.

const TODOS := ["piedra", "tierra", "hierba", "arena", "madera"]
const DE := {"adoquin": "piedra", "losa": "piedra", "tierra": "tierra", "hierba": "hierba", "arena": "arena"}
const BORDE := 16.0            ## en la que no esta: metros de mar que se le suponen dentro de su cuadro

static var _casillas := {}     ## isla -> PackedByteArray


static func de(isla: String, p: Vector3) -> String:
	if Islas.CUBIERTAS.has(isla):
		return "madera"
	var q := _casilla(isla, p)
	if q >= 0:
		return TODOS[mini(q & 7, 4)]      # sobre el agua solo se anda por tablas
	if isla == "":                        # el plano de las pruebas
		return "piedra"
	var d := IslaDatos.de(isla)
	return DE.get(d.ficha(d.barrio(p))[5], "tierra")


static func orilla(isla: String, p: Vector3) -> float:
	if Islas.CUBIERTAS.has(isla):         # en un barco, siempre ahi debajo
		return 7.0
	var q := _casilla(isla, p)
	if q >= 0:
		return (q >> 3) * SuelosDatos.CASILLA
	if isla == "":
		return INF
	var r := IslaDatos.de(isla).suelo
	return maxf(0.0, minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.z - r.position.y, r.end.y - p.z)) - BORDE)


## -1, no se sabe
static func _casilla(isla: String, p: Vector3) -> int:
	if not SuelosDatos.ISLAS.has(isla):
		return -1
	var d: Array = SuelosDatos.ISLAS[isla]
	if not _casillas.has(isla):
		_casillas[isla] = Marshalls.base64_to_raw(d[4]).decompress(int(d[2]) * int(d[3]), FileAccess.COMPRESSION_DEFLATE)
	var x := floori((p.x - d[0]) / SuelosDatos.CASILLA)
	var z := floori((p.z - d[1]) / SuelosDatos.CASILLA)
	return (_casillas[isla] as PackedByteArray)[z * int(d[2]) + x] if x >= 0 and z >= 0 and x < d[2] and z < d[3] else -1
