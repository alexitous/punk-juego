extends "res://pruebas/base_prueba.gd"
## Lo que se rompe del pueblo: cuentas de fuerza, golpes, choques que se van y vuelven, caminos, ataques que atraviesan y, con pantalla, como salta cada cosa.
## ROMPE=cuentas,golpes,caminos,ataques,sitio,fotos elige partes. COSAS=barril,farola: solo esas fotos

const SALEN := ["barril", "cajon", "macetero", "puesto", "farola", "banco", "arbol", "velador", "tina", "valla", "canon", "saco", "fuente_pez", "carro", "parterre", "pozo"]
const CUADROS := [0, 5, 15, 30, 70]

var casa: Escenario
var des: Destrozos


func _corre() -> void:
	juego.pon_villa()
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	casa = juego.escenario
	des = casa.destrozos
	await _espera(4)
	var partes := OS.get_environment("ROMPE").split(",", false)
	for p: String in ["cuentas", "golpes", "caminos", "ataques", "sitio", "fotos"]:
		if (partes.is_empty() and (p != "fotos" or DisplayServer.get_name() != "headless")) or p in partes:
			await call("_" + p)


func _uno(nombre: String, desde := 0) -> int:
	for o in range(desde, VillaRompible.CUANTOS):
		if des.nombre(o) == nombre and des.entero(o) and des._d[o * des._n + Destrozos.TROZO] >= 0.0:
			return o
	return -1


func _pon(p: Vector3) -> void:
	juego.jugador.global_position = casa.sitio_libre(Vector3(p.x, 0.0, p.z), 0.34)
	juego.jugador.velocity = Vector3.ZERO
	juego.jugador.reset_physics_interpolation()


func _cuentas() -> void:
	print("     fuerza de poder 0, 3, 6, 9 y 12 con puntuacion 8, 30, 100, 300, 750 y 1000")
	for p: int in [8, 30, 100, 300, 750, 1000]:
		print("     %4d  " % p, "  ".join([0, 3, 6, 9, 12].map(func(q: int) -> String: return "%5.1f" % Destrozos.fuerza(q, p))))
	var sube := true
	for p in range(0, 12):
		for q: int in [8, 30, 100, 300, 750]:
			sube = sube and Destrozos.fuerza(p + 1, q) > Destrozos.fuerza(p, q) and Destrozos.fuerza(p, q + 100) > Destrozos.fuerza(p, q)
	_comprueba("mas poder o mas puntuacion siempre rompe mas", sube)
	var mal := 0
	var sin_dibujo := 0
	for o in VillaRompible.CUANTOS:
		var b := o * des._n
		if des._d[b + Destrozos.AGUANTE] <= 0.0 or des._d[b + Destrozos.ALTO] < des._d[b + Destrozos.BASE] or des._d[b + Destrozos.PIEZAS] < 1.0:
			mal += 1
			print("      mal formado: ", des.nombre(o), " en ", des.centro(o), " ", des._d.slice(b, b + des._n))
		sin_dibujo += int(des._d[b + Destrozos.TROZO] < 0.0)
		for i in des._choques[o]:
			var z := casa._zonas[i].grow(0.6 + des._d[b + Destrozos.RADIO] + Vector2(des._d[b + Destrozos.EX], des._d[b + Destrozos.EZ]).length())
			if not z.has_point(Vector2(des._d[b], des._d[b + Destrozos.Z])):
				mal += 1
				print("     ", des.nombre(o), " en ", des.centro(o), " y su choque en ", casa._zonas[i])
	_comprueba("%d objetos bien formados y cada choque es del suyo (%d mal; %d no se ven desde ningun sitio)" % [VillaRompible.CUANTOS, mal, sin_dibujo], mal == 0)
	_comprueba("hay un choque por cada forma de fisica (%d)" % casa._formas.size(), casa._formas.size() == casa._cajas.size() + casa._cilindros.size() and casa._zonas.size() == casa._formas.size())


func _golpes() -> void:
	var o := _uno("barril")
	var a: float = des._d[o * des._n + Destrozos.AGUANTE]
	_comprueba("un roce no le hace nada a un barril", not des.golpea(o, a * 0.2, Vector3.RIGHT) and des._lleva[o] == 0.0)
	_comprueba("medio golpe no lo rompe", not des.golpea(o, a * 0.6, Vector3.RIGHT))
	_comprueba("y otro medio, si", des.golpea(o, a * 0.6, Vector3.RIGHT) and not des.entero(o))
	var i: int = des._choques[o][0]
	_comprueba("hasta que acaba el paso su choque sigue", not casa._formas[i].disabled)
	await _espera(2)
	_comprueba("y despues ya no esta", casa._formas[i].disabled and casa._cercanos(des._d[o * des._n] - 0.1, des._d[o * des._n + 1] - 0.1, des._d[o * des._n] + 0.1, des._d[o * des._n + 1] + 0.1).find(i) < 0)
	_comprueba("roto no se rompe otra vez", not des.golpea(o, 99.0, Vector3.RIGHT))
	des.rehace(o)
	_comprueba("recompuesto vuelve a estar entero, con su choque y su material", des.entero(o) and not casa._formas[i].disabled and des.rotos.is_empty() and des._heridos.is_empty())
	# el mismo ataque mantenido no lo rompe en un cuarto de segundo
	var c := _uno("farola")
	var n := 0
	for k in 14:
		des.golpea(c, 2.0, Vector3.RIGHT, 77)
		await get_tree().physics_frame
	_comprueba("lo que se mantiene cuenta una vez cada %d pasos (lleva %.1f)" % [Destrozos.CADA, des._lleva[c]], des._lleva[c] <= 4.0)
	# todos: romper y recomponer deja el pueblo igual
	var t := Time.get_ticks_usec()
	for q in VillaRompible.CUANTOS:
		if des.entero(q):
			des.rompe(q, Vector3(1.0, 0.0, 0.3), 1.0 + n % 5)
			n += 1
	var tarda := (Time.get_ticks_usec() - t) / 1000.0
	await _espera(2)
	_comprueba("se rompen todos a la vez: %d en %.0f ms" % [n, tarda], des.rotos.size() == VillaRompible.CUANTOS)
	var k := 0
	while not des._por_mirar.is_empty() and k < 2000:
		k += 1
		await get_tree().physics_frame
	print("     los caminos tardan %d pasos en abrirse con todo roto; %d celdas nuevas" % [k, des._abiertas.values().reduce(func(s: int, l: PackedInt32Array) -> int: return s + l.size(), 0)])
	des.limpia()
	var difieren := 0
	for z in casa._celdas.y:
		for x in casa._celdas.x:
			difieren += int(casa._ruta.is_point_solid(Vector2i(x, z)) != (casa._anda0[z * casa._celdas.x + x] == 0)) + int(casa._dentro[z * casa._celdas.x + x] != casa._dentro0[z * casa._celdas.x + x])
	var faltan: int = casa._formas.filter(func(f: CollisionShape3D) -> bool: return f.disabled).size() - (des.derrumbes.guardados() if des.derrumbes else 0)
	_comprueba("y al recomponerlos todo queda como al principio (%d celdas distintas, %d choques sin volver)" % [difieren, faltan], difieren == 0 and faltan == 0 and des._heridos.is_empty())
	await _espera(2)


func _caminos() -> void:
	# el barril deja pasar por donde estaba
	var o := _uno("cajon")
	var c := des.centro(o)
	_comprueba("donde hay un cajon no cabe nadie", not casa.libre(Vector3(c.x, 0.0, c.z), 0.3))
	des.rompe(o, Vector3.RIGHT)
	await _espera(3)
	var cabe := casa.libre(Vector3(c.x, 0.0, c.z), 0.05)
	_comprueba("roto, se puede pisar", cabe)
	des.limpia()
	await _espera(2)
	_comprueba("y entero otra vez, no", not casa.libre(Vector3(c.x, 0.0, c.z), 0.3))
	# no se recompone con alguien encima
	des.rompe(o, Vector3.RIGHT)
	await _espera(2)
	juego.jugador.global_position = Vector3(c.x, 0.0, c.z)
	_comprueba("con alguien encima espera", des._hay_alguien(o))
	juego.jugador.global_position = Vector3(c.x + 6.0, 0.0, c.z)
	_comprueba("sin nadie, no", not des._hay_alguien(o))
	des.limpia()


func _ataques() -> void:
	var j: Jugador = juego.jugador
	# un disparo flojo se para en el barril; uno fuerte lo revienta y sigue
	var o := _uno("barril")
	var c := des.centro(o)
	var a := Vector3(c.x - 1.2, 0.4, c.z)
	var b := Vector3(c.x + 1.2, 0.4, c.z)
	for k in 16:      # desde un lado despejado
		var g := TAU * k / 16.0
		a = Vector3(c.x + cos(g) * 1.2, 0.4, c.z + sin(g) * 1.2)
		b = Vector3(c.x - cos(g) * 1.2, 0.4, c.z - sin(g) * 1.2)
		var l := casa.corta(a, b, 0.0)
		if not l.is_empty() and casa.cual in des._choques[o]:
			break
	var flojo := Choque.suelto(j, "bala", 0)
	flojo.poderio = 5
	_comprueba("un golpe flojo se para en el barril y no lo rompe", Barrera.detiene(get_tree(), a, b, 0.0, j, 1.0, flojo) is Muralla and des.entero(o))
	var fuerte := Choque.suelto(j, "obus", 9)
	fuerte.poderio = 500
	var para := Barrera.detiene(get_tree(), a, b, 0.0, j, 1.0, fuerte)
	_comprueba("uno fuerte lo rompe", not des.entero(o))
	casa.cual = -1
	casa.corta(a, b, 0.0, true)
	_comprueba("y no se para en el (%s)" % ["sigue" if para == null else "lo para otra cosa"], not casa.cual in des._choques[o])
	_comprueba("en el mismo paso, quien pregunte por el punto del golpe lo encuentra", not casa.corta(a, b, 0.0).is_empty())
	await _espera(2)
	des.limpia()
	# un punetazo: dos o tres para un cajon
	var q := _uno("cajon")
	var p := des.centro(q)
	_pon(p)
	await _espera(3)
	var hacia := p - j.global_position
	j.rumbo = atan2(hacia.x, hacia.z)
	j.rotation.y = j.rumbo
	j.repertorio.modo = Repertorio.Modo.FISICO
	var golpes := 0
	for k in 240:
		if not des.entero(q):
			break
		if j.repertorio.en_marcha() == null:
			j.rumbo = atan2(hacia.x, hacia.z)
			j.rotation.y = j.rumbo
			j.repertorio.lanza(j.repertorio.fisico[0], j)
			golpes += 1
		await get_tree().physics_frame
	_comprueba("un cajon se rompe a punetazos (%d)" % golpes, not des.entero(q) and golpes in range(1, 5))
	j.repertorio.modo = Repertorio.Modo.FRUTA
	des.limpia()
	# una explosion en la plaza
	var e := Explosion.new()
	e.de = j
	e.radio = 4.0
	var pu := des.centro(_uno("puesto"))
	e.position = casa.sitio_libre(Vector3(pu.x, 0.0, pu.z), 0.5) + Vector3.UP * 0.3
	juego.add_child(e)
	e.estalla()
	await _espera(2)
	_comprueba("una explosion junto a un puesto rompe varias cosas (%d)" % des.rotos.size(), des.rotos.size() >= 1)
	des.limpia()


## Se recompone solo cuando no se mira, y a la vista si se espera mucho
func _sitio() -> void:
	var o := _uno("barril")
	var c := des.centro(o)
	var ojo := Camera3D.new()
	juego.add_child(ojo)
	ojo.current = true
	juego.jugador.global_position = casa.sitio_libre(Vector3(c.x + 9.0, 0.0, c.z), 0.4)
	ojo.look_at_from_position(c + Vector3(3.0, 1.0, 3.0), c)
	des.rompe(o, Vector3.RIGHT)
	des._cuando[o] = des._reloj - Destrozos.VUELVE - 1.0
	await _espera(45)
	_comprueba("si se mira no se recompone", des._estado[o] == Destrozos.ROTO)
	ojo.look_at_from_position(c + Vector3(6.0, 1.0, 6.0), c + Vector3(30.0, 0.0, 30.0))
	await _espera(45)
	_comprueba("en cuanto no se mira, si", des.entero(o))
	ojo.look_at_from_position(c + Vector3(3.0, 1.0, 3.0), c)
	des.rompe(o, Vector3.RIGHT)
	des._cuando[o] = des._reloj - Destrozos.VUELVE - Destrozos.HARTO - 1.0
	await _espera(30)
	_comprueba("si no se deja de mirar, se recompone a la vista", des._estado[o] == Destrozos.REHACIENDO)
	await _espera(80)
	_comprueba("y acaba entero", des.entero(o) and des.rotos.is_empty())
	ojo.queue_free()


func _fotos() -> void:
	for n in juego.get_children():
		if n is CanvasLayer:
			n.visible = false
	juego.jugador.visible = false
	var ojo := Camera3D.new()
	ojo.near = 0.08
	ojo.far = juego.jugador.camara.lente.far
	ojo.fov = 50.0
	juego.add_child(ojo)
	ojo.current = true
	var solo := OS.get_environment("COSAS").split(",", false)
	for nombre: String in (solo if not solo.is_empty() else PackedStringArray(SALEN)):
		var o := _uno(nombre)
		if o < 0:
			continue
		var c := des.centro(o)
		var alto: float = des._d[o * des._n + Destrozos.ALTO]
		var lejos := clampf(alto * 1.5 + 1.2, 2.6, 8.0)
		var mejor := Vector3.ZERO
		var hueco := -1.0
		for k in 24:
			var d := Vector3(cos(TAU * k / 24.0), 0.0, sin(TAU * k / 24.0))
			var p := Vector3(c.x, 1.5, c.z) + d * lejos
			var h := casa._despejado(p, 3.0)
			if h > hueco and not des._tapado(o, p):
				hueco = h
				mejor = p
		if hueco < 0.0:
			print("     sin sitio para la foto de ", nombre)
			continue
		ojo.look_at_from_position(mejor, Vector3(c.x, c.y * 0.8, c.z))
		juego.jugador.global_position = casa.sitio_libre(Vector3(mejor.x, 0.0, mejor.z), 0.4)
		var lado := (c - mejor).cross(Vector3.UP).normalized()
		var van := 0
		await _espera(3)
		for k: int in CUADROS:
			if k == CUADROS[1]:
				des.rompe(o, (lado + (c - mejor).normalized() * 0.3), 2.0)
			await _espera(k - van if van else maxi(k, 1))
			van = k
			await _foto("%s_%d" % [nombre, k])
		des.limpia()
		await _espera(3)
	ojo.queue_free()
