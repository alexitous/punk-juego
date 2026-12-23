class_name AzarSuerte
extends RefCounted
## De donde sale la suerte de la fruta Azar: todo lo que se decide a suertes pasa por `saca`, con sus probabilidades a la vista.
## Las pruebas fijan los proximos resultados con AzarSuerte.fija("dados", [5, 0]); gastados esos, vuelve el azar.

const PESOS := {
	"dados": [1, 1, 1, 1, 1, 1],     ## la cara que sale, de 0 (un punto) a 5 (seis)
	"ruleta": [5, 5, 2],             ## rojo, negro, cero: los gajos que hay de cada uno
	"bote": [1, 2, 1],               ## ninguna igual, dos iguales, tres iguales
}

static var _fijos := {}


static func fija(que: String, salen: Array) -> void:
	_fijos[que] = salen.duplicate()


static func saca(que: String) -> int:
	var l: Array = _fijos.get(que, [])
	if not l.is_empty():
		return l.pop_front()
	return _segun(PESOS[que])


static func _segun(pesos: Array) -> int:
	var total := 0.0
	for p: float in pesos:
		total += p
	var x := randf() * total
	for i in pesos.size():
		x -= pesos[i]
		if x < 0.0:
			return i
	return pesos.size() - 1
