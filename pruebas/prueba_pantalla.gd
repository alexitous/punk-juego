extends "res://pruebas/base_prueba.gd"
## La pantalla de los talentos con dedos de verdad: abrirla para el juego, tocar pestannas y talentos, aprender, reiniciar y cerrar. Con capturas de cada
## rama, en vertical y en horizontal: pruebas/corre.sh pantalla <carpeta> 780x1688 (o 1600x720)

var j: Jugador
var p: PantallaTalentos


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_pantalla_%d.json" % OS.get_process_id()
	Partida.borra()
	juego.empieza_carrera()
	p = juego.talentos_pantalla
	var b: BotonTalentos = juego.talentos_boton
	j.progreso.guarda = false
	for i in 3:
		juego._marine(["sable", "fusil", "sable"][i], Vector3(2.4 * (i - 1), 0, -6.0)).pelea = false
	await _espera(40)
	await _foto("1_empieza")
	_estorba(b)
	# sube de nivel en plena pelea: el aviso no la para
	j.progreso.suma(Experiencia.pide(1) + 40.0)
	await _espera(25)
	_comprueba("sube al nivel %d y se avisa sin parar el juego" % j.progreso.talentos.nivel, j.progreso.talentos.nivel == 2 and b._aviso.visible and not get_tree().paused)
	await _foto("2_nivel")
	# a media partida
	j.progreso.talentos.nivel = 26
	j.progreso.talentos.rehace()
	# con un dedo en el joystick, el boton la abre y el joystick se suelta
	_toca(5, Vector2(150, juego.entrada.size.y - 200), true)
	await _espera(3)
	await _pulsa(b.caja().get_center())
	_comprueba("el boton abre la pantalla y el juego se para", p.abierta and get_tree().paused and not b._aviso.visible)
	_comprueba("y el joystick queda suelto (%s)" % juego.entrada.vector, juego.entrada.vector == Vector2.ZERO)
	_toca(5, Vector2(150, juego.entrada.size.y - 200), false)
	await _espera(3)
	_medidas()
	var nombres := []
	for i in Ramas.TODAS.size():
		await _pulsa(p.caja_pestanna(i).get_center())
		nombres.append(Ramas.TODAS[p._rama].CORTO)
	_comprueba("cada pestaña lleva a su rama %s" % [nombres], nombres == Ramas.TODAS.map(func(r: Script) -> String: return r.CORTO))
	# aprende el sable y sigue por su rama, con el dedo
	var sitio := Ramas.TODAS.find(RamaEspadas)
	await _pulsa(p.caja_pestanna(sitio).get_center())
	for id: String in ["sable", "afilar", "afilar", "embestida", "ligera", "muneca"]:
		await _pulsa(p.centro(id))
		await _pulsa(p.caja_aprende().get_center())
	var t := j.progreso.talentos
	_comprueba("tocando se aprende: %s y quedan %d puntos" % [t.rangos, t.libres()], t.rangos == {"sable": 1, "afilar": 2, "embestida": 1, "ligera": 1, "muneca": 1} and t.libres() == 19)
	await _pulsa(p.centro("pesada"))
	await _pulsa(p.caja_aprende().get_center())
	_comprueba("el camino cerrado no se aprende: %s" % t.pega("pesada"), not t.tiene("pesada") and t.pega("pesada") != "")
	await _pulsa(p.centro("quite"))
	await _pulsa(p.caja_aprende().get_center())
	await _pulsa(p.centro("compas"))
	await _foto("3_espadas")
	# las demas, a medio hacer, para verlas
	t.sigue_plan(["pulso", "nudillos", "oido", "reflejo", "mandato"], 10)
	t.sigue_plan(["hueso", "pulpa", "madura"], 5)
	for par in [["temple", "presencia"], ["fuego", "fusil"], ["fruta", "semilla"]]:
		await _pulsa(p.caja_pestanna(Ramas.TODAS.find(Ramas.rama(StringName(par[0])))).get_center())
		await _pulsa(p.centro(par[1]))
		await _foto("4_" + par[0])
	await _tres_ramas(t)
	# reiniciar pide confirmarlo
	await _pulsa(p.caja_reinicia().get_center())
	_comprueba("el primer toque en Reiniciar solo pregunta", t.gastados() > 0 and p._seguro)
	await _pulsa(p.caja_reinicia().get_center())
	_comprueba("y el segundo devuelve los %d puntos" % t.libres(), t.gastados() == 0 and t.libres() == 25)
	await _pulsa(p.caja_cierra().get_center())
	_comprueba("la cruz la cierra y el juego sigue", not p.abierta and not get_tree().paused)
	# todos los textos caben en su ficha, y todo se puede tocar
	await _caben()
	# con el sable, el fusil y muchos talentos: lo que se ve jugando
	t.nivel = 60
	t.rehace()
	t.sigue_plan(["sable", "fusil", "pulso", "hueso"] + RamaEspadas.TALENTOS.keys())
	await _espera(10)
	await _foto("5_cuatro_posturas")
	await _selector()
	Partida.borra()
	Partida.archivo = "user://partida.json"


## Temple, con las tres ramas a la vista: recien abierta, a medias y entera
func _tres_ramas(t: Talentos) -> void:
	var antes := t.rangos.duplicate()
	var nivel := t.nivel
	await _pulsa(p.caja_pestanna(Ramas.TODAS.find(RamaTemple)).get_center())
	t.reinicia()
	await _pulsa(p.centro("oido"))
	await _foto("6_temple_vacio")
	await _pulsa(p.centro("mandato"))
	_comprueba("Conquistador está cerrado al empezar: %s" % t.pega("mandato"), t.pega("mandato") != "")
	for id: String in ["pulso", "nudillos", "nudillos", "nudillos", "oido", "reflejo", "reflejo", "reflejo", "mandato"]:
		await _pulsa(p.centro(id))
		await _pulsa(p.caja_aprende().get_center())
	_comprueba("y se abre con cuatro puntos en cada una de las otras: %s" % [t.rangos], t.tiene("mandato"))
	await _foto("7_temple_abre")
	t.nivel = 45
	t.sigue_plan(["pulso", "nudillos", "bronce", "fria", "gancho", "yunque", "plantar", "cincel"], 18)
	t.sigue_plan(["oido", "reflejo", "flaco", "sabido", "quiebro", "contra", "contrapie", "calma", "instante"], 16)
	t.sigue_plan(["presencia", "mandato", "distancia", "eco"], 9)
	await _pulsa(p.centro("instante"))
	await _foto("8_temple_medio")
	t.nivel = 100
	t.sigue_plan(RamaTemple.TALENTOS.keys())
	await _pulsa(p.centro("sello"))
	await _foto("9_temple_entero")
	t.nivel = nivel
	t.rangos = antes
	t.rehace()


## Un toque entero: baja, sube y deja que se pinte
func _pulsa(donde: Vector2) -> void:
	_toca(0, donde, true)
	await _espera(2)
	_toca(0, donde, false)
	await _espera(3)


## El boton no tapa nada de lo que ya habia
func _estorba(b: BotonTalentos) -> void:
	var q := b.caja()
	var otros := {"minimapa": juego.minimapa.caja(), "fruta": juego.botonera.caja_fruta(), "selector": juego.botonera.caja_selector(), "vida": Rect2(28, 26, minf(330.0, b.size.x * 0.42), 20),
		"joystick": Rect2(juego.entrada._reposo() - Vector2.ONE * 150.0, Vector2.ONE * 300.0)}
	for i in 5:
		otros["habilidad %d" % i] = Rect2(juego.botonera.centro(i) - Vector2.ONE * 75.0, Vector2.ONE * 150.0)
	var tapa := otros.keys().filter(func(k: String) -> bool: return q.intersects(otros[k]))
	var largo := 0.0
	for g: Array in FichaPoder.GRADOS:
		largo = maxf(largo, b._letra.get_string_size(g[1], HORIZONTAL_ALIGNMENT_LEFT, -1, BotonTalentos.LETRA).x)
	_comprueba("el grado mas largo cabe en el: %.0f de %.0f" % [largo, q.size.x - 28.0], largo <= q.size.x - 28.0)
	_comprueba("el boton mide %s y no tapa nada %s" % [q.size, tapa], tapa.is_empty() and q.size.x >= 72.0 and q.size.y >= 72.0 and Rect2(Vector2.ZERO, b.size).encloses(q))


## Nada que se toque mide menos de 72 ni se sale de la pantalla, y ningun talento pisa a otro
func _medidas() -> void:
	var todo := Rect2(Vector2.ZERO, p._hoja.size)
	var malas := []
	var cajas := {"cruz": p.caja_cierra(), "reiniciar": p.caja_reinicia(), "aprender": p.caja_aprende()}
	for i in Ramas.TODAS.size():
		cajas["pestaña %d" % i] = p.caja_pestanna(i)
	for r: Script in Ramas.TODAS:
		for id: String in r.TALENTOS:
			cajas[id] = Rect2(p.centro(id) - Vector2.ONE * PantallaTalentos.RADIO, Vector2.ONE * PantallaTalentos.RADIO * 2.0)
	for k: String in cajas:
		var q: Rect2 = cajas[k]
		if q.size.x < 72.0 or q.size.y < 72.0 or not todo.encloses(q):
			malas.append("%s %s" % [k, q])
	for r: Script in Ramas.TODAS:
		for a: String in r.TALENTOS:
			for b: String in r.TALENTOS:
				if a < b and p.centro(a).distance_to(p.centro(b)) < 72.0:
					malas.append("%s pisa a %s" % [a, b])
			for k in ["cruz", "reiniciar", "aprender", "pestaña 0"]:
				if (cajas[a] as Rect2).intersects(cajas[k]):
					malas.append("%s pisa a %s" % [a, k])
	_comprueba("todo se puede tocar con el dedo %s" % [malas], malas.is_empty())


func _caben() -> void:
	var largos := []
	var peor := 0
	for r: Script in Ramas.TODAS:
		for id: String in r.TALENTOS:
			var ancho := p.caja_ficha().size.x - 36.0
			var lineas := ceili(p._ancho(PantallaTalentos.texto(r, id), 22) / (ancho * 0.94))
			peor = maxi(peor, lineas)
			var hay := floori(((p.caja_ficha().end.y - 12.0 if p._alta() else p.caja_aprende().position.y - 78.0) - p.caja_ficha().position.y - 110.0) / 27.0) + 1
			if lineas + 2 > hay:      # el texto, al menos un numero y el aviso
				largos.append("%s (%d de %d)" % [id, lineas, hay])
	_comprueba("los textos caben en la ficha; el mas largo, %d lineas %s" % [peor, largos], largos.is_empty())
	await _espera(1)


func _selector() -> void:
	var s: Rect2 = juego.botonera.caja_selector()
	var modos: Array = j.repertorio.modos()
	_comprueba("el selector tiene %d posturas de %.0f y cabe" % [modos.size(), s.size.x / modos.size()], modos.size() == 4 and s.size.x / modos.size() >= 72.0 and s.position.x > 0.0 and s.end.x < juego.botonera.size.x)
	for i in modos.size():
		var donde := Vector2(s.position.x + s.size.x * (i + 0.5) / modos.size(), s.get_center().y)
		await _pulsa(donde)
		_comprueba("tocar %s lo pone" % j.repertorio.nombre_modo(modos[i]), j.repertorio.modo == modos[i])
