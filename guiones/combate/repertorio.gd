class_name Repertorio
extends RefCounted
## Lo que sabe hacer un personaje: golpes fisicos y, si ha comido una fruta prohibida, sus cinco habilidades.
## El temple (la energia de voluntad) entrara aqui como otro grupo.

enum Modo { FISICO, FRUTA }

var modo := Modo.FISICO
var fisico: Array[Tecnica] = []
var fruta: Array[Tecnica] = []
var nombre_fruta := ""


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


func cambia(a: Modo) -> bool:
	if a == modo or en_marcha() != null or (a == Modo.FRUTA and not tiene_fruta()):
		return false
	modo = a
	return true
