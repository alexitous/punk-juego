class_name Repertorio
extends RefCounted
## Lo que sabe hacer un personaje: golpes fisicos y, si ha comido una fruta prohibida, sus cinco habilidades.
## El temple (la energia de voluntad) entrara aqui como otro grupo.

enum Modo { FISICO, FRUTA }

var modo := Modo.FISICO
var fisico: Array[Tecnica] = []
var fruta: Array[Tecnica] = []
var nombre_fruta := ""
var id_fruta := ""
var color_fruta := Color(0.16, 0.55, 0.50)
var color_activa := Color(0.76, 0.86, 0.36)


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
	return fruta if modo == Modo.FRUTA else fisico


func todas() -> Array[Tecnica]:
	return fisico + fruta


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
	t.pulsa(quien)
	(quien as Jugador).lanzo_hace = 0.0
	return true


func cambia(a: Modo) -> bool:
	if a == modo or en_marcha() != null or (a == Modo.FRUTA and not tiene_fruta()):
		return false
	modo = a
	return true
