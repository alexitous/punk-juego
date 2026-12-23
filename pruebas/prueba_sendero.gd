extends "res://pruebas/base_prueba.gd"
## Sendero: sube, corre por el aire con una baldosa bajo cada pisada, y al soltar cae en picado y golpea alrededor una sola vez.

const BOTON := 4

var j: Jugador
var b: Botonera
var peg: Enemigo
var lan: Enemigo
var t: TecnicaSendero
var joy: Vector2

## lo que se mide en cada cuadro, despues de que el sendero haya puesto sus baldosas
var _mide := false
var _apoyos := 0
var _sin_baldosa := 0
var _peor_alto := 0.0
var _peor_lejos := 0.0
var _y := Vector2(99.0, -99.0)


func _process(_dt: float) -> void:
	if not _mide or t.sendero == null:
		return
	var nivel := j.get_global_transform_interpolated().origin.y
	_y = Vector2(minf(_y.x, j.global_position.y), maxf(_y.y, j.global_position.y))
	for i in 2:
		var p := t.sendero.pie(i)
		if p.y - nivel > 0.03:
			continue
		_apoyos += 1
		var q := t.sendero.baldosas.bajo(Vector3(p.x, nivel, p.z))
		if q == null:
			_sin_baldosa += 1
			continue
		_peor_alto = maxf(_peor_alto, absf(p.y - q.punto.y))
		_peor_lejos = maxf(_peor_lejos, Vector2(p.x - q.punto.x, p.z - q.punto.z).length())


func _pulsa(si: bool) -> void:
	_toca(1, b.centro(BOTON), si)


## Deja a un enemigo dormido o despierto en un sitio, con toda la vida
func _pon(e: Enemigo, donde: Vector3, despierto := false) -> void:
	e.global_position = donde
	e.reset_physics_interpolation()
	e.empuje = Vector3.ZERO
	e.vida = e.vida_maxima
	e.despierto = despierto
	e._hace = Enemigo.Hace.ESPERA
	e._pausa = 0.3


func _aparta() -> void:
	for i in range(1, juego.enemigos.size()):
		_pon(juego.enemigos[i], j.global_position + Vector3(60.0, 0.0, 60.0 + 3.0 * i))


## Espera a que termine la tecnica. Devuelve los cuadros que ha tardado
func _espera_fin(tope := 240) -> int:
	for k in tope:
		if not t.activa:
			return k
		await get_tree().process_frame
	return tope


## Deja todo listo para otro vuelo sin esperar la recarga
func _otra_vez() -> void:
	await _espera_fin()
	await _espera(75)
	t.recarga = 0.0


## Varias fotos seguidas en una sola hoja: `cuando` son los cuadros que pasan antes de cada una
func _tira(nombre: String, cuando: Array, columnas := 3, trozo := 0.5) -> void:
	var hoja: Image
	if b.size.x < b.size.y:
		columnas = cuando.size()
		trozo = 1.0
	for i in cuando.size():
		await _espera(cuando[i])
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		var w := int(im.get_width() * trozo)
		im = im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, im.get_height()))
		im.resize(int(w * 0.6), int(im.get_height() * 0.6), Image.INTERPOLATE_LANCZOS)
		if hoja == null:
			hoja = Image.create(im.get_width() * columnas, im.get_height() * ceili(float(cuando.size()) / columnas), false, im.get_format())
		hoja.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(im.get_width() * (i % columnas), im.get_height() * (i / columnas)))
	hoja.save_png("%s/%s.png" % [_dir, nombre])


func _corre() -> void:
	_fallos += 1      # se descuenta al llegar al final: si un error corta la prueba a medias, no puede dar "todo bien"
	process_priority = 100
	j = juego.jugador
	b = juego.botonera
	peg = juego.enemigos[0]
	lan = juego.enemigos[1]
	t = j.repertorio.fruta[BOTON]
	joy = Vector2(210.0, b.size.y - 200.0)
	juego._enemigo(Enemigo.Tipo.PEGADOR, Vector3(60.0, 0.0, 50.0))   # un tercero, para probar el borde del alcance
	var otro: Enemigo = juego.enemigos[2]
	# principal.gd despierta a todos mientras el primero este dormido: el primero pasa a ser un muneco despierto y congelado
	juego._enemigo(Enemigo.Tipo.PEGADOR, Vector3(300.0, 0.0, 300.0))
	juego.enemigos.push_front(juego.enemigos.pop_back())
	juego.enemigos[0].despierto = true
	juego.enemigos[0].set_physics_process(false)
	await _espera(40)
	_comprueba("el hueco sale desbloqueado", t.lista and t.puede())
	var ciclo0: Dictionary = j.ciclo.duplicate()
	var cam: CamaraTercera = juego.camara
	# el primer toque despierta a los enemigos: se duermen y se apartan
	_toca(0, joy, true)
	await _espera(3)
	_toca(0, joy, false)
	_aparta()
	await _espera(20)
	var cabeceo0 := cam.cabeceo

	# ---- sube sin joystick y se queda de pie
	var llega := -1
	_pulsa(true)
	for k in 60:
		await get_tree().process_frame
		if llega < 0 and j.global_position.y > TecnicaSendero.ALTURA - 0.05:
			llega = k
	_comprueba("sube a %.2f m en %.2f s" % [j.global_position.y, llega / 60.0], absf(j.global_position.y - TecnicaSendero.ALTURA) < 0.03 and llega > 22 and llega < 42)
	_comprueba("por una escalera de %d pisadas" % t.sendero.pisadas, t.sendero.pisadas >= 3 and t.sendero.pisadas <= 6)
	_mide = true
	await _espera(60)
	_mide = false
	_comprueba("sin joystick se queda de pie sobre una baldosa (%d apoyos, %d sin baldosa)" % [_apoyos, _sin_baldosa], j.rapidez == 0.0 and _apoyos >= 100 and _sin_baldosa == 0)
	_comprueba("sin subir ni bajar (%.3f a %.3f)" % [_y.x, _y.y], _y.y - _y.x < 0.01)
	await _foto("02_quieto")
	# otra habilidad o cambiar de modo, con el vuelo en marcha
	_toca(2, b.centro(0), true)
	_toca(3, b.caja_selector().position + Vector2(40, 38), true)
	await _espera(4)
	_comprueba("arriba no se puede lanzar el domo ni cambiar de modo", get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty() and j.repertorio.modo == Repertorio.Modo.FRUTA and j.repertorio.en_marcha() == t)
	_toca(2, b.centro(0), false)
	_toca(3, b.caja_selector().position + Vector2(40, 38), false)

	# ---- al soltar cae donde decia la marca
	_pulsa(false)
	await _espera(2)
	var marca := t.sendero.destino
	var tarda := 0
	while j.global_position.y > 0.02 and tarda < 120:
		tarda += 1
		await get_tree().process_frame
	var fallo := Vector2(j.global_position.x - marca.x, j.global_position.z - marca.z).length()
	_comprueba("al soltar cae en %.2f s, a %.2f m del centro de la marca" % [(tarda + 2) / 60.0, fallo], tarda < 30 and fallo < 0.3)
	var clavado := await _espera_fin()
	_comprueba("clavado %.2f s" % (clavado / 60.0), clavado <= 18)
	_pulsa(true)
	await _espera(3)
	_comprueba("en recarga no vuelve a salir (%.1f s)" % t.recarga, not t.activa and t.recarga > 5.0)
	_pulsa(false)
	var p0 := j.global_position
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -100), 3)
	await _espera(40)
	_comprueba("despues anda con normalidad (%.1f m, y=%.3f)" % [p0.distance_to(j.global_position), j.global_position.y], p0.distance_to(j.global_position) > 1.2 and absf(j.global_position.y) < 0.02)
	_toca(0, joy + Vector2(0, -100), false)
	await _otra_vez()
	_comprueba("la camara y las animaciones quedan como estaban", absf(cam.cabeceo - cabeceo0) < 0.001 and cam.lente.v_offset == 0.0 and cam.aleja == 0.0 and j.ciclo == ciclo0 and j.vuelco == 0.0)

	# ---- carrera: hacia la derecha de la pantalla, vista de lado
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(82, 0), 4)
	await _espera(24)
	_pulsa(true)
	await _tira("01_subida", [8, 6, 6, 6, 7, 8])
	_apoyos = 0
	_y = Vector2(99.0, -99.0)
	var n0 := t.sendero.pisadas
	p0 = j.global_position
	_mide = true
	await _espera(90)
	_mide = false
	_comprueba("corre por el aire a %.1f m/s sin llegar al borde del joystick (%.1f m)" % [j.rapidez, p0.distance_to(j.global_position)], absf(j.rapidez - TecnicaSendero.RAPIDEZ) < 0.1 and p0.distance_to(j.global_position) > 7.0)
	_comprueba("a la misma altura (%.3f a %.3f)" % [_y.x, _y.y], _y.x > TecnicaSendero.ALTURA - 0.02 and _y.y < TecnicaSendero.ALTURA + 0.02)
	_comprueba("baldosa bajo cada pisada: %d pisadas, %d apoyos, %d sin baldosa, pie a %.3f m de su cara y a %.2f m de su centro" % [t.sendero.pisadas - n0, _apoyos, _sin_baldosa, _peor_alto, _peor_lejos], t.sendero.pisadas - n0 >= 4 and _apoyos > 20 and _sin_baldosa == 0 and _peor_alto < 0.05)
	# en los giros el pie apoyado resbala: la baldosa va con el
	_apoyos = 0
	_mide = true
	for k in 4:
		await _mueve(0, joy, joy + Vector2(82, 0).rotated(1.0 if k % 2 else -1.0), 1)
		await _espera(15)
	await _mueve(0, joy, joy + Vector2(82, 0), 1)
	await _espera(15)
	_mide = false
	_comprueba("tambien en zigzag: %d apoyos, %d sin baldosa, a %.2f m de su centro" % [_apoyos, _sin_baldosa, _peor_lejos], _apoyos > 20 and _sin_baldosa == 0)
	await _tira("03_carrera", [2, 6, 6, 6, 6, 6], 3, 0.7)
	await _foto("04_carrera")
	_pulsa(false)
	await _tira("05_picado", [3, 5, 5, 5, 5, 6], 3, 0.6)
	await _foto("06_onda")
	_toca(0, joy + Vector2(82, 0), false)
	await _otra_vez()

	# ---- el golpe: cerca, casi en el borde y fuera
	_pulsa(true)
	await _espera(70)
	var c := t.sendero.destino
	var f := Vector3(sin(j.rumbo), 0.0, cos(j.rumbo))
	var lado := f.rotated(Vector3.UP, PI / 2.0)
	_pon(peg, c + f * 0.9)
	_pon(lan, c + lado * 2.7)
	_pon(otro, c - lado * 3.6)
	await _espera(2)
	_pulsa(false)
	while j.global_position.y > 0.02:
		await get_tree().process_frame
	await _espera(5)
	await _foto("07_golpe")
	var danos := [peg, lan, otro].map(func(e: Enemigo) -> float: return e.vida_maxima - e.vida)
	_comprueba("dano a 0,9 m: %.1f; a 2,7 m: %.1f; a 3,6 m: %.1f" % danos, danos[0] > 23.0 and danos[1] > 8.0 and danos[1] < 14.0 and danos[2] == 0.0)
	await _espera(50)
	_comprueba("una sola vez", danos == [peg, lan, otro].map(func(e: Enemigo) -> float: return e.vida_maxima - e.vida))
	_comprueba("los echa hacia fuera (a %.1f y %.1f m)" % [peg.global_position.distance_to(c), lan.global_position.distance_to(c)], peg.global_position.distance_to(c) > 2.2 and lan.global_position.distance_to(c) > 3.0)
	_aparta()
	await _otra_vez()

	# ---- el pegador no llega; los proyectiles si
	_pulsa(true)
	await _espera(45)
	_pon(peg, j.global_position * Vector3(1, 0, 1) + f * 1.0, true)
	var v0 := j.vida
	var minima := v0
	var golpes := 0
	for k in 200:
		await get_tree().process_frame
		minima = minf(minima, j.vida)
		golpes += int(peg._hace == Enemigo.Hace.ATACA and peg._dado and peg._t < 0.345)
	_comprueba("el pegador da %d golpes debajo y no le quita vida (%.0f -> %.0f)" % [golpes, v0, minima], golpes >= 1 and minima >= v0)
	_pulsa(false)
	_aparta()
	await _otra_vez()
	_pulsa(true)
	await _espera(40)
	_pon(lan, j.global_position * Vector3(1, 0, 1) + f * 6.5, true)
	v0 = j.vida
	minima = v0
	for k in 190:
		await get_tree().process_frame
		minima = minf(minima, j.vida)
	_comprueba("los proyectiles si le dan arriba (%.0f -> %.0f)" % [v0, minima], minima < v0 - 5.0 and t.activa)
	_pulsa(false)
	_aparta()
	await _otra_vez()

	# ---- se acaba el tiempo: avisa y cae solo
	_pulsa(true)
	var dura := 0
	var naranja := 0.0
	while t._fase < TecnicaSendero.Fase.PICA and dura < 500:
		dura += 1
		await get_tree().process_frame
		if t.sendero.baldosas.aviso > 0.9 and naranja < 0.9:
			await _foto("08_aviso")
			dura += 1
		naranja = maxf(naranja, t.sendero.baldosas.aviso)
	_comprueba("avisa en naranja y cae solo a los %.2f s" % (dura / 60.0), naranja > 0.9 and absf(dura / 60.0 - TecnicaSendero.DURACION) < 0.1)
	await _espera_fin()
	await _espera(30)
	_comprueba("con el dedo aun puesto se queda en el suelo (y=%.3f)" % j.global_position.y, absf(j.global_position.y) < 0.02 and not t.activa)
	_pulsa(false)
	await _otra_vez()

	# ---- soltar casi al momento, y perder el foco
	for cuadros in [0, 1, 4, 12]:
		_pon(peg, j.global_position + f * 1.2)
		_pulsa(true)
		await _espera(cuadros)
		_pulsa(false)
		await _espera(2)
		var fuerza := t.sendero.fuerza if t.sendero else -1.0
		var tope := await _espera_fin()
		var quita := peg.vida_maxima - peg.vida
		_comprueba("soltar a los %d cuadros: fuerza %.2f, dano %.1f, acaba en y=%.3f" % [cuadros, fuerza, quita, j.global_position.y], tope < 60 and absf(j.global_position.y) < 0.02 and quita > 3.0 and quita < 24.0 * fuerza + 0.1)
		_aparta()
		await _otra_vez()
	_pulsa(true)
	await _espera(50)
	b.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera_fin()
	await _espera(20)
	_comprueba("si la aplicacion pierde el foco, baja y termina (y=%.3f)" % j.global_position.y, absf(j.global_position.y) < 0.02 and j.repertorio.en_marcha() == null)
	await _espera(70)
	_comprueba("no queda nada del sendero en la escena", juego.find_children("*", "Baldosas", true, false).is_empty())
	_fallos -= 1
