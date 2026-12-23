extends "res://pruebas/base_prueba.gd"
## Lo comun a las pruebas de la fruta Siesta


func _prepara() -> Jugador:
	var j: Jugador = juego.jugador
	await _come("siesta")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true     # si no, el primer toque despertaria tambien a los de la prueba
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	return j


func _pulsa(i: int, cuadros := 3) -> void:
	_toca(1, juego.botonera.centro(i), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(i), false)


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


## Nada de la fruta en la escena
func _nada() -> bool:
	for c: String in ["SiestaAlmohadon", "SiestaPlumas", "SiestaAro", "SiestaSueno", "SiestaZetas", "SiestaManta", "SiestaRebano", "SiestaReloj", "SiestaTimbre", "Apunte"]:
		if _cuantas(c) > 0:
			print("      queda ", c)
			return false
	return true


func _sueno(e: Luchador) -> SiestaSueno:
	for n in e.get_children():
		if n is SiestaSueno and not n.is_queued_for_deletion() and n._fin < 0.0:
			return n
	return null


func _lejos(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()


func _aparta(lista: Array) -> void:
	for e: Enemigo in lista:
		e.global_position = Vector3(juego.enemigos.find(e) * 3.0, 0, 70)
		e.despierto = false
		e.empuje = Vector3.ZERO


## Domo de un enemigo, para ver que lo para
func _domo(de: Luchador) -> Domo:
	var d := Domo.new()
	d.duenno = de
	juego.add_child(d)
	return d
