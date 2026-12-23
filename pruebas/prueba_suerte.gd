extends "res://pruebas/azar_comun.gd"
## Tirada larga de la fruta Azar: que las probabilidades salgan como dice AzarSuerte.PESOS, que la media sea de nivel 5 y que lo que
## se ensenna sea siempre lo que ha salido. Lo de fijar resultados es solo de las pruebas: sin fijar, manda el azar.

const VECES := 24000


## Parte de las veces que sale cada resultado
func _tirada(que: String) -> Array:
	var l := []
	l.resize((AzarSuerte.PESOS[que] as Array).size())
	l.fill(0)
	for k in VECES:
		l[AzarSuerte.saca(que)] += 1
	return l.map(func(n: int) -> float: return n / float(VECES))


func _corre() -> void:
	await _prepara()
	var dano := {"dados": AzarDado.DANO, "ruleta": AzarRuleta.DANO, "bote": AzarBote.OLEADAS.map(func(n: int) -> float: return n * AzarBote.GOLPE)}
	for que: String in AzarSuerte.PESOS:
		var pesos: Array = AzarSuerte.PESOS[que]
		var total := 0.0
		for p: float in pesos:
			total += p
		var sale := _tirada(que)
		var peor := 0.0
		var media := 0.0
		for i in pesos.size():
			var debe: float = pesos[i] / total
			# cuantas desviaciones tipicas se aparta de lo que debe
			peor = maxf(peor, absf(sale[i] - debe) / sqrt(debe * (1.0 - debe) / VECES))
			media += sale[i] * dano[que][i]
		_comprueba("%s, %d veces: %s %% (a %.1f desviaciones; hasta 4 vale). Dano medio %.1f" % [que, VECES, sale.map(func(x: float) -> float: return snappedf(x * 100.0, 0.1)), peor, media], peor < 4.0)
	# los gajos dibujados son los que se sortean
	var gajos := range(3).map(func(c: int) -> int: return AzarPiezas.COLORES.count(c))
	_comprueba("la ruleta tiene %s gajos rojos, negros y de cero, lo mismo que se sortea" % [gajos], gajos == AzarSuerte.PESOS["ruleta"])
	# los rodillos ensennan siempre lo que ha salido, y con los seis dibujos
	var mal := 0
	var vistos := {}
	for k in 3000:
		var salio := k % 3
		var r := AzarBote.reparte(salio)
		var distintos := {}
		for d: int in r:
			distintos[d] = true
			vistos[d] = vistos.get(d, 0) + 1
		mal += int(distintos.size() != 3 - salio)
	_comprueba("3000 repartos de la tragaperras: %d mal; salen los seis dibujos (%s)" % [mal, vistos.values()], mal == 0 and vistos.size() == 6 and vistos.values().min() > 1200)
	# y en el juego, sin fijar nada: dados de verdad contra un saco
	AzarSuerte._fijos.clear()
	var e := _planton(Vector3(0.0, 0.0, -2.4))
	e.vida_maxima = 100000.0
	e.vida = 100000.0
	e.aplomo = 0.0
	var caras := {}
	mal = 0
	for k in 60:
		_t(0).recarga = 0.0
		var antes := e.vida
		await _pulsa(0)
		var salio := -1
		for q in 60:
			await _espera(1)
			for n in juego.get_children():   # el anterior puede seguir clavado en el suelo
				if n is AzarDado and (n as AzarDado)._hace != AzarDado.CLAVADO:
					salio = (n as AzarDado).salio
			if e.vida < antes:
				break
		caras[salio + 1] = caras.get(salio + 1, 0) + 1
		mal += int(salio < 0 or not is_equal_approx(antes - e.vida, AzarDado.DANO[salio]))
		await _espera(4)
	_comprueba("60 dados de verdad: caras %s, %d con un dano que no es el suyo" % [caras, mal], mal == 0 and caras.size() == 6)
