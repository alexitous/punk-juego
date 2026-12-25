extends "res://pruebas/base_prueba.gd"
## No comprueba nada: escribe que pasa y cuando en cada habilidad (se lanza, sale, cae, da, acaba), para saber donde va cada sonido. FRUTA=<una>, o armas

const Tapias := preload("res://pruebas/prueba_tapias.gd")
const Rompen := preload("res://pruebas/prueba_rompen.gd")
var j: Jugador
var a: Enemigo


func _corre() -> void:
	j = juego.jugador
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	await _espera(4)
	a = _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, -4), false)
	await _espera(10)
	Sonido.apunta = true
	var solo := OS.get_environment("FRUTA")
	for id: String in ([] if solo == "armas" else _frutas()):
		await _come("panal" if id != "panal" else "geoda")
		await _come(id)
		j.repertorio.cambia(Repertorio.Modo.FRUTA)
		for i in j.repertorio.fruta.size():
			await _mide(j.repertorio.fruta, i, id)
	if solo in ["", "armas"]:
		var t := Talentos.new()
		t.nivel = 20
		t.libre = true
		for r: Script in Ramas.TODAS:
			for id: String in r.TECNICAS:
				t.aprende(id)
		j.pon_talentos(t)
		for m in j.repertorio.modos():
			if m != Repertorio.Modo.FRUTA:
				j.repertorio.cambia(m)
				for i in j.repertorio.actuales().size():
					await _mide(j.repertorio.actuales(), i, j.repertorio.postura())


func _mide(lista: Array, i: int, de: String) -> void:
	var t: Tecnica = lista[i]
	var como: Array = Tapias.VIEJAS.get(t.id, Rompen.ARMAS.get(t.id, [40, 3.0]))
	if Frutas.NUEVAS.has(de) and Frutas.NUEVAS[de][Frutas.CHOCAN].has(t.id):
		var q: Array = Frutas.NUEVAS[de][Frutas.CHOCAN][t.id]
		como = [q[1], q[2]]
	for k in 1500:
		if j.repertorio.en_marcha() == null:
			break
		await _espera(1)
	for q: Tecnica in j.repertorio.todas():
		q.recarga = 0.0
	j.global_position = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.vida = j.vida_maxima
	j.rumbo = PI
	juego.camara.guinada = 0.0
	a.global_position = Vector3(0, 0, -maxf(1.6, como[1]))
	a.empuje = Vector3.ZERO
	a.vida = a.vida_maxima
	a.preso = false
	a.intocable = false
	a.tempo = 0.0
	juego.seleccion.elige(a)
	await _espera(20)
	Sonido.apuntes.clear()
	var t0 := Sonido.uno._reloj
	juego.botonera._pulsa(i)
	var fin := -1.0
	for k in (720 if t.id == "totalidad" else 420):
		await _espera(1)
		a.vida = a.vida_maxima
		if k == int(como[0]):
			Sonido.apuntes.append([Sonido.uno._reloj, "#SUELTA", 0.0, 0.0, 0.0, -1])
			juego.botonera._suelta(i)
		if fin < 0.0 and not t.activa and k > int(como[0]):
			fin = Sonido.uno._reloj - t0
			Sonido.apuntes.append([Sonido.uno._reloj, "#ACABA", 0.0, 0.0, 0.0, -1])
	var dice := []
	var antes := ""
	var veces := 0
	for q: Array in Sonido.apuntes:
		if not str(q[1]).begins_with("#"):
			continue
		var x := "%s%s" % [str(q[1]).substr(1), " %.0f" % q[2] if q[2] > 0.0 else ""]
		if x == antes and veces >= 1:
			veces += 1
			continue
		if veces > 1:
			dice.append("(x%d)" % veces)
		antes = x
		veces = 1
		dice.append("%.2f %s" % [q[0] - t0, x])
	if veces > 1:
		dice.append("(x%d)" % veces)
	print("COSTE %s/%s dedo %.2f a %.1f m: %s" % [de, t.id, como[0] / 60.0, como[1], "; ".join(dice).left(420)])


