extends "res://pruebas/base_prueba.gd"
## Todo lo que se parte solo (edificios.py, en el generador del pueblo): se cae, deja escombros por los que se pasa, no bloquea nada, no abre la isla por donde no se anda, no
## se dibuja mas que un dia cualquiera y vuelve como estaba. PARTES=uno,diez,todos,vista,vuelve,encerrado elige partes. Con pantalla, `fotos`.

const TODAS := ["uno", "diez", "todos", "borde", "sitios", "vista", "vuelve", "encerrado", "giran", "cuelga", "golpes", "cada", "gente"]
const PASO := 0.09            ## metros entre fila y fila de las que recorren la isla de lado a lado para ver por donde se cabe...
const MENOS := 0.23           ## ...con este radio: si asi no se pasa de una fila a la siguiente, con los 32 cm de quien juega no se pasa de ninguna manera

var isla := Islas.PRIMERA    ## ISLA=<id>, otra
var plaza := Vector3.ZERO    ## de donde sale el andar: la plaza de Albada; en otra isla, su muelle
var casa: Escenario
var des: Destrozos
var der: Derrumbes
var solas: Array = []
var _antes := {}              ## celdas a las que se llega andando con todo en pie
var _vuelos0 := 0


func _corre() -> void:
	juego.poblacion.semilla = 5
	if Islas.hecha(OS.get_environment("ISLA")):
		isla = OS.get_environment("ISLA")
		plaza = Islas.ficha(isla)["muelle"]
	juego.pon_isla(isla)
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
	var de := casa.sitio_libre(plaza, 0.35)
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
		_comprueba("  y queda en escombros (%d pasos), con sus montones (%d)" % [k, der.montones.multimesh.visible_instance_count + der.montones._lejos.multimesh.visible_instance_count], k > 0 and der.montones.visible and der.montones.multimesh.visible_instance_count + der.montones._lejos.multimesh.visible_instance_count > 0)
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
	juego.jugador.global_position = casa.sitio_libre(plaza, 0.4)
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
	var muelle: Vector3 = Islas.ficha(isla)["muelle"]
	var camino := casa._ruta.get_point_path(casa._celda_libre(plaza), casa._celda_libre(muelle)).size()
	for c: Derrumbes.Casa in der.casas:
		der.tira(c, Vector3.RIGHT, juego.jugador.get_instance_id())
	var k: int = await _hasta_que(func() -> bool: return der.casas.all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.RUINA), 2500)
	_comprueba("se cae la isla entera: %d edificios en %d pasos" % [der.casas.size(), k], k > 0)
	var quedan := des._por_mirar.size()
	k = await _hasta_que(func() -> bool: return des._por_mirar.is_empty(), 2500)
	_comprueba("y se miran todas las celdas que se abren (quedaban %d; %d pasos mas)" % [quedan, k], k >= 0)
	var sin := casa._ruta.get_point_path(casa._celda_libre(plaza), casa._celda_libre(muelle)).size()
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


## Dibujos y triangulos de la isla que entran en la camara ahora mismo, como los cuenta el motor: lo que no queda entero detras de uno de sus planos
func _en_camara() -> Vector2i:
	var d := Vector2i.ZERO
	var cam := get_viewport().get_camera_3d()
	var planos := cam.get_frustum()
	for q in casa._trozos.size():
		if casa._visto[q] == 1 and casa._trozos[q] != null and planos.all(func(p: Plane) -> bool: return p.distance_to(casa._bultos[q].get_support(-p.normal)) <= 0.0):
			if casa._trozos[q].visibility_range_end > 0.0 and casa._bultos[q].get_center().distance_to(cam.global_position) > casa._trozos[q].visibility_range_end:
				continue
			d += Vector2i(1, casa._talla[q])
	for q: Array in [[der.montones, Monton.INDICES], [der.montones._lejos, Monton.INDICES_LEJOS], [der.montones._casas, Monton.INDICES_CASA]]:
		if q[0].is_visible_in_tree() and q[0].multimesh.visible_instance_count > 0:
			d += Vector2i(1, q[0].multimesh.visible_instance_count * q[1] / 3)
	return d


## Con la isla entera por el suelo, en lo que abarca la camara no se dibuja mas que en la peor vista con todo en pie, se mire a donde se mire
func _vista() -> void:
	var peores := []
	for caida: bool in [false, true]:
		if caida:
			await _todo_abajo()
		var peor := Vector2i.ZERO
		var mas := Vector2i.ZERO
		var donde := Vector3.ZERO
		var tarda: Array[int] = []
		var pasa := 0
		var sobran: Array[int] = []
		var gira: Array[int] = []
		var n := 0
		var suelo: Rect2 = casa.datos.suelo
		for i in 10:
			for j in 12:
				var p := Vector3(suelo.position.x + suelo.size.x * (i + 0.5) / 10.0, 0.0, suelo.position.y + suelo.size.y * (j + 0.5) / 12.0)
				if not casa.libre(p, 0.4) or casa._ruta.is_point_solid(casa._celda(p)):
					continue
				for k in 4:
					_mirando(p, p + Vector3(sin(TAU * k / 4.0 + i), 0.0, cos(TAU * k / 4.0 + i)))
					await _espera(3)
					var cam := get_viewport().get_camera_3d()
					casa._desde = PackedInt32Array([-2])
					var de_frente := -cam.global_basis.z
					casa._encuadra(cam, atan2(de_frente.x, -de_frente.z))
					var t := Time.get_ticks_usec()
					casa._mira(cam.global_position)
					tarda.append(Time.get_ticks_usec() - t)
					t = Time.get_ticks_usec()
					casa._mira(cam.global_position, true)
					gira.append(Time.get_ticks_usec() - t)
					sobran.append(casa._no_caben)
					var d := _en_camara()
					n += 1
					pasa += int(caida and (d.x > casa._cupo.x or d.y > casa._cupo.y))
					mas = mas.max(d)
					if d.y > peor.y:
						peor = d
						donde = p
		tarda.sort()
		gira.sort()
		sobran.sort()
		peores.append(mas)
		if caida:
			print("     al girar sin moverse, %d us de mediana y %d lo peor; trozos que no caben: %d de mediana, %d uno de cada diez y %d lo peor" % [gira[gira.size() / 2], gira[-1], sobran[sobran.size() / 2], sobran[sobran.size() * 9 / 10], sobran[-1]])
		print("     %s: %d miradas; lo peor, %d triangulos y %d dibujos en (%.0f, %.0f), con sitio para %s en la ultima; mirar que se ve, %d us de mediana y %d lo peor" % ["todo caido" if caida else "en pie", n, peor.y, peor.x, donde.x, donde.z, casa._cupo, tarda[tarda.size() / 2], tarda[-1]])
		if caida:
			_comprueba("todo por el suelo: ninguna mirada se pasa de lo que cabe (%d se pasan), ni de la peor en pie (%s y %s)" % [pasa, mas, peores[0]], pasa == 0)
	des.limpia()
	await _espera(5)


func _todo_abajo() -> void:
	for c: Derrumbes.Casa in der.casas:
		if c.fase == Derrumbes.Fase.EN_PIE:
			der.tira(c, Vector3.RIGHT, 0)
	await _hasta_que(func() -> bool: return der.casas.all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.RUINA) and des._por_mirar.is_empty(), 5000)


## A los 150 s, a la vista o no, todo vuelve
func _vuelve() -> void:
	for c: Derrumbes.Casa in der.casas:
		der.tira(c, Vector3.RIGHT, 0)
	await _hasta_que(func() -> bool: return der.casas.all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.RUINA), 2500)
	juego.jugador.global_position = casa.sitio_libre(plaza, 0.4)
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


# ---------------------------------------------------------------- el borde

## La isla en filas, con las formas que paran DE VERDAD ahora mismo: de cada fila, los tramos por los que cabe alguien de `MENOS` de radio, y a cuales se llega desde la plaza
func _filas() -> Dictionary:
	var mapa: Rect2 = casa.datos.suelo.grow(4.0)
	var n := int(mapa.size.y / PASO)
	var tapa: Array[PackedVector2Array] = []
	tapa.resize(n)
	for k in n:
		tapa[k] = PackedVector2Array()
	for f: CollisionShape3D in casa._formas:
		if f.disabled:
			continue
		var g := f.global_transform
		var caja := f.shape as BoxShape3D
		var rueda := f.shape as CylinderShape3D
		var alto: float = g.origin.y + (caja.size.y if caja else rueda.height) * 0.5
		if alto < 0.35:
			continue
		var c := Vector2(g.origin.x, g.origin.z)
		var m := Vector2(caja.size.x, caja.size.z) * 0.5 if caja else Vector2.ZERO
		var r := MENOS + (0.0 if caja else rueda.radius)
		var u := Vector2(g.basis.x.x, g.basis.x.z)
		var v := Vector2(g.basis.z.x, g.basis.z.z)
		var e := absf(u.y) * m.x + absf(v.y) * m.y + r
		for k in range(maxi(0, ceili((c.y - e - mapa.position.y) / PASO)), mini(n - 1, floori((c.y + e - mapa.position.y) / PASO)) + 1):
			var z := mapa.position.y + k * PASO - c.y
			var a := INF
			var b := -INF
			for q: Vector2 in [m, Vector2(m.x, -m.y), Vector2(-m.x, m.y), -m] if caja else [Vector2.ZERO]:      # las esquinas, redondas
				var o := u * q.x + v * q.y
				var h := r * r - (z - o.y) * (z - o.y)
				if h >= 0.0:
					a = minf(a, o.x - sqrt(h))
					b = maxf(b, o.x + sqrt(h))
			for w: Vector2 in [Vector2(m.x + r, m.y), Vector2(m.x, m.y + r)] if caja else []:      # y los lados
				var x0 := -INF
				var x1 := INF
				for lado: Array in [[u, w.x], [v, w.y]]:
					var d: Vector2 = lado[0]
					if absf(d.x) < 0.000001:
						if absf(d.y * z) > lado[1]:
							x0 = INF
					else:
						x0 = maxf(x0, (-float(lado[1]) * signf(d.x) - d.y * z) / d.x)
						x1 = minf(x1, (float(lado[1]) * signf(d.x) - d.y * z) / d.x)
				if x0 <= x1:
					a = minf(a, x0)
					b = maxf(b, x1)
			if a <= b:
				tapa[k].append(Vector2(c.x + a, c.x + b))
	var filas: Array[PackedVector2Array] = []
	for k in n:
		tapa[k].sort()
		var l := PackedVector2Array()
		var x := mapa.position.x
		for q in tapa[k]:
			if q.x > x:
				l.append(Vector2(x, q.x))
			x = maxf(x, q.y)
		if x < mapa.end.x:
			l.append(Vector2(x, mapa.end.x))
		filas.append(l)
	var llega: Array[PackedByteArray] = []
	for k in n:
		var l := PackedByteArray()
		l.resize(filas[k].size())
		llega.append(l)
	var de := casa.sitio_libre(plaza, 0.4)
	var r0 := {"filas": filas, "llega": llega, "z": mapa.position.y, "sale": Vector2.INF, "m2": 0.0}
	var cola: Array[Vector2i] = []
	var k0 := roundi((de.z - mapa.position.y) / PASO)
	for i in filas[k0].size():
		if filas[k0][i].x <= de.x and filas[k0][i].y >= de.x:
			cola.append(Vector2i(k0, i))
			llega[k0][i] = 1
	while not cola.is_empty():
		var c: Vector2i = cola.pop_back()
		var s := filas[c.x][c.y]
		r0["m2"] += (s.y - s.x) * PASO
		if s.x <= mapa.position.x or s.y >= mapa.end.x or c.x == 0 or c.x == n - 1:
			r0["sale"] = Vector2(s.x, mapa.position.y + c.x * PASO)
			continue
		for k: int in [c.x - 1, c.x + 1]:
			for i in filas[k].size():
				var o := filas[k][i]
				if o.x > s.y:
					break
				if o.y >= s.x and llega[k][i] == 0:
					llega[k][i] = 1
					cola.append(Vector2i(k, i))
	return r0


## Que hay ahi: 1, se llega andando; 0, se cabe pero no se llega; -1, no se cabe
func _que_hay(r: Dictionary, p: Vector2) -> int:
	var k := roundi((p.y - float(r["z"])) / PASO)
	if k < 0 or k >= r["filas"].size():
		return 0
	for i: int in r["filas"][k].size():
		var s: Vector2 = r["filas"][k][i]
		if s.x <= p.x and s.y >= p.x:
			return r["llega"][k][i]
	return -1


## De la isla no se sale andando: ni en pie ni con todo por el suelo. Con las cuentas, y empujando de verdad con quien juega contra todo lo que tiene fuera al otro lado
func _borde() -> void:
	var j: Jugador = juego.jugador
	des.limpia()
	await _espera(4)
	for caida: bool in [false, true]:
		var como := "con todo por el suelo" if caida else "en pie"
		if caida:
			await _todo_abajo()
		await _espera(2)
		var t := Time.get_ticks_msec()
		var r := _filas()
		_comprueba("%s: por donde cabe quien juega se anda por %.0f m2, y no se sale %s (%d ms)" % [como, r["m2"], "" if r["sale"] == Vector2.INF else "PERO POR %s SI" % r["sale"], Time.get_ticks_msec() - t], r["sale"] == Vector2.INF and r["m2"] > 10000.0)
		var empujones := 0
		var pasan := []
		var formas := 0
		for f: CollisionShape3D in casa._formas:
			if f.disabled:
				continue
			var g := f.global_transform
			var caja := f.shape as BoxShape3D
			var m := Vector2(caja.size.x, caja.size.z) * 0.5 if caja else Vector2.ONE * (f.shape as CylinderShape3D).radius
			var alrededor: Array[Vector2] = []
			var dentro: Array[Vector2] = []
			var u := Vector2(g.basis.x.x, g.basis.x.z)
			var v := Vector2(g.basis.z.x, g.basis.z.z)
			var c := Vector2(g.origin.x, g.origin.z)
			var e := m + Vector2.ONE * 0.36
			var na := maxi(1, ceili(e.x * 2.0 / 0.6))
			var nb := maxi(1, ceili(e.y * 2.0 / 0.6))
			for i in na + 1:
				var a := lerpf(-e.x, e.x, float(i) / na)
				alrededor.append(Vector2(a, -e.y))
				alrededor.append(Vector2(a, e.y))
			for i in nb + 1:
				var a := lerpf(-e.y, e.y, float(i) / nb)
				alrededor.append(Vector2(-e.x, a))
				alrededor.append(Vector2(e.x, a))
			var fuera := false
			for q in alrededor:
				var h := _que_hay(r, c + u * q.x + v * q.y)
				if h == 1:
					dentro.append(q)
				fuera = fuera or h == 0
			if not fuera or dentro.is_empty():
				continue
			formas += 1
			for q in dentro:
				var de := c + u * q.x + v * q.y
				var p := Vector3(de.x, 0.06, de.y)
				var normal := Vector2(signf(q.x) if absf(q.x) >= e.x - 0.001 else 0.0, signf(q.y) if absf(q.y) >= e.y - 0.001 else 0.0).normalized()
				for giro: float in [-0.9, -0.45, 0.0, 0.45, 0.9]:      # de frente y de lado, resbalando por la pared como al andar
					var va := -(u * normal.x + v * normal.y).rotated(giro) * 0.25
					var x := Transform3D(Basis.IDENTITY, p)
					for paso in 10:
						var queda := Vector3(va.x, 0.0, va.y)
						for vez in 3:
							var da := KinematicCollision3D.new()
							if not j.test_move(x, queda, da):
								x.origin += queda
								break
							x.origin += da.get_travel()
							queda = da.get_remainder().slide(da.get_normal())
							queda.y = 0.0
					empujones += 1
					if _que_hay(r, Vector2(x.origin.x, x.origin.z)) == 0 and pasan.size() < 6:
						pasan.append([p, x.origin])
		_comprueba("%s: ni empujando %d veces contra las %d paredes que tienen fuera al otro lado %s" % [como, empujones, formas, "" if pasan.is_empty() else str(pasan)], pasan.is_empty() and empujones > 300)
	des.limpia()
	await _espera(4)


# ---------------------------------------------------------------- lo que no se puede tapar

## Todos los sitios de la ficha de la isla (el muelle, el bote, el cofre, el tablon y donde se lee, la gente...): con todo por el suelo ni un escombro encima, y se llega a todos los que se llegaba
func _sitios() -> void:
	var ficha: Dictionary = Islas.ficha(isla)
	var sitios := {}
	for k: String in ficha:
		if ficha[k] is Vector3:
			sitios[k] = ficha[k]
	for q: Dictionary in ficha.get("gente", []):
		sitios[str(q["quien"])] = q["donde"]
	for n: Node3D in juego.find_children("*", "Node3D", true, false):
		var g: Script = n.get_script()
		if g != null and (String(g.get_global_name()).contains("Cofre") or String(g.get_global_name()).contains("Tablon")) and n.is_inside_tree():
			sitios[String(g.get_global_name()).to_lower()] = n.global_position
	var antes := _filas()
	var cerca := func(r: Dictionary, p: Vector3) -> bool:      # a dos pasos hay donde ponerse
		for k in 24:
			for d: float in [0.0, 0.5, 1.0, 1.5]:
				if _que_hay(r, Vector2(p.x, p.z) + Vector2.from_angle(TAU * k / 24.0) * d) == 1:
					return true
		return false
	await _todo_abajo()
	var despues := _filas()
	var mal := []
	var dice := []
	for k: String in sitios:
		var p: Vector3 = sitios[k]
		var q := Vector2(p.x, p.z)
		var falta := INF
		for c: Derrumbes.Casa in der.casas:
			if c.choque >= 0:
				falta = minf(falta, c.falta(q))
		dice.append("%s a %.1f" % [k, falta])
		if falta < 0.35 or cerca.call(antes, p) and not cerca.call(despues, p):
			mal.append(k)
	print("     metros de cada sitio al solar mas cercano: %s" % ", ".join(dice))
	_comprueba("ni el muelle, ni el bote, ni nadie a quien hablar quedan debajo de unos escombros, y se sigue llegando a todos %s" % str(mal), mal.is_empty() and sitios.size() >= 3)
	# y el boton de embarcar sale con todo por el suelo
	juego.listo = true
	juego.viaje.donde = isla
	juego.jugador.global_position = casa.sitio_libre(ficha["muelle"], 0.4)
	juego.jugador.velocity = Vector3.ZERO
	await _espera(8)
	var viaje: Node = juego.viaje
	_comprueba("en el muelle sale el boton de embarcar, a %.1f m" % viaje._lejos(), viaje._boton.toca and viaje._boton.visible)
	des.limpia()
	await _espera(4)


## Lo que gira en lo alto de un edificio cae con el, no se queda dando vueltas en el aire, y vuelve como estaba
func _giran() -> void:
	var con := solas.filter(func(c: Derrumbes.Casa) -> bool: return c.ficha.has("moviles"))
	var estaban := {}
	for q: Array in casa._moviles:
		estaban[q[0]] = [q[0].position, q[2], q[0].basis.get_scale()]
	var suyos := []
	for c: Derrumbes.Casa in con:
		for t: int in c.ficha["moviles"]:
			suyos.append(casa._trozos[t])
		der.tira(c, Vector3.RIGHT, 0)
	await _hasta_que(func() -> bool: return con.all(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.RUINA), 1200)
	var altos := suyos.filter(func(m: MeshInstance3D) -> bool: return m.position.y > 2.0 and m.scale.x > 0.5)
	_comprueba("lo que gira en lo alto de %d edificios (%d cosas) cae con ellos; siguen arriba: %s" % [con.size(), suyos.size(), str(altos)], altos.is_empty() and (suyos.size() > 0 or isla != Islas.PRIMERA))
	des.limpia()
	await _espera(4)
	_comprueba("y vuelve a su sitio, girando", casa._moviles.all(func(q: Array) -> bool: return q[2] == estaban[q[0]][1] and absf(q[0].position.x - estaban[q[0]][0].x) < 0.01 and absf(q[0].basis.get_scale().x - 1.0) < 0.01 and (q[3] != 0.0 or absf(q[0].position.y - estaban[q[0]][0].y) < 0.01)))


## Las guirnaldas, en cuanto cae uno de los sitios de los que cuelgan; y no vuelven hasta que no estan los dos
func _cuelga() -> void:
	var hilos := der.casas.filter(func(c: Derrumbes.Casa) -> bool: return c.choque < 0)
	var mal := []
	for k: Derrumbes.Casa in hilos:
		if k.cuelga.is_empty() or k.cuelga.size() > 6:
			mal.append([k.es, k.cuelga.size(), k.centro()])
	for q in hilos.size():
		var k: Derrumbes.Casa = hilos[q]
		if k.fase == Derrumbes.Fase.EN_PIE:
			der.tira(k.cuelga[q % k.cuelga.size()], Vector3.RIGHT, 0)
	await _hasta_que(func() -> bool: return hilos.all(func(k: Derrumbes.Casa) -> bool: return k.fase == Derrumbes.Fase.RUINA), 2500)
	for k: Derrumbes.Casa in hilos:
		if k.fase != Derrumbes.Fase.RUINA:
			mal.append([k.es, k.fase])
	_comprueba("%d guirnaldas: cada una sabe de que cuelga, y cae con el primero que caiga %s" % [hilos.size(), str(mal)], mal.is_empty() and hilos.size() > 0)
	des.limpia()
	await _espera(4)
	_comprueba("y vuelven con ellos", hilos.all(func(k: Derrumbes.Casa) -> bool: return k.fase == Derrumbes.Fase.EN_PIE))


# ---------------------------------------------------------------- con ataques de verdad

## Quien juega, sabiendo hacerlo todo
func _sabe_todo() -> void:
	var t := Talentos.new()
	t.libre = true
	for r: Script in Ramas.TODAS:
		for id: String in r.TECNICAS:
			t.aprende(id)
	juego.jugador.puntos_fijos = 0
	juego.jugador.pon_talentos(t)


## Pulsa ese boton a esos metros de la pared de ese edificio, mirandolo. Devuelve cuantos hay en el suelo. `sigue`: sin levantar antes lo de otros golpes; `ya`: vuelve en cuanto cae ese
func _ataca(c: Derrumbes.Casa, i: int, dedo: int, lejos: float, sigue := false, ya := false, pegado := false) -> Array:
	var j: Jugador = juego.jugador
	await _hasta_que(func() -> bool: return j.repertorio.en_marcha() == null, 1500)
	if not sigue:
		des.limpia()
		des._reloj += Derrumbes.OLVIDA + 1.0
	var fuera := der.delante(c)
	var hacia := (c.centro() - fuera).normalized()
	var pared: Vector3 = casa.corta(fuera + Vector3.UP, c.centro() + Vector3.UP, 0.0).get("punto", c.centro())
	for q: Tecnica in j.repertorio.todas():
		q.recarga = 0.0
	j.global_position = casa.sitio_libre(Vector3(pared.x, 0.05, pared.z) - hacia * lejos, 0.4)
	if pegado:
		var q := _pegado(c, lejos)
		if q.is_empty():
			return []
		j.global_position = q[0]
		hacia = q[1]
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.vida = j.vida_maxima
	j.rumbo = atan2(hacia.x, hacia.z)
	j.rotation.y = j.rumbo
	juego.camara.guinada = j.rumbo + PI
	await _espera(8)
	juego.botonera._pulsa(i)
	for k in 420:
		await _espera(1)
		if k == dedo:
			juego.botonera._suelta(i)
		if k > (160 if not sigue else 50) and j.repertorio.en_marcha() == null or ya and c.fase != Derrumbes.Fase.EN_PIE:
			break
	if ya:
		juego.botonera._suelta(i)
	return der.casas.filter(func(q: Derrumbes.Casa) -> bool: return q.fase != Derrumbes.Fase.EN_PIE and q.choque >= 0)


## Donde ponerse a esos metros de una pared de ese edificio, sin nada en medio, y hacia donde mirar: lo mas despejado que haya. Vacio: no hay desde donde darle
func _pegado(c: Derrumbes.Casa, lejos: float) -> Array:
	var mejor := []
	var hueco := 0.0
	var alto := Vector3.UP * minf(1.0, c.alto * 0.5)
	for lado: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		for k in range(-4, 5):
			var u := (lado * (c.medio + Vector2.ONE * lejos) + Vector2(lado.y, lado.x) * c.medio * (k / 4.5))
			var p := c.en(u.x, u.y, 0.05)
			var va := (c.en(u.x - lado.x, u.y - lado.y, 0.05) - p).normalized()
			if casa.libre(p, 0.4) and not casa.corta(p + alto, p + alto + va * (lejos + 0.8), 0.0).is_empty() and der.de_choque(casa.cual) == c:
				var h := casa._despejado(p - va * 2.0, 5.0) + 0.01
				if h > hueco:
					hueco = h
					mejor = [p, va]
	return mejor


## De un solo toque, con los botones: a nivel 40, el primer tajo, el primer disparo, el primer golpe de Temple y la primera de la fruta tiran la casa a la que dan; a nivel 1, nada. Lo muy grande, desde el 60.
## Y los ataques grandes, varias a la vez
func _golpes() -> void:
	var j: Jugador = juego.jugador
	_sabe_todo()
	await _come("zarza")
	var Rompen: Script = preload("res://pruebas/prueba_rompen.gd")
	var sitio := func(aguanta: float, ancho: float) -> Derrumbes.Casa:
		for c: Derrumbes.Casa in solas:
			if c.aguanta == aguanta and not c.cierra and not c.limite and c.choque >= 0 and minf(c.medio.x, c.medio.y) > ancho and c.alto > 2.6 and der.delante(c) != c.centro():
				return c
		return null
	var casas: Array = [[sitio.call(60.0, 1.6), 40], [sitio.call(150.0, 1.0), 60]]
	var no := []
	var pronto := []
	var n := 0
	for par: Array in casas:
		var c: Derrumbes.Casa = par[0]
		if c == null:
			no.append("no hay ninguna que aguante %d" % (60 if par[1] == 40 else 150))
			continue
		for m: int in j.repertorio.modos():
			j.repertorio.cambia(m)
			var tec: Tecnica = j.repertorio.actuales()[0]
			if Rompen.NADA.has(tec.id) or tec.id in ["vaina", "cepo", "prensa", "tenaza", "nube", "honda", "presion"]:
				continue
			var como: Array = Rompen.Tapias.VIEJAS.get(tec.id, Rompen.ARMAS.get(tec.id, [2, 1.3]))
			for nivel: int in [par[1], 1]:
				j.talentos.nivel = nivel
				j.cambia_poderio()
				Destrozos.forzado = 8 if nivel == 1 else 0
				j.temple = 3
				var caen: Array = await _ataca(c, 0, como[0], minf(como[1], 3.0))
				if not caen.has(c) and nivel > 1:
					caen = await _ataca(c, 0, como[0], 1.3)
				n += 1
				if nivel > 1 and not caen.has(c):
					no.append([tec.id, c.aguanta])
				elif nivel == 1 and not caen.is_empty():
					pronto.append([tec.id, c.aguanta])
	_comprueba("de un golpe, a nivel 40 las casas y desde el 60 lo muy grande (%d golpes, con cada arma, Temple y fruta); no: %s" % [n, str(no)], no.is_empty() and n >= 8)
	_comprueba("a nivel 1, ninguno; si: %s" % str(pronto), pronto.is_empty())
	# los grandes: en la calle con mas casas alrededor
	j.talentos.nivel = 40
	Destrozos.forzado = 0
	var lleno: Derrumbes.Casa = casas[0][0]
	var hay := 0
	for c: Derrumbes.Casa in solas:
		if c.aguanta == 60.0 and not c.cierra and c.choque >= 0 and c.alto > 2.6 and minf(c.medio.x, c.medio.y) > 1.2:
			var k := solas.filter(func(q: Derrumbes.Casa) -> bool: return q.aguanta <= 60.0 and q.choque >= 0 and q.falta(Vector2(der.delante(c).x, der.delante(c).z)) < 9.0).size()
			if k > hay:
				hay = k
				lleno = c
	var tiran := {}
	for id: String in ["panal", "geoda", "forja", "pendulo"]:
		await _come(id)
		j.repertorio.cambia(Repertorio.Modo.FRUTA)
		j.cambia_poderio()
		var mejor := 0
		for i in j.repertorio.fruta.size():
			var tec: Tecnica = j.repertorio.fruta[i]
			if Rompen.NADA.has(tec.id) or tec.id == "despertar":
				continue
			var como: Array = Rompen.Tapias.VIEJAS.get(tec.id, [40, 3.0])
			mejor = maxi(mejor, (await _ataca(lleno, i, como[0], minf(como[1], 3.0))).size())
		tiran[id] = mejor
	_comprueba("y el ataque mas grande de cada fruta, varias a la vez: %s" % str(tiran), tiran.values().filter(func(k: int) -> bool: return k >= 2).size() >= 2)
	j.temple = 0
	j.repertorio.cambia(Repertorio.Modo.FISICO)
	j.pon_talentos(null)
	des.limpia()
	await _espera(4)


## Uno por uno, los de alrededor de la plaza, desde delante y con todo lo demas en pie: de un golpe de fruta o de un tiro, a nivel 40 las casas y a 60 lo muy grande. A los que tienen otros delante no se les puede dar
func _cada() -> void:
	var j: Jugador = juego.jugador
	var Rompen: Script = preload("res://pruebas/prueba_rompen.gd")
	_sabe_todo()
	await _come("geoda")
	var centro := Vector2(plaza.x, plaza.z)
	var l := der.casas.filter(func(c: Derrumbes.Casa) -> bool: return c.choque >= 0 and c.falta(centro) < 48.0 and c.alto > 1.0)      # un pretil o un banco quedan por debajo del puño: a esos, con algo que barra el suelo
	var no := []
	var tapados := []
	var tiros := []
	for c: Derrumbes.Casa in l:
		j.talentos.nivel = 40 if c.aguanta <= 60.0 else 60
		j.cambia_poderio()
		des.limpia()      # con todo en pie: el de al lado puede tapar a este
		await _espera(2)
		var desde := [3.0, 2.2, 1.6, 1.3, 1.0].filter(func(lejos: float) -> bool: return not _pegado(c, lejos).is_empty())
		if desde.is_empty():
			tapados.append(c.es)
			continue
		for m: int in [Repertorio.Modo.FRUTA, 2]:
			j.repertorio.cambia(m)
			var tec: Tecnica = j.repertorio.actuales()[0]
			var como: Array = Rompen.Tapias.VIEJAS.get(tec.id, Rompen.ARMAS.get(tec.id, [2, 1.5]))
			for lejos: float in desde:
				if c.fase == Derrumbes.Fase.EN_PIE:
					await _ataca(c, 0, como[0], lejos, false, true, true)
			if c.fase != Derrumbes.Fase.EN_PIE:
				if m == 2:
					tiros.append(c.es)
				break
		if c.fase == Derrumbes.Fase.EN_PIE:
			no.append(c.es)
			print("     no cae: %d en %s, %.1f x %.1f y %.1f de alto, aguanta %.0f, cierra %s; desde %s; el que juega en %s, a %.2f; caen %s" % [c.es, c.centro(), c.medio.x * 2.0, c.medio.y * 2.0, c.alto, c.aguanta, c.cierra, str(desde), j.global_position, c.falta(Vector2(j.global_position.x, j.global_position.z)), str(der.casas.filter(func(q: Derrumbes.Casa) -> bool: return q.fase != Derrumbes.Fase.EN_PIE and q.choque >= 0).map(func(q: Derrumbes.Casa) -> int: return q.es))])
	_comprueba("uno por uno, los %d de alrededor de la plaza a los que se llega caen de un golpe (de un tiro, %s); no: %s. Con otros delante, %d: %s" % [l.size() - tapados.size(), str(tiros), str(no), tapados.size(), str(tapados)], no.is_empty() and l.size() > tapados.size() * 2)
	des.limpia()
	j.repertorio.cambia(Repertorio.Modo.FISICO)
	j.pon_talentos(null)
	await _espera(4)


# ---------------------------------------------------------------- con la gente alrededor

## Para saber contra que anda: lo que mas cerca tiene, de que edificio es, y a donde queria ir
func _que_lo_para(a: Node3D, en: Vector3) -> String:
	var mejor := INF
	var cual := -1
	for i in casa._formas.size():
		if casa._formas[i].disabled:
			continue
		var s := casa._formas[i].shape
		var q := casa._formas[i].global_transform.affine_inverse() * Vector3(en.x, casa._formas[i].global_position.y, en.z)
		var m := Vector2((s as BoxShape3D).size.x, (s as BoxShape3D).size.z) * 0.5 if s is BoxShape3D else Vector2.ZERO
		var falta := Vector2(maxf(absf(q.x) - m.x, 0.0), maxf(absf(q.z) - m.y, 0.0)).length() - (0.0 if s is BoxShape3D else (s as CylinderShape3D).radius)
		if falta < mejor:
			mejor = falta
			cual = i
	var c := der.de_choque(cual)
	var dice := "a %.2f m del choque %d (%s)" % [mejor, cual, "de nadie" if c == null else "edificio %d, fase %d, cierra %s, ruina %s" % [c.es, c.fase, c.cierra, c.muros.has(cual)]]
	if a is Bot:
		var b := a as Bot
		dice += "; va a %s, por %s; rumbo %.2f, tranquilo %s, presa %s" % [b.cabeza.va_a, casa.camino(en, b.cabeza.va_a) if b.cabeza.va_a.is_finite() else Vector3.INF, b.rumbo, b.tranquilo(), b.presa]
	return dice


## Una calle entera abajo con paisanos y piratas pegados a las paredes: nadie acaba dentro de nada que pare, nadie se queda andando contra los escombros, y no los culpan si no les dan
func _gente() -> void:
	Partida.archivo = "user://prueba_edificios_%d.json" % OS.get_process_id()
	Partida.borra()
	await juego.quita_isla()
	juego.pon_isla(isla)
	casa = juego.escenario
	des = casa.destrozos
	der = des.derrumbes
	solas = der.casas.filter(func(c: Derrumbes.Casa) -> bool: return c.sola)
	juego.empieza_carrera()
	juego.listo = true
	juego.puebla(true)
	await _espera(6)
	var j: Jugador = juego.jugador
	var q: Poblacion = juego.poblacion
	j.intocable = true
	var dentro := 0
	var contra := 0
	var peor := ""
	var pasos := 0
	var sitios: Array[Vector3] = [Vector3(-2.0, 0.0, 4.0), Vector3(-30.0, 0.0, 20.0), Vector3(20.0, 0.0, 60.0), Vector3(-20.0, 0.0, -80.0)]
	if isla != Islas.PRIMERA:
		sitios = [plaza, (plaza + Vector3(casa.datos.suelo.get_center().x, 0.0, casa.datos.suelo.get_center().y)) * 0.5]
	var suerte := RandomNumberGenerator.new()      # SITIOS=20: otros tantos al azar; EN_PIE=1, sin tirar nada, para comparar
	suerte.seed = 7
	for k in int(OS.get_environment("SITIOS")):
		sitios.append(Vector3(suerte.randf_range(casa.datos.suelo.position.x, casa.datos.suelo.end.x), 0.0, suerte.randf_range(casa.datos.suelo.position.y, casa.datos.suelo.end.y)))
	for sitio in sitios:
		des.limpia()
		var p0 := casa.sitio_libre(sitio, 0.5)
		j.global_position = p0
		j.velocity = Vector3.ZERO
		await _espera(4)
		var caen := solas.filter(func(c: Derrumbes.Casa) -> bool: return c.choque >= 0 and c.falta(Vector2(p0.x, p0.z)) < 24.0)
		if caen.is_empty():
			continue
		var quienes := []
		quienes.append_array(q.paisanos)
		var azar := RandomNumberGenerator.new()
		azar.seed = 11
		for p: Paisano in q.paisanos:      # cada uno, pegado a una pared de lo que va a caer
			var c: Derrumbes.Casa = caen[azar.randi() % caen.size()]
			p.ponte(casa.sitio_libre(c.en(c.medio.x + 0.4, azar.randf_range(-c.medio.y, c.medio.y), 0.0), 0.3))
			p._se_queda()
		for k: Cuadrilla in q.cuadrillas:
			var c: Derrumbes.Casa = caen[azar.randi() % caen.size()]
			k.sitio = casa.sitio_libre(c.en(0.0, c.medio.y + 1.4, 0.0), 1.0)
			k.coloca()
			k._t = 4.0
			for b: Bot in k.en_pie():
				b.global_position = casa.sitio_libre(b.cabeza.va_a, 0.36)
				b.velocity = Vector3.ZERO
				b.reset_physics_interpolation()
				quienes.append(b)
		await _espera(10)
		for c: Derrumbes.Casa in caen if OS.get_environment("EN_PIE") == "" else []:
			der.tira(c, (c.centro() - p0).normalized(), 0)
		var antes := {}
		for k in 60 * 24:
			await get_tree().physics_frame
			pasos += 1
			if k < 150 or k % 60 != 0:
				continue
			for a: Node3D in quienes:
				if not is_instance_valid(a) or a is Bot and (not (a as Bot).en_pie() or (a as Bot)._dormido):
					antes.erase(a)
					continue
				var en: Vector3 = a.global_position
				var mal := not casa.libre(en, 0.16)
				dentro += int(mal)
				if mal and peor == "":
					peor = "%s en %s" % [a.name, en]
				var veces: Array = antes.get(a, [en, 0, 0.0])
				var lleva: float = 0.0 if a is Bot else (a as Paisano)._atasco      # un paisano que se topa con algo se para solo: su cuenta deja de subir
				var anda: bool = (a as Bot).rapidez > 0.6 and (a as Bot).is_on_wall() if a is Bot else lleva > 0.1 and lleva != veces[2]
				veces = [en, int(veces[1]) + 1 if anda and en.distance_to(veces[0]) < 0.15 else 0, lleva]
				antes[a] = veces
				if veces[1] == 3:      # tres segundos queriendo andar y sin moverse
					contra += 1
					peor += " | %s contra algo en %s: %s" % [a.name, en, _que_lo_para(a, en)]
		print("     en %s caen %d con %d alrededor" % [p0, caen.size(), quienes.size()])
	_comprueba("nadie se queda dentro de nada (%d) ni andando contra los escombros (%d) %s" % [dentro, contra, peor], dentro == 0 and contra == 0)
	j.intocable = false
	des.limpia()
	await _espera(4)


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
	_sabe_todo()
	var j: Jugador = juego.jugador
	var cerca_de := func(x: float, z: float) -> Callable: return func(c: Derrumbes.Casa) -> bool: return c.choque >= 0 and c.sitio.has_point(Vector2(x, z))
	# de cada clase: cual, a que nivel, con que (fruta, o el numero de la postura) y con que boton
	var clases := {
		"casa": [func(c: Derrumbes.Casa) -> bool: return c.aguanta == 60.0 and not c.cierra and c.alto > 4.0, 40, "forja", 0],
		"sable": [func(c: Derrumbes.Casa) -> bool: return c.aguanta == 60.0 and not c.cierra and c.alto > 5.0 and c.centro().x > 30.0, 40, 2, 0],
		"grande": [func(c: Derrumbes.Casa) -> bool: return c.aguanta == 150.0 and minf(c.medio.x, c.medio.y) > 1.2, 60, "geoda", 0],
		"arco": [func(c: Derrumbes.Casa) -> bool: return c.choques.size() > 1 and c.alto > 4.5 and minf(c.medio.x, c.medio.y) < 2.6, 60, "forja", 0],
		"tiro": [func(c: Derrumbes.Casa) -> bool: return c.aguanta == 60.0 and not c.cierra and c.alto > 4.0 and c.centro().z > 30.0, 40, 3, 0],
		"borde": [func(c: Derrumbes.Casa) -> bool: return c.cierra and c.alto > 4.0 and minf(c.medio.x, c.medio.y) > 1.6, 60, "geoda", 0],
		"mercado": [cerca_de.call(74.5, 9.4), 60, "geoda", 0],
		"molino": [cerca_de.call(20.0, 90.0), 60, "geoda", 0],
		"tapia": [func(c: Derrumbes.Casa) -> bool: return c.choque >= 0 and c.centro().x > 50.0 and c.centro().z < -62.0 and c.alto > 1.0, 60, 2, 0],
		"guirnalda": [func(c: Derrumbes.Casa) -> bool: return c.aguanta == 60.0 and not c.cierra and c.cuelgan.size() > 1 and c.alto > 4.0, 40, "forja", 0]}
	for q: String in clases:
		var c := _una(clases[q][0])
		if c == null or not cuales.is_empty() and not q in cuales:
			continue
		if clases[q][2] is String:
			await _come(clases[q][2])
			j.repertorio.cambia(Repertorio.Modo.FRUTA)
		else:
			j.repertorio.cambia(clases[q][2])
		j.talentos.nivel = clases[q][1]
		j.cambia_poderio()
		var tec: Tecnica = j.repertorio.actuales()[clases[q][3]]
		des.limpia()
		_mirando(der.delante(c), c.centro())
		print("     %s: edificio %d en %s, %.1f x %.1f y %.1f de alto, aguanta %.0f; lo tira %s a nivel %d" % [q, c.es, c.centro(), c.medio.x * 2.0, c.medio.y * 2.0, c.alto, c.aguanta, tec.id, clases[q][1]])
		await _espera(40)
		await _retrata(q + "_0")
		var Rompen: Script = preload("res://pruebas/prueba_rompen.gd")
		var como: Array = Rompen.Tapias.VIEJAS.get(tec.id, Rompen.ARMAS.get(tec.id, [40, 3.0]))
		for lejos: float in [3.6, 2.4, 1.3]:
			await _ataca(c, clases[q][3], como[0], lejos, false, true)
			if c.fase != Derrumbes.Fase.EN_PIE:
				break
		_comprueba("%s: cae de un golpe (%s, nivel %d)" % [q, tec.id, clases[q][1]], c.fase != Derrumbes.Fase.EN_PIE)
		if c.fase == Derrumbes.Fase.EN_PIE:
			continue
		var van := 0
		for k: int in [8, 66, 84, 110]:
			await _espera(k - van)
			van = k + 1
			await _retrata("%s_%03d" % [q, k])
		await _hasta_que(func() -> bool: return j.repertorio.en_marcha() == null, 600)
		_mirando(der.delante(c), c.centro())
		await _espera(330)
		await _retrata(q + "_330")
		des.limpia()
		await _espera(4)
	# una calle y la plaza, a golpes: el mas grande de la fruta contra lo que quede en pie mas cerca
	for q: Array in [["calle", Vector3(-2.0, 0.0, 4.0), -115.0, 24.0], ["plaza", Vector3(0.0, 0.0, 2.0), 20.0, 48.0]]:
		if not cuales.is_empty() and not q[0] in cuales:
			continue
		await _come("geoda")
		j.repertorio.cambia(Repertorio.Modo.FRUTA)
		j.talentos.nivel = 80
		j.cambia_poderio()
		var a := deg_to_rad(q[2])
		_mirando(casa.sitio_libre(q[1], 0.4), q[1] + Vector3(sin(a), 0.0, -cos(a)) * 10.0)
		await _espera(40)
		await _retrata(q[0] + "_0")
		var centro := Vector2(q[1].x, q[1].z)
		var l := der.casas.filter(func(c: Derrumbes.Casa) -> bool: return c.choque >= 0 and c.falta(centro) < q[3])
		l.sort_custom(func(x: Derrumbes.Casa, y: Derrumbes.Casa) -> bool: return x.falta(centro) < y.falta(centro))
		var golpes := 0
		for c: Derrumbes.Casa in l:
			for lejos: float in [1.5, 2.2, 3.0, 1.0]:
				if c.fase == Derrumbes.Fase.EN_PIE and golpes < 110 and not _pegado(c, lejos).is_empty():
					golpes += 1
					await _ataca(c, 0, 2, lejos, true, true, true)
		print("     %s: %d golpes, y de %d edificios quedan en pie %s" % [q[0], golpes, l.size(), str(l.filter(func(c: Derrumbes.Casa) -> bool: return c.fase == Derrumbes.Fase.EN_PIE).map(func(c: Derrumbes.Casa) -> Array: return [c.es, c.centro().snappedf(0.1), c.alto, c.aguanta]))])
		await _hasta_que(func() -> bool: return j.repertorio.en_marcha() == null, 600)
		_mirando(casa.sitio_libre(q[1], 0.4), q[1] + Vector3(sin(a), 0.0, -cos(a)) * 10.0)
		await _espera(300)
		await _retrata(q[0] + "_420")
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
	j.pon_talentos(null)


## El maximo de dibujos y de triangulos dando la vuelta entera, sin guardar las fotos
func _da_la_vuelta(p: Vector3) -> Vector2i:
	var v := Vector2i.ZERO
	var dice := ""
	for k in 8:
		_mirando(p, p + Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0)))
		await _espera(6)
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var d := Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		if d.y > v.y:
			dice = "la isla, %s con sitio para %s y %d que no caben; montones, %d y %d; casas en sencillo, %d" % [_en_camara(), casa._cupo, casa._no_caben, der.montones.multimesh.visible_instance_count if der.montones.visible else 0, der.montones._lejos.multimesh.visible_instance_count if der.montones._lejos.visible else 0, der.montones._casas.multimesh.visible_instance_count if der.montones._casas.visible else 0]
		v = v.max(d)
		RenderingServer.render_loop_enabled = false
	print("       ", dice)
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
