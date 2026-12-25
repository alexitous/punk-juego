extends "res://pruebas/base_prueba.gd"
## Cambiar de fruta en cualquier momento, con tres bots peleando: a mitad de una habilidad, preso, en el aire o mientras aun se preparan
## las frutas. Escribe cada paso antes de darlo: si el juego se cuelga, el ultimo renglon dice donde.
## VECES=<cambios> SEMILLA=<n>

var _hecho := 0


func _di(que: String) -> void:
	print("PASO %d %s" % [_hecho, que])


func _corre() -> void:
	_con_marines()
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	seed(int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5)
	# cambia mientras se preparan
	juego._salen_los_bots()
	for id: String in ["tinta", "geoda", "nimbo", "forja"]:
		_di("come %s mientras se preparan" % id)
		j.come(id)
		await _espera(3)
	while juego.bots.size() < 3:
		await _espera(1)
	for q: Bot in juego.bots:
		q.pelea = true
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	var veces := int(OS.get_environment("VECES")) if OS.get_environment("VECES") != "" else 150
	var peor := 0.0
	var donde := ""
	for v in veces:
		_hecho = v
		var i := randi_range(0, 4)
		var antes := j.repertorio.id_fruta
		var nueva: String = Frutas.TODAS.pick_random()
		_di("%s: pulsa %d (%s)" % [antes, i, j.repertorio.fruta[i].id])
		b._pulsa(i)
		if randf() < 0.5:
			_joystick(Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)))
		await _espera(randi_range(0, 70))
		if randf() < 0.4:
			_di("suelta %d" % i)
			b._suelta(i)
			await _espera(randi_range(0, 30))
		var t := Time.get_ticks_usec()
		_di("cambia de %s a %s con %s en marcha" % [antes, nueva, j.repertorio.en_marcha().id if j.repertorio.en_marcha() else "nada"])
		j.come(nueva)
		var tarda := (Time.get_ticks_usec() - t) / 1000.0
		if tarda > peor:
			peor = tarda
			donde = "%s -> %s" % [antes, nueva]
		b._suelta(i)
		_joystick(Vector2.ZERO)
		await _espera(randi_range(1, 25))
		if v % 5 == 4 and not await _se_mueve(j):
			_comprueba("tras %d cambios el jugador sigue pudiendo andar (%s)" % [v + 1, _como_esta(j)], false)
			return
	_di("fin")
	await _espera(600)
	_comprueba("%d cambios de fruta sin colgarse; el mas lento, %.1f ms (%s)" % [veces, peor, donde], true)
	_comprueba("el jugador queda libre (preso %s, tempo %.2f, intocable %s, oculto %s, techo %s, aire %s)" % [j.preso, j.tempo, j.intocable, j.oculto, j.techo, j._aire_meta], not j.intocable and not j.oculto and is_nan(j.apunta) and j.repertorio.en_marcha() == null)
	var p := j.global_position
	_joystick(Vector2(0.0, -1.0))
	await _espera(90)
	_comprueba("y anda (%.1f m)" % p.distance_to(j.global_position), p.distance_to(j.global_position) > 1.0 or j.preso or j._aturdido > 0.0)


## El joystick solo hace caso si hay un dedo encima
func _joystick(v: Vector2) -> void:
	juego.entrada._dedo = 7 if v != Vector2.ZERO else -1
	juego.entrada.vector = v


## Con el joystick puesto anda en algun momento de los siguientes diez segundos
func _se_mueve(j: Jugador) -> bool:
	for k in 20:
		var p := j.global_position
		_joystick(Vector2(0.0, -1.0).rotated(k * 1.3))
		await _espera(30)
		_joystick(Vector2.ZERO)
		if p.distance_to(j.global_position) > 0.25 and j.rapidez > 1.0:
			return true
	return false


func _como_esta(j: Jugador) -> String:
	var otros := juego.get_children().filter(func(n: Node) -> bool: return n.get_script() != null and not n is Luchador).map(func(n: Node) -> String: return str((n.get_script() as Script).get_global_name()))
	return "vida %.0f preso %s aturdido %.2f tempo %.2f freno %.2f durante %.2f apunta %s encarar %s rapidez %.2f velocidad %s sitio %s sentido %s fisica %s en marcha %s; en la escena %s" % [j.vida, j.preso, j._aturdido, j.tempo, j._freno, j._freno_t, j.apunta, j._encarar, j.rapidez, j.velocity, j.global_position, j._sentido, j.is_physics_processing(), j.repertorio.en_marcha().id if j.repertorio.en_marcha() else "nada", otros]
