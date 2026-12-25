class_name Partida
extends RefCounted
## La partida guardada, en `user://`. En la web es IndexedDB: Godot la copia alli al cerrar el archivo, y sobrevive a recargar la pagina.
## Un archivo roto, de otra version o a medias no da error: se lee lo que valga y lo demas empieza de cero.
## Al cerrar la pagina o pasar a otra aplicacion Godot deja de dar cuadros y ya no copia nada a IndexedDB: lo ultimo se apunta entonces en localStorage, que
## se escribe en el acto. Al leer manda la que lleve la `vez` mas alta.

const VERSION := 1
const APUNTE := "punk-partida"                   ## como se llama en localStorage

static var archivo := "user://partida.json"      ## las pruebas usan otro: no tocan la de verdad
static var _vez := 0                             ## cuantas veces se ha guardado, contando las de otros dias
static var _oye: JavaScriptObject                ## hay que tenerlo cogido: si no, el navegador llama a nadie


## En la web, llama a eso cuando la pagina deja de estar a la vista o se cierra
static func al_irse(que: Callable) -> void:
	if not OS.has_feature("web"):
		return
	_oye = JavaScriptBridge.create_callback(func(_a: Array) -> void: que.call())
	JavaScriptBridge.get_interface("window").addEventListener("pagehide", _oye)
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _oye)


## Lo que da tiempo a guardar cuando la pagina ya se esta cerrando
static func apunta(datos: Dictionary) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.setItem('%s', %s) } catch (e) {}" % [APUNTE, JSON.stringify(JSON.stringify(_sella(datos)))], true)


static func _apuntado() -> String:
	return str(JavaScriptBridge.eval("(() => { try { return localStorage.getItem('%s') || '' } catch (e) { return '' } })()" % APUNTE, true)) if OS.has_feature("web") else ""


static func _sella(datos: Dictionary) -> Dictionary:
	_vez += 1
	var d := datos.duplicate()
	d["version"] = VERSION
	d["vez"] = _vez
	return d


static func guarda(datos: Dictionary) -> bool:
	var d := _sella(datos)
	var nuevo := archivo + ".nueva"      # se escribe aqui y luego se cambia el nombre: si se corta a medias, queda la de antes
	var f := FileAccess.open(nuevo, FileAccess.WRITE)
	if f == null:
		return false
	var entera := f.store_string(JSON.stringify(d))      # sin sitio en el disco se queda a medias: entonces no se toca la de antes
	f.close()
	var dir := DirAccess.open("user://")
	return entera and dir != null and dir.rename(nuevo, archivo) == OK


static func lee() -> Dictionary:
	var d := la_ultima(FileAccess.get_file_as_string(archivo) if FileAccess.file_exists(archivo) else "", _apuntado())
	_vez = maxi(_vez, _que_vez(d))
	return _al_dia(d)


## De los dos textos, el que se guardo despues; si uno esta roto, el otro
static func la_ultima(uno: String, otro: String) -> Dictionary:
	var a := _entiende(uno)
	var b := _entiende(otro)
	return b if a.is_empty() or (not b.is_empty() and _que_vez(b) > _que_vez(a)) else a


static func _entiende(texto: String) -> Dictionary:
	var lector := JSON.new()      # y no JSON.parse_string, que con un archivo roto escribe un error
	return lector.data if texto != "" and lector.parse(texto) == OK and lector.data is Dictionary else {}


## Las de antes de que se contaran son la 0
static func _que_vez(d: Dictionary) -> int:
	var v: Variant = d.get("vez", 0)
	return maxi(0, int(v)) if (v is int or v is float) and is_finite(float(v)) else 0


static func borra() -> void:
	lee()      # para saber por que vez va
	for a: String in [archivo, archivo + ".nueva"]:
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(a)
	apunta({})      # quitar el archivo tarda en llegar a IndexedDB y, si la pagina se cierra antes, volveria: una en blanco, posterior, manda sobre el


## Pasa una partida vieja a como se guardan ahora. De una version posterior a esta se lee lo que se entienda
static func _al_dia(d: Dictionary) -> Dictionary:
	return d
