extends "res://pruebas/base_prueba.gd"
## Torbellino: gira mientras se mantiene pulsado, hiere varias veces a los que tiene alrededor, se mueve y acaba mirando al frente.

var _dormidos := true
var _vuelta := 0.0         ## giro del modelo en el fotograma anterior
var _salto := 0.0          ## lo mas que ha girado el modelo entre dos fotogramas


class Pared:
	extends Barrera
	var normal := Vector3.BACK

	func corta(a: Vector3, b: Vector3, _radio: float) -> Dictionary:
		var p: Variant = Plane(normal, global_position).intersects_segment(a, b)
		return {} if p == null else {"punto": p, "normal": normal}


func _process(_dt: float) -> void:
	if _dormidos:
		for e in juego.enemigos:
			e.despierto = false
	var g: float = juego.jugador._modelo.rotation.y + juego.jugador.rotation.y
	_salto = maxf(_salto, absf(wrapf(g - _vuelta, -PI, PI)))
	_vuelta = g


func _sin_pantalla() -> bool:
	return DisplayServer.get_name() == "headless"


func _foto(nombre: String) -> void:
	if not _sin_pantalla():
		await super(nombre)


## La captura de este mismo fotograma, no la del siguiente
func _instante(nombre: String) -> void:
	if _sin_pantalla():
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, nombre])
	RenderingServer.render_loop_enabled = false
	print("FOTO ", nombre)


func _pon(e: Enemigo, metros: float, grados := 0.0) -> void:
	var a: float = juego.jugador.rumbo + deg_to_rad(grados)
	e.global_position = juego.jugador.global_position + Vector3(sin(a), 0.0, cos(a)) * metros
	e.rotation.y = a + PI
	e.vida = e.vida_maxima
	e.empuje = Vector3.ZERO
	e.velocity = Vector3.ZERO
	e._hace = Enemigo.Hace.ESPERA
	e.reset_physics_interpolation()


func _lejos(e: Enemigo) -> float:
	return Vector2(e.global_position.x - juego.jugador.global_position.x, e.global_position.z - juego.jugador.global_position.z).length()


func _aprieta(si: bool) -> void:
	_toca(1, juego.botonera.centro(3), si)


## Deja la habilidad como nueva sin esperar la recarga
func _descansa(t: TecnicaTorbellino) -> void:
	await _espera(40)
	t.recarga = 0.0


func _corre() -> void:
	var j: Jugador = juego.jugador
	var cam: CamaraTercera = juego.camara
	for k in 2:
		juego._enemigo(Enemigo.Tipo.PEGADOR, Vector3(20.0 + k, 0.0, 20.0))
	var e: Array[Enemigo] = juego.enemigos
	await _come("forja")
	var t: TecnicaTorbellino = j.repertorio.actuales()[3]
	j.rumbo = PI + 0.4
	cam.guinada = 0.0
	cam.cabeceo = 0.30
	await _espera(30)
	_comprueba("Torbellino sale desbloqueado", t.lista and t.puede())

	# quieto, con tres alrededor y uno fuera de alcance
	_pon(e[0], 1.3, 20.0)
	_pon(e[1], 1.6, 120.0)
	_pon(e[2], 1.8, -110.0)
	_pon(e[3], 3.2, 60.0)
	var g0 := cam.guinada
	_aprieta(true)
	await _espera(6)
	await _instante("01_brotan")
	_salto = 0.0
	await _espera(4)
	var lento := t._rapidez
	await _espera(12)
	await _instante("02_arranca")
	_comprueba("los dos antebrazos son hojas", j.transforma.lista("lowerarm_r") and j.transforma.lista("lowerarm_l"))
	await _espera(38)
	await _instante("03_gira")
	await _espera(1)
	await _instante("04_gira")
	_comprueba("arranca despacio y llega a unas tres vueltas por segundo (%.1f, %.1f)" % [lento / TAU, t._rapidez / TAU], lento < t._rapidez * 0.8 and t._rapidez / TAU > 2.4 and t._rapidez / TAU < 3.4)
	_comprueba("la camara no gira con el", is_equal_approx(cam.guinada, g0))
	# otra habilidad mientras gira
	_toca(2, juego.botonera.centro(0), true)
	await _espera(3)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("girando no se lanza otra habilidad", j.repertorio.en_marcha() == t and j.repertorio.actuales()[0].activa == false)
	await _espera(70)
	await _instante("05_al_rojo")
	var cortes: Array = e.map(func(q: Enemigo) -> int: return roundi((q.vida_maxima - q.vida) / 7.0))
	_comprueba("hiere varias veces a los tres de alrededor y no al de fuera %s" % [cortes], cortes[0] >= 5 and cortes[1] >= 5 and cortes[2] >= 5 and cortes[3] == 0)
	_comprueba("no los saca enseguida del alcance (%.2f, %.2f, %.2f)" % [_lejos(e[0]), _lejos(e[1]), _lejos(e[2])], maxf(_lejos(e[0]), maxf(_lejos(e[1]), _lejos(e[2]))) < 2.4)
	# soltar
	_aprieta(false)
	var cuadros := 0
	while t.activa and cuadros < 90:
		await get_tree().process_frame
		cuadros += 1
		if cuadros == 10:
			await _instante("06_frena")
	_comprueba("al soltar se para en %.2f s" % (cuadros / 60.0), cuadros <= 30)
	await _instante("07_parado")
	await _espera(2)
	_comprueba("queda recto y sin salto (vuelta %.3f, giro mas grande %.2f)" % [j.vuelta, _salto], j.vuelta == 0.0 and j.vuelco == 0.0 and absf(j._modelo.rotation.y) < 0.001 and _salto < TAU * 3.6 / 60.0)
	var gastado := t.espera
	_comprueba("recarga segun lo usado (%.1f s)" % gastado, gastado > 3.0 and gastado < 6.0)
	await _espera(25)
	_comprueba("los brazos vuelven", j.transforma._partes.is_empty() and is_equal_approx(j.transforma.get_skeleton().get_bone_pose_scale(j.transforma.get_skeleton().find_bone("lowerarm_l")).x, 1.0))
	await _descansa(t)

	# moviendose con el joystick, con proyectiles que llegan de todos lados
	for k in 4:
		_pon(e[k], 30.0, 90.0 * k)
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	var p0 := j.global_position
	var vida := j.vida
	_aprieta(true)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(60, -80), 6)
	var bolas: Array[Proyectil] = []
	for k in 100:
		await get_tree().process_frame
		if k % 12 == 6:
			var b := Proyectil.new()
			b.de = e[0]
			juego.add_child(b)
			var a := TAU * k / 48.0 + 0.4
			b.global_position = j.pecho() + Vector3(sin(a), 0.1, cos(a)) * 4.5
			b.velocidad = (j.pecho() + j.velocity * 0.35 - b.global_position).normalized() * 11.0 + Vector3.UP * 0.6
			b.reset_physics_interpolation()
			bolas.append(b)
		if k == 70:
			await _instante("08_se_mueve")
	await _espera(20)
	var v := Vector2(j.velocity.x, j.velocity.z).length()
	_comprueba("se mueve con el joystick (%.1f m, a %.2f m/s)" % [p0.distance_to(j.global_position), v], p0.distance_to(j.global_position) > 5.0 and absf(v - Jugador.TROTA * 0.9) < 0.3)
	_comprueba("parte los proyectiles que llegan (%d lanzados, vida %.0f)" % [bolas.size(), j.vida], bolas.all(func(b: Variant) -> bool: return not is_instance_valid(b)) and j.vida >= vida)
	# sin soltar, se acaba solo
	var total := 126
	while t.activa and total < 400:
		await get_tree().process_frame
		total += 1
	_comprueba("sin soltar se acaba solo a los %.2f s" % (total / 60.0), total / 60.0 > 3.6 and total / 60.0 < 4.1)
	_comprueba("y gasta la recarga entera (%.1f s)" % t.espera, is_equal_approx(t.espera, 6.0))
	var falta := absf(wrapf(j.rumbo - atan2(j.velocity.x, j.velocity.z), -PI, PI))
	_comprueba("acaba mirando hacia donde va (%.2f)" % falta, falta < 0.1 and j.vuelta == 0.0)
	await _espera(30)
	_comprueba("con el dedo puesto no vuelve a empezar", not t.activa)
	await _instante("09_sigue_andando")
	_toca(0, joy + Vector2(60, -80), false)
	_aprieta(false)
	await _descansa(t)

	# un toque suelto y una barrera de por medio
	_pon(e[0], 1.7)
	_pon(e[1], 1.7, 180.0)
	var muro := Pared.new()
	muro.duenno = e[0]
	muro.normal = -j.global_basis.z
	juego.add_child(muro)
	muro.global_position = j.global_position + j.global_basis.z * 1.1 + Vector3.UP
	_aprieta(true)
	await _espera(4)
	_aprieta(false)
	await _espera(70)
	_comprueba("un toque suelto da una vuelta y para; gasta poca recarga (%.1f s)" % t.espera, not t.activa and t.espera > 2.0 and t.espera < 2.8 and e[1].vida < e[1].vida_maxima)
	_comprueba("la barrera para los cortes (%d paradas, vida %.0f)" % [muro.paradas, e[0].vida], muro.paradas >= 1 and muro.paradas <= 2 and e[0].vida == e[0].vida_maxima)
	muro.queue_free()
	await _descansa(t)

	# de un tajo al torbellino: el joystick manda y el brazo cambia de arma
	for k in 4:
		_pon(e[k], 30.0, 90.0 * k)
	_toca(2, juego.botonera.centro(0), true)
	await _espera(3)
	_toca(2, juego.botonera.centro(0), false)
	while j.repertorio.en_marcha() != null:
		await get_tree().process_frame
	_aprieta(true)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(-90, 0), 4)
	await _instante("09b_de_tajo_a_torbellino")   # sin dibujar ni una vez el arma, Godot se queja al borrarla
	await _espera(60)
	_comprueba("despues de un tajo tambien obedece al joystick", absf(wrapf(j.rumbo - (cam.guinada - PI * 0.5), -PI, PI)) < 0.25)
	_toca(0, joy + Vector2(-90, 0), false)
	_aprieta(false)
	await _espera(60)

	# rodeado de verdad
	t.recarga = 0.0
	_dormidos = false
	for k in 4:
		_pon(e[k], 3.2 if k != 1 else 7.0, 90.0 * k)
	await _espera(60)
	_aprieta(true)
	await _espera(130)
	await _instante("10_rodeado")
	await _espera(120)
	_aprieta(false)
	var dano := 0.0
	for q in e:
		dano += q.vida_maxima - q.vida
	_comprueba("rodeado de enemigos despiertos hace dano (%.0f)" % dano, dano >= 60.0)
	_dormidos = true
	await _espera(80)
	await _foto("11_final")
	var restos := juego.get_children().filter(func(n: Node) -> bool: return n is TecnicaTorbellino.Remolino or n is TecnicaFilo.Estela or n is Cuchillas.Raja)
	_comprueba("al final no queda arma, remolino ni habilidad en marcha", j.transforma._partes.is_empty() and restos.is_empty() and j.repertorio.en_marcha() == null and j.vuelta == 0.0 and cam.aleja == 0.0)
