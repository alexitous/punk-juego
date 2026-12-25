extends "res://pruebas/base_prueba.gd"
## A que ritmo se sube de nivel jugando: el boton Auto pulsado en una isla con los enemigos que le tocan, cogiendo los encargos del tablon que se pueden cumplir
## alli y gastando los puntos segun llegan. Casi no comprueba nada: mide. Quien juega se para, mira y se pierde: que cuente con la mitad mas de tiempo.
## No entran las cosas que se hacen una vez por isla (llegar, el cofre, el dueno, el faro), que dan entre un nivel y dos.
## ISLA=cascabel NIVEL=6 MINUTOS=6 FRUTA=panal ENCARGOS=0 (sin coger ninguno). Todas de una vez: pruebas/ritmo.sh <carpeta>

const DE_UNA_VEZ := ["llega", "cofre", "dueno", "faro"]
const AL_TABLON := 150.0      ## segundos entre dos visitas al tablon, si aun le queda algo por hacer

var j: Jugador


func _corre() -> void:
	_con_marines()
	var isla := OS.get_environment("ISLA") if OS.get_environment("ISLA") != "" else Islas.PRIMERA
	var nivel := int(OS.get_environment("NIVEL")) if OS.get_environment("NIVEL") != "" else 1
	var minutos := float(OS.get_environment("MINUTOS")) if OS.get_environment("MINUTOS") != "" else 6.0
	var con_encargos := OS.get_environment("ENCARGOS") != "0"
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_ritmo_%d.json" % OS.get_process_id()
	Partida.borra()
	OS.set_environment("PIDE", "dueno=0")
	juego.viaje.donde = isla
	juego.pon_isla(isla)
	juego.empieza_carrera()
	var pr := j.progreso
	var t := pr.talentos
	t.pon_nivel(nivel)
	_aprende(t)
	await _come(OS.get_environment("FRUTA") if OS.get_environment("FRUTA") != "" else "panal")
	juego.pon_auto()
	juego.derrota.pon(j)
	juego.listo = true
	juego._empezado = true
	j.global_position = juego.escenario.sitio_libre(juego.viaje.muelle(), j.radio + 0.1)
	j.reset_physics_interpolation()
	juego.puebla()
	pr.sube.connect(func(_n: int) -> void: _aprende(t))
	var de_encargos := [0, 0.0]
	pr.encargos.cumple.connect(func(e: Dictionary) -> void:
		de_encargos[0] += 1
		de_encargos[1] += float(e["parte"]))
	var caidos := {}      ## a cada enemigo, cuantas veces lo ha tumbado: si cae el, los quitan y vienen otros
	var tablon := -999.0
	var puesto := false
	var parado := 0.0
	var cuadros := int(minutos * 3600.0)
	for k in cuadros:
		await get_tree().process_frame
		if juego.viaje.ocupado or not j.en_pie():      # lo han tumbado: al despertar hay que volver a pulsar
			puesto = false
			continue
		if not puesto or not j.piloto.puesto:
			_toca(3, juego.auto_boton.centro(), false)
			await _espera(2)
			_toca(3, juego.auto_boton.centro(), true)
			puesto = true
		if k % 30 != 0:
			continue
		for b: Bot in juego.bots:
			caidos[b.get_instance_id()] = b.muertes
		parado += 0.5 if j.rapidez < 0.2 and j.repertorio.en_marcha() == null else 0.0
		if con_encargos and (pr.encargos.cogidos().is_empty() or k / 60.0 - tablon > AL_TABLON):
			tablon = k / 60.0
			for i in pr.encargos.papeles.size():
				var p: Dictionary = pr.encargos.papeles[i]
				if not p["cogido"] and p["isla"] in ["", isla] and not p["tipo"] in DE_UNA_VEZ:
					pr.encargos.coge(i)
	_toca(3, juego.auto_boton.centro(), false)
	var bajas: int = caidos.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	var sube := t.nivel - nivel + pr.xp / Experiencia.pide(t.nivel)
	print("RITMO ", JSON.stringify({"isla": isla, "nivel": nivel, "acaba": t.nivel, "minutos": minutos, "por_nivel": snappedf(minutos / maxf(0.01, sube), 0.1), "sube": snappedf(sube, 0.01),
		"encargos": de_encargos[0], "de_encargos": snappedf(de_encargos[1], 0.01), "bajas": snappedf(bajas / minutos, 0.1), "caidas": juego.derrota.veces, "poder": j.poderio(), "parado": snappedf(parado / (minutos * 60.0), 0.01),
		"xp_min": snappedf(pr.total / minutos, 0.1)}))
	_comprueba("%s con nivel %d: %.2f niveles en %.0f minutos, %.2f de ellos por %d encargos" % [isla, nivel, sube, minutos, de_encargos[1], de_encargos[0]], sube > 0.0)
	Partida.borra()


## Primero la fruta y luego Temple, segun le van dando puntos
func _aprende(t: Talentos) -> void:
	t.sigue_plan(RamaFruta.TALENTOS.keys())
	t.sigue_plan(RamaTemple.TALENTOS.keys())
	t.rehace()
