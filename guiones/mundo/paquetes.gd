class_name Paquetes
extends Node
## Las islas no van en la descarga del juego: en la web, cada una es un paquete suelto (islas/<id>.pck, al lado de index.pck) que se baja mientras se navega hacia
## ella. Lo hace exporta_web.sh, que deja en islas/paquetes.json cuales hay, lo que pesan y su huella. En las pruebas y en el APK no hay paquetes: todo va dentro.
##   await paquetes.trae("socaire")      true cuando ya se puede poner la isla
##   paquetes.pide("socaire")            lo mismo, sin esperar
## Los cuerpos y la ropa de quien no sale en Albada (Uniforme.APARTE) van en otro, GENTE, que hace falta para cualquier otra isla: se pide al rato de empezar a jugar.

const LISTA := "res://islas/paquetes.json"
const GENTE := "gente"
const INTENTOS := 3
const PACIENCIA := 45.0        ## segundos sin que llegue nada antes de volver a intentarlo

static var _lista: Dictionary

var _bajando := {}             ## isla -> HTTPRequest
var _fallo := {}               ## isla -> no ha habido manera


static func lista() -> Dictionary:
	if _lista.is_empty() and FileAccess.file_exists(LISTA):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(LISTA))
		_lista = d if d is Dictionary else {}
	return _lista


## Hay isla: dentro del juego o en su paquete
static func existe(isla: String) -> bool:
	return IslaDatos.hay(isla) or lista().has(isla)


## Ese paquete ya esta puesto, o venia dentro
static func esta(cual: String) -> bool:
	return ResourceLoader.exists("res://personaje/%s.glb" % Uniforme.APARTE[0]) if cual == GENTE else IslaDatos.hay(cual)


## Todo lo que hace falta para pisar esa isla
static func suyos(isla: String) -> Array[String]:
	return [isla] if isla == Islas.PRIMERA else [isla, GENTE]


static func completa(isla: String) -> bool:
	return suyos(isla).all(esta)


## Parte bajada, de 0 a 1
func lleva(isla: String) -> float:
	var van := 0.0
	var son := 0.0
	for cual in suyos(isla):
		if lista().has(cual):
			var b := float(lista()[cual]["bytes"])
			var q: HTTPRequest = _bajando.get(cual)
			son += b
			van += b if esta(cual) else float(q.get_downloaded_bytes()) if q != null else 0.0
	return clampf(van / son, 0.0, 1.0) if son > 0.0 else 1.0


func pide(isla: String) -> void:
	for cual in suyos(isla):
		if not esta(cual) and lista().has(cual) and not _bajando.has(cual):
			_baja(cual)


## La gente, por adelantado: con el juego ya en marcha
func pide_la_gente() -> void:
	if not esta(GENTE) and lista().has(GENTE) and not _bajando.has(GENTE):
		_baja(GENTE)


func trae(isla: String) -> bool:
	for cual in suyos(isla):
		_fallo.erase(cual)
	pide(isla)
	while suyos(isla).any(func(cual: String) -> bool: return not esta(cual) and not _fallo.has(cual) and _bajando.has(cual)):
		await get_tree().process_frame
	return completa(isla)


func _baja(isla: String) -> void:
	var f: Dictionary = lista()[isla]
	var url := str(JavaScriptBridge.eval("new URL('islas/%s.pck?v=%s', location.href).href" % [isla, f["huella"]], true))
	for vez in INTENTOS:
		var q := HTTPRequest.new()
		q.timeout = 0.0
		q.accept_gzip = false      # GitHub Pages los manda comprimidos y el navegador ya los abre; si no, Godot lo intentaba otra vez y no llegaba ninguna isla
		add_child(q)
		_bajando[isla] = q
		var r: Array = [HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray()]
		if q.request(url) == OK:
			_vigila(q)
			r = await q.request_completed
		q.queue_free()
		var datos: PackedByteArray = r[3]
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 and datos.size() == int(f["bytes"]) and _pon(isla, datos):
			_bajando.erase(isla)
			return
		await get_tree().create_timer(1.0 + vez, true, false, true).timeout
	_bajando.erase(isla)
	_fallo[isla] = true


## Una descarga que se queda a medias no avisa: si en un buen rato no llega nada, se corta y se empieza otra vez
func _vigila(q: HTTPRequest) -> void:
	var antes := -1
	while is_instance_valid(q) and not q.is_queued_for_deletion():
		await get_tree().create_timer(PACIENCIA, true, false, true).timeout
		if not is_instance_valid(q) or q.is_queued_for_deletion():
			return
		if q.get_downloaded_bytes() == antes:
			q.cancel_request()
			q.request_completed.emit(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())
			return
		antes = q.get_downloaded_bytes()


## En memoria y no en user://, que en la web se copia entero a la base de datos del navegador; de no volver a bajarlo ya se encarga su cache
func _pon(isla: String, datos: PackedByteArray) -> bool:
	var sitio := "/tmp/%s.pck" % isla
	var a := FileAccess.open(sitio, FileAccess.WRITE)
	if a == null:
		return false
	a.store_buffer(datos)
	a.close()
	return ProjectSettings.load_resource_pack(sitio) and esta(isla)
