extends Node
## Base de las pruebas: dedos de verdad, capturas y comprobaciones. Cada prueba hereda de aqui y escribe _corre().
## pruebas/corre.sh <nombre> [carpeta] [ancho x alto]   (pruebas/prueba_<nombre>.gd)

var juego: Node
var _dir := "/tmp/punk"
var _fallos := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--escenario")
	if i >= 0 and i + 2 < a.size():
		_dir = a[i + 2]
	DirAccess.make_dir_recursive_absolute(_dir)
	seed(int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5)
	RenderingServer.render_loop_enabled = false
	await _corre()
	print("RESULTADO ", "TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	get_tree().quit(1 if _fallos else 0)


func _corre() -> void:
	pass


## Los marines de antes, que atacan y vuelven, en vez de los piratas que van a lo suyo: para lo que se prueba peleando. Se llama antes de poblar la isla
func _con_marines(cuantos := 3) -> void:
	if OS.get_environment("PIDE") == "":
		OS.set_environment("PIDE", "marines=%d" % cuantos)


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


## FRUTA=<id> limita las pruebas comunes a esa fruta, este o no en la lista; sin nada, las que salen en ella
func _frutas() -> Array:
	var solo := OS.get_environment("FRUTA")
	return Frutas.TODAS if solo == "" else [solo]


func _espera(cuadros: int) -> void:
	for k in cuadros:
		await get_tree().process_frame


func _foto(nombre: String) -> void:
	if DisplayServer.get_name() == "headless":   # sin pantalla no hay que esperar a que dibuje
		return
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, nombre])
	RenderingServer.render_loop_enabled = false
	print("FOTO ", nombre, " ", JSON.stringify(juego._estado()))


## Sin pantalla: _foto no espera a nada, y hay cosas que el motor no calcula (las copias de un MultiMesh). Quien cuente cuadros despues de una foto, que espere al estado
func _en_seco() -> bool:
	return DisplayServer.get_name() == "headless"


func _comprueba(que: String, ok: bool) -> void:
	print("OK    " if ok else "FALLO ", que)
	if not ok:
		_fallos += 1


## Otro enemigo de entrenamiento, despierto o no
func _enemigo(tipo: Enemigo.Tipo, donde: Vector3, despierto := true) -> Enemigo:
	juego._enemigo(tipo, donde)
	var e: Enemigo = juego.enemigos[-1]
	e.despierto = despierto
	return e


## Pone la fruta que se va a probar
func _come(id: String) -> void:
	juego.jugador.come(id)
	await get_tree().process_frame
