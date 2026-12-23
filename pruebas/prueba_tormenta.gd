extends "res://pruebas/base_prueba.gd"
## Tormenta: rayos avisados de 12 sobre los de dentro, 4 s como mucho, y al soltar uno enorme de 22 que empuja. Las nubes no tapan.


## Bolas del anillo que, tal como las deja el sombreador, tocarian la linea de la camara al personaje
func _tapan(an: AnilloNimbo, j: Jugador) -> int:
	var ojo: Vector3 = juego.camara.lente.global_position
	var n := 0
	for b: Vector4 in AnilloNimbo._reparte(an.radio):
		var c := an.global_transform * Vector3(b.x, b.y, b.z)
		var q := Geometry3D.get_closest_point_to_segment(c, ojo, j.global_position + Vector3.UP * 1.3)
		var hueco := c.distance_to(q) - b.w * 1.1
		if c.distance_to(q) < b.w * smoothstep(0.35, 1.5, hueco) + 0.05:
			n += 1
	return n


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	await _come("nimbo")
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 80)
		e.reset_physics_interpolation()
	var t: TecnicaTormenta = j.repertorio.fruta[4]
	var l: Array[Enemigo] = []
	for p: Vector3 in [Vector3(-3.2, 0, -5.2), Vector3(3.6, 0, -5.0), Vector3(0.6, 0, -2.2), Vector3(-2, 0, -10.5)]:
		l.append(_enemigo(Enemigo.Tipo.PEGADOR, p, false))
	juego.camara.guinada = 0.0
	await _espera(40)
	_toca(1, b.centro(4), true)
	await _espera(14)
	await _foto("1_se_forma")
	_comprueba("empieza al pulsar", t.activa and t.anillo != null)
	await _espera(24)
	await _foto("2_avisa")
	var k := 0
	while t.caidos == 0 and k < 60:
		await _espera(1)
		k += 1
	await _espera(1)
	await _foto("3_cae")
	await _espera(34)
	await _foto("4_dentro")
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("no se lanza otra a la vez", j.repertorio.en_marcha() == t)
	_comprueba("las nubes no tapan al personaje", _tapan(t.anillo, j) == 0)
	# con la camara muy alta, por encima del anillo
	var c0: float = juego.camara.cabeceo
	juego.camara.cabeceo = CamaraTercera.CABECEO_MAX
	await _espera(25)
	await _foto("5_desde_arriba")
	_comprueba("tampoco desde arriba", _tapan(t.anillo, j) == 0)
	juego.camara.cabeceo = c0
	# andando
	var joy := Vector2(210.0, b.size.y - 200.0)
	var x0 := j.global_position.x
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(110, 0), 5)
	await _espera(30)
	_toca(0, joy + Vector2(110, 0), false)
	_comprueba("anda muy despacio (%.2f m/s)" % j.rapidez, j.rapidez < 1.0 and j.global_position.x - x0 > 0.1)
	k = 0
	var ta := t._t
	while t.fase == TecnicaTormenta.Fase.MANTIENE and k < 300:
		ta = t._t
		await _espera(1)
		k += 1
	_comprueba("se acaba solo a los 4 s (%.2f)" % ta, absf(ta - 4.0) < 0.05)
	print("CAIDOS ", t.caidos, " VIDAS ", l.map(func(e: Enemigo) -> float: return e.vida))
	_comprueba("%d rayos de 12 repartidos dentro; fuera, nada" % t.caidos, t.caidos >= 9 and l[3].vida == 80.0 and l[0].vida < 80.0 and l[1].vida < 80.0 and l[2].vida < 80.0 and is_equal_approx(fmod(80.0 - l[0].vida, 12.0), 0.0))
	var v := l.map(func(e: Enemigo) -> float: return e.vida)
	var d2 := l[2].global_position.distance_to(j.global_position)
	await _espera(10)
	await _foto("6_carga")
	k = 0
	while t.fase == TecnicaTormenta.Fase.CARGA and k < 60:
		await _espera(1)
		k += 1
	await _espera(1)
	await _foto("7_enorme")
	await _foto("8_enorme")
	await _espera(18)
	await _foto("9_acaba")
	_comprueba("el enorme quita 22 a menos de 3,5 m (%.0f) y no a los de lejos" % (v[2] - l[2].vida), is_equal_approx(v[2] - l[2].vida, minf(22.0, v[2])) and fmod(v[0] - l[0].vida, 12.0) == 0.0 and fmod(v[1] - l[1].vida, 12.0) == 0.0)
	await _espera(20)
	_comprueba("y empuja fuerte (%.1f -> %.1f m)" % [d2, l[2].global_position.distance_to(j.global_position)], l[2].global_position.distance_to(j.global_position) > d2 + 2.0)
	_toca(1, b.centro(4), false)
	await _espera(40)
	_comprueba("recarga 12 s (%.1f) y no queda nada" % t.recarga, t.recarga > 10.0 and not t.activa and j._postura_meta == 0.0 and j._aire_meta == 0.0 and juego.camara.aleja == 0.0 and juego.find_children("*", "Node3D", false, false).filter(func(n: Node) -> bool: return n is AnilloNimbo).is_empty())
	# soltar nada mas pulsar, con una barrera delante
	for e in l:
		e.vida = 80.0
		e.global_position = Vector3(0, 0, 80)
	l[0].global_position = j.global_position + Vector3(0, 0, -3.0)
	var m := Domo.new()
	m.duenno = l[0]
	juego.add_child(m)
	juego.camara.guinada = 0.0
	await _espera(60)
	t.recarga = 0.0
	_toca(1, b.centro(4), true)
	await _espera(1)
	_toca(1, b.centro(4), false)
	await _espera(60)
	_comprueba("soltar en seguida: cae el grande y termina; la barrera lo para", not t.activa and t.recarga > 11.0 and l[0].vida == 80.0 and m.paradas == 1)
	# y los pequenos contra la barrera
	t.recarga = 0.0
	l[0].global_position = j.global_position + Vector3(0, 0, -4.5)
	_toca(1, b.centro(4), true)
	await _espera(48)
	await _foto("a_barrera")
	await _espera(40)
	_comprueba("una barrera para los rayos (%d)" % m.paradas, l[0].vida == 80.0 and m.paradas >= 2)
	_toca(1, b.centro(4), false)
	m.deshace()
	await _espera(150)
	_comprueba("no queda ningun nodo", juego.find_children("*", "MultiMeshInstance3D", false, false).filter(func(n: Node) -> bool: return n is MarcasNimbo or n is AnilloNimbo).is_empty())
	# si se pierde el foco (una llamada), remata y termina
	t.recarga = 0.0
	_toca(1, b.centro(4), true)
	await _espera(40)
	b.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(70)
	_comprueba("al perder el foco termina", not t.activa and t.anillo == null and j._postura_meta == 0.0)
	_toca(1, b.centro(4), false)
	await _espera(60)
