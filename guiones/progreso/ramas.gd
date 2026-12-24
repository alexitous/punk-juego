class_name Ramas
extends RefCounted
## Las ramas del arbol de talentos. Cada una vive en su archivo (guiones/progreso/ramas/): para annadir otra, ese archivo y una linea aqui.
## Que lleva cada archivo, en docs/TALENTOS.md.

static var TODAS: Array[Script] = [
	RamaTemple,
	RamaFuego,
	RamaEspadas,
	RamaFruta,
]

## puntos que hay que llevar gastados en la rama para abrir cada fila
const FILAS := [0, 1, 4, 8, 13, 18, 24]
const COLUMNAS := 5

static var _de := {}              ## talento -> su rama
static var _lleno := {}           ## rama -> puntos que caben en ella


static func _apunta() -> void:
	for r in TODAS:
		for id: String in r.TALENTOS:
			_de[id] = r


static func existe(id: String) -> bool:
	if _de.is_empty():
		_apunta()
	return _de.has(id)


static func de(id: String) -> Script:
	return _de[id] if existe(id) else null


static func rama(id: StringName) -> Script:
	for r in TODAS:
		if r.ID == id:
			return r
	return null


static func ficha(id: String) -> Dictionary:
	return de(id).TALENTOS[id]


static func rangos(id: String) -> int:
	return ficha(id).get("rangos", 1)


## Puntos que caben en una rama: donde hay que elegir un camino, cuenta uno solo
static func caben(r: Script) -> int:
	if not _lleno.has(r.ID):
		var n := 0
		for id: String in r.TALENTOS:
			var f: Dictionary = r.TALENTOS[id]
			var otro: String = f.get("cierra", "")
			if otro == "" or id < otro or int(f.get("rangos", 1)) > int(r.TALENTOS[otro].get("rangos", 1)):
				n += int(f.get("rangos", 1))
		_lleno[r.ID] = n
	return _lleno[r.ID]
