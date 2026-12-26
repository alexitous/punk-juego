extends "res://pruebas/base_frutas2.gd"
## Las cinco habilidades de una fruta de docs/FRUTAS_NUEVAS_2.md en una sola pasada: anuncio, golpe y final de cada una. Con esto monta su lamina pruebas/lamina.sh.
## FRUTA=<fruta>; SOLO=cazo,fachada elige; VILLA=1, en el pueblo. Lo que cuesta cada una lo cuenta prueba_topes.gd, con este mismo recorrido.

## habilidad -> [metros al rival, pasos con el dedo puesto, en que paso va cada foto]. A los tres campos se les puede anadir otro: pasos en que se vuelve a pulsar
const CUANDO := {
	"frutazo": [5.0, 2, []],
	"cascaras": [4.8, 2, [13, 34, 66]],
	"mediasandia": [2.8, 100, [9, 30, 72, 112]],
	"cocotero": [5.0, 2, [16, 30, 52, 86]],
	"ensaladera": [5.0, 20, [17, 50, 104, 114, 128]],
	"cazo": [2.0, 2, [13, 36, 68], [22, 44]],
	"demoledora": [5.0, 2, [20, 31, 41, 54]],
	"martillo": [1.9, 120, [12, 60, 116]],
	"parapeto": [4.6, 56, [14, 44, 64, 76]],
	"fachada": [5.0, 20, [17, 40, 62, 72, 80, 112]],
	"babazo": [5.0, 2, [12, 26, 48]],
	"reptar": [9.0, 120, [16, 50, 100]],
	"concha": [5.0, 130, [12, 44, 66, 100]],
	"carrera": [5.0, 2, [24, 80, 150, 230]],
	"yaviene": [5.0, 2, [30, 80, 150, 330, 402]],
}


func _corre() -> void:
	if OS.get_environment("FRUTA") == "":      # en el repaso de todas las pruebas no hay nada que retratar
		_comprueba("sin FRUTA no hay lamina", true)
		return
	if OS.get_environment("VILLA") != "":
		juego.pon_villa()
		await _espera(30)
	await _prepara(OS.get_environment("FRUTA"))
	var solo := OS.get_environment("SOLO")
	for i in 5:
		var id := _t(i).id
		if solo != "" and not id in solo.split(","):
			continue
		if id == "frutazo":
			await _las_cinco()
			continue
		var fotos := [0]
		await _juega(i, func(k: int, en: Array) -> void:
			if k in en:
				fotos[0] += 1
				await _foto("%d_%s_%d" % [i + 1, id, fotos[0]]))
		await _hasta(func() -> bool: return j.repertorio.en_marcha() == null, 300)
		await _espera(60)
		if id in ["babazo", "reptar", "carrera", "yaviene"]:
			await _espera(600)
	_comprueba("hechas las fotos", true)


## Una habilidad de principio a fin, con el rival a su distancia. al_paso(paso, en cuales va foto), que puede esperar
func _juega(i: int, al_paso: Callable) -> void:
	var id := _t(i).id
	var c: Array = CUANDO.get(id, [5.0, 2, [15, 40, 70]])
	await _limpio(c[0])
	_antes_de(id)
	await _espera(20)
	await al_paso.call(0, [])
	juego.botonera._pulsa(i)
	for k in range(1, (int((c[2] as Array).max()) if not (c[2] as Array).is_empty() else 70) + 1):
		await _espera(1)
		if k == int(c[1]):
			juego.botonera._suelta(i)
		if c.size() > 3 and k in c[3]:
			juego.botonera._pulsa(i)
		elif c.size() > 3 and k - 2 in c[3]:
			juego.botonera._suelta(i)
		_en_medio(id, k)
		await al_paso.call(k, c[2])


## Las cinco frutas de Macedonia: en la mano, en el aire y al dar
func _las_cinco() -> void:
	for q in 5:
		await _limpio(5.0)
		(_t(0) as TecnicaFrutazo).pon(q)
		await _espera(20)
		await _foto("1_frutazo%d_1" % q)
		await _pulsa(0)
		await _espera(16)
		await _foto("1_frutazo%d_2" % q)
		await _hasta(func() -> bool: return a.vida < 90.0, 90)
		await _espera(4 if q != MacedoniaPiezas.PINA else 30)
		await _foto("1_frutazo%d_3" % q)
		await _espera(80)
		for n in juego.find_children("*", "MacedoniaCascara", true, false):
			n.queue_free()


func _antes_de(id: String) -> void:
	if id in ["cazo", "demoledora", "parapeto"] and DerriboCascote.lleva(j) < 6:
		DerriboCascote.de(j).suma(6 - DerriboCascote.lleva(j), j.global_position, DerriboPiezas.DE_CASA)
	elif id == "fachada":
		DerriboCascote.de(j).gasta()
		DerriboCascote.de(j).suma(10, j.global_position, DerriboPiezas.DE_CASA)
	elif id == "martillo":
		DerriboCascote.de(j).gasta()


func _en_medio(id: String, k: int) -> void:
	match id:
		"cascaras":
			if k == 46:
				var l := juego.find_children("*", "MacedoniaCascara", true, false)
				a.global_position = l[1].global_position
				a.velocity = Vector3(1.5, 0, 2.0)
		"mediasandia", "parapeto":
			if k == (56 if id == "mediasandia" else 40):
				Barrera.detiene(get_tree(), a.pecho(), j.pecho(), 0.1, a)
		"concha":
			if k == 56:
				j.recibe(5.0, Vector3(0.35, 0, -1), 2.0)
