extends "res://pruebas/prueba_viaje.gd"
## Los vecinos (Vecino, Gente, Charlas): se vuelven a mirar, saludan una vez, cuentan lo que toca segun lo que ya se ha hecho, y no estorban a nada. Y todas las charlas
## escritas: que quepan, que sus condiciones se entiendan y que lo que piden exista. ISLA=<id>: ademas, los de esa isla, que esten donde se pueda llegar.

const DE_PEGA := {"piratas": 0, "paisanos": 0, "gente": [{"quien": "pescador", "donde": Vector3(0.0, 0.0, 4.0), "mira": 0.0}, {"quien": "posadera", "donde": Vector3(9.0, 0.0, 9.0), "mira": PI}]}

var isla := Islas.PRIMERA
var g: Gente


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	g = juego.gente
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_gente_%d.json" % OS.get_process_id()
	Partida.borra()
	juego._ayuda.visible = false
	OS.set_environment("VECINOS", "1")
	_las_charlas()
	if OS.get_environment("ISLA") != "":
		isla = OS.get_environment("ISLA")
		Islas.prueba[isla] = {"piratas": 0, "paisanos": 0}      # solo los que tienen nombre
	else:
		Islas.prueba[isla] = DE_PEGA
	v.donde = isla
	juego.pon_isla(isla)
	juego.empieza_carrera()
	var pr := j.progreso
	pr.guarda = true
	pr.talentos.pon_nivel(3)
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	j.intocable = true
	await _espera(6)
	if OS.get_environment("ISLA") != "":
		await _los_de_la_isla()
		Partida.borra()
		return
	_comprueba("estan los dos, y no son de los que se pelean", g.vecinos.size() == 2 and g.vecinos.all(func(q: Vecino) -> bool: return not q.is_in_group(Luchador.GRUPO)))
	var p := g.vecinos[0]
	_ante(p, 20.0)
	g._saludados.clear()      # al empezar estaba a su lado
	await _espera(40)
	_comprueba("de lejos no dice nada y lleva la llamada encima", g.con == null and not g._boton.visible and (g._llamadas[p] as Node3D).visible)
	_ante(p, 8.0, 2.2)
	await _espera(10)
	_comprueba("al pasar cerca saluda: %s" % [g._lineas], g.con == p and g._cual == -1 and g._globo.visible and not g._boton.visible)
	await _foto("1_saluda")
	await _espera(190)
	_comprueba("y se calla solo", g.con == null and not g._globo.visible)
	_ante(p, 2.3, 2.2)
	await _espera(70)
	var hacia := Vector3(sin(p.rotation.y), 0.0, cos(p.rotation.y)).dot((j.global_position - p.global_position).normalized())
	_comprueba("no saluda dos veces, se vuelve a mirar (%.2f) y sale el boton: %s" % [hacia, g._boton.dice], g.con == null and hacia > 0.95 and g._boton.visible and g._boton.dice == "Hablar")
	await _foto("2_boton")
	# la charla
	await _pulsa()
	var fr := Charlas.frases("pescador", Charlas.toca("pescador", pr))
	_comprueba("habla: %d frases" % fr.size(), g.con == p and g._cual == 0 and g._globo.visible and g._sale < g._letras())
	await _espera(20)
	await _foto("3_empieza")
	await _pulsa()
	_comprueba("con prisa sale entera de golpe, sin pasar a la siguiente", g._cual == 0 and g._sale == g._letras())
	await _foto("4_entera")
	await _pulsa()
	_comprueba("y luego la siguiente (%s)" % g._boton.dice, g._cual == 1 and g._boton.dice == ("Sigue" if fr.size() > 2 else "Adiós"))
	await _espera(100)
	await _foto("5_siguiente")
	_comprueba("ya no tiene nada nuevo que contar", pr.oidas.get("pescador", 0) == Charlas.numero("pescador", Charlas.toca("pescador", pr)))
	await _pulsa()
	await _espera(40)
	_comprueba("se despide, sin llamada encima", g.con == null and not g._globo.visible and not (g._llamadas[p] as Node3D).visible and g._boton.dice == "Hablar")
	# lo que cuenta cambia con lo que se ha hecho
	pr.talentos.pon_nivel(9)
	await _espera(40)
	_comprueba("con otro nivel tiene algo nuevo", (g._llamadas[p] as Node3D).visible)
	var dichas := [Charlas.toca("pescador", pr)]
	for id: String in ["luna_nacar", "quilla_vieja", "fuerte_cerrojo"]:
		pr.llaves.append(id)
		dichas.append(Charlas.toca("pescador", pr))
	_comprueba("y con cada llave, otra cosa %s" % [dichas], dichas == [3, 2, 1, 0])
	pr.llaves.clear()
	# irse a media charla
	await _pulsa()
	_comprueba("empieza", g._cual == 0)
	_ante(p, 7.0)
	await _espera(3)
	_comprueba("si se va, se acaba", g.con == null and not g._globo.visible and not p.hablando)
	# con enemigos cerca
	_con_marines()
	juego.puebla(true)
	await _espera(4)
	var m: Bot = juego.bots[0]
	m.vuelve = false
	for b: Bot in juego.bots:
		b.pelea = b == m
	m.global_position = juego.escenario.sitio_libre(p.global_position + Vector3(4.0, 0.0, 3.0), 0.5)
	_ante(p, 2.0)
	j.intocable = false
	await _hasta(func() -> bool: return m.presa == j, 200)
	await _espera(40)
	_comprueba("con un enemigo encima se agacha", p.asustado and p._repro.current_animation == "agacha")
	_ante(p, 2.0)
	await _espera(2)
	await _pulsa()
	await _espera(150)
	_comprueba("mientras habla nadie va a por el", g._cual >= 0 and j.de_charla and m.presa == null)
	j.repertorio.modo = Repertorio.Modo.FISICO
	j.repertorio.lanza(j.repertorio.fisico[0], j)
	await _espera(3)
	_comprueba("si pega, se acaba la charla y la tregua", g.con == null and not j.de_charla)
	j.intocable = true
	OS.set_environment("PIDE", "")
	await juego.despeja()
	await _espera(40)
	_comprueba("y sin enemigos se levanta", not p.asustado and p._repro.current_animation != "agacha")
	# no se atraviesa
	_ante(p, 0.2)
	await _espera(3)
	_comprueba("no se le atraviesa (a %.2f m)" % g.lejos(p), g.lejos(p) > Gente.ESTORBA - 0.05)
	# otro boton en el mismo sitio va antes
	var otro := BotonSitio.new()
	otro.icono = func(_l: CanvasItem, _c: Vector2) -> void: pass
	g.add_child(otro)
	otro.toca = true
	_ante(p, 2.0)
	await _espera(3)
	_comprueba("si hay otro boton en ese hueco, el suyo no sale", not g._boton.visible)
	otro.free()
	await _espera(3)
	_comprueba("y cuando se va, si", g._boton.visible)
	# la partida
	pr._sucio = true
	pr.escribe()
	var d: Dictionary = Partida.lee()
	pr.oidas.clear()
	pr.de_datos(d)
	_comprueba("la partida recuerda lo oido: %s" % pr.oidas, pr.oidas.has("pescador"))
	pr.de_datos({"nivel": 4, "oidas": {"pescador": 2.0, "nadie": 3, "posadera": "x", "farera": null}})
	_comprueba("y no se traga lo que esta mal escrito: %s" % pr.oidas, pr.oidas == {"pescador": 2})
	pr.de_datos({"nivel": 4, "oidas": [1, 2]})
	_comprueba("ni otra cosa", pr.oidas.is_empty())
	# embarcar a media charla
	_ante(p, 2.0)
	await _espera(3)
	await _pulsa()
	await _al_muelle()
	v.embarca()
	await _hasta(func() -> bool: return v.mar != null and not v.ocupado)
	_comprueba("en el mar no queda nadie hablando", g.con == null and not g._globo.visible and not g._boton.visible)
	v.mar.llega.emit(isla)
	await _hasta(func() -> bool: return v.mar == null and not v.ocupado)
	await _espera(10)
	_comprueba("y al volver estan otra vez los dos", g.vecinos.size() == 2 and g.vecinos.all(func(q: Vecino) -> bool: return is_instance_valid(q)))
	Partida.borra()


func _pulsa() -> void:
	_toca(0, g._boton.centro(), true)
	await _espera(3)
	_toca(0, g._boton.centro(), false)
	await _espera(3)


## Delante de el, a esos metros, mirandolo
func _ante(q: Vecino, metros: float, angulo := 0.0) -> void:
	var a := q.mira + angulo
	j.global_position = q.global_position + Vector3(sin(a), 0.0, cos(a)) * metros
	if metros > 1.0:
		j.global_position = juego.escenario.sitio_libre(j.global_position, 0.45)
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	j.camara.guinada = atan2(j.global_position.x - q.global_position.x, j.global_position.z - q.global_position.z) + 0.35
	j.camara.coloca()


# ---------------------------------------------------------------- todas las charlas

func _las_charlas() -> void:
	var mal := []
	var cuantas := 0
	var pr := Progreso.new(j)
	for quien: String in Charlas.QUIENES:
		var d: Dictionary = Charlas.QUIENES[quien]
		if not Uniforme.ROPA.has(d["ropa"]):
			mal.append("%s no tiene ropa «%s»" % [quien, d["ropa"]])
		if d["charlas"][-1].has("si"):
			mal.append("%s: lo ultimo no puede llevar condicion" % quien)
		for c: Dictionary in d["charlas"]:
			for parte: String in c.get("si", "").split(" y ", false):
				var x := parte.trim_prefix("no ").split(":")
				if x.size() != 2 or not x[0] in ["llave", "dueno", "faro", "cofre", "nivel", "pasa"] or x[0] != "nivel" and not CartaDatos.ISLAS.has(x[1]) or x[0] == "nivel" and int(x[1]) <= 0:
					mal.append("%s: no se entiende «%s»" % [quien, parte])
				elif x[0] == "llave" and not x[1] in Llave.SIN_PASO and not CartaDatos.PASOS.any(func(p: Dictionary) -> bool: return x[1] in p["llaves"]):
					mal.append("%s: en %s no se consigue nada para cruzar" % [quien, x[1]])
			Charlas.viene_a_cuento(c.get("si", ""), pr)
			for f: String in c["dice"]:
				cuantas += 1
				g._cual = 0
				g.size = Vector2(780.0, 1688.0)
				g._parte(f)
				if f.length() > Charlas.LARGO or g._lineas.size() > 4 or g._talla.x > 740.0:
					mal.append("%s: larga (%d letras, %d renglones): %s" % [quien, f.length(), g._lineas.size(), f])
	g._cual = -1
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_comprueba("%d vecinos y %d frases, todas caben y se entienden %s" % [Charlas.QUIENES.size(), cuantas, mal], mal.is_empty())
	var nuevo := Progreso.new(j)
	_comprueba("a quien empieza le cuentan lo ultimo de cada uno", Charlas.QUIENES.keys().all(func(q: String) -> bool: return Charlas.toca(q, nuevo) == Charlas.QUIENES[q]["charlas"].size() - 1))


## Los de una isla de verdad: con sitio alrededor, y que se llegue andando desde el muelle
func _los_de_la_isla() -> void:
	_comprueba("hay %d vecinos" % g.vecinos.size(), not g.vecinos.is_empty())
	for q in g.vecinos:
		var muelle: Vector3 = Islas.ficha(isla)["muelle"]
		_ante(q, 2.0)
		await _espera(50)
		_comprueba("%s: hay sitio delante (a %.1f m) y sale el boton" % [q.quien, g.lejos(q)], g.lejos(q) < Gente.CERCA and g._boton.visible)
		_comprueba("%s: no tapa el muelle (a %.1f m)" % [q.quien, q.global_position.distance_to(muelle)], q.global_position.distance_to(muelle) > Viaje.CERCA + 1.0)
		_comprueba("%s: esta en el suelo y no dentro de nada" % q.quien, juego.escenario.libre(q.global_position, 0.25))
		await _pulsa()
		await _espera(90)
		await _foto("isla_" + q.quien)
		g.calla()
