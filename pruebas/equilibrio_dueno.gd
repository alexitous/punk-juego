extends "res://pruebas/equilibrio.gd"
## Lo que cuesta ganarle al dueno de una isla segun el nivel con que se llega. Quien juega lo lleva la cabeza de un rival con sus frutas y sus talentos, se cura
## como el jugador y no se aparta de lo que ella canta: una persona que lea los avisos sale mejor parada, y una que se quede quieta, peor.
## godot --headless --path . --fixed-fps 60 -s pruebas/equilibrio_dueno.gd -- --escenario equilibrio <carpeta> <duelos por nivel> <parte> <de cuantas>
## NIVELES=5,6,7  PESA=1.3 (multiplica lo que pegan todas)  VIDA=150  prueban otros numeros

const CON := [4, 5, 6, 7, 8, 10]
const DEMASIADO := 180.0       ## segundos


func _corre(_carpeta: String, cuantos: int, parte: int, partes: int, _solo: String) -> void:
	juego = load("res://escenas/principal.tscn").instantiate()
	root.add_child(juego)
	current_scene = juego
	RenderingServer.render_loop_enabled = false
	for k in 10:
		await process_frame
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	juego.jugador.global_position = Vector3(0, 0, 400)
	juego.jugador.oculto = true
	for n: Node in [juego.jugador, juego.botonera, juego.seleccion, juego.marcador, juego.minimapa, juego.camara, juego.barra_dueno]:
		n.process_mode = Node.PROCESS_MODE_DISABLED
	juego.set_process(false)
	var b := Duelista.new()
	b.bando = 10
	b.primera = FRUTAS[0]
	b.position = Vector3(0, 0, 4)
	b.pelea = false
	juego.add_child(b)
	juego.bots.append(b)
	_dos.append(b)
	for k in 10:
		await process_frame
	_base.assign(juego.get_children())
	var niveles := CON
	if OS.get_environment("NIVELES") != "":
		niveles = Array(OS.get_environment("NIVELES").split(",")).map(func(x: String) -> int: return int(x))
	var n := 0
	for nivel: int in niveles:
		for k in cuantos:
			n += 1
			if n % partes == parte:
				await _contra_ella(nivel, k)
	quit()


func _contra_ella(nivel: int, k: int) -> void:
	seed(hash([nivel, k, 91]))
	var suyas := Ramas.TODAS.duplicate()
	suyas.shuffle()
	var fruta: String = FRUTAS[k % FRUTAS.size()]
	var b := _dos[0]
	var t := mezcla(nivel, suyas[0], suyas[1])
	_prepara(b, t, fruta, Vector3(0, 0, 6))
	b.regenera = 14.0
	b.aguante = 0.6
	var d := Pregonera.new()
	d.nivel = 7
	if OS.get_environment("PESA") != "":
		for id: String in d.pesa:
			d.pesa[id] *= float(OS.get_environment("PESA"))
	if OS.get_environment("VIDA") != "":
		d.salud = float(OS.get_environment("VIDA"))
	d.position = Vector3(0, 0, -3)
	juego.add_child(d)
	d.empieza()
	await process_frame
	b.pelea = true
	var s := 0
	var menos := 1.0
	while b.en_pie() and d.en_pie() and s < DEMASIADO * 60.0:
		await process_frame
		s += 1
		menos = minf(menos, b.vida / b.vida_maxima)
	print("DUELO ", JSON.stringify({"nivel": nivel, "fruta": fruta, "gana": 1 if not d.en_pie() else 0, "s": snappedf(s / 60.0, 0.1), "queda": snappedf(b.vida / b.vida_maxima, 0.01), "menos": snappedf(menos, 0.01),
		"ella": snappedf(d.vida / d.vida_maxima, 0.01), "pb": b.poderio(), "pd": d.poderio(), "usa": d.usadas}))
	_calla(b)
	for i in 3:
		await process_frame
	for q in juego.get_children():
		if not q in _base:
			q.queue_free()
	for i in 2:
		await process_frame
