extends "res://pruebas/base_prueba.gd"
## Lo comun a las pruebas de las frutas de docs/FRUTAS_NUEVAS_2.md

var j: Jugador
var a: Enemigo                 ## el rival de la prueba, quieto y dormido
var _base: Array[Node] = []


## Pone la fruta, aparta a los de siempre y deja un rival quieto a esos metros por delante
func _prepara(fruta: String, lejos := 4.0) -> void:
	j = juego.jugador
	await _come(fruta)
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true     # si no, el primer toque despertaria tambien a los de la prueba
		e.tempo = 0.0
		e.global_position = Vector3(juego.enemigos.find(e) * 3.0, 0, 70)
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.22
	j.rumbo = PI
	a = _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, -lejos), false)
	juego.seleccion.elegido = a
	await _espera(20)
	_base.assign(juego.get_children())


## Todo como al principio, con el rival a esos metros
func _limpio(lejos := 4.0, vida := 90.0) -> void:
	for t: Tecnica in j.repertorio.todas():
		t.recarga = 0.0
	j.global_position = Vector3.ZERO
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.vida = j.vida_maxima
	j.rumbo = PI
	juego.camara.guinada = 0.0
	_pon(a, Vector3(0, 0, -lejos), vida)
	juego.seleccion.elegido = a
	await _espera(8)


func _pon(e: Enemigo, donde: Vector3, vida := 90.0) -> void:
	e.global_position = donde
	e.reset_physics_interpolation()
	e.vida = vida
	e.empuje = Vector3.ZERO
	e.velocity = Vector3.ZERO
	e.preso = false
	e._freno_t = 0.0


func _pulsa(i: int, cuadros := 3) -> void:
	_toca(1, juego.botonera.centro(i), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(i), false)


## El joystick, como si hubiera un dedo puesto; con Vector2.ZERO lo suelta. Escribir en `entrada.vector` sin mas no mueve a nadie: se borra en cada cuadro
func _joystick(v: Vector2) -> void:
	j.entrada._dedo = 90 if v != Vector2.ZERO else -1
	j.entrada.vector = v


func _t(i: int) -> Tecnica:
	return j.repertorio.fruta[i]


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _primero(clase: String) -> Node:
	var l := juego.find_children("*", clase, true, false)
	return l[0] if not l.is_empty() else null


## Lo que ha quedado en la escena y no estaba. Se le da un rato para que se vaya
func _restos(espera := 0) -> Array:
	await _espera(espera)
	var l := []
	for n: Node in juego.get_children():
		if not n in _base and not n.is_queued_for_deletion() and not n is Enemigo:
			var s: Script = n.get_script()
			l.append(String(s.get_global_name()) if s != null else n.get_class())
	return l


## Ni el jugador ni el rival se quedan con nada puesto
func _puesto() -> String:
	var l := []
	for e: Luchador in [j, a]:
		var de := "yo" if e == j else "el"
		for que: String in ["preso", "intocable", "oculto", "retiene"]:
			if e.get(que):
				l.append("%s %s" % [de, que])
		if e.encaja != 1.0 or e.aplomo != 1.0 or not is_inf(e.techo):
			l.append("%s encaja %.1f aplomo %.1f techo %.1f" % [de, e.encaja, e.aplomo, e.techo])
	if j.repertorio.en_marcha() != null:
		l.append("sigue " + j.repertorio.en_marcha().id)
	if not is_nan(j.apunta) or j._postura_meta > 0.0 or j._aire_meta > 0.0 or not j._modelo.visible:
		l.append("postura")
	if absf(j.camara.aleja) > 0.01 or absf(j.camara.lado) > 0.01:
		l.append("camara")
	if absf(j.vuelco) > 0.01:
		l.append("vuelco")
	return ", ".join(l)


## Domo de un rival, para ver que lo para
func _domo(de: Luchador) -> Domo:
	var d := Domo.new()
	d.duenno = de
	juego.add_child(d)
	return d


## Corre hasta que pase algo o se acabe el tiempo. Devuelve los cuadros, o -1
func _hasta(que: Callable, tope := 240) -> int:
	for k in tope:
		if que.call():
			return k
		await _espera(1)
	return -1


## Que soltar nada mas pulsar no rompa nada, y que con esta en marcha no salga otra
func _nada_raro(i: int, otra: int) -> void:
	await _limpio()
	await _pulsa(i, 1)
	await _espera(2)
	var en := j.repertorio.en_marcha()
	if en != null:
		juego.botonera._pulsa(otra)
		await _espera(2)
		_comprueba("mientras dura no sale otra (%s)" % _t(otra).id, not _t(otra).activa)
		juego.botonera._suelta(otra)
	await _hasta(func() -> bool: return j.repertorio.en_marcha() == null, 400)
	_comprueba("soltarla nada mas pulsar no la deja puesta (%s)" % _puesto(), j.repertorio.en_marcha() == null)


## El final de todas: nada en la escena, nada puesto, y cambiar de fruta a medias tampoco lo deja
func _final(i: int, dedo := 6, espera := 420) -> void:
	await _espera(espera)
	var quedan := await _restos()
	_comprueba("al acabar no queda nada: %s %s" % [quedan, _puesto()], quedan.is_empty() and _puesto() == "")
	var id := j.repertorio.id_fruta
	await _limpio()
	juego.botonera._pulsa(i)
	await _espera(dedo)
	juego.botonera._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _hasta(func() -> bool: return j.repertorio.en_marcha() == null, 400)
	j.come("panal")
	await _espera(espera)
	quedan = await _restos()
	_comprueba("cambiar de fruta con ella recien usada no deja nada: %s %s" % [quedan, _puesto()], quedan.is_empty() and _puesto() == "")
	await _come(id)
