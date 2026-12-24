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
const COLUMNAS := 5            ## una rama puede traer las suyas (COLUMNAS)
const UNO := {"": {"nombre": "", "columnas": [0, 1, 2, 3, 4], "filas": FILAS}}      ## el unico grupo de casi todas

static var _de := {}              ## talento -> su rama
static var _lleno := {}           ## rama -> puntos que caben en ella
static var _grupo := {}           ## talento -> su grupo dentro de la rama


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


static func columnas(r: Script) -> int:
	return int(r.get_script_constant_map().get(&"COLUMNAS", COLUMNAS))


## Los grupos en que se parte una rama (GRUPOS): Temple tiene tres. Cada uno abre sus filas con los puntos gastados en el
static func grupos(r: Script) -> Dictionary:
	return r.get_script_constant_map().get(&"GRUPOS", UNO)


## En que grupo de su rama esta: el de su columna
static func grupo(id: String) -> String:
	if not _grupo.has(id):
		var r := de(id)
		var g := grupos(r)
		_grupo[id] = ""
		for cual: String in g:
			if r.TALENTOS[id]["sitio"].x in g[cual]["columnas"]:
				_grupo[id] = cual
	return _grupo[id]


static func ficha_grupo(id: String) -> Dictionary:
	return grupos(de(id))[grupo(id)]


static func color(id: String) -> Color:
	return ficha_grupo(id).get("color", de(id).COLOR)


static func activa(id: String) -> Color:
	return ficha_grupo(id).get("activa", de(id).ACTIVA)


## Puntos que caben en una rama, o en uno de sus grupos: donde hay que elegir un camino, cuenta uno solo
static func caben(r: Script, cual := "") -> int:
	var clave := String(r.ID) + cual
	if not _lleno.has(clave):
		var n := 0
		for id: String in r.TALENTOS:
			if cual != "" and grupo(id) != cual:
				continue
			var f: Dictionary = r.TALENTOS[id]
			var otro: String = f.get("cierra", "")
			if otro == "" or id < otro or int(f.get("rangos", 1)) > int(r.TALENTOS[otro].get("rangos", 1)):
				n += int(f.get("rangos", 1))
		_lleno[clave] = n
	return _lleno[clave]
