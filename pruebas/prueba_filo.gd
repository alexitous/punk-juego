extends "res://pruebas/base_prueba.gd"
## Filo: un toque, un tajo; tres toques, tres tajos con su dano. El brazo se vuelve hoja y vuelve a ser brazo, y no atraviesa barreras.

var _dormidos := true


## Muro invisible de un enemigo, atravesado delante del jugador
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


func _toque(i: int, cuadros := 3) -> void:
	_toca(1, juego.botonera.centro(i), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(i), false)


## Coloca a un enemigo a tantos metros del jugador y a tantos grados de su frente
func _pon(e: Enemigo, metros: float, grados := 0.0) -> void:
	var a: float = juego.jugador.rumbo + deg_to_rad(grados)
	e.global_position = juego.jugador.global_position + Vector3(sin(a), 0.0, cos(a)) * metros
	e.rotation.y = a + PI
	e.vida = e.vida_maxima
	e.empuje = Vector3.ZERO
	e.velocity = Vector3.ZERO
	e._hace = Enemigo.Hace.ESPERA
	e.reset_physics_interpolation()


## Espera a que la animacion del tajo `i` llegue a ese segundo
func _hasta(f: TecnicaFilo, i: int, segundo: float) -> void:
	for k in 200:
		await get_tree().process_frame
		if f.activa and f._paso == i and f._s >= segundo:
			return


## Apunta cada golpe que recibe un enemigo durante unos cuadros
func _golpes(e: Enemigo, cuadros: int) -> Array[int]:
	var hay: Array[int] = []
	var v := e.vida
	for k in cuadros:
		await get_tree().process_frame
		if e.vida < v:
			hay.append(roundi(v - e.vida))
		v = e.vida
	return hay


func _lejos(e: Enemigo) -> float:
	return Vector2(e.global_position.x - juego.jugador.global_position.x, e.global_position.z - juego.jugador.global_position.z).length()


func _reposa(f: TecnicaFilo) -> void:
	for k in 200:
		await get_tree().process_frame
		if not f.activa and f._paso < 0 and f.recarga <= 0.0:
			break
	await _espera(20)


func _corre() -> void:
	var j: Jugador = juego.jugador
	var a: Enemigo = juego.enemigos[0]
	var b: Enemigo = juego.enemigos[1]
	var esq: Skeleton3D = j.transforma.get_skeleton()
	var hueso := esq.find_bone("lowerarm_r")
	await _come("forja")
	var f: TecnicaFilo = j.repertorio.actuales()[0]
	# de lado, para que se vean las hojas
	j.rumbo = PI + 0.55
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.26
	await _espera(30)
	_comprueba("Filo sale desbloqueado en el boton grande", f.lista and f.puede())

	# un toque: un tajo
	_pon(a, 1.9)
	_pon(b, 12.0, 180.0)
	var x0 := j.global_position
	_toque(0)
	await _hasta(f, 0, 0.10)
	await _instante("01_nace")
	await _hasta(f, 0, 0.228)
	await _instante("02_tajo1")
	_comprueba("el antebrazo se ha vuelto hoja", j.transforma.arma("lowerarm_r") is Cuchillas and j.transforma.lista("lowerarm_r"))
	await _hasta(f, 0, 0.30)
	await _instante("03_tajo1_sigue")
	await _espera(40)
	_comprueba("un toque suelto da un tajo de 14 (%.0f de %.0f)" % [a.vida, a.vida_maxima], is_equal_approx(a.vida, a.vida_maxima - 14.0))
	_comprueba("avanza un poco con el tajo (%.2f m)" % x0.distance_to(j.global_position), x0.distance_to(j.global_position) > 0.1 and x0.distance_to(j.global_position) < 0.9)
	_comprueba("un tajo suelto no gasta la recarga", f.recarga <= 0.0 and not f.activa)
	_comprueba("y espera con la hoja puesta", j.transforma.arma("lowerarm_r") is Cuchillas)
	await _espera(45)
	_comprueba("1,2 s sin tocar y el brazo vuelve a su forma", j.transforma.arma("lowerarm_r") == null and is_equal_approx(esq.get_bone_pose_scale(hueso).x, 1.0))

	# tres toques seguidos: tres tajos
	_pon(a, 1.7)
	var p0 := a.global_position
	for k in 3:
		_toque(0, 2)
		await _espera(5)
	var golpes := [14] if a.vida < a.vida_maxima else []
	golpes += await _golpes(a, 100)
	_comprueba("tres toques seguidos dan tres tajos %s" % [golpes], golpes == [14, 14, 24])
	_comprueba("el tercero lo manda lejos (%.1f m)" % p0.distance_to(a.global_position), p0.distance_to(a.global_position) > 1.8)
	_comprueba("al completar la cadena recarga un segundo", f.espera == 1.0 and f._paso < 0)
	await _reposa(f)

	# el camino de la estela es el de la punta, y cada tajo tiene su foto en el momento del golpe
	_pon(a, 1.7)
	_toque(0)
	var peor := 0.0
	var medidas := 0
	for i in 3:
		var d := TecnicaFilo.TAJOS[i]
		var brazo := TecnicaFilo.Brazo.new(j, TecnicaFilo._toma(j, d["toma"]), "lowerarm_r")
		if i > 0:
			_toque(0)
		var visto := false
		for k in 90:
			await get_tree().process_frame
			if f._paso == i and f._s >= float(d["golpe"]) and not visto:
				visto = true
				await _instante("04_tajo%d" % (i + 1))
			var s := TecnicaFilo.segundo(j, d)
			var hoja := j.transforma.arma("lowerarm_r")
			if f._paso == i and s >= d["estela"][0] and s <= d["estela"][1] and hoja:
				var real := j.global_transform.affine_inverse() * (hoja.global_transform.orthonormalized() * Vector3(0.0, Cuchillas.LARGO, 0.0))
				peor = maxf(peor, real.distance_to(brazo.punta(s)))
				medidas += 1
			if f._s > float(d["estela"][1]) + 0.02:
				break
		if i == 2:
			await _instante("05_remate_sigue")
	_comprueba("la estela sigue el camino real de la punta (en %d fotogramas se separa %.3f m como mucho)" % [medidas, peor], medidas >= 15 and peor < 0.10)
	await _espera(20)
	await _instante("06_remate_acaba")
	await _reposa(f)
	_comprueba("tras la cadena no queda el arma puesta", j.transforma.arma("lowerarm_r") == null)

	# despacio tambien encadena, mientras la hoja siga puesta
	_pon(a, 1.6)
	golpes = []
	for k in 3:
		_toque(0)
		golpes += await _golpes(a, 48)
	_comprueba("a un toque cada 0,8 s tambien encadena %s" % [golpes], golpes == [14, 14, 24])
	await _reposa(f)

	# uno delante y otro detras
	_pon(a, 1.6, 40.0)
	_pon(b, 1.8, 180.0)
	for k in 3:
		_toque(0, 2)
		await _espera(4)
	await _espera(110)
	_comprueba("el de delante recibe los tres (%.0f)" % a.vida, is_equal_approx(a.vida, a.vida_maxima - 52.0))
	_comprueba("el de detras no recibe nada (%.0f de %.0f)" % [b.vida, b.vida_maxima], b.vida == b.vida_maxima)
	_comprueba("se gira hacia el enemigo cercano", absf(wrapf(atan2(a.global_position.x - j.global_position.x, a.global_position.z - j.global_position.z) - j.rumbo, -PI, PI)) < 0.25)
	await _reposa(f)

	# fuera de alcance
	_pon(a, 3.3)
	_pon(b, 12.0, 180.0)
	await _toque(0)
	await _espera(50)
	_comprueba("a 3,3 m no llega", a.vida == a.vida_maxima)
	await _reposa(f)

	# una barrera entre los dos
	_pon(a, 1.9)
	var muro := Pared.new()
	muro.duenno = a
	muro.normal = -j.global_basis.z
	juego.add_child(muro)
	muro.global_position = j.global_position + j.global_basis.z * 1.45 + Vector3.UP
	for k in 3:
		_toque(0, 2)
		await _espera(4)
	await _espera(100)
	_comprueba("una barrera entre los dos para los tres tajos (%d paradas, vida %.0f)" % [muro.paradas, a.vida], muro.paradas == 3 and a.vida == a.vida_maxima)
	muro.queue_free()
	await _reposa(f)

	# proyectiles
	_pon(a, 12.0, 160.0)
	_pon(b, 12.0, 180.0)
	var vida := j.vida
	var bola := Proyectil.new()
	bola.de = b
	juego.add_child(bola)
	bola.global_position = j.pecho() + j.global_basis.z * 4.0
	bola.velocidad = -j.global_basis.z * 11.0 + Vector3.UP * 0.5
	bola.reset_physics_interpolation()
	_toque(0)
	var foto := false
	var viva := 0
	for k in 40:
		await get_tree().process_frame
		if is_instance_valid(bola) and not bola.is_queued_for_deletion():
			viva = k
		elif not foto:
			foto = true
			await _instante("07_parte_proyectil")
	_comprueba("el tajo parte el proyectil en el aire (cuadro %d) y no le da (%.0f)" % [viva, j.vida], not is_instance_valid(bola) and j.vida >= vida)
	await _reposa(f)

	# mientras corta no hay otra habilidad
	await _toque(0)
	await _espera(4)
	await _toque(3)
	_comprueba("durante un tajo no se lanza otra habilidad", j.repertorio.en_marcha() == f and j.transforma.arma("lowerarm_l") == null)
	await _espera(60)
	# cambiar de fruta con la hoja puesta
	_comprueba("la hoja sigue puesta un momento", j.transforma.arma("lowerarm_r") != null or f._paso < 0)
	_comprueba("y deja cambiar de fruta", j.come("panal"))
	await _espera(40)
	_comprueba("al cambiar de fruta el brazo tambien vuelve", j.transforma.arma("lowerarm_r") == null)
	await _come("forja")
	f = j.repertorio.actuales()[0]

	# pelea de verdad: los enemigos despiertos y el dedo sin parar
	_dormidos = false
	_pon(a, 3.0)
	_pon(b, 7.0, 25.0)
	var dano := 0.0
	var antes := a.vida + b.vida
	for k in 26:
		await _toque(0)
		await _espera(15)
		var ahora := a.vida + b.vida
		dano += maxf(0.0, antes - ahora)
		antes = ahora
	await _foto("08_pelea")
	_comprueba("en una pelea de 8 s hace dano (%.0f)" % dano, dano >= 60.0)
	_dormidos = true
	await _reposa(f)
	await _espera(30)
	await _foto("09_final")
	var restos := juego.get_children().filter(func(n: Node) -> bool: return n is TecnicaFilo.Estela or n is Cuchillas.Raja)
	_comprueba("al final no queda arma, estela ni habilidad en marcha", j.transforma._partes.is_empty() and restos.is_empty() and j.repertorio.en_marcha() == null and is_equal_approx(esq.get_bone_pose_scale(hueso).x, 1.0))
