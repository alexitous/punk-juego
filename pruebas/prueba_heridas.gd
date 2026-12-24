extends "res://pruebas/base_prueba.gd"
## Heridas del pueblo. Sin pantalla (pruebas/seco.sh heridas): crecen, respetan los topes, se curan y devuelven los materiales.
## Con pantalla (pruebas/corre.sh heridas <carpeta> 1600x720): ademas, capturas de cada caso y lo que cuesta dibujarlo.
## SOLO=lisa,torre elige capturas; NADA=1 se salta las comprobaciones. NADA=1 SOLO=tarda pruebas/seco.sh heridas: lo que tarda cada golpe

var casa: Escenario
var ojo := Camera3D.new()
var _solo := PackedStringArray()

## nombre: [desde donde se dispara, hacia donde, radio, ojo, a donde mira, campo]
const PAREDES := {
	"calle_1": [Vector3(-2.0, 1.6, -20.0), Vector3(-9.0, 1.9, -20.0), 1.0, Vector3(-1.2, 1.7, -17.0), Vector3(-5.5, 1.9, -20.0), 52.0],
	"lisa_03": [Vector3(-12.6, 1.6, -22.6), Vector3(-9.0, 1.6, -22.6), 0.3, Vector3(-13.0, 1.7, -20.6), Vector3(-10.6, 1.5, -22.8), 55.0],
	"lisa_1": [Vector3(-12.6, 1.6, -22.6), Vector3(-9.0, 1.6, -22.6), 1.0, Vector3(-13.0, 1.7, -20.0), Vector3(-10.6, 1.5, -22.8), 60.0],
	"lado_1": [Vector3(-12.6, 1.6, -22.6), Vector3(-9.0, 1.6, -22.6), 1.0, Vector3(-11.2, 1.7, -20.4), Vector3(-10.6, 1.5, -22.8), 60.0],
	"ventanas_2": [Vector3(9.0, 4.6, -8.0), Vector3(9.0, 4.6, -20.0), 2.0, Vector3(6.0, 1.9, -6.0), Vector3(9.2, 4.0, -16.0), 52.0],
	"fachada_4": [Vector3(9.2, 5.0, -8.0), Vector3(9.2, 5.0, -20.0), 4.0, Vector3(5.0, 1.9, -3.0), Vector3(9.2, 4.6, -16.0), 56.0],
	"esquina_1": [Vector3(-6.1, 1.6, -12.0), Vector3(-6.1, 1.6, -20.0), 1.0, Vector3(-3.0, 1.8, -12.6), Vector3(-5.8, 1.7, -16.4), 56.0],
	"torre_1": [Vector3(13.0, 2.4, -9.0), Vector3(15.6, 2.4, -17.0), 1.2, Vector3(11.4, 1.9, -9.4), Vector3(14.8, 2.5, -14.4), 52.0],
	"piedra_1": [Vector3(3.4, 2.4, -70.0), Vector3(3.4, 2.4, -82.0), 1.2, Vector3(6.2, 1.9, -72.6), Vector3(3.8, 2.3, -78.5), 54.0],
	"madera_1": [Vector3(-6.6, 1.8, 86.0), Vector3(-6.6, 1.8, 76.0), 1.0, Vector3(-3.4, 1.9, 85.4), Vector3(-6.4, 1.9, 79.4), 54.0],
	"faro_1": [Vector3(-66.0, 2.8, -27.0), Vector3(-70.0, 2.8, -34.9), 1.2, Vector3(-64.6, 1.9, -26.6), Vector3(-68.6, 3.0, -32.4), 54.0],
}
## nombre: [sitio, radio, ojo, a donde mira, campo]
const SUELOS := {
	"adoquin_05": [Vector3(0.0, 0.0, 0.0), 0.5, Vector3(0.6, 1.9, 4.2), Vector3(0.0, 0.0, 0.0), 50.0],
	"adoquin_1": [Vector3(0.0, 0.0, 0.0), 1.0, Vector3(0.6, 1.9, 4.6), Vector3(0.0, 0.2, 0.0), 52.0],
	"adoquin_3": [Vector3(0.0, 0.0, -2.0), 3.0, Vector3(1.0, 2.6, 6.5), Vector3(0.0, 0.4, -2.0), 56.0],
	"adoquin_6": [Vector3(0.0, 0.0, -4.0), 6.0, Vector3(1.5, 3.4, 9.0), Vector3(0.0, 0.6, -4.0), 60.0],
	"hierba_1": [Vector3(-3.6, 0.0, 41.0), 1.0, Vector3(-1.4, 1.9, 45.0), Vector3(-3.6, 0.2, 41.0), 54.0],
	"hierba_3": [Vector3(-3.6, 0.0, 41.0), 3.0, Vector3(-0.4, 2.6, 48.6), Vector3(-3.6, 0.2, 41.0), 56.0],
	"agua_2": [Vector3(-46.6, 0.0, -10.4), 2.0, Vector3(-44.4, 2.5, -4.0), Vector3(-46.8, 0.2, -10.8), 56.0],
	"tarima_1": [Vector3(-64.6, 0.0, -8.6), 1.2, Vector3(-59.6, 2.3, -7.0), Vector3(-64.8, 0.1, -8.8), 54.0],
	"cesped_1": [Vector3(-27.2, 0.0, -109.0), 1.2, Vector3(-32.6, 2.5, -106.6), Vector3(-27.4, 0.1, -109.0), 54.0],
	"rosa_2": [Vector3(2.5, 0.0, -94.0), 2.0, Vector3(4.5, 2.7, -87.4), Vector3(2.5, 0.1, -94.2), 56.0],
	"rosa_puerto_1": [Vector3(-44.4, 0.0, 0.6), 1.2, Vector3(-42.4, 2.3, 5.8), Vector3(-44.6, 0.1, 0.4), 54.0],
}


func _corre() -> void:
	juego.pon_villa()
	casa = juego.escenario
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	for n in juego.get_children():
		if n is CanvasLayer:
			n.visible = false
	ojo.near = 0.08
	ojo.far = juego.jugador.camara.lente.far
	juego.add_child(ojo)
	ojo.current = true
	juego.jugador.visible = false
	_solo = OS.get_environment("SOLO").split(",", false)
	await _espera(5)
	if OS.get_environment("NADA") != "1":
		await _logica()
	if "tarda" in _solo:
		await _tarda()
	if DisplayServer.get_name() != "headless":
		if _solo.is_empty() or "precio" in _solo:
			await _precio()
		if _solo.is_empty() or "igual" in _solo:
			await _igual()
		if _solo.is_empty() or "carga" in _solo:
			await _carga()
		await _fotos()


# ---------------------------------------------------------------- comprobaciones

func _golpea(a: Vector3, b: Vector3, radio: float) -> Dictionary:
	var c := casa.corta(a, b, 0.1)
	if not c.is_empty():
		casa.heridas.pared(c["punto"], c["normal"], radio, b - a)
	return c


func _asentadas() -> void:
	for k in 240:
		await _espera(1)
		if casa.heridas._por_mirar.is_empty() and casa.heridas.paredes.all(func(h: Heridas.Herida) -> bool: return h.asentada):
			return


func _materiales() -> Array:
	return casa._trozos.map(func(m: MeshInstance3D) -> Material: return m.material_override if m else null)


## Llevan el material herido los trozos apartados, y nadie mas
func _cuadran(sanos: Array) -> bool:
	var h := casa.heridas
	for i in casa._trozos.size():
		if casa._trozos[i] == null:
			continue
		var m: Material = casa._trozos[i].material_override
		var roto: bool = m in h._rotos.values() or m in h._suelos.values()
		if roto != h._motivos.has(i) or (not roto and m != sanos[i]):
			return false
	return true


func _logica() -> void:
	var h := casa.heridas
	var sanos := _materiales()
	ojo.look_at_from_position(Vector3(-1.2, 1.7, -17.0), Vector3(-5.5, 1.9, -20.0))
	_comprueba("sin heridas no hace nada: ni cuentas ni dibujos", not h.is_processing() and not h.cascotes.visible and not h.cascotes.is_processing())

	# --- una, y golpes dentro de ella
	_golpea(Vector3(-2.0, 1.6, -20.0), Vector3(-9.0, 1.9, -20.0), 1.0)
	await _asentadas()
	_comprueba("un golpe abre una herida (%d) y aparta %d trozos" % [h.paredes.size(), h._motivos.size()], h.paredes.size() == 1 and h._motivos.size() >= 2)
	_comprueba("solo cambian de material los trozos heridos", _cuadran(sanos))
	_comprueba("su centro esta en la pared que se ve (a %.3f m del plano de los choques)" % absf(h.paredes[0].punto.x + 5.5), absf(h.paredes[0].punto.x + 5.5) < Heridas.DESAJUSTE)
	var antes := h.paredes[0].radio
	for k in 5:
		_golpea(Vector3(-2.0, 1.6 + 0.1 * k, -20.2), Vector3(-9.0, 1.9 + 0.1 * k, -20.2), 0.6)
	await _asentadas()
	_comprueba("los golpes dentro la agrandan (de %.2f a %.2f m) y no gastan otra" % [antes, h.paredes[0].radio], h.paredes.size() == 1 and h.paredes[0].radio > antes)
	for k in 100:
		_golpea(Vector3(-2.0, 1.6, -20.0), Vector3(-9.0, 1.9, -20.0), 0.7)
		if k % 10 == 0:
			await _espera(1)
	await _asentadas()
	_comprueba("cien golpes mas y tiene un tope (%.2f m)" % h.paredes[0].radio, h.paredes.size() == 1 and h.paredes[0].radio <= 1.0 * Heridas.DE_MAS + 0.01)
	_golpea(Vector3(-2.0, 1.6, -23.6), Vector3(-9.0, 1.9, -23.6), 0.3)
	_comprueba("lejos de ella, otra", h.paredes.size() == 2)
	h.limpia()
	_comprueba("limpia() lo deja todo como estaba, al instante", h.paredes.is_empty() and h._motivos.is_empty() and _materiales() == sanos and h.cascotes.vivos() == 0 and not h.is_processing())

	# --- dos motivos para apartar un trozo
	var i := VillaVistas.TROZOS.find("villa_2")
	h.aparta_trozo(i, "objetos")
	_golpea(Vector3(-2.0, 1.6, -20.0), Vector3(-9.0, 1.9, -20.0), 1.0)
	await _asentadas()
	h.limpia()
	_comprueba("un trozo apartado por otro motivo sigue apartado al curarse", casa._trozos[i].material_override == h.material_herido("villa") and h._motivos.size() == 1)
	h.devuelve_trozo(i, "objetos")
	_comprueba("y vuelve al suyo cuando se devuelve", _materiales() == sanos)

	# --- curarse
	_golpea(Vector3(-2.0, 1.6, -20.0), Vector3(-9.0, 1.9, -20.0), 1.0)
	_golpea(Vector3(9.0, 4.6, -8.0), Vector3(9.0, 4.6, -20.0), 2.0)
	h.suelo(Vector3(0.0, 0.0, 6.0), 2.0)      # a espaldas de la camara
	await _asentadas()
	_comprueba("dos paredes y un crater", h.paredes.size() == 2 and h.crateres.size() == 1 and _cuadran(sanos))
	for q: Heridas.Herida in h.paredes + h.crateres:
		q.edad = Heridas.DURA - 0.05
	await _espera(8)
	_comprueba("a los %d s se curan las que no se miran, y la que se mira no" % int(Heridas.DURA), h.paredes.size() == 1 and h.crateres.is_empty() and h.paredes[0].punto.x < 0.0 and _cuadran(sanos))
	if not h.paredes.is_empty():
		h.paredes[0].edad = Heridas.DURA + Heridas.PACIENCIA - 0.05
		await _espera(30)
		_comprueba("si la camara no se va, se cierra a la vista (%.0f %%)" % (h.paredes[0].cierra * 100.0 if h.paredes else 100.0), not h.paredes.is_empty() and h.paredes[0].cierra > 0.0 and h.paredes[0].ahora() < h.paredes[0].radio)
		await _espera(int(Heridas.CIERRA * 60.0) + 10)
	_comprueba("y al acabar no queda nada: los materiales, los de antes", h.paredes.is_empty() and _materiales() == sanos and h._motivos.is_empty() and h._por_mirar.is_empty() and not h.is_processing())
	h.limpia()

	# --- por todo el pueblo: donde caiga
	var dados := 0
	var fuera := 0
	var lejos := 0.0
	for k in 160:
		var celda := Vector2i(randi() % casa._celdas.x, randi() % casa._celdas.y)
		var p := Vector3(VillaDatos.SUELO[0] + celda.x * VillaDatos.CELDA, randf_range(0.8, 6.0), VillaDatos.SUELO[1] + celda.y * VillaDatos.CELDA)
		if not casa.libre(p, 0.4):
			continue
		var g := randf() * TAU
		var c := _golpea(p, p + Vector3(cos(g), 0.0, sin(g)) * 25.0, [0.3, 0.8, 1.5, 3.0].pick_random())
		if c.is_empty():
			continue
		await _asentadas()
		dados += 1
		if h.paredes.is_empty():
			fuera += 1
			continue
		var q: Heridas.Herida = h.paredes[-1]
		if q.curva == 0.0:
			lejos = maxf(lejos, absf((q.punto - (c["punto"] as Vector3)).dot(q.normal)))
		h.limpia()
	_comprueba("en %d paredes al azar, %d sin pared que se vea; lo mas lejos, a %.2f m del choque" % [dados, fuera, lejos], dados > 25 and fuera <= dados * 0.35 and lejos < 0.4)
	_comprueba("y nada colgado", _materiales() == sanos and h._motivos.is_empty())

	# --- topes, con cien golpes de todo tipo seguidos
	for k in 100:
		var g := randf() * TAU
		var p := Vector3(randf_range(-9.0, 9.0), randf_range(0.8, 5.0), randf_range(-9.0, 9.0))
		_golpea(p, p + Vector3(cos(g), 0.0, sin(g)) * 40.0, randf_range(0.2, 3.0))
		h.suelo(Vector3(randf_range(-15.0, 15.0), 0.0, randf_range(-14.0, 14.0)), randf_range(0.5, 2.0))
		await _espera(1)
	await _asentadas()
	var peor := 0
	for b: String in VillaDatos.BARRIOS:
		peor = maxi(peor, h.paredes.filter(func(q: Heridas.Herida) -> bool: return q.barrios.has(b)).size())
	_comprueba("tras cien golpes y cien crateres no se pasan los topes: %d y %d a la vez" % [peor, h.crateres.size()], peor <= Heridas.POR_BARRIO and h.crateres.size() <= Heridas.CRATERES and peor >= 4)
	_comprueba("los trozos heridos siguen cuadrando", _cuadran(sanos))
	_comprueba("los cascotes no pasan de %d" % Cascotes.CABEN, h.cascotes.vivos() <= Cascotes.CABEN)
	ojo.look_at_from_position(Vector3(0.0, 30.0, 200.0), Vector3(0.0, 40.0, 400.0))
	for q: Heridas.Herida in h.paredes + h.crateres:
		q.edad = Heridas.DURA
	await _espera(5)
	_comprueba("se curan todas y no queda nada colgado", h.paredes.is_empty() and h.crateres.is_empty() and _materiales() == sanos and h._motivos.is_empty() and h._sanos.is_empty())
	await _espera(int(Cascotes.DURA * 60.0) + 60)
	_comprueba("ni polvo ni cascotes: queda un hijo y nadie hace cuentas", h.get_child_count() == 1 and not h.cascotes.visible and not h.cascotes.is_processing() and not h.is_processing())

	# --- lo que no se rompe
	var agua := Vector3.INF
	for k in 4000:
		var p := Vector3(randf_range(-75.0, 95.0), 0.0, randf_range(-55.0, 59.0))
		if not h._hay_suelo(Escenario.barrio(p), p):
			agua = p
			break
	h.suelo(agua, 3.0)
	_comprueba("en el agua, nada", agua != Vector3.INF and h.crateres.is_empty() and h.cascotes.vivos() == 0)
	h.pared(Vector3(0.0, 1.0, 0.0), Vector3.UP, 1.0)
	h.pared(Vector3(0.0, 1.0, 0.0), Vector3.RIGHT, 1.0)
	_comprueba("ni en un tejado ni donde no hay pared", h.paredes.is_empty())
	h.limpia()

	# --- lo que hay tendido en el suelo tapa el crater si no se abre con el
	for q: Array in [["en la tarima del muelle se parten las tablas", Vector3(-64.6, 0.0, -8.6), true, true], ["en la rosa de los vientos del cuartel se levantan sus losas", Vector3(2.5, 0.0, -94.0), false, true], ["y en la plaza no hay nada que abrir", Vector3(0.0, 0.0, 0.0), false, false]]:
		h.suelo(q[1], 1.5)
		await _espera(20)
		var c: Heridas.Herida = h.crateres[0]
		_comprueba("%s (%d alturas)" % [q[0], c.altos.size()], (c.tablas > 0) == q[2] and c.blando == q[2] and c.altos.is_empty() != q[3] and c.debe == 0.0 and h.cascotes.vivos() > 0 and _cuadran(sanos))
		h.limpia()
	_comprueba("y al curarse, los materiales de antes", _materiales() == sanos and h._motivos.is_empty())


# ---------------------------------------------------------------- lo que cuesta y si se nota al curarse

func _reparto(que: String, t: Array) -> String:
	t.sort()
	return "%s: la mitad, menos de %.2f ms; 95 de cada 100, menos de %.2f; la peor, %.2f" % [que, t[t.size() / 2] / 1000.0, t[int(t.size() * 0.95)] / 1000.0, t[-1] / 1000.0]


## Microsegundos desde `de` ([reloj, procesador], de _ya()). Con la maquina ocupada en otra cosa el reloj engana, y lo que Linux apunta de este hilo va de milisegundo en milisegundo:
## vale el menor de los dos
func _ya() -> Array:
	return [Time.get_ticks_usec(), float(FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ).get_line().get_slice(" ", 0)) / 1000.0]


func _van(de: Array) -> float:
	var a := _ya()
	return minf(a[0] - de[0], a[1] - de[1] + 1000.0)


## Milisegundos de procesador de cada golpe: la llamada, los cuadros siguientes hasta que la herida esta entera, y cuantos pasan. Dos vueltas a los mismos golpes:
## en la primera hay que preparar los trozos de malla, que es lo caro
func _tarda() -> void:
	var h := casa.heridas
	var caja: Node3D = juego._caja_tibia()
	h.muestra(caja)      # como en la carga
	await _espera(10)
	var golpes := []
	while golpes.size() < 80:
		var b: Array = VillaDatos.BARRIOS.values()[golpes.size() % 5]
		var p := Vector3(randf_range(b[1], b[3]), randf_range(0.8, 5.0), randf_range(b[2], b[4]))
		var g := randf() * TAU
		if casa.libre(p, 0.4) and not casa.corta(p, p + Vector3(cos(g), 0.0, sin(g)) * 25.0, 0.1).is_empty():
			golpes.append([p, p + Vector3(cos(g), 0.0, sin(g)) * 25.0, [0.3, 0.8, 1.5, 3.0].pick_random()])
	for vuelta in 2:
		var llama := []
		var cuadro := []
		var nuevos := []
		var sale := []
		var entera := []
		for q: Array in golpes:
			var c := casa.corta(q[0], q[1], 0.1)
			var t := _ya()
			h.pared(c["punto"], c["normal"], q[2], q[1] - q[0])
			llama.append(_van(t))
			h.set_process(false)
			var n := 0
			var vista := -1
			while h.paredes.any(func(w: Heridas.Herida) -> bool: return not w.asentada or not w.quieta) or not h._por_mirar.is_empty():
				var habia := h._listos.size()
				t = _ya()
				h._process(1.0 / 60.0)
				(nuevos if h._listos.size() > habia else cuadro).append(_van(t))
				n += 1
				if vista < 0 and not h.paredes.is_empty() and h.paredes[0].asentada:
					vista = n
			if vista > 0:
				sale.append(vista)
				entera.append(n)
			h.limpia()
			await _espera(1)
		sale.sort()
		entera.sort()
		print("COSTE vuelta %d, %d golpes. %s" % [vuelta + 1, golpes.size(), _reparto("La llamada a pared()", llama)])
		print("COSTE   ", _reparto("Cada cuadro siguiente", cuadro))
		if nuevos:
			print("COSTE   ", _reparto("Los %d cuadros que preparan un trozo" % nuevos.size(), nuevos))
		print("COSTE   la herida se ve a los %d cuadros (la que mas, %d) y esta entera a los %d (%d)" % [sale[sale.size() / 2], sale[-1], entera[entera.size() / 2], entera[-1]])
	var primeros := []
	var otros := []
	for vuelta in 6:
		for b: String in VillaDatos.BARRIOS:
			var d: Array = VillaDatos.BARRIOS[b]
			var p := Vector3.INF
			while p == Vector3.INF or not h._hay_suelo(b, p):
				p = Vector3(randf_range(d[1], d[3]), 0.0, randf_range(d[2], d[4]))
			var t := _ya()
			h.suelo(p, 2.0)
			(otros if vuelta else primeros).append(_van(t))
		h.limpia()
		await _espera(1)
	h.pared(Vector3(-5.5, 1.8, -20.0), Vector3.RIGHT, 1.0)
	await _asentadas()
	var dentro := []
	for k in 120:      # un rayo mantenido
		var t := _ya()
		h.pared(Vector3(-5.5, 1.8, -20.0), Vector3.RIGHT, 0.5)
		dentro.append(_van(t))
		await _espera(1)
	h.limpia()
	print("COSTE ", _reparto("Golpes dentro de una herida que ya hay", dentro))
	print("COSTE ", _reparto("La llamada a suelo(), la primera de cada barrio", primeros))
	print("COSTE ", _reparto("La llamada a suelo(), las demas", otros))

func _dibuja() -> Array:
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var r := [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
	RenderingServer.render_loop_enabled = false
	return r


func _precio() -> void:
	ojo.fov = 56.0
	ojo.look_at_from_position(Vector3(5.0, 1.9, -3.0), Vector3(4.0, 3.0, -16.0))
	await _espera(3)
	var sin_nada: Array = await _dibuja()
	_golpea(Vector3(9.2, 5.0, -8.0), Vector3(9.2, 5.0, -20.0), 4.0)
	_golpea(Vector3(-8.0, 1.6, -8.0), Vector3(-8.0, 1.6, -20.0), 1.2)
	casa.heridas.suelo(Vector3(2.0, 0.0, -11.0), 2.0)
	await _asentadas()
	await _espera(150)      # sin polvo
	var con: Array = await _dibuja()
	casa.heridas.limpia()
	await _espera(3)
	var curado: Array = await _dibuja()
	print("COSTE plaza sana: %d dibujos y %d triangulos; con dos boquetes, un crater y sus cascotes: %d y %d; curada: %d y %d" % [sin_nada[0], sin_nada[1], con[0], con[1], curado[0], curado[1]])
	_comprueba("sin heridas cuesta lo mismo que antes, y con ellas un dibujo mas: el de los cascotes", curado == sin_nada and con[0] <= sin_nada[0] + 1)


## Curado tiene que quedar identico, y un trozo herido, fuera de su herida, tambien
func _igual() -> void:
	ojo.fov = 60.0
	ojo.look_at_from_position(Vector3(-13.0, 1.7, -20.0), Vector3(-10.6, 1.5, -22.8))
	await _espera(3)
	await _foto("igual_antes")
	var a := get_viewport().get_texture().get_image()
	for q in casa._trozos.size():
		if casa._trozos[q] and not VillaVistas.TROZOS[q].contains("agua"):
			casa.heridas.aparta_trozo(q, "igual")
	await _foto("igual_apartado")
	var b := get_viewport().get_texture().get_image()
	for q in casa._trozos.size():
		casa.heridas.devuelve_trozo(q, "igual")
	_golpea(Vector3(-12.6, 1.6, -22.6), Vector3(-9.0, 1.6, -22.6), 1.0)
	casa.heridas.suelo(Vector3(-11.9, 0.0, -23.0), 0.8)
	await _asentadas()
	await _espera(20)
	await _foto("igual_herido")
	casa.heridas.limpia()
	await _espera(120)
	await _foto("igual_curado")
	var c := get_viewport().get_texture().get_image()
	_comprueba("con los materiales heridos y sin heridas se ve igual (%d pixeles distintos)" % _distintos(a, b), _distintos(a, b) < 200)
	_comprueba("curado queda identico a antes (%d pixeles distintos)" % _distintos(a, c), _distintos(a, c) < 200)


func _distintos(a: Image, b: Image) -> int:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var p := a.get_data()
	var q := b.get_data()
	var n := 0
	for i in range(0, p.size(), 3):
		if absi(p[i] - q[i]) + absi(p[i + 1] - q[i + 1]) + absi(p[i + 2] - q[i + 2]) > 6:
			n += 1
	return n


## Lo que se prepara durante la carga se tiene que dibujar en su hueco, y no verse en la pantalla
func _carga() -> void:
	ojo.set_cull_mask_value(juego.CAPA_TIBIA, false)
	ojo.look_at_from_position(Vector3(-13.0, 1.7, -20.0), Vector3(-10.6, 1.5, -22.8))
	await _espera(3)
	await _foto("carga_antes")
	var a := get_viewport().get_texture().get_image()
	var caja: Node3D = juego._caja_tibia()
	var hueco := caja.get_viewport() as SubViewport
	hueco.size = Vector2i(256, 256)
	casa.heridas.muestra(caja)
	RenderingServer.render_loop_enabled = true
	var dibujos := 0
	var distintos := 0
	for k in 3:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if is_instance_valid(hueco) and not hueco.is_queued_for_deletion():
			dibujos = maxi(dibujos, RenderingServer.viewport_get_render_info(hueco.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
			hueco.get_texture().get_image().save_png("%s/carga_hueco.png" % _dir)
		distintos = maxi(distintos, _distintos(a, get_viewport().get_texture().get_image()))
	RenderingServer.render_loop_enabled = false
	await _espera(10)
	_comprueba("en la carga se dibuja todo lo nuevo en su hueco (%d dibujos) y no se ve en la pantalla (%d pixeles)" % [dibujos, distintos], dibujos >= 4 and distintos < 200)


# ---------------------------------------------------------------- capturas

func _fotos() -> void:
	for n: String in PAREDES:
		if not _toca_esta(n):
			continue
		var q: Array = PAREDES[n]
		casa.heridas.limpia()
		ojo.fov = q[5]
		ojo.look_at_from_position(q[3], q[4])
		await _espera(2)
		_golpea(q[0], q[1], q[2])
		await _espera(q[6] if q.size() > 6 else 100)
		await _foto(n)
		for h in casa.heridas.paredes:
			print("HERIDA ", h.punto, " ", h.normal, " curva ", h.curva, " tope ", h.tope, " hondo ", h.hondo, " trozos ", Array(h.trozos).map(func(i: int) -> String: return VillaVistas.TROZOS[i]))
	for n: String in SUELOS:
		if not _toca_esta(n):
			continue
		var q: Array = SUELOS[n]
		casa.heridas.limpia()
		ojo.fov = q[4]
		ojo.look_at_from_position(q[2], q[3])
		await _espera(2)
		casa.heridas.suelo(q[0], q[1])
		await _espera(q[5] if q.size() > 5 else 100)
		await _foto(n)
	if _toca_esta("vuelo"):
		await _foto_vuelo()
	if _toca_esta("sombra"):
		await _foto_sombra()
	casa.heridas.limpia()


## Recien roto: el polvo y los trozos en el aire
func _foto_vuelo() -> void:
	casa.heridas.limpia()
	ojo.fov = 54.0
	ojo.look_at_from_position(Vector3(-3.6, 1.9, -9.6), Vector3(-7.4, 2.2, -16.0))
	await _espera(2)
	_golpea(Vector3(-7.4, 2.4, -10.0), Vector3(-7.4, 2.4, -20.0), 1.4)
	for k: int in [4, 8, 16]:
		await _espera(k)
		await _foto("vuelo_%02d" % k)


## El suelo roto sigue recibiendo la sombra de los personajes: la misma toma sin el, con el y sin crater
func _foto_sombra() -> void:
	casa.heridas.limpia()
	juego.jugador.global_position = Vector3(0.4, 0.0, 0.0)
	juego.jugador.reset_physics_interpolation()
	ojo.fov = 50.0
	ojo.look_at_from_position(Vector3(3.6, 2.3, -4.0), Vector3(0.5, 0.5, -0.1))      # del lado hacia el que cae
	juego.jugador.visible = true
	await _espera(100)
	await _foto("sombra_sano")
	casa.heridas.suelo(Vector3(0.0, 0.0, 0.0), 1.8)
	await _espera(100)
	await _foto("sombra")
	juego.jugador.visible = false
	await _espera(2)
	await _foto("sombra_sin_el")


func _toca_esta(n: String) -> bool:
	if _solo.is_empty():
		return true
	for s in _solo:
		if n.begins_with(s):
			return true
	return false
