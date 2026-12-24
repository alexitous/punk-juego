extends "res://pruebas/base_prueba.gd"
## Barras de vida, nombres, fichas del borde, textos y flecha, para compararlos con otra version

func _corre() -> void:
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	juego.get_viewport().disable_3d = true
	var sitios := [Vector3(-1.6, 0, -4), Vector3(1.8, 0, -9), Vector3(9, 0, 5)]
	var l := []
	for i in 3:
		var b: Bot = juego._bot(["idolo", "verbena", "nimbo"][i], sitios[i])
		b.pelea = false
		l.append(b)
	await _espera(60)
	await _foto("1_puestas")
	seed(3)
	l[0].recibe(34.0, Vector3.BACK)
	l[1].recibe(12.0, Vector3.BACK)
	juego.jugador.recibe(20.0, Vector3.BACK)
	juego.marcador.texto(Vector3(0, 1.6, -5), "BLOQUEADO", Color(0.62, 0.28, 0.08))
	await _espera(10)
	await _foto("2_golpeados")
	await _espera(24)
	await _foto("3_se_apagan")
	juego.seleccion.elige(l[1])
	await _espera(40)
	await _foto("4_elegido")
	for k in 40:
		juego.jugador.global_position += Vector3(0, 0, -0.09)
		await _espera(1)
	await _foto("5_mas_cerca")
	juego.camara.guinada += PI
	await _espera(40)
	await _foto("6_de_espaldas")
	l[2].recibe(999.0, Vector3.BACK)
	await _espera(50)
	await _foto("7_uno_caido")
	# tres en fila: sus barras se pisarian; la del primero no se mueve y las demas suben lo justo
	for b: Bot in l:
		juego.bots.erase(b)
		b.queue_free()
	juego.camara.guinada -= PI
	var yo: Vector3 = juego.jugador.global_position
	var fila: Array[Marine] = []
	for i in 3:
		var q: Marine = juego._marine("sable", yo + Vector3(0.12 * i, 0, -5.0 - 1.6 * i))
		q.pelea = false
		q.puntos_fijos = [82, 117, 64][i]
		fila.append(q)
	await _espera(60)
	var m: Marcador = juego.marcador
	var huecos := fila.map(func(q: Marine) -> Rect2: return Rect2(m._hueco(q).position + m._chapas[q].position, m._hueco(q).size))
	var solas := fila.map(func(q: Marine) -> Rect2: return Rect2(m._hueco(q).position + m._chapas[q].position + Vector2(0.0, m._sube[q]), m._hueco(q).size))
	var pisan := func(r: Array) -> int: return int(r[0].intersects(r[1])) + int(r[0].intersects(r[2])) + int(r[1].intersects(r[2]))
	_comprueba("tres rivales en fila: sin apartarse se pisarian %d veces, y ahora %d; suben %s" % [pisan.call(solas), pisan.call(huecos), fila.map(func(q: Marine) -> float: return snappedf(m._sube[q], 0.1))], pisan.call(solas) > 0 and pisan.call(huecos) == 0)
	_comprueba("   la del mas cercano no se mueve", m._sube[fila[0]] < 0.5)
	await _foto("8_en_fila")
	for i in 3:
		fila[i].global_position = yo + Vector3(2.2 * (i - 1), 0, -6.0)
	await _espera(60)
	_comprueba("   y al separarse vuelven todas a su sitio: %s" % [fila.map(func(q: Marine) -> float: return snappedf(m._sube[q], 0.1))], fila.all(func(q: Marine) -> bool: return m._sube[q] < 0.5))
	_comprueba("fotos hechas", true)
