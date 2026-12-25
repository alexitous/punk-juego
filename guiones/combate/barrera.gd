class_name Barrera
extends Node3D
## Obstaculo creado por una fruta: ningun personaje ni proyectil lo atraviesa. Cada forma (domo, muro) dice como.

const GRUPO := "barreras"

var duenno: Luchador          ## quien la crea: a el no le estorba
var paradas := 0              ## ataques detenidos
var choque: Choque.Ataque     ## ficha de la que ademas es un ataque (muro lanzado, tenaza): contra otro ataque no para, decide el poder

var _roce := {}
var _primero := true


func _enter_tree() -> void:
	add_to_group(GRUPO)


func bloquea() -> bool:
	return true


func es_ataque() -> bool:
	return choque != null and Choque.activo


## Posicion corregida de un cuerpo de ese radio, que no puede quedar dentro
func expulsa(pos: Vector3, _radio: float) -> Vector3:
	return pos


## Primer punto en que algo que va de `a` a `b` toca la barrera: {} o {"punto", "normal"}
func corta(_a: Vector3, _b: Vector3, _radio: float) -> Dictionary:
	return {}


func impacto(_punto: Vector3, _fuerza := 1.0) -> void:
	paradas += 1


# lo comun a las que son un pilar: `expulsa` y `corta` de un cilindro clavado en el suelo

func _fuera_del_pilar(pos: Vector3, radio_: float, ancho: float, alto: float) -> Vector3:
	var d := Vector2(pos.x - global_position.x, pos.z - global_position.z)
	var tope := ancho + radio_
	if pos.y > alto * 0.8 or d.length_squared() >= tope * tope:
		return pos
	d = d.normalized() if d.length() > 0.01 else Vector2(0.0, 1.0)
	return Vector3(global_position.x + d.x * tope, pos.y, global_position.z + d.y * tope)


func _corta_el_pilar(a: Vector3, b: Vector3, radio_: float, ancho: float, alto: float) -> Dictionary:
	var r := ancho + radio_
	var o := Vector2(a.x - global_position.x, a.z - global_position.z)
	var d := Vector2(b.x - a.x, b.z - a.z)
	var t := 0.0
	if o.length_squared() > r * r:
		var aa := d.length_squared()
		var bb := o.dot(d)
		var det := bb * bb - aa * (o.length_squared() - r * r)
		if aa < 1e-9 or det < 0.0:
			return {}
		t = (-bb - sqrt(det)) / aa
		if t < 0.0 or t > 1.0:
			return {}
	var p := a.lerp(b, t)
	if p.y > alto + radio_ or p.y < -0.1:
		return {}
	var n := Vector3(p.x - global_position.x, 0.0, p.z - global_position.z)
	n = n.normalized() if n.length() > 0.01 else Vector3.BACK
	return {"punto": Vector3(global_position.x, p.y, global_position.z) + n * ancho * 0.75, "normal": n}


## Llamar en cada paso de fisica: saca de la barrera a todos menos a su duenno y a los de `salvo`
func aparta(salvo: Array[Luchador] = []) -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == duenno or e in salvo:
			continue
		var p := expulsa(e.global_position, e.radio)
		if p.is_equal_approx(e.global_position):
			continue
		var fuera := p - e.global_position
		fuera.y = 0.0
		fuera = fuera.normalized()
		e.global_position = p
		e.apartado(self, fuera, _primero)
		var ahora := Time.get_ticks_msec()
		if ahora - int(_roce.get(e, -9999)) > 420:
			_roce[e] = ahora
			al_rozar(e, fuera)
	_primero = false


## Un personaje empuja contra la barrera (como mucho cada 0,4 s): para pintar el contacto
func al_rozar(_e: Luchador, _fuera: Vector3) -> void:
	pass


## Hay una barrera de otro, o una pared, entre los dos puntos. Solo mira: no cuenta como golpe
static func tapado(quien: Luchador, a: Vector3, b: Vector3) -> bool:
	for n in quien.get_tree().get_nodes_in_group(GRUPO):
		var q := n as Barrera
		if q.duenno != quien and q.bloquea() and not q.es_ataque() and not q.corta(a, b, 0.0).is_empty():
			return true
	return false


## Para un ataque que va de `a` a `b`. Devuelve la barrera que lo detiene, o null.
## `ficha`: la del ataque, si es de los que chocan. Entonces no lo paran las barreras que tambien son ataques: eso lo resuelve Choque
## `borde`: no es el centro, sino el borde de algo ancho. Ese puede rozar las casas: si no, pegado a una pared se perderia
static func detiene(arbol: SceneTree, a: Vector3, b: Vector3, radio_: float, de: Luchador, fuerza := 1.0, ficha: Choque.Ataque = null, borde := false) -> Barrera:
	for n in arbol.get_nodes_in_group(GRUPO):
		var q := n as Barrera
		if q.duenno == de or not q.bloquea() or (ficha != null and ficha.poder > 0 and q.es_ataque()) or (borde and q is Muralla):
			continue
		var c := q.corta(a, b, radio_)
		if not c.is_empty() and q is Muralla:
			c = (q as Muralla).encaja(c, a, b, de, ficha)
		if not c.is_empty():
			q.impacto(c["punto"], fuerza)
			Sonido.topa(q, c["punto"], fuerza, ficha)
			return q
	return null
