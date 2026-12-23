extends Node
## Prueba automatica: toca la pantalla como lo harian dos pulgares, guarda capturas y comprueba el resultado.
## xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 -- --prueba [carpeta]

var juego: Node
var _dir := "/tmp/punk"
var _fallos := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--prueba")
	if i >= 0 and i + 1 < a.size():
		_dir = a[i + 1]
	DirAccess.make_dir_recursive_absolute(_dir)
	RenderingServer.render_loop_enabled = false
	_corre()


func _toca(indice: int, p: Vector2, baja: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = indice
	e.position = p
	e.pressed = baja
	Input.parse_input_event(e)


func _mueve(indice: int, de: Vector2, a: Vector2, pasos: int) -> void:
	for k in range(1, pasos + 1):
		var e := InputEventScreenDrag.new()
		e.index = indice
		e.position = de.lerp(a, float(k) / pasos)
		e.relative = (a - de) / pasos
		Input.parse_input_event(e)
		await get_tree().process_frame


func _espera(cuadros: int) -> void:
	for k in cuadros:
		await get_tree().process_frame


func _foto(nombre: String) -> void:
	# solo se dibuja para las fotos: en un servidor sin tarjeta grafica cada imagen cuesta segundos
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, nombre])
	RenderingServer.render_loop_enabled = false
	print("FOTO ", nombre, " ", JSON.stringify(juego.jugador.estado()))


func _comprueba(que: String, ok: bool) -> void:
	print("OK    " if ok else "FALLO ", que)
	if not ok:
		_fallos += 1


func _corre() -> void:
	var j: Jugador = juego.jugador
	var c := Vector2(210.0, 540.0)
	await _espera(60)
	await _foto("01_quieto")
	_comprueba("parado en el origen y sobre el suelo", j.global_position.length() < 0.05 and j.rapidez == 0.0)
	# medio recorrido: anda
	_toca(0, c, true)
	await _mueve(0, c, c + Vector2(0, -50), 6)
	await _espera(110)
	await _foto("02_anda")
	_comprueba("medio joystick: anda (%.2f m/s)" % j.rapidez, j.rapidez > 0.9 and j.rapidez <= Jugador.CAMINA + 0.01)
	_comprueba("hacia el fondo de la escena", j.velocity.z < -0.8)
	# borde: trota
	await _mueve(0, c + Vector2(0, -50), c + Vector2(0, -102), 6)
	await _espera(80)
	await _foto("03_trota")
	_comprueba("joystick al borde: trota (%.2f m/s)" % j.rapidez, absf(j.rapidez - Jugador.TROTA) < 0.2)
	# mas alla: corre
	await _mueve(0, c + Vector2(0, -102), c + Vector2(0, -150), 6)
	await _espera(70)
	await _foto("04_corre")
	_comprueba("pasado el borde: corre (%.2f m/s)" % j.rapidez, absf(j.rapidez - Jugador.CORRE) < 0.2)
	# segundo pulgar: gira la camara mientras corre
	var g0: float = juego.camara.guinada
	var d := Vector2(1500.0, 330.0)
	_toca(1, d, true)
	await _mueve(1, d, d + Vector2(-560, 10), 50)
	_toca(1, d + Vector2(-560, 10), false)
	_comprueba("la camara gira con el otro pulgar (%.2f rad)" % (juego.camara.guinada - g0), absf(juego.camara.guinada - g0) > 1.5)
	await _espera(30)
	await _foto("05_gira")
	# hacia la camara
	await _mueve(0, c + Vector2(0, -150), c + Vector2(0, 100), 10)
	await _espera(70)
	await _foto("06_de_frente")
	var p0 := j.global_position
	await _mueve(0, c + Vector2(0, 100), c + Vector2(100, 0), 8)
	await _espera(60)
	await _foto("07_de_lado")
	_comprueba("se desplaza al girar (%.1f m)" % p0.distance_to(j.global_position), p0.distance_to(j.global_position) > 2.0)
	_toca(0, c + Vector2(100, 0), false)
	await _espera(60)
	await _foto("08_para")
	_comprueba("al soltar se para", j.rapidez == 0.0)
	_comprueba("no se ha hundido ni flota (y=%.3f)" % j.global_position.y, absf(j.global_position.y) < 0.02)
	print("RESULTADO ", "TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	get_tree().quit(1 if _fallos else 0)
