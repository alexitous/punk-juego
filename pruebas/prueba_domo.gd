extends Node
## Comprueba la fruta Panal con toques de verdad: nada atraviesa el domo, dura lo que dura el dedo, se anda con el
## y no deja lanzar otra cosa.  xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 -- --domo [carpeta]

var juego: Node
var _dir := "/tmp/domo"
var _fallos := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--domo")
	if i >= 0 and i + 1 < a.size():
		_dir = a[i + 1]
	DirAccess.make_dir_recursive_absolute(_dir)
	seed(5)
	RenderingServer.render_loop_enabled = false
	_corre()


func _toca(indice: int, p: Vector2, baja: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = indice
	e.position = get_window().get_final_transform() * p
	e.pressed = baja
	Input.parse_input_event(e)


func _mueve(indice: int, de: Vector2, a: Vector2, pasos: int) -> void:
	for k in range(1, pasos + 1):
		var e := InputEventScreenDrag.new()
		e.index = indice
		e.position = get_window().get_final_transform() * de.lerp(a, float(k) / pasos)
		e.relative = (a - de) / pasos
		Input.parse_input_event(e)
		await get_tree().process_frame


func _espera(cuadros: int) -> void:
	for k in cuadros:
		await get_tree().process_frame


func _foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, nombre])
	RenderingServer.render_loop_enabled = false
	print("FOTO ", nombre, " ", JSON.stringify(juego._estado()))


func _comprueba(que: String, ok: bool) -> void:
	print("OK    " if ok else "FALLO ", que)
	if not ok:
		_fallos += 1


func _domo() -> Domo:
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		if (n as Barrera).bloquea():
			return n
	return null


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	var peg: Enemigo = juego.enemigos[0]
	await _espera(40)
	await _foto("01_inicio")
	_comprueba("empieza en modo fruta con cinco huecos", j.repertorio.modo == Repertorio.Modo.FRUTA and j.repertorio.actuales().size() == 5)
	# sin domo los enemigos hacen dano
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -40), 4)
	await _espera(20)
	_toca(0, joy + Vector2(0, -40), false)
	var v0 := j.vida
	var minima := j.vida
	for k in 420:
		await get_tree().process_frame
		minima = minf(minima, j.vida)
	_comprueba("sin domo, los enemigos hacen dano (%.0f -> %.0f)" % [v0, minima], minima < v0 - 5.0)
	await _foto("02_sin_domo")
	# hueco bloqueado: no hace nada
	_toca(1, b.centro(2), true)
	await _espera(4)
	_comprueba("un hueco sin hacer no lanza nada", j.repertorio.en_marcha() == null)
	await _foto("03_bloqueado")
	_toca(1, b.centro(2), false)
	# domo mantenido
	_toca(1, b.centro(0), true)
	await _espera(7)
	await _foto("04_brota")
	_comprueba("al pulsar aparece el domo", _domo() != null)
	await _espera(26)
	await _foto("05_formado")
	var antes := j.vida
	var cerca := 99.0
	var bolas_dentro := 0
	var hecha := false
	for k in 600:
		await get_tree().process_frame
		for e in juego.enemigos:
			cerca = minf(cerca, Vector2(e.global_position.x - j.global_position.x, e.global_position.z - j.global_position.z).length())
		for n in juego.get_children():
			if n is Proyectil and n.global_position.distance_to(j.global_position + Vector3.UP * Domo.CENTRO) < Domo.RADIO - 0.05:
				bolas_dentro += 1
		if _domo() and _domo()._golpes.size() > 0 and _domo()._golpes[0].w > 0.08 and _domo()._golpes[0].w < 0.16 and _domo()._fuerzas[0] > 0.9 and not hecha and k > 60:
			hecha = true
			await _foto("06_impacto")
	var dd := _domo()
	_comprueba("diez segundos con el dedo puesto y el domo sigue", dd != null)
	_comprueba("ningun enemigo entra (el mas cercano a %.2f m, radio %.2f)" % [cerca, Domo.RADIO], cerca >= Domo.RADIO + peg.radio - 0.02)
	_comprueba("ningun proyectil entra", bolas_dentro == 0)
	_comprueba("ataques parados: %d" % (dd.paradas if dd else 0), dd != null and dd.paradas >= 4)
	_comprueba("no pierde vida dentro (%.1f -> %.1f)" % [antes, j.vida], j.vida >= antes)
	# otra habilidad con el domo puesto
	_toca(2, b.caja_selector().position + Vector2(40, 38), true)
	await _espera(3)
	_toca(2, b.caja_selector().position + Vector2(40, 38), false)
	_comprueba("con el domo no se cambia de modo", j.repertorio.modo == Repertorio.Modo.FRUTA)
	# andar con el domo y empujar
	var p0 := j.global_position
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -110), 6)
	await _espera(70)
	await _foto("07_andando")
	_comprueba("se mueve con el domo puesto (%.1f m a %.1f m/s)" % [p0.distance_to(j.global_position), j.rapidez], p0.distance_to(j.global_position) > 1.5 and _domo() != null)
	_comprueba("el domo va con el", _domo() != null and Vector2(_domo().global_position.x - j.global_position.x, _domo().global_position.z - j.global_position.z).length() < 0.25)
	# girar la camara con el mismo dedo que mantiene el domo
	var g0: float = juego.camara.guinada
	await _mueve(1, b.centro(0), b.centro(0) + Vector2(-240, 0), 16)
	_comprueba("arrastrar el dedo del domo gira la camara (%.2f)" % (juego.camara.guinada - g0), absf(juego.camara.guinada - g0) > 0.6 and _domo() != null)
	_toca(0, joy + Vector2(0, -110), false)
	await _espera(20)
	await _foto("08_girado")
	# soltar
	_toca(1, b.centro(0) + Vector2(-240, 0), false)
	await _espera(9)
	await _foto("09_se_rompe")
	_comprueba("al soltar deja de proteger", _domo() == null)
	await _espera(40)
	_comprueba("y desaparece", get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
	# modo fisico
	_toca(1, b.caja_selector().position + Vector2(40, 38), true)
	await _espera(3)
	_toca(1, b.caja_selector().position + Vector2(40, 38), false)
	_comprueba("el selector pasa a fisico", j.repertorio.modo == Repertorio.Modo.FISICO and j.repertorio.actuales().size() == 1)
	peg.global_position = j.global_position + Vector3(sin(j.rumbo), 0.0, cos(j.rumbo)) * 1.2
	peg.vida = peg.vida_maxima
	for k in 5:
		_toca(1, b.centro(0), true)
		await _espera(3)
		_toca(1, b.centro(0), false)
		await _espera(12)
		if k == 1:
			await _foto("10_golpe")
		await _espera(10)
	_comprueba("los golpes hacen dano (%.0f de %.0f)" % [peg.vida, peg.vida_maxima], peg.vida < peg.vida_maxima - 10.0)
	print("RESULTADO ", "TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	get_tree().quit(1 if _fallos else 0)
