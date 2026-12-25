extends "res://pruebas/base_frutas2.gd"
## Cascaras: tres en abanico delante del rival; quien pisa una patina y cae sentado, tambien quien las tiro. Duran nueve segundos.


func _corre() -> void:
	await _prepara("macedonia", 5.0)
	await _pulsa(1)
	await _espera(40)
	var l := juego.find_children("*", "MacedoniaCascara", true, false)
	var cerca := l.map(func(n: Node3D) -> String: return "%.1f" % Comun.llano(n.global_position - a.global_position).length())
	_comprueba("tres cascaras, a %s m del rival, que no las pisa: %.0f" % [cerca, a.vida], l.size() == 3 and a.vida == a.vida_maxima)
	_comprueba("y recarga %.1f s" % _t(1).recarga, _t(1).recarga > 5.5)
	# el rival anda hacia el y pisa la de en medio
	_pon(a, Vector3(0, 0, -5.0))
	var medio: Node3D = l[1]
	a.velocity = Vector3(0, 0, 3.0)
	a.global_position = medio.global_position + Vector3(0, 0, -0.3)
	var z := a.global_position
	var caido := 0.0
	for k in 40:
		await _espera(1)
		caido = minf(caido, a._modelo.rotation.x)
	_comprueba("la pisa: 3 de dano (%.0f), patina %.1f m y cae sentado (%.1f rad)" % [90.0 - a.vida, z.distance_to(a.global_position), caido], is_equal_approx(a.vida, 87.0) and z.distance_to(a.global_position) > 1.6 and z.distance_to(a.global_position) < 4.0 and caido < -1.0)
	await _espera(40)
	_comprueba("se levanta derecho (%.2f)" % a._modelo.rotation.x, absf(a._modelo.rotation.x) < 0.01 and _cuantas("ComunTumbo") == 0 and _cuantas("MacedoniaCascara") == 2)
	# el que las tira tambien resbala, sin hacerse dano
	_pon(a, Vector3(0, 0, -30))
	juego.seleccion.elegido = null
	var otra := juego.find_children("*", "MacedoniaCascara", true, false)[0] as Node3D
	j.global_position = otra.global_position
	z = j.global_position
	caido = 0.0
	for k in 40:
		await _espera(1)
		caido = minf(caido, j.vuelco)
	_comprueba("a quien la tiro tambien le pasa (%.1f m, %.1f rad) y no pierde vida" % [z.distance_to(j.global_position), caido], caido < -1.0 and j.vida == j.vida_maxima and z.distance_to(j.global_position) > 1.0)
	await _espera(60)
	# caducan
	var antes := _cuantas("MacedoniaCascara")
	await _espera(480)
	_comprueba("a los nueve segundos ya no estan (%d, %d)" % [antes, _cuantas("MacedoniaCascara")], antes >= 1 and _cuantas("MacedoniaCascara") == 0)
	# dos tandas: seis como mucho
	for k in 3:
		_t(1).recarga = 0.0
		await _pulsa(1)
		await _espera(50)
	_comprueba("seis como mucho (%d)" % _cuantas("MacedoniaCascara"), _cuantas("MacedoniaCascara") == 6)
	await _nada_raro(1, 0)
	await _final(1, 4, 600)
