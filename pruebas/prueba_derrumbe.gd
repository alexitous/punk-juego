extends "res://pruebas/base_prueba.gd"
## La casa que se cae entera: cuanto aguanta, que cae una sola vez, el paso que abre y quien lo cruza, a quien pilla debajo, los disparos por encima, cuando vuelve, y que
## irse de la isla, caer derrotado o cambiar de fruta a mitad no rompe nada.
## PARTES=cuentas,golpes,aviso,cae,debajo,paso,disparos,vuelve,irse,jugando,fotos elige partes. PARTES=jugando FRUTA=todas dice con cuantos ataques la tira cada fruta

const TODAS := ["cuentas", "golpes", "aviso", "cae", "debajo", "paso", "disparos", "vuelve", "irse", "jugando", "fotos"]
const CUADROS := [0, 10, 20, 35, 60, 75, 90, 120, 160, 420]

var casa: Escenario
var des: Destrozos
var der: Derrumbes
var c: Derrumbes.Casa


func _corre() -> void:
	juego.pon_villa()
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	_toma()
	await _espera(4)
	var partes := OS.get_environment("PARTES").split(",", false)
	for p: String in TODAS:
		if (partes.is_empty() and (p != "fotos" or DisplayServer.get_name() != "headless")) or p in partes:
			await call("_" + p)


func _toma() -> void:
	casa = juego.escenario
	des = casa.destrozos
	der = des.derrumbes
	c = der.casas[0]


## Pasos hasta que esa casa llegue a esa fase; -1, no llega
func _hasta_fase(f: int, tope := 400) -> int:
	for k in tope:
		if c.fase == f:
			return k
		await get_tree().physics_frame
	return -1


func _golpe(f: float, hacia := Vector3.RIGHT, clave := 0) -> bool:
	return des.golpea(c.o, f, hacia, clave)


func _pasan(segundos: float) -> void:
	c.golpes.clear()
	des._reloj += segundos


func _choque_suyo(i: int) -> bool:
	return not casa._formas[i].disabled


func _cuentas() -> void:
	var f := Destrozos.fuerza(5, 50)
	print("     aguanta %.0f. Una fruta mediana a nivel 10 da %.1f: %d golpes; lo mejor de la mejor en manos de un dios, %.1f: %d" % [c.aguanta, f, ceili(c.aguanta / f), Destrozos.fuerza(12, 1000), ceili(c.aguanta / Destrozos.fuerza(12, 1000))])
	_comprueba("la tira una fruta mediana en 7 a 11 golpes, y lo mas fuerte en 2 o 3", ceili(c.aguanta / f) in range(7, 12) and ceili(c.aguanta / Destrozos.fuerza(12, 1000)) in [2, 3])
	_comprueba("de pie: su choque puesto y los %d de la ruina quitados" % c.muros.size(), _choque_suyo(c.choque) and Array(c.muros).all(func(i: int) -> bool: return not _choque_suyo(i)))
	_comprueba("lo que solo se dibuja caida no se dibuja", casa._trozos[c.trozos[2]].layers == 0)
	var ancho := des._piezas.get_width()
	var im := des._piezas.get_image()
	var mal := 0
	var p0 := int(des._d[c.o * des._n + Destrozos.PIEZA])
	var n := int(des._d[c.o * des._n + Destrozos.PIEZAS]) / 2
	for k in n:
		var i := (p0 + k) * 2
		var a := im.get_pixel(i % ancho, i / ancho)
		var b := im.get_pixel((i + 1) % ancho, (i + 1) / ancho)
		var q := im.get_pixel((i + n * 2) % ancho, (i + n * 2) / ancho)
		var g := im.get_pixel((i + n * 2 + 1) % ancho, (i + n * 2 + 1) / ancho)
		var fin := Vector3(q.r, q.g, q.b)
		if int(a.a) != c.o or int(b.r) != n or absf(Vector4(g.r, g.g, g.b, g.a).length() - 1.0) > 0.02 or fin.y > maxf(a.g + 0.3, 2.6) or not c.sitio.grow(3.6).has_point(Vector2(fin.x, fin.z)):
			mal += 1
			if mal < 6:
				print("      pieza rara %d: de %s a %s" % [k, a, q])
	_comprueba("%d piezas, y cada una acaba en su sitio del monton (%d mal)" % [n, mal], mal == 0 and n >= 150 and n <= 400)


func _golpes() -> void:
	var antes := c.lleva
	_golpe(1.5)
	_golpe(2.5)
	_comprueba("un punetazo de raso o una bala no le hacen nada", c.lleva == antes)
	_golpe(10.0, Vector3.RIGHT, 5)
	_golpe(10.0, Vector3.RIGHT, 6)
	_comprueba("lo que vuela y ademas revienta es un solo golpe (%.0f)" % c.lleva, is_equal_approx(c.lleva, 10.0))
	_golpe(14.0, Vector3.RIGHT, 7)
	_comprueba("y cuenta lo mas fuerte (%.0f)" % c.lleva, is_equal_approx(c.lleva, 14.0))
	for k in 60:
		await get_tree().physics_frame
		_golpe(7.0, Vector3.RIGHT, 9)
	_comprueba("un chorro de un segundo no la tira (%.0f)" % c.lleva, c.lleva < c.aguanta * 0.65 and c.lleva > 18.0)
	_pasan(Derrumbes.OLVIDA + 1.0)
	_golpe(5.0)
	_comprueba("si la dejan en paz se le olvida (%.0f)" % c.lleva, is_equal_approx(c.lleva, 5.0))
	_pasan(Derrumbes.OLVIDA + 1.0)
	# de verdad: con un ataque que da en la pared, y con una explosion
	var j: Jugador = juego.jugador
	var a := der.delante() + Vector3.UP * 1.2
	var ficha := Choque.suelto(j, "obus", 9)
	ficha.poderio = 500
	j.global_position = Vector3(a.x, 0.0, a.z)
	var para := Barrera.detiene(get_tree(), a, c.centro() + Vector3.UP * 1.2, 0.0, j, 1.0, ficha)
	_comprueba("un ataque que da en su pared se para en ella, cuenta y la marca (%.1f; %d heridas)" % [c.lleva, casa.heridas.paredes.size()], para is Muralla and c.lleva > 5.0 and casa.heridas.paredes.size() > 0)
	_pasan(2.0)
	var lleva := c.lleva
	var e := Explosion.new()
	e.de = j
	e.radio = 3.0
	e.position = Vector3(c.sitio.position.x - 1.0, 0.4, c.sitio.get_center().y)
	juego.add_child(e)
	des.estalla(e.position, 3.0, j, 1.0, 9.0)
	_comprueba("una explosion a su lado tambien (%.1f mas)" % (c.lleva - lleva), c.lleva > lleva + 5.0)
	e.queue_free()
	des.limpia()
	_comprueba("limpia deja la casa como nueva", c.lleva == 0.0 and c.fase == Derrumbes.Fase.EN_PIE)
	await _espera(2)


func _aviso() -> void:
	var antes := casa.heridas.paredes.size()
	_golpe(c.aguanta * 0.4)
	_comprueba("con menos de la mitad no avisa", not c.avisada)
	_pasan(1.0)
	_golpe(c.aguanta * 0.2)
	await _espera(20)
	_comprueba("a la mitad cruje y le corren grietas (%d)" % (casa.heridas.paredes.size() - antes), c.avisada and casa.heridas.paredes.size() > antes and des._polvo.visible)
	_comprueba("y sigue en pie", c.fase == Derrumbes.Fase.EN_PIE and _choque_suyo(c.choque))
	des.limpia()
	await _espera(2)


func _cae() -> void:
	var veces := [0]
	var oye := func(o: int) -> void: veces[0] += int(o == c.o)
	des.roto.connect(oye)
	juego.jugador.global_position = der.delante()
	casa.heridas.pared(Vector3(c.sitio.position.x, 1.5, c.sitio.get_center().y), Vector3.LEFT, 1.2)
	await _espera(20)
	_comprueba("cae", _golpe(c.aguanta + 1.0) and c.fase == Derrumbes.Fase.TIEMBLA)
	_comprueba("mientras tiembla sigue parando, y se marca su sitio", _choque_suyo(c.choque) and der._marca != null and der._marca.visible)
	_comprueba("y no se la puede tirar otra vez", not _golpe(99.0))
	var k: int = await _hasta_fase(Derrumbes.Fase.CAE)
	_comprueba("cede al cabo de algo menos de un segundo (%d pasos)" % k, k > 30 and k < 60)
	_comprueba("se va su choque y entran los de la ruina", not _choque_suyo(c.choque) and Array(c.muros).all(_choque_suyo))
	_comprueba("se le quitan los boquetes", casa.heridas.paredes.all(func(h: Heridas.Herida) -> bool: return h.cara / 4 != c.choque))
	k = await _hasta_fase(Derrumbes.Fase.RUINA)
	_comprueba("y en segundo y medio esta en el suelo (%d pasos)" % k, k > 60 and k < 110)
	_golpe(99.0)
	casa.heridas.pared(Vector3(c.sitio.position.x + 0.2, 0.5, c.sitio.end.y - 0.4), Vector3.LEFT, 1.0)
	casa.heridas.suelo(c.centro(), 1.5)
	_comprueba("la ruina ni se rompe ni se agrieta, y ha caido una sola vez (%d)" % veces[0], c.fase == Derrumbes.Fase.RUINA and veces[0] == 1 and casa.heridas.crateres.is_empty() and casa.heridas.paredes.is_empty())
	_comprueba("lo que solo se dibuja caida ya se dibuja, y la marca no", casa._trozos[c.trozos[2]].layers == 1 and not der._marca.visible)
	des.roto.disconnect(oye)
	des.limpia()
	await _espera(2)
	_comprueba("y limpia la levanta con sus choques, sus caminos y sus materiales", _choque_suyo(c.choque) and Array(c.muros).all(func(i: int) -> bool: return not _choque_suyo(i)) and des._heridos.is_empty() and des.rotos.is_empty() and _celdas_raras() == 0)


## Celdas de dentro de la casa por las que se puede andar
func _abiertas_dentro() -> int:
	return Array(casa.celdas_de(c.choque)).filter(func(k: int) -> bool: return c.sitio.has_point(casa._ruta.get_point_position(Vector2i(k % casa._celdas.x, k / casa._celdas.x))) and not casa._ruta.is_point_solid(Vector2i(k % casa._celdas.x, k / casa._celdas.x))).size()


## Celdas que no estan como el primer dia
func _celdas_raras() -> int:
	var n := 0
	for z in casa._celdas.y:
		for x in casa._celdas.x:
			var i := z * casa._celdas.x + x
			n += int(casa._ruta.is_point_solid(Vector2i(x, z)) != (casa._anda0[i] == 0)) + int(casa._dentro[i] != casa._dentro0[i])
	return n


func _debajo() -> void:
	var j: Jugador = juego.jugador
	j.a_salvo = 0.0
	j.vida = j.vida_maxima
	var pared := Vector3(c.sitio.position.x - j.radio - 0.02, 0.0, c.sitio.get_center().y + 0.6)
	j.global_position = pared
	var lejos := _enemigo(Enemigo.Tipo.PEGADOR, casa.sitio_libre(Vector3(c.sitio.position.x - 6.0, 0.0, c.sitio.get_center().y), 0.4), false)
	var cerca := _enemigo(Enemigo.Tipo.PEGADOR, casa.sitio_libre(Vector3(c.sitio.get_center().x, 0.0, c.sitio.end.y + 0.5), 0.35), false)
	var flojo := _enemigo(Enemigo.Tipo.PEGADOR, casa.sitio_libre(Vector3(c.sitio.position.x + 2.0, 0.0, c.sitio.end.y + 0.5), 0.35), false)
	await _espera(4)
	flojo.vida = 3.0
	var quien := []
	flojo.golpeado.connect(func(_c: float, _d: Vector3) -> void: quien.append(Autoria.busca(flojo)))
	var antes := cerca.vida
	des.de_quien = j.get_instance_id()
	der.tira(c, Vector3.RIGHT, j.get_instance_id())
	await _hasta_fase(Derrumbes.Fase.RUINA)
	_comprueba("a quien esta pegado a la pared le quita un quinto (%.0f de %.0f) y lo tira" % [j.vida_maxima - j.vida, j.vida_maxima], absf(j.vida_maxima * 0.8 - j.vida) < j.vida_maxima * 0.06)
	_comprueba("a un enemigo de al lado tambien (%.0f de %.0f)" % [antes - cerca.vida, cerca.vida_maxima], cerca.vida < antes)
	_comprueba("a quien esta a 6 metros, nada", lejos.vida == lejos.vida_maxima)
	_comprueba("y puede tumbar a un enemigo flojo, que cuenta para quien la ha tirado", (not is_instance_valid(flojo) or not flojo.en_pie()) and quien == [j])
	await _espera(60)
	_comprueba("nadie se queda dentro de nada", get_tree().get_nodes_in_group(Luchador.GRUPO).all(func(l: Luchador) -> bool: return not l.en_pie() or casa.libre(l.global_position, l.radio * 0.8)))
	# con un punto de vida
	des.limpia()
	await _espera(4)
	j.vida = 1.0
	j.a_salvo = 0.0
	j.global_position = pared
	der.tira(c, Vector3.LEFT, 0)
	await _hasta_fase(Derrumbes.Fase.RUINA)
	_comprueba("a quien juega no lo mata nunca (%.1f)" % j.vida, j.en_pie())
	j.vida = 12.0
	des.limpia()
	await _espera(4)
	j.a_salvo = 0.0
	j.global_position = pared
	der.tira(c, Vector3.LEFT, 0)
	await _hasta_fase(Derrumbes.Fase.RUINA)
	_comprueba("ni con doce (%.1f)" % j.vida, j.en_pie() and j.vida < 12.0)
	# quien este dentro en mitad de la caida
	des.limpia()
	await _espera(4)
	j.vida = j.vida_maxima
	der.tira(c, Vector3.RIGHT, 0)
	await _hasta_fase(Derrumbes.Fase.CAE)
	var malos := 0
	for q: Vector2 in [Vector2(0.5, 0.5), Vector2(0.85, 0.3), Vector2(0.1, 0.9), Vector2(0.98, 0.02), Vector2(0.03, 0.05), Vector2(0.95, 0.95)]:
		j.global_position = Vector3(c.sitio.position.x + c.sitio.size.x * q.x, 0.0, c.sitio.position.y + c.sitio.size.y * q.y)
		j.velocity = Vector3.ZERO
		await _espera(5)
		if not casa.libre(j.global_position, j.radio * 0.8) or _sin_salida(j.global_position):
			malos += 1
			print("      atrapado en ", j.global_position)
	_comprueba("a quien pilla dentro se le saca a un sitio libre y con salida", malos == 0)
	for e: Enemigo in juego.enemigos:
		if is_instance_valid(e):
			e.queue_free()
	juego.enemigos.clear()
	j.vida = j.vida_maxima
	des.limpia()
	await _espera(4)


## Desde ahi no se llega andando a la plaza
func _sin_salida(p: Vector3) -> bool:
	return casa._ruta.get_point_path(casa._celda_libre(p), casa._celda_libre(Vector3.ZERO)).is_empty()


func _paso() -> void:
	var fuera := der.delante()
	# de un lado a otro de la casa: de la plaza al callejon
	var a := casa.sitio_libre(Vector3(c.sitio.position.x - 1.5, 0.0, c.sitio.position.y + 2.0), 0.5)
	var b := casa.sitio_libre(Vector3(c.sitio.position.x + 3.4, 0.0, c.sitio.end.y + 1.5), 0.5)
	var antes := _largo(a, b)
	var libres := _libres()
	der.tira(c, Vector3.RIGHT, 0)
	await _hasta_fase(Derrumbes.Fase.RUINA)
	await _espera(40)
	var luego := _largo(a, b)
	_comprueba("rodearla eran %.1f m y por la ruina son %.1f" % [antes, luego], luego > 0.0 and luego < antes - 0.8)
	_comprueba("se abren %d celdas, y ninguna fuera de donde estaba" % (_libres() - libres), _libres() - libres > 60 and Array(des._abiertas.get(c.o, PackedInt32Array())).all(func(k: int) -> bool: return c.sitio.grow(1.0).has_point(casa._ruta.get_point_position(Vector2i(k % casa._celdas.x, k / casa._celdas.x)))))
	# el paso mide tres metros: alguien de 1,5 de radio llega de un lado a otro
	_comprueba("cabe un paso de tres metros", _cruza(a, b, 1.5))
	# y lo cruza un marine de verdad, persiguiendo
	var m: Marine = juego._marine("sable", a)
	juego.jugador.global_position = b
	juego.jugador.vida_maxima = 9999.0
	juego.jugador.vida = 9999.0
	var dentro := false
	for k in 600:
		await get_tree().physics_frame
		if not is_instance_valid(m):
			break
		dentro = dentro or c.sitio.has_point(Vector2(m.global_position.x, m.global_position.z))
		if m.global_position.distance_to(b) < 2.2:
			break
	_comprueba("un marine lo cruza para llegar a quien esta al otro lado (queda a %.1f m)" % m.global_position.distance_to(b), dentro and m.global_position.distance_to(b) < 2.6)
	juego.jugador.vida_maxima = 100.0
	juego.jugador.vida = 100.0
	juego.bots.erase(m)
	m.queue_free()
	var ojo := Vector3(c.sitio.position.x - 2.0, 1.6, c.sitio.position.y + 2.0)
	_comprueba("la camara tambien lo ve abierto", casa.vista(ojo, Vector3(c.sitio.position.x + 2.6, 2.4, c.sitio.position.y + 2.6)).x > 4.0)
	juego.jugador.global_position = fuera
	des.limpia()
	await _espera(4)


func _libres() -> int:
	var n := 0
	for z in casa._celdas.y:
		for x in casa._celdas.x:
			n += int(not casa._ruta.is_point_solid(Vector2i(x, z)))
	return n


func _largo(a: Vector3, b: Vector3) -> float:
	var r := casa._ruta.get_point_path(casa._celda_libre(a), casa._celda_libre(b))
	var l := 0.0
	for i in range(1, r.size()):
		l += r[i - 1].distance_to(r[i])
	return l


## Alguien de ese radio llega de `a` a `b` sin salirse de alrededor de la casa
func _cruza(a: Vector3, b: Vector3, radio: float) -> bool:
	var paso := 0.1
	var zona := c.sitio.grow(3.0)
	var vistos := {}
	var cola: Array[Vector2i] = []
	for z in ceili(zona.size.y / paso):
		for x in ceili(zona.size.x / paso):
			var p := zona.position + Vector2(x, z) * paso
			if p.distance_to(Vector2(a.x, a.z)) < 1.2 and casa._despejado(Vector3(p.x, 0.0, p.y), radio + 0.1) >= radio:
				cola.append(Vector2i(x, z))
	while not cola.is_empty():
		var q: Vector2i = cola.pop_back()
		var p := zona.position + Vector2(q) * paso
		if vistos.has(q) or not zona.has_point(p) or casa._despejado(Vector3(p.x, 0.0, p.y), radio + 0.1) < radio:
			continue
		# por dentro de donde estaba la casa: rodeandola no vale
		if not c.sitio.grow(0.2).has_point(p) and p.distance_to(Vector2(a.x, a.z)) > 2.2 and p.distance_to(Vector2(b.x, b.z)) > 2.2:
			continue
		vistos[q] = true
		if p.distance_to(Vector2(b.x, b.z)) < 1.2:
			return true
		for v: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			cola.append(q + v)
	return false


func _disparos() -> void:
	var m := c.sitio.get_center()
	var pasan := [0, 0]
	for vez in 2:
		for y: float in [1.2, 1.45]:
			for k in 9:
				var z := lerpf(c.sitio.position.y + 0.5, c.sitio.end.y - 0.5, k / 8.0)
				var x := lerpf(c.sitio.position.x + 0.5, c.sitio.end.x - 0.5, k / 8.0)
				pasan[vez] += int(casa.corta(Vector3(c.sitio.position.x - 1.0, y, z), Vector3(c.sitio.end.x - 0.2, y, z), 0.0).is_empty())
				pasan[vez] += int(casa.corta(Vector3(x, y, c.sitio.end.y + 1.0), Vector3(x, y, c.sitio.position.y + 0.2), 0.0).is_empty())
		if vez == 0:
			der.tira(c, Vector3(m.x, 0.0, m.y), 0)
			await _hasta_fase(Derrumbes.Fase.RUINA)
	_comprueba("de pie no pasa ningun disparo (%d de 36); caida, casi todos: solo los para la puerta (%d)" % pasan, pasan[0] == 0 and pasan[1] >= 30)
	des.limpia()
	await _espera(2)


func _vuelve() -> void:
	var ojo := Camera3D.new()
	juego.add_child(ojo)
	ojo.current = true
	var j: Jugador = juego.jugador
	j.global_position = der.delante()
	var mira := func(si: bool) -> void: ojo.look_at_from_position(der.delante() + Vector3.UP * 2.0, c.centro() if si else der.delante() * 2.0 - c.centro())
	mira.call(true)
	der.tira(c, Vector3.RIGHT, 0)
	await _hasta_fase(Derrumbes.Fase.RUINA)
	c.cuando = des._reloj - Derrumbes.VUELVE - 1.0
	await _espera(45)
	_comprueba("a los 90 s, si se mira no vuelve", c.fase == Derrumbes.Fase.RUINA)
	mira.call(false)
	j.global_position = c.centro() + Vector3(-1.5, 0.0, 0.0)
	await _espera(45)
	_comprueba("ni con alguien dentro", c.fase == Derrumbes.Fase.RUINA and c.sitio.has_point(Vector2(j.global_position.x, j.global_position.z)))
	j.global_position = der.delante()
	await _espera(45)
	_comprueba("sin nadie y sin mirarla, si, y por dentro no se pasa (%d celdas abiertas)" % _abiertas_dentro(), c.fase == Derrumbes.Fase.EN_PIE and _choque_suyo(c.choque) and _abiertas_dentro() == 0)
	mira.call(true)
	der.tira(c, Vector3.RIGHT, 0)
	await _hasta_fase(Derrumbes.Fase.RUINA)
	c.cuando = des._reloj - Derrumbes.HARTA - 1.0
	j.global_position = c.centro() + Vector3(-1.5, 0.0, 0.0)
	await _espera(45)
	_comprueba("a los 150 tampoco con alguien encima", c.fase == Derrumbes.Fase.RUINA)
	j.global_position = der.delante()
	await _espera(25)
	_comprueba("pero si a la vista", c.fase == Derrumbes.Fase.VUELVE)
	_comprueba("y desde que empieza ya no se entra", _choque_suyo(c.choque))
	await _espera(130)
	_comprueba("y acaba en pie", c.fase == Derrumbes.Fase.EN_PIE and not c.o in des.rotos and not des._heridos.has(c.trozos[2]) and _abiertas_dentro() == 0)
	_golpe(c.aguanta + 1.0)
	_comprueba("y se puede volver a tirar", c.fase == Derrumbes.Fase.TIEMBLA)
	des.limpia()
	ojo.queue_free()
	await _espera(2)


func _irse() -> void:
	var j: Jugador = juego.jugador
	j.global_position = der.delante()
	j.come("menhir" if "menhir" in Frutas.TODAS else Frutas.TODAS[0])
	der.tira(c, Vector3.RIGHT, j.get_instance_id())
	await _espera(30)
	j.come(Frutas.TODAS[1])
	await _espera(30)
	_comprueba("cambiar de fruta a mitad no le hace nada", c.fase == Derrumbes.Fase.CAE)
	j.a_salvo = 0.0
	j.recibe(9999.0, Vector3.RIGHT, 3.0)
	await _espera(120)
	_comprueba("caer derrotado a mitad, tampoco", c.fase == Derrumbes.Fase.RUINA)
	j.vida = j.vida_maxima
	des.limpia()
	await _espera(10)
	der.tira(c, Vector3.RIGHT, j.get_instance_id())
	await _espera(58)
	await juego.quita_isla()
	await _espera(20)
	_comprueba("ni irse de la isla mientras cae", juego.escenario == null and not is_instance_valid(des))
	juego.pon_villa()
	_toma()
	await _espera(4)
	_comprueba("y al volver esta en pie", c.fase == Derrumbes.Fase.EN_PIE and _choque_suyo(c.choque))


## Como la tira quien juega: con sus botones, a tres metros de la pared (LEJOS=), soltando lo que tenga listo. Lo que no le llega no cuenta: lo que protege, lo que busca a
## un enemigo, los tajos que sin nadie delante no hieren
func _jugando() -> void:
	var cual := OS.get_environment("FRUTA")
	var fuerte: String = Frutas.TODAS.reduce(func(a: String, b: String) -> String: return b if int(Frutas.PODER[b]) > int(Frutas.PODER[a]) else a)
	for q: Array in ([[fuerte, 900, 2, 4], ["azar", 50, 6, 12]] if cual == "" else (Frutas.TODAS if cual == "todas" else [cual]).map(func(f: String) -> Array: return [f, 900, 1, 99])):
		var van := await _tira_jugando(q[0], q[1])
		if cual == "":
			_comprueba("con %s y %d puntos la tiran %d ataques que le lleguen" % [q[0], q[1], van], van >= q[2] and van <= q[3])
	des.limpia()


func _tira_jugando(fruta: String, puntos: int) -> int:
	var j: Jugador = juego.jugador
	des.limpia()
	j.puntos_fijos = puntos
	await _come("panal" if fruta != "panal" else "geoda")
	await _come(fruta)
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	var fuera := der.delante()
	var hacia := (c.centro() - fuera).normalized()
	var pared: Vector3 = casa.corta(fuera + Vector3.UP, c.centro() + Vector3.UP, 0.0)["punto"]
	var usos := 0
	var dice := []
	var lejos := float(OS.get_environment("LEJOS")) if OS.get_environment("LEJOS") != "" else 3.0
	var llegan := 0
	while c.fase == Derrumbes.Fase.EN_PIE and usos < 40:
		for i in j.repertorio.fruta.size():
			var t: Tecnica = j.repertorio.fruta[i]
			for k in 900:
				if j.repertorio.en_marcha() == null and t.recarga <= 0.0:
					break
				t.recarga = 0.0
				await _espera(1)
			j.global_position = casa.sitio_libre(Vector3(pared.x, 0.05, pared.z) - hacia * lejos, 0.4)
			j.velocity = Vector3.ZERO
			j.vida = j.vida_maxima
			j.rumbo = atan2(hacia.x, hacia.z)
			j.rotation.y = j.rumbo
			juego.camara.guinada = j.rumbo + PI
			await _espera(6)
			var antes := c.lleva
			var marcas := casa.heridas.paredes.filter(func(h: Heridas.Herida) -> bool: return h.cara / 4 == c.choque).size()
			juego.botonera._pulsa(i)
			await _espera(40)
			juego.botonera._suelta(i)
			for k in 420:
				await _espera(1)
				if c.fase != Derrumbes.Fase.EN_PIE or k > 100 and j.repertorio.en_marcha() == null:
					break
			usos += 1
			llegan += int(c.lleva > antes or c.fase != Derrumbes.Fase.EN_PIE)
			marcas = casa.heridas.paredes.filter(func(h: Heridas.Herida) -> bool: return h.cara / 4 == c.choque).size() - marcas
			dice.append("%s %s%s" % [t.id, "la tira" if c.fase != Derrumbes.Fase.EN_PIE else "%.0f" % (c.lleva - antes), " (marca la pared y no cuenta)" if marcas > 0 and c.lleva <= antes and c.fase == Derrumbes.Fase.EN_PIE else ""])
			if c.fase != Derrumbes.Fase.EN_PIE:
				break
	print("     %s, %d puntos: %d ataques, y le llegan %d: %s" % [fruta, puntos, usos, llegan, ", ".join(dice)])
	await _hasta_fase(Derrumbes.Fase.RUINA)
	return llegan


func _fotos() -> void:
	var j: Jugador = juego.jugador
	j.global_position = der.delante()
	var hacia := c.centro() - j.global_position
	j.rumbo = atan2(hacia.x, hacia.z)
	j.rotation.y = j.rumbo
	juego.camara.guinada = atan2(-hacia.x, -hacia.z)
	juego.camara.coloca()
	await _espera(30)
	await _retrata("casa_antes")
	var antes: Vector2i = await _retrata("casa_antes")
	var mas := Vector2i.ZERO
	# para comparar: lo que cuesta una explosion de las grandes en el mismo sitio
	if OS.get_environment("COMPARA") != "":
		var x := Explosion.new()
		x.de = j
		x.radio = 4.0
		x.position = c.centro() - hacia.normalized() * 7.0
		juego.add_child(x)
		x.estalla()
		for k in 4:
			await _espera(8)
			await _retrata("explosion_%d" % (k * 8 + 8))
		await _espera(150)
		des.limpia()
	# tocada: a la mitad del aguante, con dos boquetes
	var pared := casa.corta(j.global_position + Vector3.UP * 1.3, c.centro() + Vector3.UP * 1.3, 0.0)
	for y: float in [1.4, 2.2]:
		casa.heridas.pared(pared["punto"] + Vector3.UP * (y - 1.3), pared["normal"], 0.8)
	_golpe(c.aguanta * 0.55, hacia.normalized())
	await _espera(14)
	await _retrata("casa_tocada")
	der.tira(c, Vector3(hacia.x, 0.0, hacia.z), j.get_instance_id())
	var van := 0
	for k: int in CUADROS:
		await _espera(maxi(k - van, 0))
		van = k + 1
		var q: Vector2i = await _retrata("casa_%03d" % k)
		mas = mas.max(q - antes)
	print("     de pie, %d dibujos y %d triangulos; mientras cae, hasta %d y %d mas" % [antes.x, antes.y, mas.x, mas.y])
	# la ruina, desde donde la mira quien pasa: x, z, hacia donde y lo que sube la vista
	juego.camara.set_process(false)
	juego.camara.set_physics_process(false)
	var ojo := Camera3D.new()
	juego.add_child(ojo)
	ojo.fov = 70.0
	ojo.make_current()
	j.global_position = Vector3(17.6, 0.05, -5.4)
	for v: Array in [["plaza", 6.2, -3.4, 83.0, 2.9], ["paso", 13.4, -6.3, 92.0, 2.2], ["callejon", 19.0, 0.8, 30.0, 2.0], ["fondo", 23.2, 7.5, -14.0, 2.9]]:
		var a := deg_to_rad(v[3])
		ojo.global_position = Vector3(v[1], v[4], v[2])
		ojo.look_at(ojo.global_position + Vector3(sin(a), -0.1, -cos(a)))
		await _espera(12)
		await _retrata("ruina_" + String(v[0]))
	# y vuelve a la vista
	ojo.global_position = Vector3(6.2, 2.9, -3.4)
	ojo.look_at(ojo.global_position + Vector3(0.99, -0.1, -0.12))
	j.global_position = Vector3(9.0, 0.05, -1.0)
	der._vuelve(c)
	van = 0
	for k: int in [25, 60, 95, 130]:
		await _espera(k - van)
		van = k
		await _retrata("vuelve_%03d" % k)
	ojo.queue_free()
	juego.camara.set_process(true)
	juego.camara.set_physics_process(true)
	des.limpia()


## La foto, y lo que ha costado: dibujos, triangulos y milisegundos. Sin tarjeta grafica el tiempo es casi todo de pintar pixeles: sirve para comparar unas con otras
func _retrata(nombre: String) -> Vector2i:
	if DisplayServer.get_name() == "headless":
		return Vector2i.ZERO
	var ms := INF
	var im: Image
	for vez in 2:
		var t := Time.get_ticks_usec()
		RenderingServer.force_draw(false, 0.0)
		im = get_viewport().get_texture().get_image()
		ms = minf(ms, (Time.get_ticks_usec() - t) / 1000.0)
	im.save_png("%s/%s.png" % [_dir, nombre])
	var r := Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	print("     %s: %d dibujos, %d triangulos, %.0f ms" % [nombre, r.x, r.y, ms])
	return r
