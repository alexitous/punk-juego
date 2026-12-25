extends "res://pruebas/base_prueba.gd"
## Arpon: el brazo se transforma y vuelve, acierta cerca y lejos, trae al enemigo delante, falla, rebota, se suelta bien
## y la cadena no se separa nunca ni del canon ni de la punta.

const HUESO := "lowerarm_r"

var j: Jugador
var b: Botonera
var peg: Enemigo
var lan: Enemigo
var tec: TecnicaArpon
var esq: Skeleton3D
var cam: Camera3D
var _nodos := 0
# lo peor visto en todos los fotogramas en que hay cadena
var _cuadros := 0
var _en_boca := 0.0          # de la boca del arma a la linea de eslabones
var _en_punta := 0.0         # de la argolla al extremo de la primera pareja de eslabones
var _entre := 0.0            # del extremo de una pareja al de la siguiente
var _bajo := 99.0            # el eslabon mas bajo
var _sin_esconder := 0       # veces que la ultima pareja no llega a entrar en el canon o asoma por detras del arma


## Justo antes de dibujar, con el esqueleto ya colocado: compara lo que va a la tarjeta grafica, no las cuentas del arpon
func _mide() -> void:
	var a: Arpon = tec.arpon if tec and is_instance_valid(tec.arpon) else null
	if a == null or not a.punta.visible:
		return
	var arma := j.transforma.arma(HUESO)
	var m := a.cadena.multimesh
	var n := m.visible_instance_count
	if arma == null:
		return
	var g := esq.get_global_transform_interpolated() * arma.transform
	if n == 0:     # sin cadena a la vista solo si la argolla esta aun dentro del canon
		if a.punta.global_position.distance_to(g * Arpon.DENTRO) > Arpon.BOCA.y - Arpon.DENTRO.y + 0.01:
			_sin_esconder += 1
			print("SIN CADENA fase ", a.fase, " argolla en ", g.affine_inverse() * a.punta.global_position)
		return
	_cuadros += 1
	var boca := g * Arpon.BOCA
	var primero := m.get_instance_transform(0)
	var antes := primero
	_en_punta = maxf(_en_punta, (primero * Vector3(0.0, Cadena.PASO, 0.0)).distance_to(a.punta.global_position))
	var cerca := 99.0
	for i in n:
		var q := m.get_instance_transform(i)
		var delante := q * Vector3(0.0, Cadena.PASO, 0.0)
		var detras := q * Vector3(0.0, -Cadena.PASO, 0.0)
		_bajo = minf(_bajo, minf(delante.y, detras.y))
		if i > 0:
			_entre = maxf(_entre, delante.distance_to(antes * Vector3(0.0, -Cadena.PASO, 0.0)))
		cerca = minf(cerca, boca.distance_to(Geometry3D.get_closest_point_to_segment(boca, delante, detras)))
		antes = q
	if n > 2:
		_en_boca = maxf(_en_boca, cerca)
	# en los ejes del arma: el final de la cadena queda por dentro de la boca y no asoma por el codo
	var fin := g.affine_inverse() * (antes * Vector3(0.0, -Cadena.PASO, 0.0))
	if fin.y > Arpon.BOCA.y - 0.05 or fin.y < 0.03 or Vector2(fin.x, fin.z).length() > 0.045:
		_sin_esconder += 1
		print("ASOMA fase ", a.fase, " fin ", fin, " parejas ", n)


func _hasta(que: Callable, tope := 400) -> bool:
	for k in tope:
		if que.call():
			return true
		await get_tree().process_frame
	return false


func _boton(i: int) -> void:
	_toca(1, b.centro(i), true)
	await _espera(3)
	_toca(1, b.centro(i), false)


func _lejos(e: Luchador) -> float:
	return Vector2(e.global_position.x - j.global_position.x, e.global_position.z - j.global_position.z).length()


## Listo para otro disparo: el enemigo a esa distancia, delante de la camara, y el personaje mirando a otro lado
func _prepara(lejos: float, lado := 0.0) -> void:
	await _hasta(func() -> bool: return not is_instance_valid(tec.arpon))
	tec.recarga = 0.0
	j.vida = j.vida_maxima
	peg.vida = peg.vida_maxima
	juego.camara.guinada = 0.0
	j.rumbo = PI - 0.9
	peg.global_position = j.global_position + Vector3(lado, 0.0, -lejos)
	peg.reset_physics_interpolation()
	peg._hace = Enemigo.Hace.ESPERA
	peg._pausa = 1.0
	await _espera(4)


func _foto_de_lado(nombre: String, centro: Vector3, desde: Vector3, fov := 40.0) -> void:
	cam.fov = fov if b.size.x > b.size.y else fov * 1.7
	cam.global_position = centro + desde
	cam.look_at(centro)
	cam.current = true
	await _foto(nombre)
	juego.camara.lente.current = true


func _fase(f: Arpon.Fase) -> bool:
	return is_instance_valid(tec.arpon) and tec.arpon.fase == f


## Un acierto completo desde esa distancia
func _acierta(lejos: float, nombre: String) -> void:
	await _prepara(lejos, 0.6)
	var g0: float = juego.camara.guinada
	var v0 := peg.vida
	await _boton(4)
	_comprueba("%s: con un toque sale el arpon" % nombre, _fase(Arpon.Fase.CARGA) and j.repertorio.en_marcha() == tec)
	await _hasta(func() -> bool: return j.transforma.lista(HUESO))
	_comprueba("%s: el antebrazo es un arma" % nombre, j.transforma.arma(HUESO) != null)
	if lejos < 8.0:
		await _foto("1_brazo")
	await _hasta(func() -> bool: return _fase(Arpon.Fase.VUELA))
	await _espera(3)
	if lejos < 8.0:
		await _foto("2_sale")
	else:
		await _hasta(func() -> bool: return tec.arpon.punta.global_position.distance_to(j.global_position) > 8.0)
		await _foto("4_extendida")
		await _foto_de_lado("4_extendida_lado", j.global_position + Vector3(0.3, 1.0, -5.6), Vector3(-10.5, 1.4, 1.0))
	await _hasta(func() -> bool: return is_instance_valid(tec.arpon) and tec.arpon.fase >= Arpon.Fase.CLAVA)
	var toma := v0 - peg.vida
	await _espera(1)
	await _foto("3_impacto" if lejos < 8.0 else "5_impacto")
	# mientras tira: preso, y ninguna otra habilidad entra
	await _hasta(func() -> bool: return _fase(Arpon.Fase.TIRA))
	_comprueba("%s: queda preso mientras tira" % nombre, peg.preso and peg._hace == Enemigo.Hace.PRESO)
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_toca(2, b.caja_selector().position + Vector2(40, 38), true)
	await _espera(2)
	_toca(2, b.caja_selector().position + Vector2(40, 38), false)
	_comprueba("%s: a la vez no se lanza otra cosa ni se cambia de modo" % nombre, j.repertorio.en_marcha() == tec and not j.repertorio.fruta[0].activa and j.repertorio.modo == Repertorio.Modo.FRUTA)
	await _hasta(func() -> bool: return _lejos(peg) < lejos * 0.6)
	if lejos > 8.0:
		await _foto("6_tiron")
		await _foto_de_lado("6_tiron_lado", (j.global_position + peg.global_position) * 0.5 + Vector3.UP * 0.9, Vector3(-6.5, 1.0, 0.8))
	await _hasta(func() -> bool: return tec.arpon.libre)
	var d := _lejos(peg)
	var a := j.global_basis.z.signed_angle_to(peg.global_position - j.global_position, Vector3.UP)
	_comprueba("%s: lo deja delante, a %.2f m y %.2f rad" % [nombre, d, a], d > 1.2 and d < 1.9 and absf(a) < 0.25)
	await _espera(2)
	_comprueba("%s: al llegar queda libre, con 5 s de recarga (%.1f)" % [nombre, tec.recarga], j.repertorio.en_marcha() == null and tec.recarga > 4.8)
	await _espera(6)
	await _foto("7_delante" if lejos > 8.0 else "3_delante")
	# aturdido: ni anda ni ataca
	var v1 := j.vida
	var p0 := peg.global_position
	var movido := 0.0
	var ticks := Engine.get_physics_frames()
	while peg.preso and Engine.get_physics_frames() - ticks < 200:
		await get_tree().process_frame
		if peg.preso:
			movido = maxf(movido, peg.global_position.distance_to(p0))
	_comprueba("%s: aturdido no se mueve (%.2f m) ni ataca" % [nombre, movido], movido < 0.05 and j.vida >= v1)
	_comprueba("%s: el dano es de 14 y una sola vez (%.0f, y %.0f al soltarlo)" % [nombre, toma, v0 - peg.vida], is_equal_approx(toma, 14.0) and is_equal_approx(v0 - peg.vida, 14.0))
	# y despues, a lo suyo
	j.vida = j.vida_maxima
	var pega := await _hasta(func() -> bool: return j.vida < j.vida_maxima - 4.0, 700)
	_comprueba("%s: despues vuelve a atacar" % nombre, pega and not peg.preso and peg.rotation.x == 0.0)
	_comprueba("%s: el brazo ha vuelto" % nombre, j.transforma.arma(HUESO) == null and is_equal_approx(esq.get_bone_pose_scale(esq.find_bone(HUESO)).x, 1.0))
	_comprueba("%s: la camara vuelve a su sitio (%.3f)" % [nombre, juego.camara.guinada - g0], absf(juego.camara.guinada - g0) < 0.02)


func _limpio(que: String) -> void:
	await _hasta(func() -> bool: return not is_instance_valid(tec.arpon), 500)
	await _espera(2)
	var restos := []
	for n in juego.get_children():
		if n is Arpon or n is Cadena:
			restos.append(n)
	for n in esq.get_children():
		if n is Arpon.Brazos or n.get_node_or_null("carrete") != null:
			restos.append(n)
	_comprueba("%s: no queda nada en escena (%d nodos, al empezar %d)" % [que, esq.get_child_count(), _nodos], restos.is_empty() and esq.get_child_count() == _nodos and is_nan(j.apunta) and j._postura_meta == 0.0)


func _corre() -> void:
	j = juego.jugador
	b = juego.botonera
	peg = juego.enemigos[0]
	lan = juego.enemigos[1]
	await _come("forja")
	tec = j.repertorio.fruta[4]
	esq = j.transforma.get_skeleton()
	_nodos = esq.get_child_count()
	esq.skeleton_updated.connect(_mide)
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	juego.add_child(cam)
	juego.camara.lente.current = true
	j.repertorio.fruta[0] = Combo.new()     # una habilidad de verdad en el boton grande, para intentar lanzarla a la vez
	lan.process_mode = Node.PROCESS_MODE_DISABLED
	lan.global_position = Vector3(0.0, 0.0, 60.0)
	await _espera(30)
	_comprueba("el hueco sale disponible", tec.lista and tec.puede())
	await _acierta(5.0, "a 5 m")
	await _limpio("a 5 m")
	await _acierta(12.0, "a 12 m")
	await _limpio("a 12 m")

	# rematarlo mientras esta aturdido
	await _prepara(6.0)
	await _boton(4)
	await _hasta(func() -> bool: return is_instance_valid(tec.arpon) and tec.arpon.libre)
	await _espera(2)
	var v := peg.vida
	for k in 3:
		await _boton(0)
		await _espera(14)
	_comprueba("aturdido se le puede rematar con otra habilidad (%.0f de dano)" % (v - peg.vida), peg.vida < v - 5.0)
	await _limpio("rematado")

	# falla: nadie delante
	await _prepara(40.0)
	peg.process_mode = Node.PROCESS_MODE_DISABLED
	var joy := Vector2(210.0, b.size.y - 200.0)
	await _boton(4)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -90), 4)
	var tope := 0.0
	var corre := 0.0
	var foto := false
	while is_instance_valid(tec.arpon) and not tec.arpon.libre:
		await get_tree().process_frame
		tope = maxf(tope, (tec.arpon.punta.global_transform * Vector3(0.0, Arpon.LARGO, 0.0)).distance_to(j.pecho()) if tec.arpon.punta.visible else 0.0)
		if tec.arpon._t > 0.1:
			corre = maxf(corre, Vector2(j.velocity.x, j.velocity.z).length() if tec.arpon.fase == Arpon.Fase.VUELVE else 0.0)
		if tec.arpon.fase == Arpon.Fase.VUELVE and tec.arpon._t > 0.2 and not foto:
			foto = true
			await _foto("8_recoge")
	_toca(0, joy + Vector2(0, -90), false)
	_comprueba("sin nadie delante llega a 14 m y vuelve (%.2f m)" % tope, tope > 13.4 and tope < 14.6)
	_comprueba("mientras dura, plantado (%.2f m/s)" % corre, corre < 0.75)
	await _espera(2)
	_comprueba("al fallar, 2,5 s de recarga (%.2f)" % tec.recarga, tec.recarga > 2.3 and tec.recarga <= 2.5)
	await _limpio("al fallar")

	# rebota en la barrera de otro
	await _prepara(40.0)
	lan.global_position = j.global_position + Vector3(0.0, 0.0, -8.0)
	lan.reset_physics_interpolation()
	var domo := Domo.new()
	domo.duenno = lan
	juego.add_child(domo)
	await _espera(20)
	v = lan.vida
	await _boton(4)
	var dentro := 99.0
	foto = false
	while is_instance_valid(tec.arpon) and not tec.arpon.libre:
		if tec.arpon.punta.visible:
			dentro = minf(dentro, (tec.arpon.punta.global_transform * Vector3(0.0, Arpon.LARGO, 0.0)).distance_to(domo.centro()))
		if tec.arpon.fase == Arpon.Fase.VUELVE and tec.arpon._t > 0.06 and not foto:
			foto = true
			await _foto("9_rebota")
		await get_tree().process_frame
	_comprueba("rebota en una barrera (%d paradas, la punta a %.2f m del centro) y no hiere al de dentro" % [domo.paradas, dentro], domo.paradas == 1 and dentro > Domo.RADIO - 0.1 and lan.vida == v and not tec.arpon.acierto)
	await _limpio("tras rebotar")
	domo.deshace()
	lan.global_position = Vector3(0.0, 0.0, 60.0)
	peg.process_mode = Node.PROCESS_MODE_INHERIT

	# una barrera aparece en medio del tiron: el enemigo no la cruza
	await _prepara(12.0)
	await _boton(4)
	await _hasta(func() -> bool: return _fase(Arpon.Fase.TIRA))
	lan.global_position = j.global_position + Vector3(0.0, 0.0, -4.5)
	lan.reset_physics_interpolation()
	domo = Domo.new()
	domo.duenno = lan
	juego.add_child(domo)
	var cerca := 99.0
	for k in 60:
		await get_tree().process_frame
		cerca = minf(cerca, Vector2(peg.global_position.x - lan.global_position.x, peg.global_position.z - lan.global_position.z).length())
	_comprueba("una barrera en medio lo para (a %.2f m de su centro) y queda suelto" % cerca, cerca > Domo.RADIO + peg.radio - 0.1 and peg.global_position.z < lan.global_position.z and not peg.preso)
	domo.deshace()
	lan.global_position = Vector3(0.0, 0.0, 60.0)
	await _limpio("con barrera en medio")

	# cae a medio camino
	await _prepara(11.0)
	await _boton(4)
	await _hasta(func() -> bool: return _fase(Arpon.Fase.TIRA) and _lejos(peg) < 8.0)
	peg.recibe(500.0, Vector3.FORWARD, 0.0)
	await _espera(4)
	var p := peg.global_position
	_comprueba("si cae por el camino, se suelta alli (a %.1f m)" % _lejos(peg), not peg.preso and peg._hace == Enemigo.Hace.CAIDO and tec.arpon.fase >= Arpon.Fase.VUELVE)
	await _foto("10_cae")
	await _limpio("si cae")
	_comprueba("y no se lo lleva a rastras (%.2f m)" % peg.global_position.distance_to(p), peg.global_position.distance_to(p) < 0.3 and peg.rotation.x == 0.0)
	_comprueba("luego se levanta como siempre", await _hasta(func() -> bool: return peg.en_pie() and peg._hace <= Enemigo.Hace.ATACA, 500))

	# desaparece a medio camino
	await _prepara(40.0)
	peg.process_mode = Node.PROCESS_MODE_DISABLED
	juego._enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(0.0, 0.0, -9.0))
	var otro: Enemigo = juego.enemigos.pop_back()
	await _boton(4)
	await _hasta(func() -> bool: return _fase(Arpon.Fase.TIRA))
	await _espera(4)
	otro.queue_free()
	await _espera(3)
	_comprueba("si desaparece, la punta vuelve sola", is_instance_valid(tec.arpon) and tec.arpon.fase >= Arpon.Fase.VUELVE)
	await _limpio("si desaparece")
	peg.process_mode = Node.PROCESS_MODE_INHERIT

	# otra cosa lo encierra a medio camino
	await _prepara(10.0)
	await _boton(4)
	await _hasta(func() -> bool: return _fase(Arpon.Fase.TIRA) and _lejos(peg) < 7.0)
	peg.techo = 1.6
	await _espera(4)
	p = peg.global_position
	_comprueba("si lo encierra otra cosa, se lo deja preso a ella", peg.preso and tec.arpon.fase >= Arpon.Fase.VUELVE and not tec.arpon._tengo)
	await _limpio("si lo encierran")
	_comprueba("y no lo mueve mas (%.2f m)" % peg.global_position.distance_to(p), peg.preso and peg.global_position.distance_to(p) < 0.05)
	peg.preso = false

	# el personaje recibe un golpe a mitad, y ademas el enemigo esta pegado a el
	await _prepara(9.0)
	await _boton(4)
	await _hasta(func() -> bool: return _fase(Arpon.Fase.VUELA))
	j.recibe(6.0, Vector3(1.0, 0.0, 0.3), 2.6)
	await _hasta(func() -> bool: return is_instance_valid(tec.arpon) and tec.arpon.libre)
	_comprueba("un golpe no lo interrumpe (enemigo a %.2f m)" % _lejos(peg), tec.arpon.acierto and _lejos(peg) > 1.2 and _lejos(peg) < 1.9)
	await _limpio("con golpe")
	await _prepara(0.85)
	await _boton(4)
	var minimo := 99.0
	while is_instance_valid(tec.arpon) and not tec.arpon.libre:
		await get_tree().process_frame
		minimo = minf(minimo, _lejos(peg))
	_comprueba("pegado al cuerpo tambien le da, y no lo mete dentro (%.2f m)" % minimo, tec.arpon.acierto and minimo > 0.66)
	await _limpio("pegado")

	print("CADENA %d fotogramas: boca %.4f, punta %.4f, entre parejas %.4f, mas bajo %.3f, sin esconder %d" % [_cuadros, _en_boca, _en_punta, _entre, _bajo, _sin_esconder])
	# el hueco del canon mide 47 mm de radio: por debajo de 40 la cadena no se sale de el
	if _en_seco():
		print("--    la cadena solo se mide con dibujo")
		return
	_comprueba("la cadena sale siempre de la boca (a %.1f mm como mucho)" % (_en_boca * 1000.0), _cuadros > 200 and _en_boca < 0.040)
	_comprueba("y llega siempre a la argolla de la punta (%.1f mm)" % (_en_punta * 1000.0), _en_punta < 0.012)
	_comprueba("sin huecos entre eslabones (%.1f mm)" % (_entre * 1000.0), _entre < Cadena.LARGO - Cadena.PASO - Cadena.ALAMBRE * 2.0)
	_comprueba("el ultimo eslabon, siempre dentro del arma", _sin_esconder == 0)
	_comprueba("y ninguno toca el suelo (%.2f m)" % _bajo, _bajo > 0.045)
