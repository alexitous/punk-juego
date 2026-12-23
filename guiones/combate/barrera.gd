class_name Barrera
extends Node3D
## Obstaculo creado por una fruta: ningun personaje ni proyectil lo atraviesa. Cada forma (domo, muro) dice como.

const GRUPO := "barreras"

var duenno: Luchador          ## quien la crea: a el no le estorba
var paradas := 0              ## ataques detenidos


func _enter_tree() -> void:
	add_to_group(GRUPO)


func bloquea() -> bool:
	return true


## Posicion corregida de un cuerpo de ese radio, que no puede quedar dentro
func expulsa(pos: Vector3, _radio: float) -> Vector3:
	return pos


## Primer punto en que algo que va de `a` a `b` toca la barrera: {} o {"punto", "normal"}
func corta(_a: Vector3, _b: Vector3, _radio: float) -> Dictionary:
	return {}


func impacto(_punto: Vector3, _fuerza := 1.0) -> void:
	paradas += 1


## Para un ataque que va de `a` a `b`. Devuelve la barrera que lo detiene, o null
static func detiene(arbol: SceneTree, a: Vector3, b: Vector3, radio_: float, de: Luchador, fuerza := 1.0) -> Barrera:
	for n in arbol.get_nodes_in_group(GRUPO):
		var q := n as Barrera
		if q.duenno == de or not q.bloquea():
			continue
		var c := q.corta(a, b, radio_)
		if not c.is_empty():
			q.impacto(c["punto"], fuerza)
			return q
	return null
