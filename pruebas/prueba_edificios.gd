extends "res://pruebas/base_prueba.gd"
## Todo lo que se parte solo (edificios.py, en el generador del pueblo): se cae, deja escombros por los que se pasa, no bloquea nada, no abre la isla por donde no se anda, no
## se dibuja mas que un dia cualquiera y vuelve como estaba. PARTES=uno,diez,todos,vista,vuelve,encerrado elige partes. Con pantalla, `fotos`.

const TODAS := ["uno", "diez", "todos", "vista", "vuelve", "encerrado"]

var casa: Escenario
var des: Destrozos
var der: Derrumbes
var solas: Array = []
var _antes := {}              ## celdas a las que se llega andando con todo en pie
var _vuelos0 := 0


func _corre() -> void:
	juego.poblacion.semilla = 5
	juego.pon_villa()
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	casa = juego.escenario
	des = casa.destrozos
	der = des.derrumbes
	solas = der.casas.filter(func(c: Derrumbes.Casa) -> bool: return c.sola)
	for k in 1500:
		if casa._trozos.all(func(m: MeshInstance3D) -> bool: return m != null):
			break
		await get_tree().process_frame
	await _espera(4)
	_vuelos0 = casa._vuelos.size()
	var clases := {}
	for c: Derrumbes.Casa in solas:
		clases[c.aguanta] = clases.get(c.aguanta, 0) + 1
	var orden := clases.keys()
	orden.sort()
	print("     %d edificios (%d cierran el paso), por lo que aguantan: %s; %d trozos" % [solas.size(), solas.filter(func(c: Derrumbes.Casa) -> bool: return c.cierra).size(), orden.map(func(k: float) -> String: return "%s: %d" % [snappedf(k, 0.1), clases[k]]), casa._trozos.size()])
	_comprueba("estan todos los que dice la tabla de vistas", solas.size() == casa.datos.edificios and solas.size() > 0)
	_comprueba("en pie: sus choques puestos, y los de las ruinas quitados", solas.all(func(c: Derrumbes.Casa) -> bool: return Array(c.choques).all(_puesto) and Array(c.muros).all(func(i: int) -> bool: return not _puesto(i))))
	_comprueba("y ni un trozo de los que solo se ven por un hueco", range(casa._trozos.size()).all(func(i: int) -> bool: return int(casa.datos.llenos[i]) >= 0 or casa._visto[i] == 0))
	var partes := OS.get_environment("PARTES").split(",", false)
	for p: String in TODAS:
		if partes.is_empty() or p in partes:
			await call("_" + p)
	if "fotos" in partes and not _en_seco():
		await _fotos()


func _puesto(i: int) -> bool:
	return not casa._formas[i].disabled


func _hasta_que(cond: Callable, tope: int) -> int:
	for k in tope:
		if cond.call():
			return k
		await get_tree().physics_frame
	return -1


## Celdas de un cuarto de metro a las que se llega andando desde la plaza, con lo que choca ahora. El radio, algo mas que el de quien juega: con menos, por alguna rendija entre
## casas ya se sale con todo en pie
func _alcanza() -> Dictionary:
	var paso := 0.25
	var mapa: Rect2 = casa.datos.suelo.grow(4.0)
	var visto := {}
	var de := casa.sitio_libre(Vector3.ZERO, 0.35)
	var cola: Array[Vector2i] = [Vector2i(roundi(de.x / paso), roundi(de.z / paso))]
	visto[cola[0]] = true
	while not cola.is_empty():
		var c: Vector2i = cola.pop_back()
		for v: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := c + v
			if visto.has(q) or not mapa.has_point(Vector2(q) * paso) or casa._despejado(Vector3(q.x * paso, 0.0, q.y * paso), 0.41) < 0.40:
				continue
			visto[q] = true
			cola.append(q)
	return visto


func _celdas_raras() -> int:
	var n := 0
	for z in casa._celdas.y:
		for x in casa._celdas.x:
			var i := z * casa._celdas.x + x
			n += int(casa._ruta.is_point_solid(Vector2i(x, z)) != (casa._anda0[i] == 0)) + int(casa._dentro[i] != casa._dentro0[i])
	return n


func _uno() -> void:
	var grandes := solas.filter(func(c: Derrumbes.Casa) -> bool: return minf(c.medio.x, c.medio.y) > 1.8)
	var abre: Derrumbes.Casa = grandes.filter(func(c: Derrumbes.Casa) -> bool: return not c.cierra)[0]
	var cierran := solas.filter(func(c: Derrumbes.Casa) -> bool: return c.cierra)
	for c: Derrumbes.Casa in [abre] + cierran.slice(0, 1):
		juego.jugador.global_position = der.delante(c)
		await _espera(5)
		der.tira(c, Vector3.RIGHT, juego.jugador.get_instance_id())
		_comprueba("%s: tiembla y sigue parando" % ("cierra el paso" if c.cierra else "deja pasar"), c.fase == Derrumbes.Fase.TIEMBLA and _puesto(c.choque))
		var k: int = await _hasta_que(func() -> bool: return c.fase == Derrumbes.Fase.CAE, 200)
		if c.cierra:
			_comprueba("  cede (%d pasos) y se queda en una barrera a la altura del pecho" % k, k > 30 and _puesto(c.choque) and _alto(c.choque) <= 1.4)
		else:
			_comprueba("  cede (%d pasos): se quita su choque" % k, k > 30 and not _puesto(c.choque) and Array(c.muros).all(_puesto))
		k = await _hasta_que(func() -> bool: return c.fase == Derrumbes.Fase.RUINA, 300)
		_comprueba("  y queda en escombros (%d pasos), con sus montones (%d)" % [k, der.montones.multimesh.visible_instance_count], k > 0 and der.montones.visible and der.montones.multimesh.visible_instance_count > 0)
		var suyos := range(casa._trozos.size()).filter(func(i: int) -> bool: return int(casa.datos.llenos[i]) < 0 and casa._visto[i] == 1)
		print("     por su hueco se encienden %d trozos que no se veian con todo en pie" % suyos.size())
		des.limpia()
		await _espera(3)
		_comprueba("  y limpia lo levanta", c.fase == Derrumbes.Fase.EN_PIE and _puesto(c.choque) and casa._faltan.is_empty() and Array(casa._idos).all(func(n: int) -> bool: return n == 0) and _celdas_raras() == 0)


func _alto(i: int) -> float:
	return casa._cajas[i][6] if i < casa._cajas.size() else casa._cilindros[i - casa._cajas.size()][3]


## Las diez mas cercanas a la plaza en el mismo paso: lo que cuestan las cuentas en cada paso
func _diez() -> void:
	var l := solas.duplicate()
	l.sort_custom(func(a: Derrumbes.Casa, b: Derrumbes.Casa) -> bool: return a.centro().length() < b.centro().length())
	juego.jugador.global_position = casa.sitio_libre(Vector3.ZERO, 0.4)
	await _espera(10)
	der.set_physics_process(false)
	des.set_physics_process(false)
	var base := 0
	for k in 60:
		base = maxi(base, _cuenta())
		await get_tree().physics_frame
	# tres veces, y de cada paso, la mejor: lo que tarda de mas es de lo que corre al lado
	var t := 1 << 30
	var pasos: Array[int] = []
	pasos.resize(330)
	pasos.fill(1 << 30)
	for vez in 3:
		var a := Time.get_ticks_usec()
		for c: Derrumbes.Casa in l.slice(0, 10):
			der.tira(c, Vector3.RIGHT, juego.jugador.get_instance_id())
		t = mini(t, Time.get_ticks_usec() - a)
		for k in 330:
			pasos[k] = mini(pasos[k], _cuenta())
			await get_tree().physics_frame
		if vez < 2:
			des.limpia()
			await get_tree().physics_frame
	der.set_physics_process(true)
	des.set_physics_process(true)
	var orden := range(330)
	orden.sort_custom(func(a: int, b: int) -> bool: return pasos[a] > pasos[b])
	print("     diez a la vez: tirarlas, %d us; cada paso de media %d us; en reposo, el peor %d; los ocho peores (paso, us): %s" % [t, pasos.reduce(func(a: int, b: int) -> int: return a + b, 0) / 330, base, str(orden.slice(0, 8).map(func(k: int) -> Array: return [k, pasos[k]]))])
	_comprueba("ningun paso pasa de 4 ms (%d us)" % pasos[orden[0]], pasos[orden[0]] < 4000)
	_comprueba("tirar diez en el mismo paso, menos de 4 ms de cuentas (%d us)" % t, t < 4000)
	_comprueba("y todas acaban en escombros", l.slice(0, 10).all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.RUINA))
	des.limpia()
	await _espera(5)


## Un paso de Destrozos y de Derrumbes, en microsegundos
func _cuenta() -> int:
	var t := Time.get_ticks_usec()
	des._physics_process(1.0 / 60.0)
	der._physics_process(1.0 / 60.0)
	return Time.get_ticks_usec() - t


func _todos() -> void:
	_antes = _alcanza()
	var muelle: Vector3 = Islas.ficha(Islas.PRIMERA)["muelle"]
	var camino := casa._ruta.get_point_path(casa._celda_libre(Vector3.ZERO), casa._celda_libre(muelle)).size()
	for c: Derrumbes.Casa in der.casas:
		der.tira(c, Vector3.RIGHT, juego.jugador.get_instance_id())
	var k: int = await _hasta_que(func() -> bool: return der.casas.all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.RUINA), 2500)
	_comprueba("se cae la isla entera: %d edificios en %d pasos" % [der.casas.size(), k], k > 0)
	var quedan := des._por_mirar.size()
	k = await _hasta_que(func() -> bool: return des._por_mirar.is_empty(), 2500)
	_comprueba("y se miran todas las celdas que se abren (quedaban %d; %d pasos mas)" % [quedan, k], k >= 0)
	var sin := casa._ruta.get_point_path(casa._celda_libre(Vector3.ZERO), casa._celda_libre(muelle)).size()
	_comprueba("de la plaza al muelle se sigue llegando (%d celdas; antes, %d)" % [sin, camino], sin > 0)
	var despues := _alcanza()
	var nuevas := despues.keys().filter(func(q: Vector2i) -> bool: return not _antes.has(q))
	var perdidas := _antes.keys().filter(func(q: Vector2i) -> bool: return not despues.has(q))
	var fuera := 0
	var muestra := []
	for q: Vector2i in nuevas:
		var p := Vector2(q) * 0.25
		for r: Array in casa.datos.fuera + casa.datos.mar:
			if p.x > r[0] and p.x < r[2] and p.y > r[1] and p.y < r[3]:
				fuera += 1
				if muestra.size() < 5:
					muestra.append(p)
				break
	_comprueba("no se sale de la isla por ningun hueco: %d celdas fuera %s" % [fuera, str(muestra)], fuera == 0)
	print("     se abren %.0f m2 y se pierden %.0f" % [nuevas.size() * 0.0625, perdidas.size() * 0.0625])
	for q: Vector2i in perdidas.slice(0, 200).filter(func(v: Vector2i) -> bool: return (v.x + v.y * 7) % 29 == 0).slice(0, 6):
		var p := Vector2(q) * 0.25
		var l := der.casas.duplicate()
		l.sort_custom(func(a: Derrumbes.Casa, b: Derrumbes.Casa) -> bool: return a.falta(p) < b.falta(p))
		print("      se pierde %s, a %.2f m del edificio %d (%s, medio %s, cierra %s)" % [p, l[0].falta(p), l[0].es, l[0].centro(), l[0].medio, l[0].cierra])
	_comprueba("y no se encierra a nadie: lo que se pierde es sitio de los escombros (%d celdas)" % perdidas.size(), perdidas.size() < 160)
	_comprueba("quien juega no se ha quedado dentro de nada", casa.libre(juego.jugador.global_position, juego.jugador.radio * 0.8))


## Con la isla entera por el suelo, no se dibuja mas que en la peor vista con todo en pie
func _vista() -> void:
	if solas.any(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.EN_PIE):
		for c: Derrumbes.Casa in der.casas:
			der.tira(c, Vector3.RIGHT, 0)
		await _hasta_que(func() -> bool: return der.casas.all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.RUINA), 2500)
	var peor := Vector2i.ZERO
	var donde := Vector3.ZERO
	var tarda: Array[int] = []
	var partes := []
	var n := 0
	var suelo := casa.datos.suelo
	for i in 10:
		for j in 12:
			var p := Vector3(suelo.position.x + suelo.size.x * (i + 0.5) / 10.0, 0.0, suelo.position.y + suelo.size.y * (j + 0.5) / 12.0)
			if not casa.libre(p, 0.4) or casa._celda_libre(p) == null or casa._ruta.is_point_solid(casa._celda(p)):
				continue
			juego.jugador.global_position = p
			juego.jugador.velocity = Vector3.ZERO
			await _espera(4)
			var cam := get_viewport().get_camera_3d()
			casa._desde = PackedInt32Array([-2])
			var t := Time.get_ticks_usec()
			casa._mira(cam.global_position)
			tarda.append(Time.get_ticks_usec() - t)
			# por partes: lo que se ve por los huecos, y los escombros
			var m := PackedInt64Array()
			m.resize(casa._palabras)
			for b in der.casas.size():
				m[(casa._trozos.size() + b) >> 6] |= 1 << ((casa._trozos.size() + b) & 63)
			t = Time.get_ticks_usec()
			var h := casa._por_los_huecos(m)
			var t2 := Time.get_ticks_usec()
			der.pinta(h, cam.global_position)
			partes.append([t2 - t, Time.get_ticks_usec() - t2])
			var d := Vector2i.ZERO
			for q in casa._trozos.size():
				if casa._visto[q] == 1:
					d += Vector2i(1, casa._talla[q])
			if der.montones.visible:
				d += Vector2i(1, der.montones.multimesh.visible_instance_count * Monton.INDICES / 3)
			n += 1
			if d.y > peor.y:
				peor = d
				donde = p
	tarda.sort()
	var medio := func(k: int) -> int:
		var l := partes.map(func(q: Array) -> int: return q[k])
		l.sort()
		return l[l.size() / 2]
	print("     %d sitios; lo peor, %d triangulos y %d dibujos en (%.0f, %.0f); mirar que se ve con todo caido: %d us de mediana y %d lo peor (los huecos, %d; los escombros, %d)" % [n, peor.y, peor.x, donde.x, donde.z, tarda[tarda.size() / 2], tarda[-1], medio.call(0), medio.call(1)])
	_comprueba("todo por el suelo: ni mas dibujos ni mas triangulos que la peor vista en pie (%d y %d)" % [int(casa.datos.cupo[0][0]), int(casa.datos.cupo[0][1])], peor.x <= int(casa.datos.cupo[0][0]) and peor.y <= int(casa.datos.cupo[0][1]))
	des.limpia()
	await _espera(5)


## A los 150 s, a la vista o no, todo vuelve
func _vuelve() -> void:
	for c: Derrumbes.Casa in der.casas:
		der.tira(c, Vector3.RIGHT, 0)
	await _hasta_que(func() -> bool: return der.casas.all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.RUINA), 2500)
	juego.jugador.global_position = casa.sitio_libre(Vector3.ZERO, 0.4)
	des._reloj += Derrumbes.HARTA + 2.0
	var k: int = await _hasta_que(func() -> bool: return der.casas.all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.EN_PIE), 3000)
	_comprueba("vuelven todas, de una en una (%d pasos)" % k, k > 0)
	des._reloj += 120.0
	k = await _hasta_que(func() -> bool: return des.rotos.is_empty(), 600)
	_comprueba("y lo que colgaba de ellas (%d siguen rotos)" % des.rotos.size(), k >= 0)
	await _espera(30)
	print("     toldos: %d de %d; choques mal: %s" % [casa._vuelos.size(), _vuelos0, str(solas.filter(func(c: Derrumbes.Casa) -> bool: return not (Array(c.choques).all(_puesto) and Array(c.muros).all(func(i: int) -> bool: return not _puesto(i)))).slice(0, 5).map(func(c: Derrumbes.Casa) -> Array: return [c.es, c.choques, c.muros, c.cierra]))])
	_comprueba("los choques, los toldos y los caminos, como el primer dia (%d celdas raras)" % _celdas_raras(), solas.all(func(c: Derrumbes.Casa) -> bool: return Array(c.choques).all(_puesto) and Array(c.muros).all(func(i: int) -> bool: return not _puesto(i))) and casa._vuelos.size() == _vuelos0 and _celdas_raras() == 0)
	_comprueba("y las alturas de los que habian quedado a medias", solas.all(func(c: Derrumbes.Casa) -> bool: return Array(c.choques).all(func(i: int) -> bool: return absf(_alto(i) - (casa.datos.cajas[i][5] if i < casa._cajas.size() else casa.datos.cilindros[i - casa._cajas.size()][3])) < 0.01)))
	_comprueba("no queda ningun hueco apuntado", casa._faltan.is_empty() and Array(casa._idos).all(func(n: int) -> bool: return n == 0))


## Quien se mete en un sitio al que solo se llega con las casas en el suelo no se queda dentro cuando vuelven
func _encerrado() -> void:
	if _antes.is_empty():
		_antes = _alcanza()
	var sitios: Array[Vector3] = []
	var libres := 0
	var vez := 0
	while vez == 0 or vez < sitios.size():
		des.limpia()
		await _espera(3)
		for c: Derrumbes.Casa in der.casas:
			der.tira(c, Vector3.RIGHT, 0)
		await _hasta_que(func() -> bool: return der.casas.all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.RUINA) and des._por_mirar.is_empty(), 4000)
		if vez == 0:
			var nuevas := _alcanza().keys().filter(func(q: Vector2i) -> bool: return not _antes.has(q))
			var azar := RandomNumberGenerator.new()
			azar.seed = 3
			for k in 6000:
				var q: Vector2i = nuevas[azar.randi() % nuevas.size()]
				var p := Vector3(q.x * 0.25, 0.0, q.y * 0.25)
				if der.casas.all(func(c: Derrumbes.Casa) -> bool: return c.falta(Vector2(p.x, p.z)) > 0.5) and sitios.all(func(o: Vector3) -> bool: return o.distance_to(p) > 9.0):
					sitios.append(p)
					if sitios.size() == 8:
						break
			print("     patios que solo se abren con las casas en el suelo: pruebo %d sitios" % sitios.size())
			if sitios.is_empty():
				break
		juego.jugador.global_position = sitios[vez]
		juego.jugador.velocity = Vector3.ZERO
		await _espera(5)
		des._reloj += Derrumbes.HARTA + 2.0
		await _espera(900)
		var ahora := _alcanza()
		var p: Vector3 = juego.jugador.global_position
		var sale := false
		for x in range(-2, 3):
			for z in range(-2, 3):
				sale = sale or ahora.has(Vector2i(roundi(p.x * 4.0) + x, roundi(p.z * 4.0) + z))
		libres += int(sale)
		print("      en %s: acaba en %s, siguen en el suelo %d casas y %s" % [sitios[vez], p, der._movidas.size(), "sale" if sale else "NO SALE"])
		vez += 1
	_comprueba("nadie se queda encerrado cuando vuelven las casas (%d de %d sitios)" % [libres, sitios.size()], libres == sitios.size())
	des.limpia()
	await _espera(5)


# ---------------------------------------------------------------- fotos

## Dibujos y triangulos de esa foto
func _retrata(nombre: String) -> Vector2i:
	await _foto(nombre)
	var v := Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	print("COSTE %s: %d dibujos, %d triangulos" % [nombre, v.x, v.y])
	return v


## La mas cercana a la plaza de las que cumplen eso
func _una(cumple: Callable) -> Derrumbes.Casa:
	var l := solas.filter(cumple)
	l.sort_custom(func(a: Derrumbes.Casa, b: Derrumbes.Casa) -> bool: return a.centro().length() < b.centro().length())
	return l[0] if not l.is_empty() else null


func _mirando(desde: Vector3, a: Vector3) -> void:
	var j: Jugador = juego.jugador
	j.global_position = desde
	j.velocity = Vector3.ZERO
	var hacia := a - desde
	j.rumbo = atan2(hacia.x, hacia.z)
	j.rotation.y = j.rumbo
	juego.camara.guinada = atan2(-hacia.x, -hacia.z)
	juego.camara.coloca()


## CUALES=casa,grande,muro,arco,tronco,borde,calle,plaza elige cuales. CUALES=medida SITIO=x,z: lo que cuesta de verdad ese sitio, dando la vuelta entera
func _fotos() -> void:
	juego._ayuda.visible = false
	var cuales := OS.get_environment("CUALES").split(",", false)
	if "medida" in cuales:
		await _medida()
		return
	var clases := {
		"casa": func(c: Derrumbes.Casa) -> bool: return c.aguanta == 60.0 and not c.cierra and c.alto > 4.0,
		"grande": func(c: Derrumbes.Casa) -> bool: return c.aguanta == 150.0 and minf(c.medio.x, c.medio.y) > 1.2,
		"muro": func(c: Derrumbes.Casa) -> bool: return minf(c.medio.x, c.medio.y) < 1.3 and maxf(c.medio.x, c.medio.y) > 2.8 and c.alto > 3.0 and c.choques.size() == 1,
		"arco": func(c: Derrumbes.Casa) -> bool: return c.choques.size() > 1 and c.alto > 4.5 and minf(c.medio.x, c.medio.y) < 2.6,
		"tronco": func(c: Derrumbes.Casa) -> bool: return c.redonda and c.aguanta <= 20.0 and c.alto > 2.4,
		"borde": func(c: Derrumbes.Casa) -> bool: return c.cierra and c.alto > 2.5 and minf(c.medio.x, c.medio.y) > 1.0}
	for q: String in clases:
		var c := _una(clases[q])
		if c == null or not cuales.is_empty() and not q in cuales:
			continue
		_mirando(der.delante(c), c.centro())
		print("     %s: edificio %d en %s, %.1f x %.1f y %.1f de alto, aguanta %.0f" % [q, c.es, c.centro(), c.medio.x * 2.0, c.medio.y * 2.0, c.alto, c.aguanta])
		await _espera(40)
		await _retrata(q + "_0")
		der.tira(c, c.centro() - juego.jugador.global_position, juego.jugador.get_instance_id())
		var van := 0
		for k: int in [66, 84, 110, 330]:
			await _espera(k - van)
			van = k + 1
			await _retrata("%s_%03d" % [q, k])
		des.limpia()
		await _espera(4)
	for q: Array in [["calle", Vector3(-2.0, 0.0, 4.0), -115.0, 24.0], ["plaza", Vector3(0.0, 0.0, 2.0), 20.0, 48.0]]:
		if not cuales.is_empty() and not q[0] in cuales:
			continue
		var a := deg_to_rad(q[2])
		_mirando(casa.sitio_libre(q[1], 0.4), q[1] + Vector3(sin(a), 0.0, -cos(a)) * 10.0)
		await _espera(40)
		await _retrata(q[0] + "_0")
		var n := 0
		for c: Derrumbes.Casa in der.casas:
			if c.falta(Vector2(q[1].x, q[1].z)) < q[3]:
				der.tira(c, c.centro() - q[1], juego.jugador.get_instance_id())
				n += 1
		print("     %s: %d a la vez" % [q[0], n])
		var van := 0
		for k: int in [80, 130, 420]:
			await _espera(k - van)
			van = k + 1
			await _retrata("%s_%03d" % [q[0], k])
		# y desde arriba
		var ojo := Camera3D.new()
		juego.add_child(ojo)
		juego.camara.set_process(false)
		juego.camara.set_physics_process(false)
		ojo.fov = 65.0
		ojo.make_current()
		ojo.global_position = q[1] - Vector3(sin(a), 0.0, -cos(a)) * 16.0 + Vector3.UP * 17.0
		ojo.look_at(q[1] + Vector3(sin(a), 0.0, -cos(a)) * 8.0)
		await _espera(12)
		await _retrata(q[0] + "_alto")
		ojo.queue_free()
		juego.camara.set_process(true)
		juego.camara.set_physics_process(true)
		des.limpia()
		await _espera(4)


## El maximo de dibujos y de triangulos dando la vuelta entera, sin guardar las fotos
func _da_la_vuelta(p: Vector3) -> Vector2i:
	var v := Vector2i.ZERO
	for k in 8:
		_mirando(p, p + Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0)))
		await _espera(6)
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		v = v.max(Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
		RenderingServer.render_loop_enabled = false
	return v


## En pie, con media calle en el suelo (la mitad mas cercana de lo que hay a 30 m) y con todo a 30 m caido
func _medida() -> void:
	var s := OS.get_environment("SITIO").split_floats(",", false)
	var p := casa.sitio_libre(Vector3(s[0], 0.0, s[1]) if s.size() == 2 else Vector3.ZERO, 0.4)
	var q := Vector2(p.x, p.z)
	var l := der.casas.filter(func(c: Derrumbes.Casa) -> bool: return c.falta(q) < 30.0)
	l.sort_custom(func(a: Derrumbes.Casa, b: Derrumbes.Casa) -> bool: return a.falta(q) < b.falta(q))
	print("MEDIDA (%.0f, %.0f) en pie: %s" % [p.x, p.z, await _da_la_vuelta(p)])
	for parte: Array in [["media calle", l.slice(0, l.size() / 2)], ["la calle entera", l]]:
		for c: Derrumbes.Casa in parte[1]:
			der.tira(c, Vector3.RIGHT, 0)
		await _espera(420)
		print("MEDIDA (%.0f, %.0f) con %s en el suelo (%d edificios): %s" % [p.x, p.z, parte[0], parte[1].size(), await _da_la_vuelta(p)])
	des.limpia()
	await _espera(4)
