class_name GambitoMano
extends RefCounted
## Cuentas cortas que comparten las cinco habilidades de Gambito.


static func llano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func frente(j: Jugador) -> Vector3:
	return Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))


## Hacia el blanco, adelantandose a donde estara si se le tira algo a esa rapidez; sin blanco, al frente de la camara
static func hacia(j: Jugador, alcance: float, rapidez: float) -> Vector3:
	var e := j.blanco(alcance)
	if e == null:
		return frente(j)
	var d := llano(e.global_position - j.global_position)
	d += llano(e.velocity) * clampf(d.length() / rapidez, 0.0, 0.6) * 0.8
	return d.normalized() if d.length() > 0.05 else frente(j)


## Los de otro bando que siguen en pie y a los que se puede herir
static func rivales(quien: Luchador) -> Array[Luchador]:
	var hay: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando != quien.bando and e.en_pie():
			hay.append(e)
	return hay


## Metros, en planta, de alguien al camino de `a` a `b`
static func lejos(e: Luchador, a: Vector3, b: Vector3) -> float:
	var p := llano(e.global_position)
	return Geometry3D.get_closest_point_to_segment(p, llano(a), llano(b)).distance_to(p)


## Hay una barrera de otro entre los dos puntos. Solo mira: no cuenta como golpe
static func tapado(quien: Luchador, a: Vector3, b: Vector3) -> bool:
	for n in quien.get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno != quien and q.bloquea() and not q.es_ataque() and not q.corta(a, b, 0.0).is_empty():
			return true
	return false


## Metros libres hacia ahi antes de una pared (capa 1), como mucho `tope`. Deja `hueco` hasta ella
static func libre(quien: Luchador, desde: Vector3, dir: Vector3, tope: float, hueco := 0.5) -> float:
	var q := PhysicsRayQueryParameters3D.create(desde + Vector3.UP * 0.9, desde + Vector3.UP * 0.9 + dir * (tope + hueco), 1)
	var r := quien.get_world_3d().direct_space_state.intersect_ray(q)
	return tope if r.is_empty() else maxf(0.0, (llano(r["position"]) - llano(desde)).length() - hueco)


## Color de lo que va calado en los iconos: el del fondo del boton, que cambia con la habilidad en marcha
static func calado(activa: bool) -> Color:
	return FrutaGambito.FICHA[2] if activa else FrutaGambito.FICHA[1]
