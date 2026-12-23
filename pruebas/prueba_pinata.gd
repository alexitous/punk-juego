extends "res://pruebas/verbena_comun.gd"
## Pinata: baja del cielo, distrae a los cercanos, aguanta 20, suelta seis caramelos que curan a cualquiera, se la llevan si nadie la rompe y limpieza.


func _pinata() -> VerbenaPinata:
	for n in get_tree().get_nodes_in_group(VerbenaPinata.GRUPO_PROPIO):
		if not n.is_queued_for_deletion() and n.en_pie():
			return n
	return null


func _caramelos() -> VerbenaCaramelos:
	for n in juego.get_children():
		if n is VerbenaCaramelos and not n.is_queued_for_deletion():
			return n
	return null


func _corre() -> void:
	await _prepara()
	var t: TecnicaPinata = j.repertorio.fruta[3]
	_comprueba("el hueco esta abierto", t.lista and t.id == "pinata")
	var peg := _blanco(0.4, 6.0, true)
	var lan := _enemigo(Enemigo.Tipo.LANZADOR, Vector3(3.0, 0.0, -9.0))
	var lejos := _blanco(-2.0, 22.0, true)
	await _espera(3)
	await _mira(0.0, 0.16, 4.2)
	await _tap(3)
	_comprueba("no sale otra mientras la llama", j.repertorio.en_marcha() == t)
	await _espera(13)
	await _foto("1_baja")
	await _espera(26)
	var p := _pinata()
	_comprueba("cuelga con 20 de vida, delante de el (a %.1f m)" % p.global_position.distance_to(j.global_position), p != null and p.vida == 20.0 and p.bando == j.bando and p.global_position.distance_to(j.global_position) < 4.5)
	_comprueba("los de menos de 10 m van a por ella; el de 22, no", peg.objetivo == p and lan.objetivo == p and lejos.objetivo == j)
	_comprueba("y el ya puede hacer otra cosa; recarga de doce segundos", j.repertorio.en_marcha() == null and t.espera == 12.0 and t.recarga > 10.0)
	await _foto("2_cuelga")
	var v := j.vida
	var k := 0
	while p.vida == 20.0 and k < 300:
		await _espera(1)
		k += 1
	await _espera(4)
	await _foto("3_le_pegan")
	_comprueba("le pegan a ella (%.0f) y no a el" % p.vida, p.vida < 20.0 and j.vida == v)
	while is_instance_valid(p) and p.en_pie() and k < 900:
		await _espera(1)
		k += 1
	await _espera(9)
	await _foto("4_se_rompe")
	await _espera(10)
	await _foto("5_caramelos")
	var c := _caramelos()
	_comprueba("rota, suelta seis caramelos", c != null and c.quedan == 6)
	_comprueba("y los rivales vuelven a por el", peg.objetivo == j and lan.objetivo == j)
	peg.tempo = 0.0
	lan.tempo = 0.0
	lejos.tempo = 0.0
	await _espera(40)
	await _foto("6_en_el_suelo")
	# el que los coge se cura
	for q in [peg, lan, lejos]:
		q.global_position = Vector3(60, 0, 60)
	var antes := c.quedan
	j.vida = 50.0
	j._sin_dano = 0.0
	var cual := range(6).filter(func(i: int) -> bool: return c.hay(i))
	var donde := c.donde(cual[0])
	j.global_position = Vector3(donde.x, 0.0, donde.z)
	await _espera(5)
	_comprueba("cada uno cura 6 a quien lo coge (%.0f, quedan %d)" % [j.vida, c.quedan], c.quedan < antes and is_equal_approx(j.vida, 50.0 + 6.0 * (antes - c.quedan)))
	j.global_position = Vector3(-30, 0, 0)
	antes = c.quedan
	cual = range(6).filter(func(i: int) -> bool: return c.hay(i))
	donde = c.donde(cual[0])
	peg.vida = 40.0
	peg.global_position = Vector3(donde.x, 0.0, donde.z)
	await _espera(5)
	_comprueba("tambien al rival (%.0f)" % peg.vida, c.quedan < antes and is_equal_approx(peg.vida, 40.0 + 6.0 * (antes - c.quedan)))
	peg.vida = 80.0
	antes = c.quedan
	await _espera(20)
	_comprueba("a quien no le falta vida, no se los lleva", c.quedan == antes)
	await _espera(630)
	_comprueba("al rato desaparecen y no queda nada", _restos().is_empty() and _limpio())
	# si nadie la rompe, se la llevan
	_coloca()
	for q in [peg, lan, lejos]:
		_retira(q)
	t.recarga = 0.0
	await _tap(3)
	await _espera(60)
	p = _pinata()
	await _espera(60 * 8 - 10)
	_comprueba("a los nueve segundos sigue ahi", is_instance_valid(p) and p.en_pie())
	await _espera(28)
	await _foto("7_se_la_llevan")
	_comprueba("y despues tiran de la cuerda: sin caramelos", not p.en_pie() and _caramelos() == null)
	await _espera(60)
	_comprueba("no queda nada", _restos().is_empty() and _limpio())
	# la rompe el, a soplidos
	t.recarga = 0.0
	j.repertorio.fruta[0].recarga = 0.0
	await _tap(3)
	await _espera(50)
	p = _pinata()
	j.global_position = p.global_position + Vector3(0.0, 0.0, 2.0)
	j.rumbo = PI
	await _espera(2)
	for i in 3:
		j._encarar = PI
		await _tap(0)
		await _espera(20)
	await _espera(20)
	_comprueba("tres soplidos suyos la rompen", _caramelos() != null and _pinata() == null)
	await _espera(720)
	# otra antes de tiempo: se llevan la primera; y cambiar de fruta no la quita de golpe
	t.recarga = 0.0
	await _tap(3)
	await _espera(40)
	p = _pinata()
	t.recarga = 0.0
	await _tap(3)
	await _espera(40)
	_comprueba("solo una a la vez", get_tree().get_nodes_in_group(VerbenaPinata.GRUPO_PROPIO).filter(func(n: Node) -> bool: return n.en_pie()).size() == 1 and (not is_instance_valid(p) or not p.en_pie()))
	j.come("panal")
	await _espera(600)
	_comprueba("todo limpio al final", _restos().is_empty() and _limpio())
