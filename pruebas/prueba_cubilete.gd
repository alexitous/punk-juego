extends "res://pruebas/prueba_gente.gd"
## Lo de Cubilete que no mira ninguna otra: que no mande nadie, que la plaza este despejada menos la mesa del crupier, que se le pueda hablar y no estorbe, y que el domino caiga de un
## golpe a la primera ficha, hasta la caja de los pagares, y se levante solo. PARTES=plaza,crupier,domino

const PLAZA := Vector3(-14.0, 0.0, 14.0)
const MESA := Vector3(-24.3, 0.0, 11.5)

var vivo: Node
var e: Escenario


func _corre() -> void:
	isla = "cubilete"
	j = juego.jugador
	v = juego.viaje
	g = juego.gente
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_cubilete_%d.json" % OS.get_process_id()
	Partida.borra()
	juego._ayuda.visible = false
	OS.set_environment("VECINOS", "1")
	v.donde = isla
	Islas.prueba[isla] = {"piratas": 0, "paisanos": 0}      # solo los que tienen nombre: quien pasea por la plaza se cruza en las carreras
	juego.pon_isla(isla)
	juego.empieza_carrera()
	j.progreso.talentos.pon_nivel(32)
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	j.intocable = true
	await _espera(6)
	vivo = juego.get_node("Vivo")
	e = juego.escenario
	_comprueba("en Cubilete no manda nadie: ni dueno en su ficha ni pelea", not Islas.ficha(isla).has("dueno") and juego.duelo == null)
	var partes := OS.get_environment("PARTES").split(",", false)
	for par: Array in [["plaza", _la_plaza], ["crupier", _el_crupier], ["domino", _el_domino]]:
		if partes.is_empty() or par[0] in partes:
			await par[1].call()
	Partida.borra()


## Ahi, mirando hacia `a`, con la camara a la espalda
func _pon(p: Vector3, a: Vector3) -> void:
	j.global_position = e.sitio_libre(p, 0.4)
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.rumbo = atan2(a.x - p.x, a.z - p.z)
	j.reset_physics_interpolation()
	juego.camara.guinada = j.rumbo + PI
	juego.camara.coloca()


func _la_plaza() -> void:
	var malos: Array[String] = []
	var suyos := 0
	for k in 27:
		var n := maxi(1, int(TAU * k * 0.5 / 0.4))
		for i in n:
			var p := PLAZA + Vector3(sin(TAU * i / n), 0.0, cos(TAU * i / n)) * k * 0.5
			if not e.libre(p, 0.45):
				if p.distance_to(MESA) < 2.9:
					suyos += 1
				else:
					malos.append("(%.1f, %.1f)" % [p.x, p.z])
	_comprueba("la plaza, trece metros despejados menos la mesa del crupier %s" % [malos], malos.is_empty() and suyos > 0)


func _el_crupier() -> void:
	var c: Vecino = g.vecinos.filter(func(q: Vecino) -> bool: return q.quien == "crupier")[0]
	var alante := Vector3(sin(c.mira), 0.0, cos(c.mira))
	var sin_boton := []
	for k: float in [-90.0, -35.0, 0.0, 35.0, 90.0]:
		var d := alante.rotated(Vector3.UP, deg_to_rad(k))
		var p := c.global_position + d * 1.4
		while not e.libre(p, 0.36):
			p += d * 0.05
		_pon(p, c.global_position)
		await _hasta(func() -> bool: return g.con == null, 300)      # que acabe de saludar
		await _espera(20)
		if not (g._boton.visible and g._boton.dice == "Hablar"):
			sin_boton.append("%.0f grados, a %.1f m" % [k, g.lejos(c)])
	_comprueba("desde el otro lado de la mesa, y desde sus dos puntas, sale el boton de hablar %s" % [sin_boton], sin_boton.is_empty())
	_pon(c.global_position + alante * 2.2, c.global_position)
	await _espera(20)
	await _pulsa()
	var fr: Array = g._frases.duplicate()
	await _espera(40)
	await _foto("crupier")
	_comprueba("se le puede hablar: %s" % [fr], g.con == c and fr.size() > 1 and not fr.any(func(f: String) -> bool: return "pele" in f or "tumb" in f or "mando" in f))
	g.calla()
	var tarda := []
	juego.entrada.set_process(false)
	for par: Array in [[PLAZA, Vector3(-29.0, 0.0, 8.6)], [Vector3(-29.0, 0.0, 8.6), PLAZA], [Vector3(-26.6, 0.0, 18.0), Vector3(-25.6, 0.0, 6.4)], [Vector3(-25.6, 0.0, 6.4), Vector3(-26.6, 0.0, 18.0)]]:
		_pon(par[0], par[1])
		var meta: Vector3 = e.sitio_libre(par[1], 0.4)
		var n := 0
		while j.global_position.distance_to(meta) > 0.8 and n < 600:
			var h: Vector3 = e.camino(j.global_position, meta) - j.global_position
			juego.camara.guinada = atan2(-h.x, -h.z)
			juego.entrada.mano = Vector2(0.0, -1.0)
			await _espera(2)
			n += 2
		juego.entrada.mano = Vector2.ZERO
		tarda.append(snappedf(n / 60.0, 0.1))
	juego.entrada.set_process(true)
	_comprueba("ni el ni su mesa estorban: se pasa por delante y por detras en %s s" % [tarda], tarda.all(func(t: float) -> bool: return t < 9.0))


func _en_pie() -> int:
	var c := 0
	for i in vivo.D.FICHAS.size():
		c += int(absf(vivo._angulos[i]) < 0.001)
	return c


func _caja() -> float:
	var q: Quaternion = Quaternion(Vector3.UP, -vivo.D.CAJA_MIRA as float) * vivo._huesos.get_bone_pose_rotation(vivo._puerta + 1)
	return 2.0 * atan2(q.y, q.w)


func _el_domino() -> void:
	var F: Dictionary = vivo.Fase
	var n: int = vivo.D.FICHAS.size()
	var o: Vector4 = vivo.D.FICHAS[0]
	var pie := Vector3(o.x, 0.0, o.z)
	var ahi := Vector2(o.x, o.z)
	_comprueba("las %d fichas en pie, y la caja de los pagares, cerrada" % n, _en_pie() == n and absf(_caja()) < 0.01)
	Destrozos.actual.alcanza.emit(ahi, ahi, 0.5, juego.get_instance_id())
	Destrozos.actual.alcanza.emit(ahi + Vector2(6.0, 0.0), ahi + Vector2(3.0, 0.0), 0.5, j.get_instance_id())
	_comprueba("ni se inmutan si el golpe es de otro, o si pasa lejos", vivo.fase == F["DE_PIE"])
	_pon(pie - Vector3(sin(o.w), 0.0, cos(o.w)) * 1.3, pie)
	await _espera(4)
	j.repertorio.modo = Repertorio.Modo.FISICO
	j.repertorio.lanza(j.repertorio.fisico[0], j)
	await _espera(40)
	_comprueba("de un golpe a la primera, caen", vivo.fase == F["CAE"] and _en_pie() < n)
	_comprueba("y los vecinos tienen otra cosa que contar", Charlas.pasa.has(isla) and ["crupier", "apostador", "damista"].all(func(q: String) -> bool: return Charlas.toca(q, j.progreso) == 0))
	await _foto("domino")
	await _espera(60 * 9)
	_comprueba("a los diez segundos no queda ninguna en pie (%d) y la caja esta abierta (%.1f)" % [_en_pie(), _caja()], _en_pie() == 0 and _caja() > 1.2)
	j.repertorio.lanza(j.repertorio.fisico[0], j)
	await _espera(40)
	_comprueba("con ellas en el suelo, otro golpe no hace nada", vivo.fase == F["TUMBADA"])
	var t := 0
	while vivo.fase != F["DE_PIE"] and t < 60 * 70:
		await get_tree().process_frame
		t += 1
	_comprueba("al rato (%.0f s) se levantan solas, se cierra la caja y los vecinos vuelven a lo suyo" % (t / 60.0 + 10.0), _en_pie() == n and absf(_caja()) < 0.01 and not Charlas.pasa.has(isla))
	vivo.tira()
	_comprueba("y se pueden volver a tirar", vivo.fase == F["CAE"] and Charlas.pasa.has(isla))
	await juego.quita_isla()
	await _espera(4)
	_comprueba("al irse a medio caer no se queda nada apuntado", not Charlas.pasa.has(isla) and juego.get_node_or_null("Vivo") == null)
