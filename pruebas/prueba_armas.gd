extends "res://pruebas/base_prueba.gd"
## El sable, el fusil y las habilidades nuevas en manos de quien juega: cada una sale de su boton, hiere y deja al personaje como estaba. Con capturas:
## pruebas/corre.sh armas <carpeta> 780x1688

const CASOS := [
	# postura, habilidad, metros, cuadros de las fotos, cuadros que dura, dano minimo a cada uno (0: no hiere)
	["espada", "sable", 1.3, [14, 40, 72], 130, 8.0],
	["espada", "carga", 4.5, [16, 34], 100, 8.0],
	["espada", "quite", 1.3, [10], 60, 0.0],
	["espada", "remolino", 1.5, [14, 34], 90, 8.0],
	["espada", "tajofinal", 5.0, [30, 50, 62], 110, 20.0],
	["fusil", "fusil", 7.0, [24, 60, 100], 150, 8.0],
	["fusil", "culatazo", 1.2, [18], 80, 4.0],
	["fusil", "perdigones", 1.6, [12, 18], 70, 10.0],
	["fusil", "petardo", 6.0, [22, 45, 68], 120, 8.0],
	["fusil", "plomo", 6.0, [40, 90], 190, 15.0],
	["fisico", "gancho", 1.4, [12, 20], 80, 8.0],
	["fisico", "plantar", 1.3, [20], 110, 0.0],
	["fisico", "pisoton", 1.8, [26, 32], 90, 8.0],
	["fisico", "quiebro", 1.6, [6, 14], 60, 0.0],
	["fisico", "mandato", 3.0, [10, 24, 32, 44], 100, 4.0],
]

var j: Jugador
var m: Marine
var _t: Talentos


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	var t := Talentos.new()
	t.nivel = 20
	t.libre = true
	for r: Script in Ramas.TODAS:
		for id: String in r.TECNICAS:
			t.aprende(id)
	for id in ["compas", "pulso"]:
		t.aprende(id)
	m = juego._marine("sable", Vector3(0, 0, -5))      # antes que el nivel: si no, puede tocarle ser un mando y pegar cinco veces mas
	j.pon_talentos(t)
	_t = t
	m.pelea = false
	m.vida_maxima = 2000.0
	await _espera(30)
	var solo := OS.get_environment("SOLO")
	for c: Array in CASOS:
		if solo == "" or c[1] in solo.split(","):
			await _caso(c)
	if solo == "":
		await _defensas()


func _caso(c: Array) -> void:
	if c[1] in ["plantar", "pisoton"] and not _t.tiene(c[1]):      # se cierran el uno al otro: no caben los dos en los botones
		_t.aprende(c[1])
	_pon(c[0])
	j.global_position = Vector3.ZERO
	j.rumbo = 0.6
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	juego.camara.guinada = 0.6 + PI - 0.9      # de lado, que se vea el arma
	m.vida = m.vida_maxima
	m.empuje = Vector3.ZERO
	m.global_position = Vector3(sin(0.6), 0.0, cos(0.6)) * c[2]
	m.rumbo = 0.6 + PI
	for q in j.repertorio.todas():
		q.recarga = 0.0
	j.reset_physics_interpolation()
	m.reset_physics_interpolation()
	await _espera(25)
	var i := 0
	while j.repertorio.actuales()[i].id != c[1]:
		i += 1
	var tec := j.repertorio.actuales()[i]
	var antes := m.vida
	juego.botonera._pulsa(i)
	var salio := tec.activa
	await _espera(2)
	juego.botonera._suelta(i)
	for k in range(2, c[4]):
		if c[1] == "sable" and k in [20, 46]:      # los otros dos tajos, a compas
			juego.botonera._pulsa(i)
			await _espera(1)
			juego.botonera._suelta(i)
		await _espera(1)
		if k in c[3]:
			await _foto("%s_%d" % [c[1], c[3].find(k)])
	var quita := antes - m.vida
	_comprueba("%s sale, quita %.0f y acaba" % [tec.nombre, quita], salio and quita >= c[5] and not tec.activa and (tec.recarga > 0.0 or c[1] in ["sable", "fusil"]))
	_comprueba("   y deja al personaje como estaba", is_nan(j.apunta) and absf(j.vuelta) < 0.01 and not j.arsenal.encarado and j.repertorio.en_marcha() == null)


func _pon(postura: String) -> void:
	for x in j.repertorio.modos():
		j.repertorio.cambia(x)
		if j.repertorio.postura() == postura:
			return


## El quite para el golpe y deja vendido a quien lo da; plantar cara aguanta casi todo
func _defensas() -> void:
	_t.aprende("plantar")
	m._limpia()      # el Mandato lo ha tumbado: vale 7 puntos
	m._caido_t = -1.0
	m.vida = m.vida_maxima
	for id: String in ["quite", "plantar"]:
		_pon("espada" if id == "quite" else "fisico")
		m.global_position = j.global_position + j.global_basis.z * 1.4
		await _espera(90)
		var tec := j.tecnica(id)
		tec.recarga = 0.0
		j.repertorio.lanza(tec, j)
		await _espera(4)
		var v := j.vida
		Autoria.pon(m, Autoria.ESPADAS, "sable")
		j.recibe(20.0, -j.global_basis.z, 2.0)
		Autoria.quita()
		_comprueba("%s: de un golpe de 20 le llegan %.1f" % [tec.nombre, v - j.vida], v - j.vida < 4.0 and (id != "quite" or m._aturdido > 0.0))
		await _espera(100)
		j.vida = j.vida_maxima
		v = j.vida
		j.recibe(20.0, -j.global_basis.z, 2.0)
		_comprueba("   y sin ella, %.1f" % (v - j.vida), v - j.vida > 15.0)
