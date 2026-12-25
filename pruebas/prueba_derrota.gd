extends "res://pruebas/prueba_viaje.gd"
## Que a quien juega se le pueda tumbar: cae, no puede hacer nada, y despierta en el muelle con la vida entera, con los enemigos que quedaban y sin nada raro, este haciendo lo que
## este haciendo. PARTES=basico,muelle,frutas,seguidas. TODAS=1: cae en medio de cada habilidad de cada fruta, y no solo de una

var d: Derrota


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	d = juego.derrota
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_derrota_%d.json" % OS.get_process_id()
	Partida.borra()
	v.donde = Islas.PRIMERA
	juego.pon_isla(Islas.PRIMERA)
	juego.empieza_carrera()
	j.progreso.talentos.pon_nivel(40)
	j.progreso.talentos.libre = true
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	await _espera(6)
	var partes := OS.get_environment("PARTES").split(",", false)
	for par: Array in [["basico", _basico], ["muelle", _otra_vez], ["frutas", _en_medio_de_todo], ["seguidas", _muchas]]:
		if partes.is_empty() or par[0] in partes:
			await par[1].call()
	Partida.borra()


func _mata(de := Vector3.FORWARD) -> void:
	j.a_salvo = 0.0
	j.recibe(99999.0, de, 3.0)


func _despierta() -> bool:
	return await _hasta(func() -> bool: return not v.ocupado and j.en_pie(), 900)


func _basico() -> void:
	j.global_position = Vector3(0, 0, 4)
	j.reset_physics_interpolation()
	_mata()
	_comprueba("en las pruebas y entrenando no se le tumba: se queda con %.0f de vida" % j.vida, j.vida == 1.0 and j.en_pie())
	d.pon(j)
	j.vida = j.vida_maxima
	var m: Marine = juego._marine("sable", Vector3(0, 0, 7))
	m.pelea = true
	var en := j.progreso.encargos
	en.papeles[0] = {"tipo": "seguidos", "isla": "albada", "rama": "", "n": 9, "va": 4, "cogido": true, "parte": 0.35}
	var xp := j.progreso.total
	var nivel := j.progreso.talentos.nivel
	# con Auto puesto y un dedo en el joystick
	_toca(4, juego.auto_boton.centro(), true)
	await _espera(20)
	var iba: bool = j.piloto.puesto
	_mata()
	await _espera(2)
	_comprueba("cae al quedarse sin vida, con Auto puesto (%s), y Auto se suelta" % iba, iba and not j.en_pie() and not j.piloto.puesto and not j.puede_actuar())
	_comprueba("el tiempo se frena (%.2f)" % Engine.time_scale, Engine.time_scale < 0.5)
	await _hasta(func() -> bool: return j._caido_t > 0.45)
	_comprueba("esta en el suelo antes de que caiga el telon %s" % ["" if not v._telon.visible else "(NO)"], not v._telon.visible)
	_comprueba("tendido (%.2f)" % j.vuelco, absf(absf(j.vuelco) - PI * 0.5) < 0.12)
	await _foto("1_tendido")
	j.entrada.vector = Vector2(0, -1.5)
	var donde := j.global_position
	await _espera(10)
	j.entrada.vector = Vector2.ZERO
	_comprueba("y no se mueve aunque se toque el joystick (%.2f m)" % j.global_position.distance_to(donde), j.global_position.distance_to(donde) < 0.25)
	await _hasta(func() -> bool: return v._telon.visible and v._papel.modulate.a >= 1.0)
	await _espera(8)
	await _foto("2_telon")
	_comprueba("cae el telon: %s, %s" % [v._titulo.text, v._debajo.text], v._titulo.text == "Te han tumbado" and "Albada" in v._debajo.text)
	_comprueba("despierta", await _despierta())
	_toca(4, juego.auto_boton.centro(), false)
	await _espera(3)
	_comprueba("en el muelle, a %.1f m, con toda la vida (%.0f de %.0f) y el tiempo a su ritmo (%.1f)" % [v._lejos(), j.vida, j.vida_maxima, Engine.time_scale], v._lejos() < 1.5 and j.vida == j.vida_maxima and Engine.time_scale == 1.0)
	_comprueba("sin nada raro %s, con el que habia (%d) y sin restos %s" % [_raro(), juego.bots.size(), _restos()], _raro().is_empty() and juego.bots == [m] and _restos().is_empty())
	m.pelea = false
	_comprueba("no pierde experiencia ni nivel; el de no caer, a cero (%d)" % en.papeles[0]["va"], j.progreso.total >= xp and j.progreso.talentos.nivel >= nivel and en.papeles[0]["va"] == 0)      # >=: Auto aun puede darle a alguien antes de caer
	await _foto("3_despierta")
	var vida := j.vida
	j.recibe(20.0, Vector3.FORWARD, 1.0)
	var al_despertar := j.vida
	await _espera(roundi(60.0 * Derrota.SALVO) + 20)
	j.recibe(20.0, Vector3.FORWARD, 1.0)
	_comprueba("al despertar nada lo hiere (%.0f de %.0f), y al rato si (%.0f)" % [al_despertar, vida, j.vida], al_despertar == vida and j.vida < vida)
	j.global_position = juego.escenario.sitio_libre(Vector3(-40, 0, -6), 0.5)
	j.reset_physics_interpolation()
	await _espera(60)
	_comprueba("y al alejarse del muelle no sale nadie mas (%d)" % juego.bots.size(), juego.bots.size() == 1)


## Lo tumban con la pantalla de talentos cerrada, el mapa abierto, y dos golpes en el mismo paso
func _otra_vez() -> void:
	if not j.mortal:
		d.pon(j)
	var van := d.veces
	juego.minimapa.abre(true)
	await _espera(3)
	_mata()
	_mata(Vector3.BACK)
	j.recibe(50.0, Vector3.LEFT, 1.0)
	_comprueba("dos golpes a la vez lo tumban una sola vez", d.veces == van + 1)
	_comprueba("con el mapa abierto tambien despierta, y el mapa se cierra", await _despierta() and not juego.minimapa.abierto)
	# al borde del muelle, a punto de embarcar
	await _al_muelle()
	await _espera(4)
	_mata()
	v.embarca()
	_comprueba("tumbado no se embarca", await _despierta() and v.mar == null and v.donde == Islas.PRIMERA)
	# y embarcando, nada lo tumba
	j.a_salvo = 0.0
	await _al_muelle()
	v.embarca()
	await _espera(2)
	_mata()
	_comprueba("ni embarcando lo tumban", await _hasta(func() -> bool: return v.mar != null and not v.ocupado) and j.en_pie() and d.veces == van + 2)
	v.mar.llega.emit(Islas.PRIMERA)
	await _hasta(func() -> bool: return v.mar == null and not v.ocupado)


func _en_medio_de_todo() -> void:
	if not j.mortal:
		d.pon(j)
	var turno := 0
	for id: String in _frutas():
		await _hasta(func() -> bool: return j.repertorio.en_marcha() == null, 400)
		if not j.come(id) or j.repertorio.id_fruta != id:
			_comprueba("se pone %s" % id, false)
			continue
		turno += 1
		for k in (j.repertorio.fruta.size() if OS.get_environment("TODAS") != "" else 1):
			await _cae_en_medio(id, Repertorio.Modo.FRUTA, turno + k)


func _cae_en_medio(id: String, modo: int, turno: int) -> void:
	j.global_position = juego.escenario.sitio_libre(Vector3(0, 0, 4), 0.5)
	j.rumbo = 0.0
	j.a_salvo = 0.0
	j.reset_physics_interpolation()
	var m: Marine = juego._marine("sable", juego.escenario.sitio_libre(Vector3(0, 0, 7.5), 0.5))
	m.pelea = false
	j.repertorio.modo = modo
	await _espera(3)
	juego.seleccion.elige(m)
	var suyas: Array = j.repertorio.de_modo(modo)
	var t: Tecnica = suyas[turno % suyas.size()]
	t.recarga = 0.0
	t.pulsa(j)
	await _espera(8 + 7 * (turno % 4))
	# hay ratos en que nada le hace dano (el salto del alfil, dentro de la concha): cae en cuanto se pueda
	await _hasta(func() -> bool: return not j.intocable and j.encaja > 0.0, 400)
	var en_medio := t.id if j.repertorio.en_marcha() == t else "(ya la habia soltado) " + t.id
	_mata([Vector3.FORWARD, Vector3.BACK, Vector3.LEFT][turno % 3])
	var bien := await _despierta()
	t.suelta(j)
	await _espera(4)
	var raro := _raro()
	await _hasta(func() -> bool: return _restos().is_empty(), 240)      # las chispas de los que siguen en pie se apagan solas
	var restos := _restos()
	juego.bots.erase(m)
	m.queue_free()
	_comprueba("%s, tumbado en medio de %s: despierta como nuevo %s %s" % [id, en_medio, raro, restos], bien and raro.is_empty() and restos.is_empty() and v._lejos() < 1.6)


## Veinte veces seguidas: no se acumula nada
func _muchas() -> void:
	if not j.mortal:
		d.pon(j)
	_mata()
	await _despierta()
	await _espera(10)
	var nodos := get_tree().get_node_count()
	for k in 20:
		_mata()
		await _despierta()
	await _espera(10)
	_comprueba("tras veinte derrotas seguidas hay los mismos nodos (%d y %d)" % [nodos, get_tree().get_node_count()], absi(get_tree().get_node_count() - nodos) <= 4)
