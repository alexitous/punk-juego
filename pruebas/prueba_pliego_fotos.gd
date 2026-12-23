extends "res://pruebas/pliego_comun.gd"
## Las cinco de Pliego en una sola pasada, para mirarlas: anuncio, golpe y final de cada una. No comprueba numeros: eso lo hace la prueba de cada una.
## SOLO=avion,tigre hace nada mas esas.


func _quiere(id: String) -> bool:
	var solo := OS.get_environment("SOLO")
	return solo == "" or id in solo.split(",")


func _corre() -> void:
	await _empieza()
	if _quiere("avion"):
		await _avion()
	if _quiere("abanico"):
		await _abanico()
	if _quiere("caja"):
		await _caja()
	if _quiere("grulla"):
		await _grulla()
	if _quiere("tigre"):
		await _tigre()
	if _quiere("cerca"):
		await _cerca()
	_comprueba("fotos hechas y nada puesto", _limpio())


func _avion() -> void:
	_coloca()
	var e := _blanco(1.2, 9.0)
	await _espera(5)
	await _tap(0, 2)
	await _espera(5)
	await _foto("a1_sale")
	await _espera(9)
	await _foto("a2_vuela")
	await _espera(4)
	await _tap(0, 2)
	await _espera(10)
	await _foto("a3_segundo")
	await _espera(14)
	await _tap(0, 2)
	await _espera(26)
	await _foto("a4_rizo")
	await _espera(30)
	await _foto("a5_llega")
	await _espera(60)
	_retira(e)


func _abanico() -> void:
	_coloca()
	var a := _blanco(0.9, 2.0)
	var c := _blanco(-1.7, 1.3)
	await _espera(5)
	await _tap(1, 3)
	await _espera(4)
	await _foto("b1_cerrado")
	await _espera(6)
	await _foto("b2_se_abre")
	await _espera(5)
	await _foto("b3_barre")
	await _espera(6)
	await _foto("b4_abierto")
	await _espera(13)
	await _foto("b5_final")
	await _espera(60)
	_retira(a)
	_retira(c)


func _caja() -> void:
	_coloca()
	var e := _blanco(1.6, 5.0)
	await _listo(j.repertorio.fruta[2])
	_baja(2)
	await _espera(9)
	await _foto("c1_se_pliega")
	await _espera(12)
	await _foto("c2_cae")
	await _espera(22)
	await _foto("c3_puesta")
	await _joystick(Vector2(-70, -50))
	await _espera(50)
	await _foto("c4_anda")
	await _joystick(Vector2.ZERO)
	await _espera(10)
	j.recibe(12.0, Vector3.BACK, 3.0)
	await _espera(6)
	await _foto("c5_aplastada")
	_sube(2)
	await _espera(90)
	_retira(e)


func _grulla() -> void:
	_coloca()
	var e := _blanco(2.5, 13.0)
	await _listo(j.repertorio.fruta[3])
	_baja(3)
	await _espera(9)
	await _foto("d1_se_pliega")
	await _espera(26)
	await _foto("d2_planea")
	await _joystick(Vector2(70, -40))
	await _espera(12)
	await _foto("d3_tuerce")
	await _joystick(Vector2.ZERO)
	_sube(3)
	await _espera(10)
	await _foto("d4_salta")
	for k in 90:
		await _espera(1)
		if e.vida < 80.0:
			break
	await _espera(3)
	await _foto("d5_choca")
	await _espera(100)
	_retira(e)


func _tigre() -> void:
	_coloca()
	var e := _blanco(0.6, 6.0)
	var o := _blanco(-2.6, 5.0)
	await _listo(j.repertorio.fruta[4])
	await _tap(4, 2)
	await _espera(6)
	await _foto("e1_hoja")
	await _espera(10)
	await _foto("e2_se_pliega")
	await _espera(10)
	await _foto("e3_se_levanta")
	await _espera(16)
	await _foto("e4_ruge")
	await _espera(38)
	await _foto("e5_embiste")
	await _espera(10)
	await _foto("e6_da")
	await _espera(34)
	await _foto("e7_se_hincha")
	for k in 5:
		await _espera(13)
		await _foto("e8_se_escapa_%d" % (k + 1))
	await _espera(20)
	await _foto("e9_hoja_arrugada")
	await _espera(200)
	_retira(e)
	_retira(o)


## El tigre con el rival pegado: el rugido se lo lleva por delante
func _cerca() -> void:
	_coloca()
	var e := _blanco(0.2, 1.7)
	await _listo(j.repertorio.fruta[4])
	await _tap(4, 2)
	await _espera(22)
	await _foto("f1_se_levanta")
	await _espera(18)
	await _foto("f2_ruge")
	await _espera(16)
	await _foto("f3_vuela")
	await _espera(18)
	await _foto("f4_embiste")
	await _espera(10)
	await _foto("f5_da")
	await _espera(260)
	_retira(e)
