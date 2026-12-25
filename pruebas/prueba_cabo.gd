extends "res://pruebas/prueba_duelo.gd"
## El dueno que manda a una tropa (Cabo): los suyos se quedan, cumplen cada orden y no antes de oirla, los caidos solo vuelven si los llama, y si se la cortan nadie se
## mueve. Los barrenos avisan, y quien sale del aro se libra. PARTES=basico,ordenes,corta,barrenos,fases,pista,gana,pierde,embarca,fotos. ISLA=<id>: en esa y con su ficha;
## sin ella, en la plaza de Albada.

const DE_PEGA := {"dueno": {"es": "cabo", "quien": "El cabo de la excavación", "nivel": 11}, "pista": Vector3(0.0, 0.0, 4.0), "marines": 3, "nivel": Vector2i(9, 11)}


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	if OS.get_environment("ISLA") != "":
		isla = OS.get_environment("ISLA")
	else:
		Islas.prueba[isla] = DE_PEGA
	Partida.archivo = "user://prueba_cabo_%d.json" % OS.get_process_id()
	Partida.borra()
	v.donde = isla
	juego.pon_isla(isla)
	duelo = juego.duelo
	juego.empieza_carrera()
	j.progreso.guarda = true
	j.progreso.talentos.pon_nivel(10)
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	await _espera(6)
	var partes := OS.get_environment("PARTES").split(",", false)
	for par: Array in [["basico", _al_empezar], ["ordenes", _ordenes], ["corta", _se_la_cortan], ["barrenos", _los_barrenos], ["fases", _por_fases], ["pista", _en_su_pista], ["gana", _cae], ["pierde", _lo_tumba], ["embarca", _embarca_peleando],
		["fotos", _sus_fotos]]:
		if partes.is_empty() or par[0] in partes:
			await par[1].call()
	Partida.borra()


func _cabo() -> Cabo:
	return duelo.dueno as Cabo


## Empieza la pelea sin que a nadie le pase nada, y sin mas ordenes que esa
func _con_orden(cual: String) -> Cabo:
	await _otra_visita()
	j.intocable = true
	var c := _cabo()
	c.solo_esta = cual
	_a(7.0)
	await _espera(4)
	return c


func _al_empezar() -> void:
	await _otra_visita()
	var c := _cabo()
	_comprueba("esta en su pista con los suyos (%d), con el sable y su nombre: %s" % [_demas().size(), c.nombre], _demas().size() == 3 and c.nombre == Islas.ficha(isla)["dueno"]["quien"] and c.arsenal.arma == Arsenal.SABLE and c.arsenal.sable.visible)
	_comprueba("puntuacion %d, vida %.0f; los suyos %s" % [c.poderio(), c.vida_maxima, _demas().map(func(b: Bot) -> int: return b.poderio())], c.poderio() > 60 and c.poderio() < 260 and c.vida_maxima > 250.0)
	for b: Bot in _demas():
		b.pelea = false
	await _espera(200)
	_comprueba("espera quieto (%.2f m) y dice: %s" % [c.global_position.distance_to(duelo.global_position), juego.barra_dueno._que], c.global_position.distance_to(duelo.global_position) < 0.3 and juego.barra_dueno._que in c.llamadas)
	_a(8.0)
	await _espera(3)
	_comprueba("al empezar los suyos se quedan, y los que caigan no vuelven solos", duelo.fase == Duelo.Fase.PELEA and _demas().all(func(b: Bot) -> bool: return b.en_pie() and not b.vuelve) and juego.barra_dueno.abierta)


func _de(arma: Marine.Arma) -> Array:
	return _demas().filter(func(m: Marine) -> bool: return m.arma == arma and m.en_pie())


## Pone a los tres con esas armas
func _arma(armas: Array) -> void:
	for i in 3:
		var m := _demas()[i] as Marine
		m._estrena(armas[i])


func _ordenes() -> void:
	for par: Array in [["apunten", "fusil", ["fusil", "fusil", "sable"]], ["carguen", "carga", ["sable", "sable", "fusil"]]]:
		var c := await _con_orden(par[0])
		_arma(par[2])
		var hacen: Array = []
		var bien := 0
		var pronto := 0
		for vez in 4:
			if not await _hasta(func() -> bool: return c.orden == par[0], 900):
				break
			var antes := {}
			var k_ := 0
			for m: Marine in _demas():
				antes[m] = int(m.usadas.get(par[1], 0))
				if par[0] == "carguen" and m.arma == Marine.Arma.SABLE:      # a tiro: aqui se mira si obedecen, no lo que tarden en venir
					m.global_position = juego.escenario.sitio_libre(j.global_position + Vector3(4.2, 0.0, 0.0).rotated(Vector3.UP, c.rumbo + PI * k_), 0.45)
					m.reset_physics_interpolation()
					k_ += 1
			var tardan := 0
			while c.orden != "":      # mientras la dice
				tardan += 1
				j.vida = j.vida_maxima
				await get_tree().physics_frame
			pronto += int(tardan < 38)
			var van := {}
			for k in 200:
				await get_tree().physics_frame
				j.vida = j.vida_maxima
				for m: Marine in _de(Marine.Arma.FUSIL if par[0] == "apunten" else Marine.Arma.SABLE):
					if int(m.usadas.get(par[1], 0)) > antes[m] and not van.has(m):
						van[m] = k
			hacen.append(van.values())
			bien += int(van.size() == 2 and van.values().min() < (45 if par[0] == "apunten" else 100))      # los del sable tienen que llegar
		_comprueba("«%s»: la cumplen los dos que pueden, %s cuadros despues" % [Cabo.ORDENES[par[0]]["grito"], hacen], bien >= 3)
		_comprueba("y se oye con tiempo (%d tarde)" % pronto, pronto == 0)
	# los caidos solo vuelven si los llama, y sin orden nadie dispara
	var c := await _con_orden("ninguna")
	_arma(["fusil", "fusil", "fusil"])
	var tiros := func() -> int: return _demas().reduce(func(s: int, m: Marine) -> int: return s + int(m.usadas.get("fusil", 0)), 0)
	var llevan: int = tiros.call()
	await _espera(60 * 5)
	_comprueba("en cinco segundos sin orden, tres fusiles no disparan (%d tiros)" % (tiros.call() - llevan), tiros.call() == llevan)
	for m: Marine in _demas():
		m.recibe(9999.0, Vector3.FORWARD, 0.0)
	await _espera(60 * 6)
	_comprueba("los que caen no vuelven solos (%d en pie)" % c.tropa(true).size(), c.tropa(true).is_empty() and duelo.fase == Duelo.Fase.PELEA)
	c.solo_esta = "refuerzos"
	await _hasta(func() -> bool: return c.orden == "refuerzos", 900)
	await _hasta(func() -> bool: return c.orden == "", 120)
	await _espera(3)
	_comprueba("«¡Refuerzos!» los trae a los tres (%d)" % c.tropa(true).size(), c.tropa(true).size() == 3)
	_comprueba("y si vuelven a caer, otra vez igual", _demas().all(func(b: Bot) -> bool: return not b.vuelve))


## Se le puede quitar la palabra
func _se_la_cortan() -> void:
	var c := await _con_orden("apunten")
	_arma(["fusil", "fusil", "fusil"])
	await _hasta(func() -> bool: return c.orden != "", 900)
	await _espera(10)
	c.aturde(1.0)
	await _espera(3)
	_comprueba("si lo aturden a media orden se calla (%d)" % c.cortadas, c.orden == "" and c.cortadas == 1 and not c.usadas.has("apunten"))
	await _espera(60)
	_comprueba("y nadie la cumple", not c.usadas.has("apunten"))


func _los_barrenos() -> void:
	var c := await _con_orden("barrenos")
	for m: Marine in _demas():
		m.se_aparta()
	c.fase = 1
	# quieto en el sitio, le revienta debajo; si se aparta, no
	for sale: bool in [false, true]:
		await _hasta(func() -> bool: return c.orden == "barrenos", 1200)
		c.cabeza.olvida()
		await _hasta(func() -> bool: return not _suyos().is_empty(), 200)
		j.intocable = false
		j.a_salvo = 0.0
		j.vida = j.vida_maxima
		c.pelea = false
		c.espera = false
		var cuantos := _suyos().size()
		var sitio := j.global_position
		var debajo: float = _suyos().map(func(b: Barreno) -> float: return b.global_position.distance_to(sitio)).min()
		var visto := 0
		var perdida := 0.0
		while not _suyos().is_empty():
			visto += 1
			c.global_position = duelo.global_position + Vector3(0.0, 0.0, 14.0)      # que no lo toque con el sable
			if sale:
				var lejos := _suyos().map(func(b: Barreno) -> Vector3: return j.global_position - b.global_position)
				lejos.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.length() < b.length())
				var h := (lejos[0] as Vector3 if (lejos[0] as Vector3).length() > 0.05 else Vector3.RIGHT).normalized().rotated(Vector3.UP, -j.camara.guinada)
				j.entrada.vector = Vector2(h.x, h.z) if (lejos[0] as Vector3).length() < Barreno.RADIO + 0.7 else Vector2.ZERO
			await get_tree().physics_frame
			perdida = maxf(perdida, 1.0 - j.vida / j.vida_maxima)
		j.entrada.vector = Vector2.ZERO
		j.intocable = true
		if sale:
			_comprueba("quien sale del aro se libra (pierde el %.0f %%)" % (perdida * 100.0), perdida < 0.01)
		else:
			_comprueba("%d barrenos, uno debajo (%.2f m); se ven %d cuadros antes" % [cuantos, debajo, visto], cuantos == Cabo.CUANTOS[1] and debajo < 0.6 and visto > 60)
			_comprueba("a quien se queda le quita el %.0f %% de la vida" % (perdida * 100.0), perdida > 0.15 and perdida < 0.5)


func _suyos() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n is Barreno and not n.is_queued_for_deletion())


## Una pelea entera sin tocar a nadie: que use todas sus ordenes, que cambie de fase y que se vea venir todo
func _por_fases() -> void:
	await _otra_visita()
	var c := _cabo()
	var dijo: Array[String] = []
	c.canta.connect(func(que: String, _c: Color, _s: float) -> void: dijo.append(que))
	_a(7.0)
	j.intocable = true
	var con_el_sable := 0
	for fase in 3:
		if fase > 0:
			c.vida = c.vida_maxima * (Dueno.FASES[fase - 1] + 0.01)
			for k in 40:      # con su temple esquiva algunos
				if c.fase < fase:
					c.recibe(c.vida_maxima * 0.05, Vector3.FORWARD, 0.0)
			await _espera(2)
			_comprueba("fase %d, y dice: %s" % [c.fase, dijo[-1]], c.fase == fase and dijo[-1] in ["¡Sacad la pólvora!", "¡A mí, todos!"])
			if fase == 1:
				_comprueba("con un consejo: %s" % juego.barra_dueno._consejo, juego.barra_dueno._consejo != "")
		var antes := c.usadas.duplicate()
		await _corretea(28.0)
		for m: Marine in _demas().slice(0, 2):      # que tenga a quien llamar
			if m.en_pie():
				m.recibe(9999.0, Vector3.FORWARD, 0.0)
		await _corretea(16.0)
		var hechas := {}
		for id: String in c.usadas:
			hechas[id] = int(c.usadas[id]) - int(antes.get(id, 0))
		var suyas := int(hechas.get("sable", 0)) + int(hechas.get("carga", 0))
		con_el_sable += suyas
		_comprueba("en 44 s, fase %d: %s" % [fase, JSON.stringify(hechas)], suyas >= 1 and (fase == 0) == (int(hechas.get("barrenos", 0)) == 0))
	_comprueba("y no solo da ordenes: en las tres, pelea el mismo %d veces" % con_el_sable, con_el_sable >= 6)
	_comprueba("ha dado las cuatro ordenes %s" % JSON.stringify(c.cantados), c.cantados.size() == 4)
	j.intocable = false


func _cae() -> void:
	var pr := j.progreso
	pr.duenos.clear()
	pr._regala()
	await _otra_visita()
	_a(6.0)
	await _espera(120)
	var antes: int = pr.talentos.puntos() - pr.talentos.nivel
	var dicho := []
	var apunta := func(renglones: Array) -> void: dicho.append(renglones[0])
	pr.premia.connect(apunta)
	_cabo().recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(5)
	pr.premia.disconnect(apunta)
	_comprueba("al caer se van todos (%d en pie) y da su punto: %s" % [_demas().filter(func(b: Bot) -> bool: return b.en_pie()).size(), pr.duenos],
		_demas().all(func(b: Bot) -> bool: return not b.en_pie()) and pr.duenos == ([isla] as Array[String]) and pr.talentos.puntos() - pr.talentos.nivel == antes + 1)
	var corto := " ".join(str(Islas.ficha(isla)["dueno"]["quien"]).split(" ").slice(0, 2))
	_comprueba("y se dice por su nombre: %s" % [dicho], "¡Has tumbado %s!" % Progreso.a_quien(corto) in dicho)
	await _espera(50)
	_comprueba("dice: %s" % juego.barra_dueno._que, juego.barra_dueno._que == "¡Retirada...!")
	await _espera(420)
	_comprueba("los demas vuelven y el no", _demas().all(func(b: Bot) -> bool: return b.en_pie() and b.vuelve) and not _cabo().en_pie() and not _cabo()._modelo.visible)
	pr.talentos.pon_nivel(10)


func _sus_fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	juego._ayuda.visible = false
	await _otra_visita()
	var c := _cabo()
	for b: Bot in _demas():
		b.pelea = false
	_a(12.0)
	c.llama()
	await _espera(20)
	await _foto("1_llama")
	for cual: String in Cabo.ORDENES:
		c = await _con_orden(cual)
		if cual == "refuerzos":
			for m: Marine in _demas():
				m.se_aparta()
		if cual == "barrenos":
			c.fase = 1
			for m: Marine in _demas():
				m.se_aparta()
		_arma(["fusil", "fusil", "sable"] if cual == "apunten" else ["sable", "sable", "fusil"]) if cual in ["apunten", "carguen"] else null
		await _hasta(func() -> bool: return c.orden == cual and c._aviso < 0.35, 1200)
		await _foto("2_%s" % cual)
		await _hasta(func() -> bool: return c.orden == "", 200)
		await _espera(34)
		await _foto("3_%s_hecho" % cual)
		if cual == "barrenos":
			await _espera(26)
			await _foto("4_barrenos_casi")
			await _hasta(func() -> bool: return _suyos().size() < 4, 200)
			await _espera(5)
			await _foto("5_barrenos_revientan")
	j.intocable = false
