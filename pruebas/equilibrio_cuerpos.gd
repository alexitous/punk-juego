extends "res://pruebas/equilibrio.gd"
## Las estadisticas, peleando:
##  - cuerpos: dos personajes iguales en todo (nivel, talentos y fruta) menos en a que se han ido sus puntos: vida, fuerza, velocidad o a partes iguales.
##    Ninguno deberia ganar menos del 35 % ni mas del 65 %.
##  - uso: cuanto cuenta cada cosa en dos minutos contra tres rasos. Deberian salir parecidas (Progreso.PEGAR, ENCAJAR y CORRER).
##  - relevos: dos minutos contra los tres marines del pueblo, que vuelven a la altura de quien juega (Escalafon). A cualquier nivel deberia tumbar parecido y
##    caer poco.
## godot --headless --path . --fixed-fps 60 -s pruebas/equilibrio_cuerpos.gd -- --escenario equilibrio <carpeta> <duelos por pareja> <parte> <de cuantas> [cuerpos|uso|relevos]

const REPARTOS := {"igual": {}, "vida": {&"vida": 1.0}, "fuerza": {&"fuerza": 1.0}, "velocidad": {&"velocidad": 1.0}}
const A_NIVEL := [15, 40, 90]
const RELEVOS := [1, 4, 7, 12, 20, 32, 50, 75, 100]


## La carrera de siempre, que ademas no olvida lo que se ha usado al subir de nivel
class Cuenta:
	extends Progreso

	var todo := {}

	func _usa(cual: StringName, cuanto: float) -> void:
		todo[cual] = todo.get(cual, 0.0) + cuanto
		super(cual, cuanto)


func _corre(_carpeta: String, cuantos: int, parte: int, partes: int, solo: String) -> void:
	juego = load("res://escenas/principal.tscn").instantiate()
	root.add_child(juego)
	current_scene = juego
	RenderingServer.render_loop_enabled = false
	for k in 10:
		await process_frame
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	juego.jugador.global_position = Vector3(0, 0, 400)
	juego.jugador.oculto = true
	for n: Node in [juego.jugador, juego.botonera, juego.seleccion, juego.marcador, juego.minimapa, juego.camara]:
		n.process_mode = Node.PROCESS_MODE_DISABLED
	juego.set_process(false)
	for k in 2:
		var b := Duelista.new()
		b.bando = 10 + k
		b.primera = FRUTAS[k]
		b.position = Vector3(0, 0, -4 - 7 * k)
		b.pelea = false
		juego.add_child(b)
		juego.bots.append(b)
		_dos.append(b)
	for k in 10:
		await process_frame
	_base.assign(juego.get_children())
	var n := 0
	var cuenta := {}
	if solo in ["", "cuerpos"]:
		var ids := REPARTOS.keys()
		for k in cuantos:
			for nivel: int in A_NIVEL:
				for x in ids.size():
					for y in range(x + 1, ids.size()):
						n += 1
						if n % partes != parte:
							continue
						seed(hash([nivel, x, y, k]))
						var suyas := Ramas.TODAS.duplicate()
						suyas.shuffle()
						var ta := mezcla(nivel, suyas[0], suyas[1])
						var tb := ta.copia()
						ta.cuerpo.reparte(nivel, REPARTOS[ids[x]])
						tb.cuerpo.reparte(nivel, REPARTOS[ids[y]])
						var d := await _duelo(ta, tb, FRUTAS[(k + nivel) % FRUTAS.size()], k_impar(k))
						for par: Array in [[ids[x], ids[y], d["gana"]], [ids[y], ids[x], 1.0 - d["gana"]]]:
							for clave: Array in [[nivel, par[0], par[1]], [nivel, par[0], "todos"], ["todos", par[0], par[1]], ["todos", par[0], "todos"]]:
								var c: Array = cuenta.get_or_add(clave, [0.0, 0])
								c[0] += par[2]
								c[1] += 1
		for nivel: Variant in A_NIVEL + ["todos"]:
			for a: String in ids:
				var c: Array = cuenta.get([nivel, a, "todos"], [0.0, 1])
				print("CUERPO nivel %s: %-9s gana el %3.0f%% de %d   %s" % [nivel, a, 100.0 * c[0] / c[1], c[1], "  ".join(ids.map(func(b: String) -> String:
					var q: Array = cuenta.get([nivel, a, b], [0.0, 0])
					return "%s %s" % [b, "." if q[1] == 0 else "%.0f%%" % (100.0 * q[0] / q[1])]))])
	if solo in ["", "uso"]:
		for d: Array in [[1, "panal"], [1, "geoda"], [10, "tinta"], [10, "forja"], [30, "nimbo"], [60, "idolo"]]:
			await _usos(d[0], d[1])
	if solo in ["", "relevos"]:
		for nivel: int in RELEVOS:
			for k in maxi(1, cuantos):
				n += 1
				if n % partes == parte:
					await _relevos(nivel, k)
	quit()


func _relevos(nivel: int, k: int) -> void:
	seed(hash([nivel, k]))
	var b := _dos[0]
	var suyas := Ramas.TODAS.duplicate()
	suyas.shuffle()
	var t := mezcla(nivel, suyas[0], suyas[1])
	var fruta: String = FRUTAS[(k * 3 + nivel) % FRUTAS.size()]
	_prepara(b, t, fruta, Vector3.ZERO)
	_dos[1].global_position = Vector3(0, 0, 600)
	b.regenera = 14.0
	b.aguante = 0.6
	var pr := Cuenta.new(b)
	pr.talentos = t
	b.progreso = pr
	b.pelea = true
	var suyos: Array[Marine] = []
	for i in 3:
		var m: Marine = juego._marine("", Vector3(3.0 * (i - 1), 0, -8))
		m.humano = b
		m._estrena(m._sortea(""))
		suyos.append(m)
	var cae := 0
	var tumba := [0, 0]
	var antes := [0, 0, 0]
	var menos := 1.0
	for f in 60 * 120:
		await process_frame
		menos = minf(menos, b.vida / b.vida_maxima)
		for i in 3:
			if suyos[i].muertes != antes[i]:
				antes[i] = suyos[i].muertes
				tumba[int(suyos[i].mando)] += 1
		if not b.en_pie():
			cae += 1
			b.vida = b.vida_maxima
			b._caido_t = -1.0
			b._limpia()
	print("RELEVO nivel %3d (%s, %s y %s, poder %d): tumba %.1f rasos y %.1f mandos por minuto, cae %.1f; %.0f de experiencia por minuto, %.1f minutos por nivel" % [nivel, fruta, suyas[0].CORTO, suyas[1].CORTO,
		b.poderio(), tumba[0] / 2.0, tumba[1] / 2.0, cae / 2.0, pr.total / 2.0, Experiencia.pide(nivel) / maxf(1.0, pr.total / 2.0)])
	for m in suyos:
		juego.bots.erase(m)
		m.queue_free()
	b.progreso = null
	b.regenera = 0.0
	b.aguante = 1.0
	b.pelea = false
	await process_frame


func _usos(nivel: int, fruta: String) -> void:
	seed(nivel)
	var b := _dos[0]
	var t := mezcla(nivel, RamaFruta, RamaEspadas)
	_prepara(b, t, fruta, Vector3.ZERO)
	_dos[1].global_position = Vector3(0, 0, 600)
	b.regenera = 14.0
	b.aguante = 0.6
	var pr := Cuenta.new(b)
	pr.talentos = t
	b.progreso = pr
	b.pelea = true
	var suyos: Array[Marine] = []
	for i in 3:
		var m: Marine = juego._marine("", Vector3(3.0 * (i - 1), 0, -8))
		m.humano = b
		suyos.append(m)
	for k in 60 * 120:
		await process_frame
		if not b.en_pie():
			b.vida = b.vida_maxima
			b._caido_t = -1.0
			b._limpia()
	print("USO nivel %d con %s: %s | %.1f rasos por minuto" % [nivel, fruta, "  ".join(Estadisticas.CUALES.map(func(c: StringName) -> String: return "%s %.2f" % [c, pr.todo.get(c, 0.0)])),
		suyos.reduce(func(s: int, m: Marine) -> int: return s + m.muertes, 0) / 2.0])
	for m in suyos:
		juego.bots.erase(m)
		m.queue_free()
	b.progreso = null
	b.regenera = 0.0
	b.aguante = 1.0
	b.pelea = false
	await process_frame
