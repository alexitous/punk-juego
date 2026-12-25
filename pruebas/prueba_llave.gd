extends "res://pruebas/prueba_viaje.gd"
## Lo que se consigue en una isla para cruzar a otro mar (Llave), y los pasos en la carta de navegar: mientras lo guarda alguien no se puede coger, se coge una vez, la
## partida lo recuerda, la carta se abre por el paso y dice lo que falta; y en el mar, delante del paso, tambien. ISLA=luna_nacar, quilla_vieja o yunque, en la de verdad y con
## lo suyo; sin ella, en la plaza de Albada, con una carta de mentira, y las otras cinco en su muelle.

const DE_PEGA := {"dueno": {"es": "cabo", "quien": "El cabo de la excavación", "nivel": 11}, "pista": Vector3(0.0, 0.0, 4.0), "carta": Vector3(0.0, 0.0, -8.0), "marines": 1, "nivel": Vector2i(9, 11)}

## lo que piden para bajar por El Tragadero: la isla, quien lo guarda en ella y como se llama lo que hace su vivo.gd
const PARA_BAJAR := {
	"cobre": ["luna_cobre", {"es": "minero", "quien": "El capitán de la mina", "fruta": "geoda", "nivel": 43}, "saca"],
	"forro": ["yunque", {"es": "herrera", "quien": "La herrera", "fruta": "forja", "nivel": 36}, ""],
	"aldaba": ["fuerte_aldaba", {"es": "alcaide", "quien": "El capitán de la Aldaba", "fruta": "gambito", "nivel": 44}, "llama"],
}

var isla := Islas.PRIMERA
var l: Llave
var dicho := []


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	l = juego.llave
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	if OS.get_environment("ISLA") != "":
		isla = OS.get_environment("ISLA")
	else:
		Islas.prueba[isla] = DE_PEGA
	Partida.archivo = "user://prueba_llave_%d.json" % OS.get_process_id()
	Partida.borra()
	juego._ayuda.visible = false
	v.donde = isla
	juego.pon_isla(isla)
	juego.empieza_carrera()
	var pr := j.progreso
	pr.guarda = true
	pr.talentos.pon_nivel(10)
	pr.premia.connect(func(que: Array) -> void: dicho.append(que))
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	juego.puebla(true)
	await _espera(6)
	if OS.get_environment("ISLA") == "":
		await _las_que_se_ven()
		await _para_bajar()
	var paso := "bisagra" if isla == Islas.PRIMERA else Llave.paso_de(isla)
	var que := l._es
	var tenia: Array[String] = []      # lo que haya que traer de otra isla
	var donde: Vector3 = Islas.ficha(isla)[que]
	j.intocable = true
	_pon_en(donde)
	await _espera(6)
	_comprueba("mientras la guardan no hay boton", l.guardada() and not l._boton.visible)
	l.consigue()
	_comprueba("ni se consigue por la fuerza", pr.llaves.is_empty())
	juego.duelo.dueno.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(6)
	for al: float in [6.0, -6.0]:      # hacia donde haya suelo
		_pon_en(donde + Vector3(0.0, 0.0, al))
		if j.global_position.distance_to(donde) > Llave.CERCA + 1.0:
			break
	await _espera(4)
	_comprueba("de lejos tampoco", not l.guardada() and not l._boton.visible)
	_pon_en(donde)
	await _espera(4)
	_comprueba("con el guardian en el suelo sale el boton: %s" % l._boton.dice, l._boton.visible and l._boton.dice == Llave.QUE[que]["boton"])
	await _foto("1_boton")
	if Llave.QUE[que].has("pide"):
		l.consigue()
		await _espera(4)
		_comprueba("sin haber traído lo de %s no pasa nada: %s" % [Llave.QUE[que]["pide"], Llave.QUE[que]["falta"]], pr.llaves.is_empty() and not v.ocupado and juego.talentos_boton._aviso.visible)
		await _foto("1_falta")
		tenia.append(Llave.QUE[que]["pide"])
		pr.llaves.assign(tenia)
	dicho.clear()
	var antes := pr.total
	_toca(0, l._boton.centro(), true)
	await _espera(3)
	_toca(0, l._boton.centro(), false)
	await _espera(4)
	if Islas.ficha(isla).has(que + "_mira"):      # antes se ve como se hace
		_comprueba("se mira lo que pasa, sin mandos", v.ocupado and get_viewport().get_camera_3d() == l._plano.ojo and pr.llaves == tenia)
		var fuera := []
		for k in 6:
			await _espera(46)
			await _foto("1_%s_%d" % [que, k])
			for n in juego.get_children():
				if n is PoneQuilla or n is PoneForro:      # la proa y la popa, a la altura de la borda
					for z: float in [-3.9, 3.9]:
						if not l._plano.ojo.is_position_in_frustum((n._barco as Node3D).global_transform * Vector3(0.0, 0.7, z)):
							fuera.append("%d: %.1f" % [k, z])
		_comprueba("y se ve entero, tambien en vertical %s" % [fuera], fuera.is_empty())
		await _hasta(func() -> bool: return not v.ocupado, 300)
		await _espera(3)
	_comprueba("se consigue y se dice: %s, +%.0f" % [dicho, pr.total - antes], pr.llaves == tenia + ([isla] as Array[String]) and dicho.size() == 1 and pr.total > antes)
	await _espera(40)
	await _foto("2_dicho")
	var abre := await _hasta(func() -> bool: return v.carta != null and v.carta.abierta, 300)
	_comprueba("y luego se abre la carta por el paso", abre and (v.carta._elegida == paso or isla == Islas.PRIMERA))
	if isla == Islas.PRIMERA and v.carta != null:      # Albada no abre ningun paso: se mira como quedaria con lo de Luna Nacar
		v.carta.llaves.assign(["luna_nacar"])
		v.carta.ensena(paso)
	await _espera(12)
	await _foto("3_carta")
	var c := v.carta
	_comprueba("con lo que falta (%d cosas)" % c.faltan(paso), c.faltan(paso) == 2 - tenia.size())
	_comprueba("la ficha no lo tapa", not c.caja_ficha().has_point(c.sitio(paso)) and Rect2(Vector2.ZERO, c.size).has_point(c.sitio(paso)))
	_comprueba("a un paso no se le pone rumbo", c.pega(paso) != "" and c._que_hay(c.caja_rumbo().get_center()) != Carta.RUMBO)
	c._escoge("")
	await _espera(4)
	for p: Dictionary in CartaDatos.PASOS:
		c._zoom = 1.4
		c._centro = Vector2(p["punto"][0], p["punto"][1]) * CartaDibujo.ESCALA
		c._recoloca()
		await _espera(2)
		_comprueba("%s se elige con el dedo" % p["nombre"], c._isla_en(c.sitio(p["id"])) == p["id"])
		c._escoge(p["id"])
		await _espera(4)
		await _foto("4_" + p["id"])
		c._escoge("")
	c.llaves.assign(Carta.paso(paso)["llaves"])
	_comprueba("con las tres se puede cruzar", c.faltan(paso) == 0)
	c.ensena(paso)
	await _espera(6)
	await _foto("5_se_puede")
	c.cierra()
	await _espera(6)
	# la partida
	pr._sucio = true
	pr.escribe()
	var d: Dictionary = Partida.lee()
	pr.llaves.clear()
	pr.de_datos(d)
	_comprueba("la partida lo recuerda: %s" % [pr.llaves], pr.llaves == tenia + ([isla] as Array[String]))
	pr.de_datos({"nivel": 4, "llaves": [isla, isla, 7, "atlantida", null]})
	_comprueba("y no se traga una lista mal escrita: %s" % [pr.llaves], pr.llaves == ([isla] as Array[String]))
	_comprueba("la carta se puede volver a leer, y lo demas no se repite; sin otro premio", l._boton.visible == Llave.QUE[que].get("otra", false) and not pr.consigue(isla, "", ""))
	# en el mar, delante del paso
	pr.llaves.assign([Carta.paso(paso)["llaves"][0]])
	v.donde = isla
	await _al_muelle()
	v.embarca()
	await _hasta(func() -> bool: return v.mar != null and not v.ocupado)
	await _espera(6)
	if v.mar.carta.abierta:
		v.mar.carta.cierra()
	var q := Carta.paso(paso)
	var ahi := Vector2(q["punto"][0], q["punto"][1])
	v.mar.sitio = v.mar.islas.aparta(ahi + Vector2(-300.0, 0.0)) - v.mar.origen
	await _espera(30)
	_comprueba("en el mar, delante del paso, se dice (%s, faltan %d)" % [v.mar.mandos.paso, v.mar.mandos._faltan], v.mar.mandos.paso == paso and v.mar.mandos._faltan == 2 and v.mar.mandos._aviso.visible)
	await _foto("6_en_el_mar")
	v.mar.sitio = v.mar.islas.aparta(IslasMar.sitio(isla) + Vector2(-400.0, 0.0)) - v.mar.origen
	await _espera(10)
	_comprueba("y lejos de el, no", v.mar.mandos.paso == "" and not v.mar.mandos._aviso.visible)
	v.mar.llega.emit(isla)
	await _hasta(func() -> bool: return v.mar == null and not v.ocupado)
	Partida.borra()


## La quilla, la cadena, el cabrestante y el remo: con un plano de lo que pasa, y sin nadie que los guarde. En el muelle de Albada
func _las_que_se_ven() -> void:
	var pr := j.progreso
	var duelo: Duelo = juego.duelo
	juego.duelo = null
	j.intocable = true
	var muelle: Vector3 = Islas.ficha(isla)["muelle"]
	var al_mar := Islas.al_mar(isla)
	var tierra := muelle - al_mar * 6.0
	var vivo := Mirilla.new()
	vivo.name = "Vivo"
	juego.add_child(vivo)
	for que: String in ["quilla", "cadena", "marcha", "remo"]:
		var suyo: Array = {"cadena": [false, true], "marcha": [["marcha", false], ["marcha", true]], "remo": [["clava", false], ["clava", true]]}.get(que, [])      # lo que se le dice a la isla
		Islas.prueba[isla] = {que: tierra, que + "_mira": muelle + al_mar.rotated(Vector3.UP, 1.1) * 7.0}
		l.pon_isla(isla)
		pr.llaves.clear()
		vivo.dicho.clear()
		_pon_en(tierra)
		await _espera(6)
		_comprueba("%s: sale el boton «%s»" % [que, l._boton.dice], l._boton.visible)
		await _foto("0_%s_boton" % que)
		dicho.clear()
		_toca(0, l._boton.centro(), true)
		await _espera(3)
		_toca(0, l._boton.centro(), false)
		await _espera(4)
		_comprueba("%s: se mira lo que pasa, sin mandos" % que, v.ocupado and get_viewport().get_camera_3d() == l._plano.ojo and not juego.botonera.visible and pr.llaves.is_empty())
		for k in 5:
			await _espera(50)
			await _foto("0_%s_%d" % [que, k])
		var bien := await _hasta(func() -> bool: return not v.ocupado, 300)
		await _espera(3)
		_comprueba("%s: vuelve todo y es suya: %s" % [que, dicho], bien and get_viewport().get_camera_3d() == juego.camara.lente and juego.botonera.visible and pr.llaves.size() == 1 and dicho.size() == 1 and not l._boton.visible)
		_comprueba("%s: a lo que se mueve en la isla se le ha dicho %s" % [que, vivo.dicho], vivo.dicho == suyo)
		var abre := await _hasta(func() -> bool: return v.carta != null and v.carta.abierta, 300)
		_comprueba("%s: y luego la carta %s" % [que, "se abre" if abre else "no se abre"], abre != Llave.QUE[que].get("sin_carta", false))
		if abre:
			v.carta.cierra()
		await _espera(6)
		vivo.dicho.clear()
		l.pon_isla(isla)      # otra visita
		await _espera(4)
		_comprueba("%s: al volver ya esta hecho y no hay boton" % que, not l._boton.visible and vivo.dicho == suyo.slice(1))
		l.consigue()
		_comprueba("%s: ni se repite" % que, not v.ocupado and pr.llaves.size() == 1)
	_comprueba("no queda nada por ahi", juego.get_children().all(func(n: Node) -> bool: return not n is Plano and not n is PoneQuilla))
	vivo.free()
	pr.llaves.clear()
	juego.duelo = duelo
	Islas.prueba[isla] = DE_PEGA
	l.pon_isla(isla)
	await _espera(4)


## El cobre, el forro y la aldaba, en el muelle de Albada y cada una con su guardian: con el en pie no se coge; el forro, sin el cobre, dice lo que falta y no hace nada mas; se mira lo que
## pasa, la isla se entera y no se repite. Y al acabar, lo que dicen de El Tragadero la carta, el camino y el mar con unas llaves si y otras no
func _para_bajar() -> void:
	var pr := j.progreso
	var duelo: Duelo = juego.duelo
	var muelle: Vector3 = Islas.ficha(isla)["muelle"]
	var al_mar := Islas.al_mar(isla)
	var tierra := muelle - al_mar * 6.0
	var vivo := Mirilla.new()
	vivo.name = "Vivo"
	juego.add_child(vivo)
	for que: String in PARA_BAJAR:
		var suya: Array = PARA_BAJAR[que]
		var alto := {"cobre": 4.5, "forro": 0.0, "aldaba": 5.0}[que] as float
		Islas.prueba[isla] = {que: tierra, que + "_mira": muelle + al_mar.rotated(Vector3.UP, 1.1) * 7.0 + Vector3.UP * alto, "dueno": suya[1], "pista": tierra - al_mar * 16.0, "marines": 0}
		pr.llaves.clear()
		pr.duenos.clear()
		vivo.dicho.clear()
		j.intocable = true
		juego.duelo = Duelo.pon(juego, isla)
		juego.duelo.prepara()
		l.pon_isla(isla)
		_pon_en(tierra)
		await _espera(6)
		l.consigue()
		_comprueba("%s: con %s en pie ni sale el botón ni se coge por la fuerza" % [que, suya[1]["es"]], l.guardada() and not l._boton.visible and pr.llaves.is_empty() and not v.ocupado)
		juego.duelo.dueno.recibe(9999999.0, Vector3.FORWARD, 0.0)
		await _espera(4)
		_pon_en(tierra)
		await _espera(6)
		_comprueba("%s: tumbado, sale «%s»" % [que, l._boton.dice], l._boton.visible and l._boton.dice == Llave.QUE[que]["boton"])
		await _foto("7_%s_boton" % que)
		if que == "forro":
			dicho.clear()
			juego.talentos_boton.calla()      # lo de haberla tumbado
			await _toca_el_boton()
			await _toca_el_boton()
			_comprueba("forro: sin el cobre no pasa nada", not v.ocupado and pr.llaves.is_empty() and dicho.is_empty() and l._boton.visible and vivo.dicho.is_empty())
			_comprueba("forro: y dice por qué: %s" % [juego.talentos_boton._dice], juego.talentos_boton._aviso.visible and juego.talentos_boton._dice == ["Falta el cobre", "Se corta en la mina de", "Luna Cobre"] and juego.talentos_boton._cola.is_empty())
			await _espera(20)
			await _foto("7_forro_falta")
			pr.llaves.append("luna_cobre")
			await _espera(200)
		var tenia := pr.llaves.duplicate()
		dicho.clear()
		await _toca_el_boton()
		_comprueba("%s: se mira lo que pasa, sin mandos" % que, v.ocupado and l._plano != null and get_viewport().get_camera_3d() == l._plano.ojo and pr.llaves == tenia)
		_comprueba("%s: se avisa a la isla %s" % [que, vivo.dicho], vivo.dicho == ([[suya[2], false], [suya[2], true]] if suya[2] != "" else []))
		var fuera := []
		for k in 8:
			await _espera(44)
			if not v.ocupado:
				break
			await _foto("7_%s_%d" % [que, k])
			for n in juego.get_children():
				if n is PoneForro:
					for z: float in [-3.9, 3.9]:
						if not l._plano.ojo.is_position_in_frustum((n as PoneForro)._barco.global_transform * Vector3(0.0, 0.7, z)):
							fuera.append("%d: %.1f" % [k, z])
			var mira: Vector3 = Islas.ficha(isla)[que + "_mira"]
			var de_lado: Vector3 = l._plano.ojo.global_basis.x * (Llave.ANCHO[que] * 0.5 - 0.1) if l._plano != null else Vector3.ZERO
			for s: float in [-1.0, 1.0]:
				if l._plano != null and not l._plano.ojo.is_position_in_frustum(mira + de_lado * s):
					fuera.append("%d: ancho" % k)
		_comprueba("%s: y cabe entero %s" % [que, fuera], fuera.is_empty())
		await _hasta(func() -> bool: return not v.ocupado, 400)
		await _espera(3)
		_comprueba("%s: es suya: %s" % [que, dicho], pr.llaves == tenia + ([isla] as Array[String]) and dicho.size() == 1 and dicho[0][0] == Llave.QUE[que]["titulo"] and not l._boton.visible)
		await _espera(30)
		await _foto("7_%s_dicho" % que)
		await _hasta(func() -> bool: return v.carta != null and v.carta.abierta, 300)
		v.carta.cierra()
		await _espera(6)
		vivo.dicho.clear()
		l.pon_isla(isla)
		await _espera(4)
		l.consigue()
		_comprueba("%s: al volver ya está hecho" % que, not l._boton.visible and not v.ocupado and vivo.dicho == ([[suya[2], true]] if suya[2] != "" else []))
		if is_instance_valid(juego.duelo.dueno):
			juego.bots.erase(juego.duelo.dueno)
			juego.duelo.dueno.queue_free()
		juego.duelo.queue_free()
		juego.duelo = null
		await _espera(4)
	_comprueba("y no queda nada por ahí", juego.get_children().all(func(n: Node) -> bool: return not n is Plano and not n is PoneForro))
	vivo.free()
	# el barco del muelle
	var amarrado: Node = get_tree().get_first_node_in_group(Barco.AMARRADOS)
	var lleva := func() -> Array: return ["quilla", "forro"].filter(func(q: String) -> bool: return (amarrado.find_child(q, true, false) as MeshInstance3D).visible)
	pr.llaves.assign(["quilla_vieja"])
	pr.premia.emit(["", "", ""])
	var con_quilla: Array = lleva.call()
	pr.llaves.assign(["quilla_vieja", "luna_cobre"])
	pr.consigue("yunque", "", "")
	_comprueba("el barco amarrado, con quilla %s y al forrarlo %s: un solo dibujo" % [con_quilla, lleva.call()], con_quilla == ["quilla"] and lleva.call() == ["forro"])
	pr.llaves.clear()
	pr.premia.emit(["", "", ""])
	# la carta, el camino y el mar, con unas si y otras no
	var c := Carta.new()
	c.para = false
	juego.entrada.get_parent().add_child(c)
	var mal := []
	for n in 8:
		var suyas: Array[String] = []
		for i in 3:
			if n & (1 << i):
				suyas.append(PARA_BAJAR[["cobre", "forro", "aldaba"][i]][0])
		c.llaves.assign(suyas)
		c.abre("candil", 40)
		c.ensena("tragadero")
		await _espera(2)
		if c.faltan("tragadero") != 3 - suyas.size() or c._cortadas > 0:
			mal.append([suyas, c.faltan("tragadero"), c._cortadas])
		if n in [0, 3, 7]:
			await _espera(4)
			await _foto("8_tragadero_%d" % n)
		c.cierra()
	c.queue_free()
	_comprueba("en la carta, de El Tragadero falta lo que falta, con las ocho mezclas %s" % [mal if mal else ""], mal.is_empty())
	var de_antes := [pr.cofres.duplicate(), pr.faros.duplicate(), pr.duenos.duplicate(), pr.pisadas.duplicate()]
	for e: Dictionary in pr.encargos.papeles:
		e["cogido"] = false
	pr.llaves.assign(["luna_nacar", "quilla_vieja", "fuerte_cerrojo", "luna_cobre", "yunque"])
	pr.pisadas.append("candil")
	for id: String in ["migas", "cascabel", "cuartilla", "faro_tuerto"]:
		pr.duenos.append(id)
		pr.cofres.append(id)
		pr.faros.append(id)
	_comprueba("y en el camino, después de Candil: %s" % [Rumbo.siguiente(pr)], Rumbo.siguiente(pr).get("isla", "") == "ovillo")
	pr.cofres.assign(de_antes[0])
	pr.faros.assign(de_antes[1])
	pr.duenos.clear()
	pr.pisadas.assign(de_antes[3])
	pr.llaves.clear()
	pr.talentos.pon_nivel(10)
	juego.duelo = duelo
	Islas.prueba[isla] = DE_PEGA
	l.pon_isla(isla)
	await _espera(4)


func _toca_el_boton() -> void:
	_toca(0, l._boton.centro(), true)
	await _espera(3)
	_toca(0, l._boton.centro(), false)
	await _espera(4)


class Mirilla extends Node:
	var dicho := []
	func baja(si: bool) -> void:
		dicho.append(si)
	func saca(si: bool) -> void:
		dicho.append(["saca", si])
	func llama(si: bool) -> void:
		dicho.append(["llama", si])
	func marcha(si: bool) -> void:
		dicho.append(["marcha", si])
	func clava(si: bool) -> void:
		dicho.append(["clava", si])


func _pon_en(p: Vector3) -> void:
	j.global_position = juego.escenario.sitio_libre(p, 0.45)
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	juego.camara.coloca()
