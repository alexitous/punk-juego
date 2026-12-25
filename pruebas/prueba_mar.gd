extends "res://pruebas/base_prueba.gd"
## El mar entre islas, con dedos de verdad: sale de Albada, elige Socaire en la carta, llega solo y atraca; lo mismo a mano; el joystick quita el mando y soltarlo lo
## devuelve; no se atraviesa ninguna orilla; un rato a la deriva; la carta se mueve, se acerca y no deja pasar los toques; se cruza La Bisagra.
## MAR=viaje,mano,choca elige partes, y las que se piden asi van a fondo: mas sitios, mas rato. Sin MAR, lo que cabe en los 400 s de seco.sh.
## Socaire se da por hecha aqui, por si aun no lo esta (Mar.fingidas)

const DEDO := 3

var mar: Mar
var j: Jugador
var llegadas: Array[String] = []
var _capa: CanvasLayer
var _con_llaves := []
var _a_fondo := false          ## se han pedido partes por su nombre


func _corre() -> void:
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	j = juego.jugador
	juego._plano.visible = false
	for n: Control in [juego.botonera, juego.marcador, juego.minimapa, juego._ayuda]:
		n.visible = false
	_capa = juego.entrada.get_parent()
	if not Islas.hecha("socaire"):
		Mar.fingidas["socaire"] = {"muelle": Vector3(86.0, 0.0, -4.0), "mira": PI * 0.5}
	if not Islas.hecha("migas"):
		Mar.fingidas["migas"] = {"muelle": Vector3(-70.0, 0.0, -77.6), "mira": PI}
	await _espera(3)
	var pide := OS.get_environment("MAR")
	_a_fondo = pide != ""
	for que: String in (pide.split(",") if pide != "" else PackedStringArray(["datos", "saltos", "bordes", "viaje", "mano", "idas", "rumbos", "choca", "carta", "estrella", "deriva", "cruza", "cruza_a_mano", "cerrada", "avisos", "otro_mar", "llueve", "cuesta", "fotos", "bisagra", "real"])):
		print("--- ", que)
		var t0 := _gastado()
		await call("_" + que)
		print("      %s: %.0f s de procesador" % [que, (_gastado() - t0) / 1000.0])
	Mar.fingidas.clear()


# ---------------------------------------------------------------- lo que hace Viaje

func _embarca(isla: String, hasta := "") -> void:
	llegadas.clear()
	mar = Mar.new()
	mar.jugador = j
	mar.camara = juego.camara
	mar.entrada = juego.entrada
	mar.capa = _capa
	mar.llaves.assign(_con_llaves)
	juego.add_child(mar)
	mar.llega.connect(func(id: String) -> void: llegadas.append(id))
	mar.zarpa(isla, hasta)
	await _espera(2)


func _desembarca() -> void:
	mar.acaba()
	await _espera(3)


func _c(parte: Array) -> Vector2:
	return Vector2(parte[0], parte[1]) * mar.mandos.size


func _pincha(p: Vector2, dedo := DEDO) -> void:
	_toca(dedo, p, true)
	await _espera(2)
	_toca(dedo, p, false)
	await _espera(2)


## Abre la carta con su boton, toca la isla y luego «Poner rumbo»
func _elige_en_la_carta(id: String) -> void:
	await _pincha(_c(mar.estado()["boton_carta"]))
	_comprueba("el boton abre la carta", mar.carta.abierta)
	await _pincha(mar.carta.sitio(id))
	_comprueba("al tocar %s sale su ficha" % id, mar.carta._elegida == id)
	await _pincha(mar.carta.caja_rumbo().get_center())
	await _espera(2)
	_comprueba("«Poner rumbo» cierra la carta y fija el destino", not mar.carta.abierta and mar.destino == id and mar.mandos._panel.visible and mar.mandos._flecha.visible)


## Corre pasos de fisica hasta que se cumpla o se acabe el tiempo. Devuelve los segundos. Cada paso mira que no se pise tierra
var _pisa := 0
var _tope := 0.0
func _hasta(cuando: Callable, segundos: float) -> float:
	var n := 0
	while n < segundos * 60.0 and not cuando.call():
		await get_tree().physics_frame
		n += 1
		if mar.islas.en_tierra(mar.sitio + mar.origen):
			_pisa += 1
		_tope = maxf(_tope, mar.vel.length())
	return n / 60.0


# ---------------------------------------------------------------- partes

func _datos() -> void:
	_comprueba("57 islas en tres mares y sus islotes", CartaDatos.ISLAS.size() == 57 and CartaDatos.ZONAS.size() == 3 and CartaDatos.ISLOTES.size() == 235 * 4)
	var malas := []
	for id: String in CartaDatos.ISLAS:
		var f: Dictionary = CartaDatos.ISLAS[id]
		if IslasMar.contornos(id).is_empty() or not CartaDatos.EMBLEMAS.has(f["emblema"]) or not CartaDatos.BIOMAS.has(f["bioma"]) or f["vecinas"].any(func(v: String) -> bool: return not CartaDatos.ISLAS.has(v)):
			malas.append(id)
	_comprueba("cada una con su contorno, su emblema, su bioma y sus vecinas", malas.is_empty())
	# el barco amarrado que se deja en los muelles
	var b := Mar.bote()
	add_child(b)
	var caja := AABB()
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree():
			var q := (b.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
			caja = q if caja.size == Vector3.ZERO else caja.merge(q)
	_comprueba("Mar.bote(): %.1f m de punta a punta a lo largo de Z (7,2 de casco, mas el farol de proa y el timon), a flote y sin logica" % caja.size.z, caja.size.z > 8.0 and caja.size.z < 9.2 and caja.size.x < 3.5 and caja.position.y < 0.0 and caja.end.y > 3.0 and b.get_script() == null)
	var se_ve := func(que: String) -> bool: return (b.find_child(que, true, false) as Node3D).visible
	var sin: bool = not se_ve.call("quilla") and not se_ve.call("enrollado")
	Barco.pon_quilla(true)
	_comprueba("con la quilla de Quilla Vieja, el que ya estaba amarrado cambia: forro y baupres", sin and se_ve.call("quilla") and se_ve.call("enrollado") and not se_ve.call("petifoque"))
	Barco.pon_quilla(false)
	b.queue_free()


func _viaje() -> void:
	var guinada: float = juego.camara.guinada
	var cabeceo: float = juego.camara.cabeceo
	await _embarca("albada")
	_comprueba("el barco sale del muelle de Albada, con el jugador a bordo", j.global_position.distance_to(mar.barco.global_position) < 3.5 and not mar.islas.en_tierra(mar.sitio + mar.origen))
	_comprueba("sin destino, se queda quieto", (await _hasta(func() -> bool: return false, 2.0)) >= 2.0 and mar.vel.length() < 0.05)
	_comprueba("y no hay panel ni flecha de destino", not mar.mandos._panel.visible and not mar.mandos._flecha.visible)
	mar.abre_carta()
	await _espera(2)
	await _pincha(mar.carta.caja_cierra().get_center())
	_comprueba("abre_carta() la abre y el aspa deja navegar por libre", not mar.carta.abierta and mar.destino == "" and not mar.solo)
	await _elige_en_la_carta("socaire")
	_pisa = 0
	_tope = 0.0
	var recto := IslasMar.sitio("albada").distance_to(IslasMar.sitio("socaire"))
	var falta := mar._falta()
	var tarda := await _hasta(func() -> bool: return not llegadas.is_empty(), 240.0)
	print("      en linea recta %.0f m, camino %.0f m, %.1f s, tope %.1f m/s, giro final %.2f" % [recto, falta, tarda, _tope, mar.rumbo])
	_comprueba("llega solo a Socaire y lo dice una vez", llegadas == ["socaire"])
	_comprueba("en el tiempo que toca (1 min 53 s, mas salir y atracar)", tarda > falta / Mar.TOPE and tarda < falta / Mar.TOPE + 22.0)
	_comprueba("sin pasar de 16 m/s ni pisar tierra", _tope <= Mar.TOPE + 0.05 and _pisa == 0)
	await _hasta(func() -> bool: return false, 1.0)
	_comprueba("y no lo repite", llegadas.size() == 1)
	await _desembarca()
	_comprueba("al acabar, el jugador y la camara quedan como en tierra", j.is_physics_processing() and juego.camara.lente.current and is_equal_approx(juego.camara.cabeceo, cabeceo) and _capa.get_children().all(func(n: Node) -> bool: return not n is MandosMar and not n is Carta))
	juego.camara.guinada = guinada


## Lleva el joystick hacia un punto del mundo con el dedo puesto, corrigiendo cada poco como haria un pulgar
func _pilota(meta: Callable, para: Callable, segundos: float) -> float:
	var base := Vector2(200.0, mar.mandos.size.y - 260.0)
	_toca(1, base, true)
	await _espera(1)
	var antes := base
	var n := 0.0
	while n < segundos and not para.call():
		var va: Vector2 = meta.call() - mar.sitio - mar.origen
		var a: float = atan2(va.x, va.y) - mar.camara.guinada
		var p := base + Vector2(sin(a), cos(a)) * 105.0
		await _mueve(1, antes, p, 2)
		antes = p
		n += await _hasta(para, 0.4)
	_toca(1, antes, false)
	await _espera(2)
	return n


func _mano() -> void:
	await _embarca("albada")
	_pisa = 0
	_tope = 0.0
	var a: Array = mar.islas.atraque("socaire", Mar._ficha("socaire"), mar.sitio + mar.origen)
	var ante: Vector2 = a[0] + a[1] * 30.0
	var camino: PackedVector2Array = mar.islas.ruta(mar.sitio + mar.origen, ante)[0]
	var i := [1]
	var meta := func() -> Vector2:
		if i[0] < camino.size() - 1 and camino[i[0]].distance_to(mar.sitio + mar.origen) < 60.0:
			i[0] += 1
		return camino[i[0]]
	var tarda := await _pilota(meta, func() -> bool: return ante.distance_to(mar.sitio + mar.origen) < 45.0, 260.0)
	print("      a mano: %.1f s, tope %.1f" % [tarda, _tope])
	_comprueba("a mano tambien se llega", ante.distance_to(mar.sitio + mar.origen) < 60.0)
	_comprueba("a mano, el barco no va solo", not mar.solo and mar.destino == "")
	var fin: Vector2 = a[0]
	await _pilota(func() -> Vector2: return fin, func() -> bool: return fin.distance_to(mar.sitio + mar.origen) < 30.0, 30.0)
	await _hasta(func() -> bool: return mar.mandos._boton.visible, 12.0)
	_comprueba("cerca del muelle y despacio sale el boton de atracar", mar.mandos._boton.visible and llegadas.is_empty())
	await _pincha(_c(mar.estado()["boton_atraca"]))
	await _hasta(func() -> bool: return not llegadas.is_empty(), 4.0)
	_comprueba("y al tocarlo, llega", llegadas == ["socaire"])
	_comprueba("a mano tampoco se pisa tierra", _pisa == 0)
	await _desembarca()
	# el dedo manda, y al soltarlo vuelve a su rumbo
	await _embarca("albada", "socaire")
	await _hasta(func() -> bool: return mar.vel.length() > 12.0, 20.0)
	_comprueba("con el destino puesto en tierra, zarpa solo", mar.solo and mar.vel.length() > 12.0)
	var base := Vector2(200.0, mar.mandos.size.y - 260.0)
	_toca(1, base, true)
	await _mueve(1, base, base + Vector2(100.0, 0.0), 3)
	await _hasta(func() -> bool: return false, 0.2)
	_comprueba("tocar el joystick quita el mando", not mar.solo)
	var antes := mar.rumbo
	await _hasta(func() -> bool: return false, 2.0)
	_comprueba("y el barco vira hacia donde se empuja (la derecha)", wrapf(mar.rumbo - antes, -PI, PI) < -0.6)
	_toca(1, base + Vector2(100.0, 0.0), false)
	var vuelve := await _hasta(func() -> bool: return mar.solo, 5.0)
	_comprueba("al soltarlo vuelve a su rumbo en segundo y medio (%.2f s)" % vuelve, absf(vuelve - Mar.VUELVE) < 0.15)
	await _hasta(func() -> bool: return not llegadas.is_empty(), 260.0)
	_comprueba("y acaba llegando", llegadas == ["socaire"])
	await _desembarca()


## Con el pueblo y con Viaje: se embarca en el muelle de Albada, se da una vuelta a mano, se elige Albada en la carta y se vuelve a tierra
func _real() -> void:
	var v: Viaje = juego.viaje
	Partida.archivo = "user://prueba_mar_%d.json" % OS.get_process_id()
	Partida.borra()
	juego.pon_isla(Islas.PRIMERA)
	juego.empieza_carrera()
	juego.pon_auto()
	v.donde = Islas.PRIMERA
	juego.listo = true
	await _espera(5)
	j.global_position = juego.escenario.sitio_libre(v.muelle(), j.radio + 0.1)
	j.reset_physics_interpolation()
	juego.camara.coloca()
	await _espera(4)
	var piezas := j._modelo.find_children("*", "MeshInstance3D", true, false).map(func(m: MeshInstance3D) -> bool: return m.visible)
	_comprueba("en el muelle sale el boton de embarcar", v._boton.visible)
	await _pincha(v.centro())
	for k in 900:
		if v.mar != null and not v.ocupado:
			break
		await get_tree().process_frame
	mar = v.mar
	_comprueba("se sale al mar", mar != null and mar.barco != null and juego.escenario == null)
	if mar == null:
		return
	await _espera(4)
	if mar.carta.abierta:      # sin rumbo elegido se abre sola; el aspa es ir por libre
		await _pincha(mar.carta.caja_cierra().get_center())
	await _hasta(func() -> bool: return false, 0.5)
	await _foto("real_1_zarpa")
	_pisa = 0
	var lejos := mar.sitio + mar.origen + Vector2(-420.0, 160.0)
	await _pilota(func() -> Vector2: return lejos, func() -> bool: return lejos.distance_to(mar.sitio + mar.origen) < 60.0, 60.0)
	await _foto("real_2_lejos")
	await _elige_en_la_carta("albada")
	for k in 5400:
		if v.mar == null and not v.ocupado:
			break
		await get_tree().physics_frame
	_comprueba("vuelve solo y desembarca en el muelle", v.mar == null and v.donde == "albada" and not j.de_viaje and Vector2(j.global_position.x, j.global_position.z).distance_to(Vector2(v.muelle().x, v.muelle().z)) < 3.0)
	_comprueba("sin pisar tierra con el barco", _pisa == 0)
	_comprueba("con su figura entera", j._modelo.find_children("*", "MeshInstance3D", true, false).map(func(m: MeshInstance3D) -> bool: return m.visible) == piezas and j.is_physics_processing())
	await _foto("real_3_muelle")
	if Islas.hecha("socaire"):
		await _de_verdad("albada", "socaire")
		await _de_verdad("socaire", "albada")
	if Islas.hecha("migas"):
		await _de_verdad("albada", "migas")
		await _de_verdad("migas", "albada")
	if Islas.hecha("candil"):      # por La Bisagra, con las tres llaves en la partida
		var p := j.progreso
		var con_quilla := func() -> bool: return get_tree().get_nodes_in_group(Barco.AMARRADOS).any(func(n: Node) -> bool: return (n.find_child("quilla", true, false) as MeshInstance3D).visible)
		var sin_ella: bool = not con_quilla.call()
		for id: String in LLAVES:
			p.consigue(id, "", "")
		_comprueba("al conseguir la de Quilla Vieja, el barco que ya esta amarrado la lleva puesta", sin_ella and con_quilla.call())
		await _de_verdad("albada", "candil")
		_comprueba("con el barco de la quilla amarrado alli, y la partida sabe que se ha pisado", Barco.quilla and p.isla == "candil" and p.pisadas.has("candil") and Partida.lee().get("pisadas", []).has("candil"))
		await _de_verdad("candil", "albada")
	Partida.borra()


## Embarca en una isla cargada, pone rumbo en la carta que se abre sola, y desembarca en la otra
func _de_verdad(a: String, b: String) -> void:
	var v: Viaje = juego.viaje
	await _espera(20)
	await _pincha(v.centro())
	for k in 900:
		if v.mar != null and not v.ocupado:
			break
		await get_tree().process_frame
	mar = v.mar
	await _espera(4)
	_comprueba("al zarpar de %s sin rumbo se abre la carta sola" % a, mar != null and mar.carta.abierta)
	await _foto("real_%s_carta" % a)
	if Rect2(Vector2.ZERO, mar.carta.size).grow(-60.0).has_point(mar.carta.sitio(b)):
		await _pincha(mar.carta.sitio(b))
	else:
		mar.carta.ensena(b)
		await _espera(2)
	await _pincha(mar.carta.caja_rumbo().get_center())
	_pisa = 0
	await _hasta(func() -> bool: return false, 1.0)
	await _foto("real_%s_zarpa" % a)
	await _hasta(func() -> bool: return false, 3.0)
	await _foto("real_%s_sale" % a)
	var otro := int(CartaDatos.ISLAS[b]["zona"])
	if mar.zona != otro:      # a otro mar: el viaje entero ya lo mide otro_mar. Aqui, desde un poco antes de cruzar, y si queda lejos, hasta cerca de la isla
		_adelanta(Bisagra.P, 1900.0)
		await _hasta(func() -> bool: return mar.zona == otro, 240.0)
		_comprueba("cruza La Bisagra, y Viaje sigue como si nada", mar.zona == otro and v.mar == mar and mar.destino == b)
		await _hasta(func() -> bool: return mar.solo and mar._falta() < 900.0, 20.0)
		_adelanta(IslasMar.sitio(b), 900.0)
	await _hasta(func() -> bool: return mar._falta() < 70.0, 200.0)
	await _foto("real_%s_entra" % b)
	await _hasta(func() -> bool: return mar._falta() < 5.0, 60.0)
	await _foto("real_%s_atraca" % b)
	for k in 1800:
		if v.mar == null and not v.ocupado:
			break
		await get_tree().physics_frame
	_comprueba("y se desembarca en %s" % b, v.mar == null and v.donde == b and not j.de_viaje and Vector2(j.global_position.x, j.global_position.z).distance_to(Vector2(v.muelle().x, v.muelle().z)) < 3.0 and _pisa == 0)
	await _foto("real_%s_tierra" % b)


const LO_SIGUIENTE := {"isla": "quilla_vieja", "dice": "Quilla Vieja: una quilla para el barco", "pide": 13, "aqui": false, "pronto": false}      ## el renglon mas largo
const LLAVES := ["luna_nacar", "quilla_vieja", "fuerte_cerrojo"]


func _suelta_en(p: Vector2, rumbo: float) -> void:
	mar.sitio = p - mar.origen
	mar.rumbo = rumbo
	mar.vel = Vector2.ZERO
	mar.arrastre = Vector2.ZERO
	mar._salio = true


## Lleva el barco de un salto por el camino que ya tiene trazado, hasta que le quede eso para llegar a ese punto
func _adelanta(a: Vector2, queda: float) -> void:
	var p: Vector2 = mar.sitio + mar.origen
	if p.distance_to(a) <= queda:
		return
	for q: Vector2 in mar._ruta.slice(mar._tramo):
		while p.distance_to(q) > 20.0:
			if p.distance_to(a) <= queda:
				_suelta_en(p, atan2(q.x - p.x, q.y - p.y))
				mar._traza()
				return
			p = p.move_toward(q, 20.0)


## Por La Bisagra, de Nacar a Cobre y vuelta: solo, desde donde caiga y con cualquier rumbo
func _cruza() -> void:
	for ida: Array in [["albada", "candil", 1], ["candil", "albada", 0]]:
		_con_llaves = LLAVES
		await _embarca(ida[0])
		mar.set_physics_process(false)
		var r := RandomNumberGenerator.new()
		r.seed = 5
		var mal := []
		var dice := {}
		var en_el_paso := Vector2(INF, 0.0)
		for k in 16:
			if mar.zona == ida[2]:
				await _desembarca()
				await _embarca(ida[0])
				mar.set_physics_process(false)
			_suelta_en(Bisagra.puerta(1 - ida[2]) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(0.0, 60.0), r.randf_range(-PI, PI))
			mar.pon_rumbo(ida[1])
			mar._suelto = 9.0
			var n := 0
			var entra := -1
			var sale := -1
			while n < 60 * 90 and sale < 0:
				mar._physics_process(1.0 / 60.0)
				n += 1
				var q := Bisagra.uv(mar.sitio + mar.origen)
				if k == 0 and n % 60 == 0 and OS.get_environment("CUENTA") != "":
					print("      %3d s  %s  propia %4.1f  corriente %s  tramo %d  mar %d" % [n / 60, q.round(), mar.vel.length(), mar.arrastre.round(), mar._tramo, mar.zona])
				if entra < 0 and absf(q.x) < Bisagra.RIO:
					entra = n
				if mar.zona == ida[2] and absf(q.x) > Bisagra.RIO:
					sale = n
			if sale < 0:
				mal.append([k, Bisagra.uv(mar.sitio + mar.origen).round()])
			else:
				en_el_paso = Vector2(minf(en_el_paso.x, (sale - entra) / 60.0), maxf(en_el_paso.y, (sale - entra) / 60.0))
				if k == 0:      # y ya del otro lado, hasta perderlo de vista, no le dice que puede cruzar
					while n < 60 * 180 and Bisagra.cerca(mar.sitio + mar.origen, 640.0):
						mar._physics_process(1.0 / 60.0)
						mar._mira_las_islas()      # la suya va cada varios cuadros de verdad, y aqui no pasan
						n += 1
						if mar.mandos.paso != "" and mar.mandos.consejo != "":
							dice[mar.mandos.consejo] = true
		_comprueba("de %s a %s se cruza solo 16 de 16 veces, en %.0f a %.0f s %s" % [ida[0], ida[1], en_el_paso.x, en_el_paso.y, mal if mal else ""], mal.is_empty())
		_comprueba("   y al alejarse no le dice nada del paso %s" % [dice.keys()], dice.is_empty())
		await _desembarca()
	_con_llaves = []


## A mano: con el pulgar, por los mismos puntos; y a lo bruto, empujando siempre hacia el otro mar. Se pasa, y si se tropieza con un remolino solo se pierde un rato
func _cruza_a_mano() -> void:
	_con_llaves = LLAVES
	for ida: Array in [["albada", 1], ["candil", 0]]:
		await _embarca(ida[0])
		_suelta_en(Bisagra.puerta(1 - ida[1]), 0.0)
		await _espera(2)
		var c := Bisagra.camino(mar.sitio + mar.origen, ida[1])
		var i := [1]
		var meta := func() -> Vector2:
			while i[0] < c.size() - 1 and c[i[0]].distance_to(mar.sitio + mar.origen) < 24.0:
				i[0] += 1
			return c[i[0]]
		_pisa = 0
		var tarda := await _pilota(meta, func() -> bool: return mar.zona == ida[1] and absf(Bisagra.uv(mar.sitio + mar.origen).x) > Bisagra.RIO, 120.0)
		_comprueba("a mano, desde %s se cruza en %.0f s desde la puerta" % [ida[0], tarda], mar.zona == ida[1] and _pisa == 0 and not mar.solo)
		await _desembarca()
		# a lo bruto
		var veces := []
		for k in 9:
			await _embarca(ida[0])
			mar.set_physics_process(false)
			var s := -1.0 if ida[1] == 1 else 1.0
			_suelta_en(Bisagra.mundo(Vector2(s * 150.0, s * (150.0 - 32.0 * k))), 0.0)
			var n := 0
			while n < 60 * 60 and mar.zona != ida[1]:
				mar._navega(atan2(Bisagra.E.x, Bisagra.E.y) + (0.0 if ida[1] == 1 else PI), Mar.TOPE, true, 1.0 / 60.0)
				mar._mira_el_paso()
				n += 1
			veces.append(roundi(n / 60.0) if mar.zona == ida[1] else -1)
			await _desembarca()
		_comprueba("empujando siempre de frente desde 9 sitios se acaba pasando, en segundos: %s" % [veces], veces.count(-1) <= 2)
	_con_llaves = []


## Sin las tres llaves, el agua no deja: ni de frente, ni un minuto empujando; y no se queda nadie pegado a la raya
func _cerrada() -> void:
	for sabe: Array in [[], ["luna_nacar", "quilla_vieja"], ["fuerte_cerrojo", "luna_nacar"]]:
		_con_llaves = sabe
		await _embarca("albada")
		_comprueba("con %s la cadena %s" % [sabe, "esta echada" if mar.paso.cadena else "no esta"], mar.paso.cadena == not sabe.has("fuerte_cerrojo") and not mar.paso.abierta)
		mar.set_physics_process(false)
		var llega := -INF
		var sacude := 0.0
		var pegado := 0
		for k in 8:
			_suelta_en(Bisagra.mundo(Vector2(-150.0, -210.0 + 60.0 * k)), PI * 0.5)
			for n in 60 * 40:
				mar._navega(atan2(Bisagra.E.x, Bisagra.E.y), Mar.TOPE, true, 1.0 / 60.0)
				mar._mira_el_paso()
				llega = maxf(llega, Bisagra.uv(mar.sitio + mar.origen).x)
				sacude = maxf(sacude, mar.barco.zarandeo)
			var antes := mar.sitio
			for n in 60 * 12:      # y dando media vuelta se sale
				mar._navega(atan2(-Bisagra.E.x, -Bisagra.E.y), Mar.TOPE, true, 1.0 / 60.0)
			pegado += int(antes.distance_to(mar.sitio) < 80.0)
		_comprueba("no se pasa: lo mas lejos, a %.0f m de la raya; lo zarandea (%.2f)" % [-llega, sacude], llega < -5.0 and mar.zona == 0 and sacude > 0.6)
		_comprueba("y se sale de alli sin mas", pegado == 0)
		await _desembarca()
	_con_llaves = []


## A todas las islas de cada mar, una detras de otra y solo. En las que no estan hechas se para junto a la orilla, lo dice y no desembarca
func _todas() -> void:
	for zona: Array in [["albada", 0], ["candil", 1], ["rescoldo", 2]]:
		await _todas_las_de(zona[0], CartaDatos.ZONAS[zona[1]]["nombre"])


func _todas_las_de(primera: String, nombre: String) -> void:
	await _embarca(primera)
	mar.set_physics_process(false)
	var mal := []
	var metros := 0.0
	var segundos := 0.0
	_pisa = 0
	var quedan := mar.islas.suyas().filter(func(id: String) -> bool: return id != primera and not Mar.hecha(id) and mar.islas.alcanza(id))
	var cuantas := quedan.size()
	while not quedan.is_empty():
		var p := mar.sitio + mar.origen
		quedan.sort_custom(func(a: String, b: String) -> bool: return IslasMar.sitio(a).distance_squared_to(p) < IslasMar.sitio(b).distance_squared_to(p))
		var id: String = quedan.pop_front()
		mar.pon_rumbo(id)
		mar._suelto = 9.0
		var falta := mar._falta()
		var n := 0
		while n < 60 * (falta / Mar.TOPE + 45.0) and (mar._falta() > 4.0 or mar.vel.length() > 0.6):
			mar._physics_process(1.0 / 60.0)
			_pisa += int(mar.islas.en_tierra(mar.sitio + mar.origen))
			n += 1
		metros += falta
		segundos += n / 60.0
		mar._mira_las_islas()
		if mar._falta() > 4.0 or not llegadas.is_empty() or mar.mandos.isla != id or mar.mandos.puede or not mar.mandos._aviso.visible:
			mal.append([id, roundi(mar._falta()), mar.mandos.isla, llegadas])
	_comprueba("solo por las %d islas sin hacer del %s: %.1f km en %.0f s %s" % [cuantas, nombre, metros / 1000.0, segundos, mal if mal else ""], mal.is_empty())
	_comprueba("en todas dice que aun no se puede desembarcar, y sin pisar tierra", _pisa == 0 and llegadas.is_empty())
	var a: Array = mar.islas.atraque(primera, {}, IslasMar.sitio(primera) + Vector2(0.0, 1.0))
	_comprueba("y de %s, sin muelle, se zarpa mar adentro" % CartaDatos.ISLAS[primera]["nombre"], Mar.hecha(primera) or mar.islas.cercana(a[0] + a[1] * 12.0)[1] > mar.islas.cercana(a[0])[1] + 1.0)
	await _desembarca()


## De Albada a una isla del Mar de Cobre con un solo toque en la carta, y vuelta
## Milisegundos de procesador que lleva gastados el hilo principal. Con la maquina cargada, el reloj cuenta tambien lo que tardan los demas
func _gastado() -> float:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(f.get_line().get_slice(" ", 0)) / 1e6 if f != null else Time.get_ticks_usec() / 1000.0


func _otro_mar() -> void:
	_finge_candil()
	await _embarca("albada")
	mar.abre_carta()
	await _espera(2)
	_comprueba("sin las llaves: %s" % mar.carta.pega("candil"), mar.carta.pega("candil") == "Falta abrir La Bisagra" and mar.carta.pega("rescoldo") == "Está en otro mar")
	mar.pon_rumbo("candil")
	_comprueba("ni se le puede poner rumbo", mar.destino == "")
	await _desembarca()
	_con_llaves = LLAVES
	for ida: Array in [["albada", "candil"], ["candil", "albada"]]:
		await _embarca(ida[0])
		mar.abre_carta()
		await _espera(2)
		mar.carta._escoge(ida[1])
		await _espera(2)
		var a: Vector2 = IslasMar.sitio(ida[0])
		var b: Vector2 = IslasMar.sitio(ida[1])
		var suma := (mar.sitio + mar.origen).distance_to(Bisagra.P) + Bisagra.P.distance_to(b)
		_comprueba("en la carta, de %s a %s: %.0f m por La Bisagra (en linea recta, %.0f)" % [ida[0], ida[1], mar.carta.metros(ida[1]), a.distance_to(b)], mar.carta.pega(ida[1]) == "" and absf(mar.carta.metros(ida[1]) - suma) < 1.0)
		await _foto("otro_mar_carta_" + ida[0])
		await _pincha(mar.carta.caja_rumbo().get_center())
		await _espera(2)
		var falta := mar._falta()
		_comprueba("y se le pone rumbo", mar.destino == ida[1] and not mar.carta.abierta and mar.solo)
		mar.set_physics_process(false)
		_pisa = 0
		var n := 0
		var cruza := 0
		var peor := 0.0
		var donde := 0
		var monta := 0.0
		var listo := 0
		while llegadas.is_empty() and n < 60 * (falta / Mar.TOPE + 120.0):
			var t0 := _gastado()
			mar._physics_process(1.0 / 60.0)
			var ms := _gastado() - t0
			n += 1
			if ms > peor:
				peor = ms
				donde = n / 60
			if not mar.islas._obra.is_empty():      # lo que haria cada cuadro: las islas de este mar y luego las del otro, poco a poco
				mar.islas._process(0.0)
			elif cruza == 0 and mar._otras != null and not mar._otras._obra.is_empty():
				t0 = _gastado()
				mar._otras._process(0.0)
				monta = maxf(monta, _gastado() - t0)
				listo = n if mar._otras._obra.is_empty() else 0
			if n % 240 == 0:
				await get_tree().process_frame
			_pisa += int(mar.islas.en_tierra(mar.sitio + mar.origen))
			if cruza == 0 and mar.zona == CartaDatos.ISLAS[ida[1]]["zona"]:
				cruza = n
		_comprueba("de %s a %s solo: %.0f m en %.0f s, cruzando a los %.0f; el paso mas caro, %.0f ms, a los %d s; montar el otro mar, %.1f ms por cuadro y listo %.0f s antes de cruzar" % [ida[0], ida[1], falta, n / 60.0, cruza / 60.0, peor, donde, monta, (cruza - listo) / 60.0], llegadas == [ida[1]] and _pisa == 0 and listo > 0 and listo < cruza)
		await _desembarca()
	_con_llaves = []


## Candil aun no esta hecha: se da por hecha, con el muelle en su orilla mas al oeste
func _finge_candil() -> void:
	if Mar.hecha("candil"):
		return
	var m := Vector2(INF, 0.0)
	for a: PackedVector2Array in IslasMar.contornos("candil"):
		for p in a:
			if p.x < m.x:
				m = p
	Mar.fingidas["candil"] = {"muelle": Vector3(m.x + 4.0, 0.0, m.y), "mira": -PI * 0.5}


## Contra todas las orillas del mar, de frente y a toda velocidad
## Sitios de alta mar en los que Geometry2D dice que el barco se ha salido de su mar: antes lo llevaba al borde, a dos kilometros. Y que no se salte ninguno, en cien mil al azar
func _saltos() -> void:
	await _embarca("albada")
	mar.set_physics_process(false)
	var falla := 0
	var salta := 0
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var sitios: Array[Vector2] = [Vector2(2037.947, 7560.4063), Vector2(2315.895, 8978.425), Vector2(2372.3914, 8677.967), Vector2(1331.7792, 9053.63), Vector2(3299.7341, 8988.946)]
	for k in 100000:
		sitios.append(IslasMar.sitio("albada") + Vector2(r.randf_range(-1200.0, 1200.0), r.randf_range(-900.0, 900.0)))
	for k in sitios.size():
		if k > 4 and Geometry2D.is_point_in_polygon(sitios[k], mar.islas.limite):
			continue
		falla += int(not Geometry2D.is_point_in_polygon(sitios[k], mar.islas.limite) and IslasMar.dentro(sitios[k], mar.islas.limite))
		mar.islas._suyas.visto = Vector2.INF
		salta += int(mar.islas.aparta(sitios[k]).distance_to(sitios[k]) > 60.0 and IslasMar.dentro(sitios[k], mar.islas.limite))
	_comprueba("en %d sitios Geometry2D se equivoca y el barco no salta" % falla, falla > 0 and salta == 0)
	await _desembarca()


## Desde el borde de cada mar, el camino a cualquier isla va siempre por agua suya
func _bordes() -> void:
	for zona: Array in [["albada", 0], ["candil", 1], ["rescoldo", 2]]:
		await _embarca(zona[0])
		mar.set_physics_process(false)
		var m := mar.islas
		var ids := m.suyas().filter(m.alcanza)
		var fuera := []
		var tarda := 0
		for n in 90:
			var i: int = n * m.limite.size() / 90
			var p := m.aparta(m.limite[i].lerp(m.limite[(i + 1) % m.limite.size()], 0.4))
			var id: String = ids[n * 7 % ids.size()]
			var f: Vector2 = m.atraque(id, {}, p)[0]
			var t := Time.get_ticks_usec()
			var ru: PackedVector2Array = m.ruta(p, f)[0]
			tarda = maxi(tarda, Time.get_ticks_usec() - t)
			for s in ru.size() - 1:
				for w in range(1, 40):
					var x := ru[s].lerp(ru[s + 1], w / 40.0)
					if not IslasMar.dentro(x, m.limite) and m._al_borde(x) > 2.0 or m.en_tierra(x):
						fuera.append([n, id, x.round()])
						break
		_comprueba("%s: 90 caminos desde su borde, todos por agua (%d ms el que mas) %s" % [CartaDatos.ZONAS[zona[1]]["nombre"], tarda / 1000, fuera.slice(0, 6) if fuera else ""], fuera.is_empty())
		var no := m.suyas().filter(func(id: String) -> bool: return not m.alcanza(id))
		_comprueba("y no se llega en barco a %s" % [no if no else "ninguna sin querer"], no.is_empty() if zona[1] < 2 else no == ["tropezon", "cuenco_negro"] or no == ["cuenco_negro", "tropezon"])
		await _desembarca()


## Los avisos delante de cada paso, con todas las llaves y sin ninguna. Solo La Bisagra se cruza de momento
func _avisos() -> void:
	for sabe: Array in [["luna_nacar", "quilla_vieja", "fuerte_cerrojo", "luna_cobre", "yunque", "fuerte_aldaba", "sirga", "ultima_taza", "perigeo"], []]:
		_con_llaves = sabe
		var dicen := []
		for q: Array in [["albada", "bisagra"], ["candil", "bisagra"], ["candil", "tragadero"], ["candil", "cables"], ["albada", "rebotes"]]:
			await _embarca(q[0])
			mar.set_physics_process(false)
			var de: Dictionary = Carta.paso(q[1])
			var p := Vector2(de["punto"][0], de["punto"][1])
			_suelta_en(p + (IslasMar.sitio(q[0]) - p).normalized() * (float(de["radio"]) * 0.8), 0.0)
			mar._mira_las_islas()
			await _espera(1)
			dicen.append(mar.mandos._dice_el_aviso()[1] if mar.mandos._aviso.visible else "")
			await _desembarca()
		if sabe:
			_comprueba("con todas las llaves: %s" % [dicen], dicen == ["Ya puedes cruzar", "Ya puedes cruzar", "Aún no se puede cruzar", "Aún no se puede cruzar", "Aún no se puede cruzar"])
		else:
			_comprueba("sin ninguna: %s" % [dicen], dicen.all(func(d: String) -> bool: return d.begins_with("Te falta")))
	_con_llaves = []


func _choca() -> void:
	for zona: Array in [["albada", 0], ["candil", 1], ["rescoldo", 2]]:
		await _embarca(zona[0])
		mar._physics_process(0.0)
		_pisa = 0
		var clavado := []
		for e in mar.islas.estorbos:
			for lado in 1:
				var c: Vector2 = e["c"]
				var va := Vector2.from_angle(1.1 + c.x)
				var p: Vector2 = c - va * (float(e["r"]) + 30.0)
				if mar.islas.aparta(p) != p:
					continue
				mar.sitio = p - mar.origen
				mar.rumbo = atan2(va.x, va.y)
				mar.vel = va * Mar.TOPE
				var anda := 0.0
				for k in 300:
					var antes := mar.sitio
					mar._navega(atan2(va.x, va.y), Mar.TOPE, true, 1.0 / 60.0)
					anda += antes.distance_to(mar.sitio)
					_pisa += int(mar.islas.en_tierra(mar.sitio + mar.origen))
				# y parado contra ella, con la proa a tierra, se sale
				var alli := mar.sitio
				mar.vel = Vector2.ZERO
				mar.rumbo = atan2(va.x, va.y)
				for k in 600:
					mar._navega(atan2(-va.x, -va.y), Mar.TOPE, true, 1.0 / 60.0)
				if alli.distance_to(mar.sitio) < 20.0:
					clavado.append([e["id"], (alli + mar.origen - c).round()])
		_comprueba("%s: de frente contra %d orillas y nunca dentro" % [CartaDatos.ZONAS[zona[1]]["nombre"], mar.islas.estorbos.size()], _pisa == 0)
		_comprueba("%s: y de ninguna cuesta despegarse %s" % [CartaDatos.ZONAS[zona[1]]["nombre"], str(clavado) if not clavado.is_empty() else ""], clavado.is_empty())
		# fuera de su mar no se sale
		var fuera := 0
		for k in 24:
			var va := Vector2.from_angle(TAU * k / 24.0)
			mar.sitio = mar.islas.limite[k * mar.islas.limite.size() / 24] - va * 50.0 - mar.origen
			for i in 300:
				mar._navega(atan2(va.x, va.y), Mar.TOPE, true, 1.0 / 60.0)
			var borde := mar.sitio
			mar.vel = Vector2.ZERO
			for i in 600:
				mar._navega(atan2(-va.x, -va.y), Mar.TOPE, true, 1.0 / 60.0)
			fuera += int(borde.distance_to(mar.sitio) < 20.0)
			fuera += int(not Geometry2D.is_point_in_polygon((mar.sitio + mar.origen).lerp(IslasMar.sitio(zona[0]), 0.0005), mar.islas.limite))
		_comprueba("y del borde de su mar no se sale", fuera == 0)
		# de cualquier isla a cualquier otra hay camino
		var sin_camino := []
		var ids := CartaDatos.ISLAS.keys().filter(func(q: String) -> bool: return CartaDatos.ISLAS[q]["zona"] == zona[1])
		for q: String in ids:
			for w: String in CartaDatos.ISLAS[q]["vecinas"]:
				if CartaDatos.ISLAS[w]["zona"] != zona[1] or not mar.islas.alcanza(q) or not mar.islas.alcanza(w):      # dos de Tizon caen fuera de donde se navega
					continue
				var a: Array = mar.islas.atraque(q, {}, IslasMar.sitio(w))
				var b: Array = mar.islas.atraque(w, {}, IslasMar.sitio(q))
				var r: PackedVector2Array = mar.islas.ruta(a[0], b[0])[0]
				for i in r.size() - 1:
					if not mar.islas.libre(r[i], r[i + 1], 0.5):
						sin_camino.append("%s-%s" % [q, w])
						break
		_comprueba("hay camino limpio entre vecinas %s" % ", ".join(sin_camino), sin_camino.is_empty())
		await _desembarca()


## De muelle a muelle entre todas las islas hechas del primer mar
func _idas() -> void:
	var hechas := CartaDatos.ISLAS.keys().filter(func(q: String) -> bool: return Mar.hecha(q))
	for a: String in hechas:
		for b: String in hechas:
			if a == b or CartaDatos.ISLAS[a]["zona"] != CartaDatos.ISLAS[b]["zona"]:      # de un mar a otro, en otro_mar
				continue
			if not a in ["albada", "candil"] and not b in ["albada", "candil"] and (hechas.find(b) != hechas.find(a) + 1 or not _a_fondo):      # todas con la primera y, a fondo, con la siguiente: todas con todas son demasiadas
				continue
			await _embarca(a)
			mar.set_physics_process(false)
			_pisa = int(mar.islas.en_tierra(mar.sitio + mar.origen))
			var t0 := Time.get_ticks_usec()
			mar.pon_rumbo(b)
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			t0 = Time.get_ticks_usec()
			mar._traza()
			var otra := (Time.get_ticks_usec() - t0) / 1000.0
			var falta := mar._falta()
			var pasos := 0
			while llegadas.is_empty() and pasos < (falta / Mar.TOPE + 45.0) * 60.0:
				mar._physics_process(1.0 / 60.0)
				pasos += 1
				_pisa += int(mar.islas.en_tierra(mar.sitio + mar.origen))
			_comprueba("de %s a %s: %.0f m en %.0f s, trazado en %.0f ms y otra vez en %.0f" % [CartaDatos.ISLAS[a]["nombre"], CartaDatos.ISLAS[b]["nombre"], falta, pasos / 60.0, ms, otra], llegadas == [b] and _pisa == 0)
			await _desembarca()


## Solo, desde muchos sitios y con cualquier rumbo, a cada isla hecha de ese mar: siempre se llega y nunca se pisa tierra
func _rumbos() -> void:
	for primera: String in ["albada", "candil"]:
		if Mar.hecha(primera):
			await _rumbos_desde(primera)


func _rumbos_desde(primera: String) -> void:
	await _embarca(primera)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	mar.set_physics_process(false)
	for id: String in mar.islas.suyas():
		if not Mar.hecha(id):
			continue
		var mal := []
		var de_mas := 0.0
		_pisa = 0
		var sitios := 14 if _a_fondo else 5
		for k in sitios:
			var p := Vector2.ZERO
			for i in 200:
				p = IslasMar.sitio(id) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(130.0, 1500.0)
				if Geometry2D.is_point_in_polygon(p, mar.islas.limite) and mar.islas.aparta(p) == p:
					break
			llegadas.clear()
			mar._atracado = false
			mar._salio = k % 2 == 0
			mar.desde = primera
			mar.sitio = p - mar.origen
			mar.rumbo = r.randf_range(-PI, PI)
			mar.vel = Vector2.ZERO
			mar.pon_rumbo(id)
			var tope: float = mar._falta() / Mar.TOPE + 40.0
			var pasos := 0
			while llegadas.is_empty() and pasos < tope * 60.0:
				mar._physics_process(1.0 / 60.0)
				pasos += 1
				_pisa += int(mar.islas.en_tierra(mar.sitio + mar.origen))
			de_mas = maxf(de_mas, pasos / 60.0 - (tope - 40.0))
			if llegadas != [id]:
				mal.append(k)
				print("      %s desde %s: se queda en %s, a %.0f m, tramo %d de %s" % [id, (p - IslasMar.sitio(id)).round(), (mar.sitio + mar.origen - IslasMar.sitio(id)).round(), mar._falta(), mar._tramo, Array(mar._ruta).map(func(q: Vector2) -> Vector2: return (q - IslasMar.sitio(id)).round())])
		_comprueba("a %s se llega solo desde %d sitios (%.0f s mas que en linea recta, como mucho)" % [CartaDatos.ISLAS[id]["nombre"], sitios, de_mas], mal.is_empty())
		_comprueba("y sin pisar tierra", _pisa == 0)
	mar.set_physics_process(true)
	await _desembarca()


func _deriva() -> void:
	await _embarca("albada")
	_pisa = 0
	var base := Vector2(200.0, mar.mandos.size.y - 260.0)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var segundos := 0.0
	var lejos := 0.0
	var origenes := {}
	_toca(1, base, true)
	var antes := base
	var minutos := 10 if _a_fondo else 4
	while segundos < minutos * 60.0:
		var p := base + Vector2.from_angle(-PI * 0.5 + (r.randf_range(-0.5, 0.5) if r.randf() < 0.7 else r.randf_range(-PI, PI))) * r.randf_range(40.0, 120.0)
		await _mueve(1, antes, p, 2)
		antes = p
		segundos += await _hasta(func() -> bool: return false, r.randf_range(2.0, 14.0))
		lejos = maxf(lejos, (mar.sitio + mar.origen).distance_to(IslasMar.sitio("albada")))
		origenes[mar.origen] = true
		if r.randf() < 0.2:      # suelta un rato, gira la vista y vuelve
			_toca(1, antes, false)
			await _hasta(func() -> bool: return false, 2.0)
			_toca(2, Vector2(mar.mandos.size.x * 0.75, mar.mandos.size.y * 0.5), true)
			await _mueve(2, Vector2(mar.mandos.size.x * 0.75, mar.mandos.size.y * 0.5), Vector2(mar.mandos.size.x * 0.6, mar.mandos.size.y * 0.5), 5)
			_toca(2, Vector2(mar.mandos.size.x * 0.6, mar.mandos.size.y * 0.5), false)
			_toca(1, base, true)
			antes = base
	_toca(1, antes, false)
	await _espera(2)
	print("      hasta %.0f m de Albada, %d origenes" % [lejos, origenes.size()])
	_comprueba("%d minutos cambiando de rumbo sin pisar tierra" % minutos, _pisa == 0)
	# y muy lejos: el origen se cambia sin que se note
	var antes_mundo := mar.sitio + mar.origen
	mar.sitio = Vector2(4001.0, 0.0)
	mar.origen = antes_mundo - mar.sitio
	var h := AguaMar.altura(mar.sitio, mar._t, 0)
	mar._muda_origen()
	_comprueba("al cambiar el origen, ni el barco ni las olas saltan", (mar.sitio + mar.origen).distance_to(antes_mundo) < 0.01 and mar.sitio.length() < 400.0 and absf(AguaMar.altura(mar.sitio, mar._t, 0) - h) < 0.004)
	await _desembarca()


func _carta() -> void:
	await _embarca("albada")
	await _pincha(_c(mar.estado()["boton_carta"]))
	var c := mar.carta
	_comprueba("abre a pantalla completa", c.abierta and c.size == mar.mandos.size)
	_comprueba("en el mar el juego sigue", not get_tree().paused)
	var quieto := c.sitio("albada")
	var a := c.size * 0.5
	_toca(1, a, true)
	await _mueve(1, a, a + Vector2(90.0, 60.0), 6)
	_toca(1, a + Vector2(90.0, 60.0), false)
	await _espera(2)
	_comprueba("con un dedo se arrastra", (c.sitio("albada") - quieto).distance_to(Vector2(90.0, 60.0)) < 16.0)
	_comprueba("y arrastrar no elige nada ni mueve el barco ni la camara", c._elegida == "" and juego.entrada.vector == Vector2.ZERO and mar.vel.length() < 0.05)
	var zoom := c._zoom
	_toca(1, a - Vector2(80.0, 0.0), true)
	_toca(2, a + Vector2(80.0, 0.0), true)
	await _espera(1)
	await _mueve(2, a + Vector2(80.0, 0.0), a + Vector2(240.0, 0.0), 8)
	_toca(1, a - Vector2(80.0, 0.0), false)
	_toca(2, a + Vector2(240.0, 0.0), false)
	await _espera(2)
	_comprueba("con dos se acerca (de %.2f a %.2f)" % [zoom, c._zoom], c._zoom > zoom * 1.7)
	_comprueba("tocar donde esta el joystick no lo mueve", await _no_pasa(Vector2(200.0, c.size.y - 260.0)))
	_comprueba("reto segun el nivel: Albada a tu alcance, Modorra dificil, Fuerte Cerrojo una locura, Socaire base", [c.reto("albada"), c.reto("modorra"), c.reto("fuerte_cerrojo"), c.reto("socaire")] == [0, 1, 2, 3])
	await _pincha(c.caja_cierra().get_center())
	_comprueba("el aspa la cierra", not c.abierta)
	await _desembarca()
	# en tierra, sola
	var t := Carta.new()
	_capa.add_child(t)
	var elige := []
	var cierra := [0]
	t.elige.connect(func(id: String) -> void: elige.append(id))
	t.cerrada.connect(func() -> void: cierra[0] += 1)
	t.abre("albada", 6)
	await _espera(2)
	_comprueba("en tierra detiene el juego", get_tree().paused and t.abierta)
	await _pincha(t.sitio("migas"))
	_comprueba("en tierra tambien se toca una isla", t._elegida == "migas" and t.pega("migas") == "")
	await _pincha(t.caja_rumbo().get_center())
	_comprueba("elige avisa de la isla, se cierra una vez y el juego sigue", elige == ["migas"] and cierra[0] == 1 and not get_tree().paused)
	t.abre("albada", 6)
	await _espera(2)
	await _pincha(t.sitio("albada"))
	_comprueba("a donde ya se esta no se le pone rumbo", t.pega("albada") != "")
	t.cierra()
	_comprueba("cierra() avisa", cierra[0] == 2 and not get_tree().paused)
	t.queue_free()
	await _espera(2)


func _no_pasa(p: Vector2) -> bool:
	_toca(1, p, true)
	await _mueve(1, p, p + Vector2(60.0, 0.0), 3)
	var v: Vector2 = juego.entrada.vector
	_toca(1, p + Vector2(60.0, 0.0), false)
	await _espera(1)
	return v == Vector2.ZERO


# ---------------------------------------------------------------- lo que cuesta

func _dibuja() -> Vector2i:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var r := Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	RenderingServer.render_loop_enabled = false
	return r


## Desde los peores sitios de cada mar, mirando a todas partes; y cuanto es de cada cosa
func _cuesta() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for de: Array in [["albada", "luna_nacar"], ["candil", "luna_cobre"], ["rescoldo", "borron"]]:
		await _embarca(de[0])
		mar.mandos.pon_lo_siguiente(LO_SIGUIENTE)
		await _hasta(func() -> bool: return mar.islas.pendientes() == 0, 10.0)
		var peor := Vector2i.ZERO
		var donde := []
		var dibujos := 0
		for id: String in [de[0], de[1]]:
			var a: Array = mar.islas.atraque(id, {}, IslasMar.sitio(de[0]) + Vector2(30.0, 400.0))
			mar.sitio = a[0] + a[1] * 40.0 - mar.origen
			for k in 8:
				mar.camara.guinada = TAU * k / 8.0
				await _espera(2)
				var c := await _dibuja()
				dibujos = maxi(dibujos, c.y)
				if c.x > peor.x:
					peor = c
					donde = [id, k]
		print("      %s: lo peor, %d triangulos junto a %s; %d dibujos como mucho" % [CartaDatos.ZONAS[mar.zona]["nombre"], peor.x, donde, dibujos])
		var otra: Array = mar.islas.atraque(donde[0], {}, IslasMar.sitio(de[0]) + Vector2(30.0, 400.0))
		mar.sitio = otra[0] + otra[1] * 40.0 - mar.origen
		mar.camara.guinada = TAU * donde[1] / 8.0
		await _espera(2)
		for par: Array in [["jugador", j], ["barco", mar.barco], ["agua", mar.agua], ["islas", mar.islas], ["estela", mar.estela], ["cielo", mar._cielo], ["mandos", _capa]]:
			var antes := await _dibuja()
			par[1].visible = false
			var c := await _dibuja()
			par[1].visible = true
			print("        %-8s %6d triangulos %3d dibujos" % [par[0], antes.x - c.x, antes.y - c.y])
		if OS.get_environment("DESGLOSA") != "":      # que cuesta cada cosa de los mandos
			for n: Node in _capa.get_children() + mar.mandos.get_children() + j.get_children():
				if n.get("visible") == true:
					var antes := await _dibuja()
					n.set("visible", false)
					var c := await _dibuja()
					n.set("visible", true)
					if antes != c:
						print("          %s %s: %d triangulos y %d dibujos" % [n.name, n.get_class(), antes.x - c.x, antes.y - c.y])
		var seco := await _dibuja()
		mar._chubasco._t = 24.0
		await _espera(3)
		var llueve := await _dibuja()
		print("        lloviendo, %d triangulos y %d dibujos mas" % [llueve.x - seco.x, llueve.y - seco.y])
		peor.x += maxi(0, llueve.x - seco.x)
		dibujos += maxi(0, llueve.y - seco.y)
		var solo := await _dibuja()      # y con los tres barcos que puede haber (Trafico), a la vez y delante
		var barcos: Array[BarcoAjeno] = []
		for k in Trafico.SON:
			var b := BarcoAjeno.new(Islas.CUBIERTAS.keys()[k % Islas.CUBIERTAS.size()], mar._mat)
			var va: float = mar.camara.guinada + PI + (k - 1) * 0.30
			b.sitio = mar.sitio + Vector2(sin(va), cos(va)) * (70.0 + 45.0 * k)
			b.rumbo = va + 1.3
			mar.add_child(b)
			b.flota(mar.agua, 0.0)
			barcos.append(b)
		await _espera(2)
		var con := await _dibuja()
		print("        con %d barcos, %d triangulos y %d dibujos mas" % [Trafico.SON, con.x - solo.x, con.y - solo.y])
		if mar.zona < 2:
			await _foto("cuesta_%d_con_barcos" % mar.zona)
		for b in barcos:
			b.free()
		peor.x += maxi(0, con.x - solo.x)
		dibujos += maxi(0, con.y - solo.y)
		print("        en total, %d triangulos y %d dibujos" % [peor.x, dibujos])
		_comprueba("%s: 90.000 triangulos y 60 dibujos como mucho, lloviendo, con tres barcos y todo" % CartaDatos.ZONAS[mar.zona]["nombre"], peor.x <= 90000 and dibujos <= 60)
		await _desembarca()
	await _cuesta_el_paso()


## En La Bisagra se dibujan a la vez las islas de dos mares, las rocas, la bruma y, cerrada, la cadena
func _cuesta_el_paso() -> void:
	for sabe: Array in [LLAVES, []]:
		_con_llaves = sabe
		await _embarca("albada")
		mar.mandos.pon_lo_siguiente(LO_SIGUIENTE)
		_suelta_en(Bisagra.mundo(Vector2(-600.0, 0.0)), PI * 0.5)
		await _hasta(func() -> bool: return mar._otras != null and mar._otras._obra.is_empty(), 20.0)
		mar.mandos.entra_en(1)      # con el rotulo del otro mar puesto, que es cuando mas se dibuja
		mar.mandos._rotulo.modulate.a = 1.0
		mar.set_physics_process(false)
		var peor := Vector2i.ZERO
		var donde := []
		var dibujos := 0
		for u: float in [-600.0, -150.0, -40.0, 0.0, 40.0, 150.0]:
			_suelta_en(Bisagra.mundo(Vector2(u, 10.0)), PI * 0.5)
			mar._mira_el_paso()
			for k in 8:
				mar.camara.guinada = TAU * k / 8.0
				await _espera(2)
				var c := await _dibuja()
				dibujos = maxi(dibujos, c.y)
				if c.x > peor.x:
					peor = c
					donde = [u, k]
		_comprueba("en La Bisagra %s: %d triangulos en lo peor %s y %d dibujos como mucho" % ["abierta" if sabe else "cerrada", peor.x, donde, dibujos], peor.x <= 90000 and dibujos <= 60)
		await _desembarca()
	_con_llaves = []


# ---------------------------------------------------------------- fotos

func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _embarca("albada", "socaire")
	await _hasta(func() -> bool: return mar.islas.pendientes() == 0, 10.0)
	await _foto("1_sale")
	await _hasta(func() -> bool: return mar.vel.length() > 15.0, 20.0)
	await _hasta(func() -> bool: return false, 6.0)
	await _foto("2_navega")
	var base := Vector2(200.0, mar.mandos.size.y - 260.0)
	_toca(1, base, true)
	await _mueve(1, base, base + Vector2(110.0, 0.0), 3)
	await _hasta(func() -> bool: return false, 1.6)
	await _foto("3_vira")
	_toca(1, base + Vector2(110.0, 0.0), false)
	await _hasta(func() -> bool: return false, 6.0)
	mar._delfines._t = 3.0
	mar.camara.guinada = mar.rumbo + PI
	mar.camara.cabeceo = 0.30
	await _hasta(func() -> bool: return false, 0.3)
	await _foto("3b_delfines")
	for q: Array in [["4_de_costado", mar.rumbo + PI * 0.5, 0.16], ["5_hacia_el_sol", 2.48, 0.22]]:
		mar.camara.guinada = q[1]
		mar.camara.cabeceo = q[2]
		await _hasta(func() -> bool: return false, 0.3)
		await _foto(q[0])
	mar.camara.guinada = mar.rumbo + PI
	mar.camara.cabeceo = 0.30
	for d: float in [1200.0, 500.0, 160.0, 14.0]:
		await _hasta(func() -> bool: return mar._falta() < d, 120.0)
		await _foto("6_isla_%04d" % d)
	await _fotos_de_la_carta()
	await _desembarca()


## La estrella del camino principal (Rumbo): a la vista al abrir la carta desde cualquier isla y en cualquier pantalla, y su renglon en la ficha y en el mar
func _estrella() -> void:
	var marco := Control.new()
	_capa.add_child(marco)
	var mal := []
	var cuantas := 0
	var hechas := Islas.HECHAS.keys()
	for talla: Vector2 in [Vector2(780, 1688), Vector2(1600, 720), Vector2(720, 1280), Vector2(2000, 900), Vector2(900, 1200), Vector2(1280, 800)]:
		marco.size = talla
		var c := Carta.new()
		c.para = false
		marco.add_child(c)
		for a: String in hechas:
			for b: String in hechas + ["candil", "barbecho", "quilla_vieja"]:
				if a == b or CartaDatos.ISLAS[a]["zona"] != 0:
					continue
				for va: String in ["", "faro_tuerto"]:
					c.sigue = {"isla": b, "dice": "x", "pide": 0, "aqui": false, "pronto": false}
					c.destino = va
					c.abre(a, 5)
					c._process(0.016)
					var s: Vector2 = c._estrella.position
					var tapa := Rect2(16.0, 16.0, 236.0, 200.0).grow(20.0).has_point(s) or c.caja_cierra().merge(c.caja_yo()).grow(20.0).has_point(s) or va != "" and c.caja_ficha().grow(20.0).has_point(s)
					cuantas += 1
					if not c._estrella.visible or tapa or not Rect2(Vector2.ZERO, talla).grow(-30.0).has_point(s) or not Rect2(Vector2.ZERO, talla).has_point(c.a_pantalla(c._yo())):
						mal.append([talla, a, b, va, s.round()])
					c.cierra()
		c.queue_free()
	# la ficha de cada isla y de cada paso: nada cortado, nada fuera y ningun texto encima de otro. A las hechas, con estrella, encargo y faro a la vez
	var largas := []
	var pisan := []
	var alta := 0.0
	var con_todo: Array = hechas + ["candil", "quilla_vieja", "fuerte_cerrojo"]
	for talla: Vector2 in [Vector2(780, 1688), Vector2(1600, 720)]:
		marco.size = talla
		var c := Carta.new()
		c.para = false
		marco.add_child(c)
		c.abre("albada", 5)
		for id: String in CartaDatos.ISLAS.keys() + CartaDatos.PASOS.map(func(q: Dictionary) -> String: return q["id"]):
			var todo := id in con_todo
			c.sigue = {"isla": id, "dice": "%s: %s" % [CartaDatos.ISLAS[id]["nombre"], "una quilla para el barco"], "pide": 25, "aqui": false, "pronto": false} if todo else {}
			c.encargos = {id: ["Seguidos 3/9"]} if todo else {}
			c.esconden = {id: {"cofre": true, "dueno": true, "dice": "un cofre sin abrir · manda la pregonera de la feria"}} if todo else {}
			c._escoge(id)
			await _espera(1)
			var f := c.caja_ficha()
			alta = maxf(alta, f.size.y / talla.y) if talla.y > talla.x else alta
			if c._cortadas > 0:
				largas.append([talla.x, id, c._cortadas])
			if not CartaDatos.ISLAS.has(id):
				continue
			var cajas: Array[Rect2] = []
			for trozo: Array in c._cuenta(f.size.x - 44.0)[0]:
				if trozo[1] != "":
					cajas.append(Rect2(trozo[0] - Vector2(0.0, trozo[2] * 0.76), Vector2(c._ancho(trozo[1], trozo[2]), trozo[2] * 0.96)))
			var papel := Rect2(14.0, 8.0, f.size.x - 28.0, c.caja_rumbo().position.y - f.position.y - 8.0)
			for a in cajas.size():
				if not papel.encloses(cajas[a]) or range(a).any(func(b: int) -> bool: return cajas[b].intersects(cajas[a])):
					pisan.append([talla.x, id, a, cajas[a]])
		c.cierra()
		c.queue_free()
	_comprueba("en la ficha de cada isla y de cada paso cabe todo %s; en vertical, la mas alta ocupa el %d %% de la pantalla" % [largas.slice(0, 8) if largas else "", roundi(alta * 100.0)], largas.is_empty() and alta < 0.33)
	_comprueba("y ningun texto se sale ni pisa a otro %s" % [pisan.slice(0, 6) if pisan else ""], pisan.is_empty())
	marco.queue_free()
	_comprueba("la estrella, a la vista al abrir la carta en %d casos %s" % [cuantas, mal.slice(0, 6) if mal else ""], mal.is_empty())
	await _altavoz()
	# el camino entero, con una partida
	var antes := j.progreso
	var p := Progreso.new(j)
	j.progreso = p
	await _embarca("albada")
	mar.abre_carta()
	_comprueba("con el primer encargo en la mano no hay estrella ni renglon", not mar.carta._estrella.visible and not mar.mandos._renglon.visible)
	mar.carta.cierra()
	await _desembarca()
	p.encargos.papeles[0]["cogido"] = false
	p.talentos.nivel = 4
	p.cofres.append("migas")
	p.faros.append("faro_tuerto")
	await _embarca("albada")
	mar.abre_carta()
	await _espera(2)
	_comprueba("en el mar: %s, y en la carta su estrella" % mar.mandos._sigue["dice"], mar.carta._estrella.visible and mar.carta.senalada() == "cascabel" and mar.mandos._renglon.visible and mar.mandos._sigue["pide"] == Islas.ficha("cascabel")["nivel"].x)
	await _foto("s1_carta_estrella")
	mar.carta._escoge("cascabel")
	await _espera(2)
	await _foto("s2_carta_su_ficha")
	mar.carta.cierra()
	mar.pon_rumbo("cascabel")
	await _hasta(func() -> bool: return mar.vel.length() > 14.0, 20.0)
	await _foto("s3_el_renglon_en_el_mar")
	mar.mandos.junto_a_un_paso("bisagra", [])
	var tapado: bool = mar.mandos._aviso.visible and not mar.mandos._renglon.visible
	mar.mandos.junto_a_un_paso("", [])
	_comprueba("delante de un paso el renglon deja sitio al aviso, y luego vuelve", tapado and mar.mandos._renglon.visible)
	await _desembarca()
	# y lo ultimo: Candil, que cuenta como hecho en cuanto se pisa
	for id: String in ["luna_nacar", "quilla_vieja", "fuerte_cerrojo"]:
		p.llaves.append(id)
	p.cofres.append_array(["cascabel", "modorra"])
	p.oidas[Progreso.MAPAS["cuartilla"][1]] = 1      # quien da el mapa
	var r := Rumbo.siguiente(p)
	_comprueba("con las tres llaves: %s" % r["dice"], r["isla"] == "candil" and r["pronto"] == not Islas.hecha("candil"))
	r = {"isla": "candil", "dice": "Candil: cruza La Bisagra", "pide": 25, "aqui": false, "pronto": false}
	var c := Carta.new()
	c.para = false
	_capa.add_child(c)
	c.sigue = r
	c.llaves.assign(LLAVES)
	c.abre("albada", 20)
	await _espera(2)
	await _foto("s4_carta_candil_en_tierra")
	c.ensena("candil")
	await _espera(2)
	await _foto("s5_carta_ficha_de_candil")
	c.cierra()
	c.queue_free()
	p.llega_a("candil")
	p.llega_a("albada")
	var otra := Progreso.new(j)
	otra.de_datos(JSON.parse_string(JSON.stringify(p.a_datos())))
	_comprueba("pisada una vez, ya no manda alli, ni al volver a abrir la partida %s" % [otra.pisadas], Rumbo.siguiente(p).get("isla", "") == "ovillo" and Rumbo.siguiente(otra) == Rumbo.siguiente(p) and otra.pisadas == ["candil", "albada"])
	j.progreso = antes


## El altavoz (BotonSonido) sigue puesto en el mar: ninguno de los mandos de aqui cae encima, en ninguna pantalla
func _altavoz() -> void:
	var marco := Control.new()
	_capa.add_child(marco)
	var mapa: Control = juego.minimapa
	var medida := mapa.size
	var mal := []
	for talla: Vector2 in [Vector2(780, 1688), Vector2(1600, 720), Vector2(720, 1280), Vector2(2000, 900), Vector2(900, 1200), Vector2(1280, 800)]:
		marco.size = talla
		mapa.size = talla
		var b := BotonSonido.new()
		b.juego = juego
		marco.add_child(b)
		var m := MandosMar.new()
		marco.add_child(m)
		await _espera(1)
		var suyo := b.caja().grow(4.0)
		var cajas := {"carta": Rect2(m.centro_carta() - Vector2.ONE * MandosMar.RADIO_CARTA, Vector2.ONE * MandosMar.RADIO_CARTA * 2.0),
			"atraca": Rect2(m.centro_atraca() - Vector2.ONE * MandosMar.RADIO_ATRACA, Vector2.ONE * MandosMar.RADIO_ATRACA * 2.0)}
		m.pon("Fuerte Cerrojo", 5000.0, 0.0, 10.0, true, 0.0)
		cajas["panel"] = Rect2(m._panel.position - Vector2(m._medio(), 32.0), Vector2(m._medio() * 2.0, 64.0))
		m.pon_lo_siguiente(LO_SIGUIENTE)
		cajas["renglon"] = Rect2(m._renglon.position - Vector2(12.0, 26.0), Vector2(60.0 + m._ancho(LO_SIGUIENTE["dice"] + " nv 13", RenglonesEncargos.LETRA), 34.0))
		m.junto_a("ultima_taza", false)
		cajas["aviso de isla"] = Rect2(m._aviso.position - Vector2(m._medio_aviso(), 44.0), Vector2(m._medio_aviso() * 2.0, 88.0))
		m.junto_a("", false)
		m.junto_a_un_paso("bisagra", [])
		cajas["aviso de paso"] = Rect2(m._aviso.position - Vector2(m._medio_aviso(), 44.0), Vector2(m._medio_aviso() * 2.0, 88.0))
		for que: String in cajas:
			if cajas[que].intersects(suyo):
				mal.append([talla, que, cajas[que], suyo])
		b.queue_free()
		m.queue_free()
	mapa.size = medida
	marco.queue_free()
	_comprueba("el altavoz no pisa nada del mar en seis pantallas %s" % [mal if mal else ""], mal.is_empty())


func _carta_fotos() -> void:
	await _embarca("albada", "socaire")
	await _hasta(func() -> bool: return false, 8.0)
	await _fotos_de_la_carta()
	await _desembarca()
	# de un mar a otro: la ficha, el rumbo puesto y, sin llaves, lo que dice
	_finge_candil()
	for sabe: Array in [LLAVES, []]:
		_con_llaves = sabe
		await _embarca("albada")
		mar.abre_carta()
		mar.carta.ensena("candil")
		await _espera(3)
		await _foto("d_carta_candil_%d_llaves" % sabe.size())
		mar.carta.cierra()
		if sabe:
			mar.pon_rumbo("candil")
			await _hasta(func() -> bool: return false, 4.0)
			mar.abre_carta()
			mar.carta._centro = Vector2(800.0, 640.0)
			mar.carta._zoom = 0.6
			mar.carta._recoloca()
			await _espera(3)
			await _foto("e_carta_rumbo_a_candil")
			mar.carta.cierra()
		await _desembarca()
	_con_llaves = []


func _fotos_de_la_carta() -> void:
	mar.abre_carta()
	await _espera(3)
	await _foto("7_carta")
	mar.carta._escoge("faro_tuerto")
	await _espera(3)
	await _foto("8_carta_ficha")
	mar.carta._escoge("")
	mar.carta._zoom = 3.2
	mar.carta._centro = Vector2(230.0, 800.0)
	mar.carta._recoloca()
	await _espera(3)
	await _foto("9_carta_cerca")
	mar.carta._zoom = 0.0
	mar.carta._centro = Vector2(1200.0, 710.0)
	mar.carta._recoloca()
	await _espera(3)
	await _foto("9_carta_mundo")
	mar.carta.cierra()


## El paso de lejos, de cerca y por dentro; la salida al otro mar; y cerrado, con su cadena
func _bisagra() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_finge_candil()
	var u := func() -> float: return Bisagra.uv(mar.sitio + mar.origen).x
	_con_llaves = LLAVES
	await _embarca("albada")
	_suelta_en(Bisagra.mundo(Vector2(-1250.0, -120.0)), PI * 0.5)
	mar.pon_rumbo("candil")
	mar._suelto = 9.0
	mar.camara.guinada = -PI * 0.5
	await _hasta(func() -> bool: return mar._otras != null and mar._otras.pendientes() == 0 and mar._otras._obra.is_empty(), 20.0)
	for q: Array in [["1_de_lejos", -1000.0], ["2_se_acerca", -430.0], ["3_a_la_puerta", -205.0], ["4_en_el_rio", -58.0], ["5_ante_el_hueco", -31.0], ["6_la_bruma", 0.5], ["7_el_otro_rio", 38.0], ["8_sale", 78.0], ["9_el_otro_mar", 200.0]]:
		await _hasta(func() -> bool: return u.call() >= float(q[1]), 120.0)
		await _foto("b" + q[0])
		print("      %s: u %.0f, v %.0f, a %.0f m/s" % [q[0], u.call(), Bisagra.uv(mar.sitio + mar.origen).y, (mar.vel + mar.arrastre).length()])
	await _desembarca()
	_con_llaves = ["luna_nacar"]
	await _embarca("albada")
	for q: Array in [["c1_cadena_de_lejos", Vector2(-420.0, -60.0)], ["c2_cadena", Vector2(-120.0, -30.0)], ["c3_no_pasa", Vector2(-46.0, -20.0)]]:
		_suelta_en(Bisagra.mundo(q[1]), PI * 0.5)
		mar.camara.guinada = -PI * 0.5
		mar.camara.cabeceo = 0.30
		await _hasta(func() -> bool: return mar._otras != null and mar._otras._obra.is_empty(), 20.0)
		_suelta_en(Bisagra.mundo(q[1]), PI * 0.5)
		await _hasta(func() -> bool: return false, 1.6)
		await _foto(q[0])
	await _desembarca()
	_con_llaves = []


## El barco sin quilla y con ella, navegando y amarrado; los delfines; y el boton de atracar con el barco delante
func _quilla() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for con: bool in [false, true]:
		_con_llaves = ["quilla_vieja"] if con else []
		await _embarca("albada", "socaire")
		await _hasta(func() -> bool: return mar.vel.length() > 14.0, 20.0)
		await _hasta(func() -> bool: return false, 8.0)
		var b := Mar.bote()
		mar.add_child(b)
		for q: Array in [["popa", PI, 0.30, 0.8], ["costado", PI * 0.5, 0.10, 0.75], ["proa", 0.55, 0.12, 0.7]]:
			mar.camara.guinada = mar.rumbo + q[1]
			mar.camara.cabeceo = q[2]
			mar.camara.distancia = CamaraTercera.DISTANCIA * q[3]
			await _hasta(func() -> bool: return false, 0.25)
			mar.camara.guinada = mar.rumbo + q[1]
			var d := Vector3(sin(mar.rumbo), 0.0, cos(mar.rumbo))
			b.transform = Transform3D(Basis(Vector3.UP, mar.rumbo + PI), mar.barco.position * Vector3(1, 0, 1) + d * 11.0 + d.cross(Vector3.UP) * 2.0)
			await _foto("q%d_%s" % [int(con), q[0]])
		b.queue_free()
		if con:
			mar.camara.distancia = CamaraTercera.DISTANCIA
			mar.camara.cabeceo = 0.26
			mar._delfines._t = 2.0
			mar.camara.guinada = mar.rumbo + PI
			await _hasta(func() -> bool: return false, 1.9)
			mar.camara.guinada = mar.rumbo + PI
			await _foto("q2_delfines")
		await _desembarca()
	_con_llaves = []
	await _embarca("candil")
	await _hasta(func() -> bool: return false, 0.5)
	await _foto("q3_sale_de_candil")
	await _hasta(func() -> bool: return mar.islas.pendientes() == 0, 10.0)
	for m: float in [36.0, 150.0]:
		var a: Array = mar.islas.atraque("candil", {}, mar.sitio + mar.origen)
		_suelta_en(a[0] + a[1] * m, atan2(-a[1].x, -a[1].y))
		mar.camara.guinada = atan2(a[1].x, a[1].y) - 0.2
		await _hasta(func() -> bool: return false, 0.5)
		await _foto("q4_candil_a_%d" % m)
	await _desembarca()
	await _embarca("albada")
	mar._salio = true
	var a: Array = mar.islas.atraque("socaire", mar._ficha("socaire"), IslasMar.sitio("socaire") + Vector2(100.0, 500.0))
	_suelta_en(a[0] + a[1] * 9.0, atan2(-a[1].x, -a[1].y))
	mar.camara.guinada = atan2(a[1].x, a[1].y)
	await _hasta(func() -> bool: return mar.mandos._boton.visible, 3.0)
	await _foto("q5_atracar")
	await _desembarca()


## Un chubasco entero: se nubla, llueve, escampa y sale el arco iris; y al acabar, el cielo y el agua quedan como estaban
func _llueve() -> void:
	for de: String in ["albada", "luna_cobre", "rescoldo"]:
		await _embarca(de)
		var como := func() -> Array:
			var r := []
			for m: ShaderMaterial in [mar._cielo.material_override, mar.agua.material_override, mar._mat]:
				for q: String in ["arriba", "aire", "nube", "brillo", "espesor", "nublado", "arco", "olas"]:
					r.append(m.get_shader_parameter(q))
			return r
		mar._chubasco._t = 0.0
		await _espera(2)
		mar._chubasco._t = INF
		mar._chubasco.gris = 0.0
		mar._chubasco._falta = 30.0
		await _espera(2)
		var antes: Array = como.call()
		mar._chubasco._falta = 0.1
		await _espera(20)
		_comprueba("%s: llega solo" % de, mar._chubasco._t < 1.0)
		await _hasta(func() -> bool: return mar._chubasco._t > 24.0, 40.0)
		_comprueba("llueve y esta oscuro", mar._chubasco.visible and mar._chubasco.gris > 0.99 and como.call() != antes)
		if DisplayServer.get_name() != "headless":
			if de == "albada":
				mar.pon_rumbo("socaire")
				await _hasta(func() -> bool: return mar.vel.length() > 14.0, 14.0)
				mar._chubasco._t = 24.0
				await _hasta(func() -> bool: return false, 3.0)
			await _foto("l1_llueve_" + de)
		await _hasta(func() -> bool: return mar._chubasco._t > Chubasco.DURA + 5.0, 60.0)
		_comprueba("escampa y sale el arco iris", not mar._chubasco.visible and mar._chubasco.gris == 0.0 and mar._chubasco.arco > 0.99)
		if DisplayServer.get_name() != "headless":
			mar.camara.guinada = atan2(AguaMar.SOL.x, AguaMar.SOL.z)
			mar.camara.cabeceo = 0.16
			await _hasta(func() -> bool: return false, 0.3)
			mar.camara.guinada = atan2(AguaMar.SOL.x, AguaMar.SOL.z)
			await _foto("l2_arco_iris_" + de)
		await _hasta(func() -> bool: return mar._chubasco._t == INF, 60.0)
		await _espera(2)
		var ahora: Array = como.call()
		var igual := true
		for i in antes.size():
			var a: Variant = antes[i]
			var b: Variant = ahora[i]
			igual = igual and (a == b or a == null and (b is float and b == 0.0) or a is Vector3 and b is Vector3 and (a as Vector3).is_equal_approx(b) or a is float and b is float and is_equal_approx(a, b))
		_comprueba("y todo queda como estaba", igual)
		await _desembarca()


## ISLAS=faro_tuerto,cascabel LEJOS=80 pone la camara a esos metros de la orilla de cada una
func _retratos() -> void:
	var ids := OS.get_environment("ISLAS").split(",", false)
	for id in ids:
		var z: int = CartaDatos.ISLAS[id]["zona"]
		await _embarca(["albada", "candil", "rescoldo"][z])
		await _hasta(func() -> bool: return mar.islas.pendientes() == 0, 10.0)
		for d: String in OS.get_environment("LEJOS").split(",", false):
			var c := IslasMar.sitio(id)
			var a: Array = mar.islas.atraque(id, {}, c + Vector2(120.0, 900.0))
			var va: Vector2 = a[1]
			mar.sitio = a[0] + va * (float(d) - 26.0) - mar.origen
			mar.vel = Vector2.ZERO
			mar.rumbo = atan2(-va.x, -va.y) + 0.5
			mar.camara.guinada = atan2(va.x, va.y) - 0.22
			mar.camara.cabeceo = 0.20
			await _hasta(func() -> bool: return false, 0.4)
			mar.camara.guinada = atan2(va.x, va.y) - 0.22
			var g: Vector3 = mar._gaviotas.global_position
			print("      gaviotas ", g - mar.lente.global_position, " ", mar.lente.unproject_position(g), " ", mar.lente.is_position_in_frustum(g))
			await _foto("%s_%s" % [id, d])
		await _desembarca()
