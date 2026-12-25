extends "res://pruebas/base_prueba.gd"
## Cuanto procesador gasta una pelea en la villa, por cuadro y sin contar el dibujo. Para saber que pesa se quitan cosas de una en una:
##   QUITA=arbol,muelles,hud,mente,bots,villa,seleccion,sonido   SEGUNDOS=<simulados>   SEMILLA=<n>
## Cuenta el tiempo de procesador del proceso (/proc/self/stat), no el del reloj: da igual lo ocupada que este la maquina

func _tics() -> float:
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	var c := f.get_line().get_slice(") ", 1).split(" ")
	return (c[11].to_float() + c[12].to_float()) * 10.0      # ms


func _corre() -> void:
	_con_marines()
	var quita := OS.get_environment("QUITA").split(",", false)
	var j: Jugador = juego.jugador
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	if "villa" not in quita:
		juego.pon_villa()
	if "bots" not in quita:
		await juego._salen_los_bots()
		for b: Bot in juego.bots:
			b.pelea = "mente" not in quita
	await _espera(30)
	for q: Jugador in [j] + juego.bots:
		if "arbol" in quita:
			q._arbol.active = false
		if "muelles" in quita and q._muelles:
			q._muelles.active = false
	if "hud" in quita:
		juego.botonera.visible = false
		juego.botonera.set_process(false)
	if "seleccion" in quita:
		juego.seleccion.set_process(false)
		juego.seleccion.set_physics_process(false)
	if "sonido" in quita:
		Sonido.uno.queue_free()
	else:
		Sonido.cinta = []      # con sus mensajes, como en la web
	await _espera(200)
	var n := 60 * (int(OS.get_environment("SEGUNDOS")) if OS.get_environment("SEGUNDOS") != "" else 60)
	var a := _tics()
	var fis := 0.0
	var pro := 0.0
	for k in n:
		await get_tree().process_frame
		j.vida = 100.0
		fis += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		pro += Performance.get_monitor(Performance.TIME_PROCESS)
	print("GASTO quita %-28s %.3f ms de procesador por cuadro | fisica %.3f, proceso %.3f" % [quita, (_tics() - a) / n, fis / n * 1000.0, pro / n * 1000.0])
