extends "res://pruebas/verbena_comun.gd"
## Confeti: abanico de 5 m, dano, aturdimiento, gorro, barrera, al reves, una de cada cuatro y limpieza.


func _corre() -> void:
	await _prepara()
	var t: TecnicaConfeti = j.repertorio.fruta[1]
	_comprueba("el hueco esta abierto", t.lista and t.id == "confeti")
	t.fuerza = 0
	var e := _blanco(0.0, 3.6)
	var cerca := _blanco(1.0, 2.0)
	var lejos := _blanco(0.4, 7.5)
	var lado := _blanco(-3.4, 1.6)
	var detras := _blanco(-1.6, -1.1)
	await _espera(5)
	await _mira(0.0, 0.20, 3.6)
	_baja(1)
	await _espera(1)
	_sube(1)
	await _espera(17)
	await _foto("1_coge_fuerza")
	_comprueba("anuncia antes de disparar: a los 0,3 s nadie herido", e.vida == 80.0 and j.repertorio.en_marcha() == t)
	_baja(0, 2)
	await _espera(1)
	_sube(0, 2)
	_comprueba("mientras tanto no sale otra", j.repertorio.en_marcha() == t)
	await _espera(9)
	await _foto("2_dispara")
	await _espera(8)
	await _foto("3_abanico")
	_comprueba("3 de dano al de 3,6 m (%.0f) y al de cerca (%.0f)" % [80.0 - e.vida, 80.0 - cerca.vida], e.vida == 77.0 and cerca.vida == 77.0)
	_comprueba("ni al de 7,5 m, ni al de al lado, ni al de detras", lejos.vida == 80.0 and lado.vida == 80.0 and detras.vida == 80.0)
	_comprueba("con gorro y bailando", _postura_de(e) == VerbenaCuerpo.FIESTA and VerbenaCuerpo.de(e)._gorro != null)
	_comprueba("a el no le pasa nada", j.vida == 100.0 and _postura_de(j) == VerbenaCuerpo.NADA)
	await _espera(16)
	await _foto("4_de_fiesta")
	_comprueba("a los 0,5 s sigue sin poder hacer nada", e._hace == Enemigo.Hace.AGUANTA)
	await _espera(22)
	_comprueba("a los 0,9 s, ya si", e._hace != Enemigo.Hace.AGUANTA)
	_comprueba("recarga de seis segundos (%.1f)" % t.recarga, t.espera == 6.0 and t.recarga > 4.0 and t.recarga < 5.2)
	await _espera(190)
	_comprueba("no queda nada en la escena", _restos().is_empty() and _limpio())
	for q in [e, cerca, lejos, lado, detras]:
		_retira(q)
	# al reves
	await _espera(5)
	_coloca()
	t.recarga = 0.0
	t.fuerza = 1
	e = _blanco(0.0, 3.6)
	await _espera(5)
	await _mira(0.0, 0.20, 3.6)
	await _tap(1)
	await _espera(38)
	await _foto("5_se_vuelve")
	_comprueba("al reves: medio segundo largo despues sigue sin disparar", j.vida == 100.0 and e.vida == 80.0 and j.repertorio.en_marcha() == t)
	await _espera(12)
	await _foto("6_lo_mira")
	var k := 0
	while j.vida == 100.0 and k < 60:
		await _espera(1)
		k += 1
	_comprueba("le dispara a el: 3 de dano (%.0f)" % (100.0 - j.vida), j.vida == 97.0 and e.vida == 80.0)
	await _espera(4)
	await _foto("7_le_da")
	_comprueba("y no puede hacer nada", not j.puede_actuar() and _postura_de(j) == VerbenaCuerpo.RESBALA and VerbenaCuerpo.de(j)._gorro != null)
	await _espera(26)
	await _foto("8_sentado")
	_comprueba("sentado y sin accion al medio segundo", not j.puede_actuar() and j.repertorio.en_marcha() == null)
	await _espera(34)
	_comprueba("al segundo ya se mueve", j.puede_actuar())
	await _espera(180)
	_comprueba("no queda nada en la escena", _restos().is_empty() and _limpio())
	# una de cada cuatro, y la primera nunca
	t.fuerza = -1
	var malas := 0
	for i in 40:
		malas += int(t._toca_al_reves())
	_comprueba("de 40, al reves %d" % malas, malas == 10)
	var primeras := 0
	for i in 40:
		primeras += int(TecnicaConfeti.new()._toca_al_reves())
	_comprueba("la primera con la fruta recien comida nunca", primeras == 0)
	# una barrera lo para
	_retira(e)
	_coloca()
	t.recarga = 0.0
	t.fuerza = 0
	var g := _blanco(0.0, 3.0)
	var m := _tapia(g, -1.6)
	await _espera(3)
	await _tap(1)
	await _espera(60)
	_comprueba("una barrera lo para (%d)" % m.paradas, g.vida == 80.0 and m.paradas == 1)
	m.queue_free()
	await _espera(220)
	# lo aturden a medio lanzar: el cannon dispara igual y no se queda nada puesto
	t.recarga = 0.0
	await _tap(1)
	await _espera(5)
	j.aturde(0.5)
	await _espera(60)
	_comprueba("si lo aturden, el cannon dispara solo", g.vida < 80.0)
	await _espera(220)
	_comprueba("todo limpio al final", _restos().is_empty() and _limpio())
