class_name Repertorio
extends RefCounted
## Lo que sabe hacer un personaje: golpes fisicos y, si ha comido una fruta prohibida, sus cinco habilidades.
## Los talentos de una rama pueden annadir su propia postura (el sable, el fusil): van detras, con los modos 2, 3...

enum Modo { FISICO, FRUTA }

var modo: int = Modo.FISICO
var fisico: Array[Tecnica] = []
var fruta: Array[Tecnica] = []
var nombre_fruta := ""
var id_fruta := ""
var color_fruta := Color(0.16, 0.55, 0.50)
var color_activa := Color(0.76, 0.86, 0.36)
var posturas: Array[Dictionary] = []      ## las de los talentos: {"id", "nombre", "color", "activa", "tecnicas"}


func come(id: String) -> void:
	var d := Frutas.datos(id)
	for t in fruta:
		t.deja()
	id_fruta = id
	nombre_fruta = d["nombre"]
	fruta.assign(d["tecnicas"])
	color_fruta = d["color"]
	color_activa = d["activa"]


func tiene_fruta() -> bool:
	return not fruta.is_empty()


func actuales() -> Array[Tecnica]:
	return de_modo(modo)


## Las habilidades de esa postura
func de_modo(m: int) -> Array[Tecnica]:
	if m > Modo.FRUTA and m - 2 < posturas.size():
		return posturas[m - 2]["tecnicas"]
	return fruta if m == Modo.FRUTA else fisico


func todas() -> Array[Tecnica]:
	var r := fisico + fruta
	for p in posturas:
		r.append_array(p["tecnicas"])
	return r


## Los modos entre los que puede cambiar, en el orden del selector
func modos() -> Array[int]:
	var r: Array[int] = [Modo.FISICO]
	if tiene_fruta():
		r.append(Modo.FRUTA)
	for i in posturas.size():
		r.append(i + 2)
	return r


func nombre_modo(m: int) -> String:
	return posturas[m - 2]["nombre"] if m > Modo.FRUTA else ("Fruta" if m == Modo.FRUTA else "Físico")


func color_modo(m: int) -> Color:
	return posturas[m - 2]["color"] if m > Modo.FRUTA else (color_fruta if m == Modo.FRUTA else Color(0.62, 0.27, 0.20))


## El de los botones de ese modo mientras la habilidad esta en marcha
func activa_modo(m: int) -> Color:
	return posturas[m - 2]["activa"] if m > Modo.FRUTA else color_activa


## En que modo esta el boton de esa tecnica
func modo_de(t: Tecnica) -> int:
	for i in posturas.size():
		if t in posturas[i]["tecnicas"]:
			return i + 2
	return Modo.FISICO if t in fisico else Modo.FRUTA


## La postura en la que esta: "fisico", "fruta" o la de un talento
func postura() -> String:
	return posturas[modo - 2]["id"] if modo > Modo.FRUTA and modo - 2 < posturas.size() else ("fruta" if modo == Modo.FRUTA else "fisico")


## La tecnica en marcha, o null
func en_marcha() -> Tecnica:
	for t in todas():
		if t.activa:
			return t
	return null


## Lanza esa tecnica. false si hay otra en marcha o esta en recarga
func lanza(t: Tecnica, quien: Luchador) -> bool:
	var otra := en_marcha()
	if (otra != null and otra != t) or not t.puede() or not t in todas():   # si ya no es suya, nadie la acabaria: se quedaria intocable o preso
		return false
	var nueva := not t.activa
	Autoria.pon(quien, t.rama, t.id)
	t.pulsa(quien)
	Autoria.quita()
	(quien as Jugador).lanzo_hace = 0.0
	if nueva and (t.activa or t.recarga > 0.0):
		Sonido.lanza(quien, t)
	if quien.dotes != null and nueva and (t.activa or t.recarga > 0.0):   # si no ha llegado a salir, no cuenta
		quien.dotes.lanzada(t)
	return true


func cambia(a: int) -> bool:
	if a == modo or en_marcha() != null or not a in modos():
		return false
	modo = a
	return true
