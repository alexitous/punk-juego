extends "res://pruebas/base_prueba.gd"
## Lo que comparten las pruebas de la fruta Abismo.

var j: Jugador
var b: Botonera


## Come la fruta, aparta a los dos enemigos de siempre y deja la camara mirando hacia -Z
func _prepara() -> void:
	j = juego.jugador
	b = juego.botonera
	await _espera(20)
	await _come("abismo")
	_toca(1, Vector2(b.size.x * 0.5, b.size.y * 0.35), true)
	await _espera(2)
	_toca(1, Vector2(b.size.x * 0.5, b.size.y * 0.35), false)
	await _espera(2)
	for e: Enemigo in juego.enemigos:
		_aparta(e)
	await _mira(0.0)


func _aparta(e: Enemigo) -> void:
	e.despierto = false
	e.global_position = Vector3(0, 0, 70 + 2 * juego.enemigos.find(e))
	e.reset_physics_interpolation()
	if e == juego.enemigos[0]:   # si el primero duerme, cada toque despierta a todos
		e.despierto = true
		e.set_physics_process(false)


func _mira(guinada: float, cabeceo := 0.20, distancia := 3.6) -> void:
	juego.camara.guinada = guinada
	juego.camara.cabeceo = cabeceo
	juego.camara.distancia = distancia
	j.rumbo = guinada + PI
	await _espera(3)


## Enemigo quieto a `lejos` metros y `grados` a la izquierda de donde mira la camara
func _planton(lejos: float, grados := 0.0, tipo := Enemigo.Tipo.PEGADOR) -> Enemigo:
	return _enemigo(tipo, _sitio(lejos, grados), false)


func _sitio(lejos: float, grados := 0.0) -> Vector3:
	var a: float = juego.camara.guinada + PI + deg_to_rad(grados)
	return Vector3(j.global_position.x + sin(a) * lejos, 0.0, j.global_position.z + cos(a) * lejos)


## Lo deja sano y quieto en su sitio
func _repone(e: Enemigo, lejos: float, grados := 0.0) -> void:
	e.vida = e.vida_maxima
	e.empuje = Vector3.ZERO
	e.global_position = _sitio(lejos, grados)
	e.reset_physics_interpolation()


func _pulsa(i: int, cuadros := 3) -> void:
	_toca(1, b.centro(i), true)
	await _espera(cuadros)
	_toca(1, b.centro(i), false)


func _lejos(e: Node3D, de: Vector3) -> float:
	return Vector2(e.global_position.x - de.x, e.global_position.z - de.z).length()


## Nodos de la fruta que siguen en escena
func _restos() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n.get_script() != null and String(n.get_script().get_global_name()).begins_with("Abismo"))


func _pieza(clase: String) -> Node:
	for n in _restos():
		if n.get_script().get_global_name() == clase and not n.is_queued_for_deletion():
			return n
	return null


## Un domo ajeno alrededor de un enemigo
func _domo_de(e: Luchador) -> Domo:
	var d := Domo.new()
	d.duenno = e
	juego.add_child(d)
	return d


## Una pared del escenario, de cinco metros, a esa distancia por delante
func _pared(lejos: float) -> StaticBody3D:
	var p := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	(f.shape as BoxShape3D).size = Vector3(5.0, 5.0, 0.4)
	p.add_child(f)
	p.position = _sitio(lejos) + Vector3.UP * 2.5
	juego.add_child(p)
	return p


## Nada puesto en el jugador ni en el enemigo
func _libre(e: Luchador) -> bool:
	return not e.preso and not e.retiene and not e.intocable and e.aplomo == 1.0 and e.encaja == 1.0 and is_equal_approx(e.radio, 0.34) and is_inf(e.techo)


## Camara y brazos como estaban
func _suelto() -> bool:
	return is_nan(j.apunta) and j._postura_meta == 0.0 and juego.camara.aleja == 0.0 and juego.camara.lado == 0.0
