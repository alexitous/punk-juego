extends "res://pruebas/base_prueba.gd"
## Choque de ataques: el fuerte gana, sigue y hiere; el debil se anula; parecidos, los dos. Primero la regla con proyectiles y golpes;
## despues una tabla con todas las habilidades que chocan, cada una contra un ataque de poder maximo y contra uno de poder minimo.

## Un ataque de mentira del enemigo: no hiere, solo ocupa sitio en cada paso y cuenta si lo han anulado
class Falso:
	extends Node3D
	var ficha: Choque.Ataque
	var radio := 1.0
	var perdio := false

	func _init(de: Luchador, poder: int, donde: Vector3, radio_: float) -> void:
		ficha = Choque.suelto(de, "falso", poder, func(_p: Vector3, _x: Choque.Ataque) -> void: perdio = true)
		position = donde
		radio = radio_

	func _physics_process(_dt: float) -> void:
		ficha.disco(global_position, radio, 2.4)


## habilidad -> [fruta, pasos que se mantiene pulsado, a cuantos metros esta el enemigo, a cuantos el ataque de mentira y su radio]
const TABLA := {
	"ariete": ["panal", 30, 4.5, 2.6, 0.5], "tenaza": ["panal", 2, 4.0, 4.0, 0.6],
	"filo": ["forja", 2, 1.7, 1.2, 0.5], "rafaga": ["forja", 50, 5.0, 2.5, 0.6], "bombarda": ["forja", 30, 6.0, 6.0, 0.8],
	"torbellino": ["forja", 70, 1.5, 1.3, 0.5], "arpon": ["forja", 30, 6.0, 3.0, 0.6],
	"trazo": ["tinta", 2, 4.0, 2.2, 0.5], "marea": ["tinta", 2, 6.0, 3.0, 4.5], "buceo": ["tinta", 60, 1.2, 1.0, 0.6],
	"latigo": ["zarza", 2, 2.6, 1.6, 0.6], "vaina": ["zarza", 2, 5.0, 3.0, 4.0], "cepo": ["zarza", 2, 6.0, 3.0, 2.0], "fauces": ["zarza", 2, 5.0, 5.0, 0.7],
	"aguja": ["pendulo", 2, 5.0, 2.5, 0.6], "campanada": ["pendulo", 70, 2.4, 1.6, 0.5],
	"chispazo": ["nimbo", 2, 5.0, 2.5, 0.5], "vendaval": ["nimbo", 60, 3.0, 2.0, 0.5], "centella": ["nimbo", 2, 5.0, 2.8, 0.6],
	"nube": ["nimbo", 2, 4.0, 4.0, 0.6], "tormenta": ["nimbo", 60, 3.0, 3.0, 0.6],
	"punos": ["geoda", 2, 1.6, 1.2, 0.5], "grieta": ["geoda", 2, 5.0, 2.8, 0.7], "prisma": ["geoda", 60, 5.0, 2.5, 0.6], "menhir": ["geoda", 2, 5.0, 5.0, 0.6],
}

var j: Jugador
var a: Enemigo            ## el que recibe
var _choques: Array = []
var _base: Array[Node] = []   ## lo que hay siempre en la escena: lo demas es de un caso y no pasa al siguiente


func _corre() -> void:
	j = juego.jugador
	juego.choque.chocan.connect(func(p: Choque.Ataque, q: Choque.Ataque, gana: Choque.Ataque, _d: Vector3) -> void: _choques.append([p, q, gana]))
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
	a = juego.enemigos[0]
	juego.enemigos[1].global_position = Vector3(0, 0, 90)
	await _espera(20)
	_base.assign(juego.get_children())
	if OS.get_environment("FRUTA") != "":   # solo las de esa fruta
		await _tabla()
		return
	await _reglas()
	await _golpes()
	await _tabla()
	await _cruce()
	await _coste()
	await _fotos()


## Todo como al principio, con el enemigo a esa distancia por delante
func _limpio(lejos: float) -> void:
	for n in juego.get_children():
		if n not in _base:
			n.queue_free()
	j.global_position = Vector3.ZERO
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.vida = j.vida_maxima
	j.rumbo = PI
	j.rotation.y = PI
	juego.camara.guinada = 0.0
	a.vida = a.vida_maxima
	a.preso = false
	a.empuje = Vector3.ZERO
	a.global_position = Vector3(0, 0, -lejos)
	a.reset_physics_interpolation()
	j.reset_physics_interpolation()
	_choques.clear()
	await _espera(3)


func _bala(de: Luchador, donde: Vector3, va: Vector3, poder: int) -> Proyectil:
	var p := Proyectil.new()
	p.de = de
	p.position = donde
	p.velocidad = va
	juego.add_child(p)
	p.ficha = Choque.suelto(de, "bola", poder, p._anula)
	return p


func _reglas() -> void:
	# el fuerte gana, sigue y hiere; el debil no
	await _limpio(6.0)
	var fuerte := _bala(j, Vector3(0, 1.1, -0.8), Vector3(0, 0.6, -14), 7)
	var debil := _bala(a, Vector3(0, 1.1, -5.0), Vector3(0, 0.6, 14), 3)
	await _espera(12)
	_comprueba("7 contra 3: solo queda el 7", is_instance_valid(fuerte) and not is_instance_valid(debil) and _choques.size() == 1 and _choques[0][2] == fuerte.ficha)
	await _espera(40)
	_comprueba("y sigue hasta herir (enemigo %.0f, jugador %.0f)" % [a.vida, j.vida], a.vida < a.vida_maxima and j.vida == j.vida_maxima)
	# parecidos: los dos
	for par: Array in [[5, 5], [5, 6], [6, 5]]:
		await _limpio(6.0)
		var p := _bala(j, Vector3(0, 1.1, -0.8), Vector3(0, 0.6, -14), par[0])
		var q := _bala(a, Vector3(0, 1.1, -5.0), Vector3(0, 0.6, 14), par[1])
		await _espera(45)
		_comprueba("%d contra %d: se anulan los dos y nadie sale herido" % par, not is_instance_valid(p) and not is_instance_valid(q) and a.vida == a.vida_maxima and j.vida == j.vida_maxima and _choques.size() == 1 and _choques[0][2] == null)
	# con dos de diferencia ya gana el mayor
	await _limpio(6.0)
	var dos := _bala(a, Vector3(0, 1.1, -5.0), Vector3(0, 0.6, 14), 7)
	_bala(j, Vector3(0, 1.1, -0.8), Vector3(0, 0.6, -14), 5)
	await _espera(45)
	_comprueba("5 contra 7: gana el del enemigo y te da (%.0f)" % j.vida, j.vida < j.vida_maxima and a.vida == a.vida_maxima and not is_instance_valid(dos))
	# los del mismo bando no chocan
	await _limpio(6.0)
	var uno := _bala(j, Vector3(-1.5, 1.1, -3.0), Vector3(14, 0.6, 0), 9)
	var otro := _bala(j, Vector3(1.5, 1.1, -3.0), Vector3(-14, 0.6, 0), 2)
	await _espera(10)
	_comprueba("los del mismo bando se cruzan sin tocarse", is_instance_valid(uno) and is_instance_valid(otro) and _choques.is_empty())
	# de frente a 60 m/s cada uno saltan dos metros por paso entre los dos
	var fallan := 0
	for k in 12:
		await _limpio(20.0)
		var p := _bala(j, Vector3(0, 1.2, -1.0 - k * 0.13), Vector3(0, 0.3, -60), 5)
		var q := _bala(a, Vector3(0, 1.2, -15.0), Vector3(0, 0.3, 60), 5)
		await _espera(12)
		fallan += int(is_instance_valid(p) or is_instance_valid(q))
	_comprueba("a 60 m/s no se atraviesan nunca (%d de 12 se escapan)" % fallan, fallan == 0)
	# el domo lo para todo, sea cual sea el poder
	await _limpio(6.0)
	await _come("panal")
	var rep := j.repertorio
	var domo: Tecnica = rep.fruta.filter(func(t: Tecnica) -> bool: return t.id == "domo")[0]
	rep.lanza(domo, j)
	await _espera(40)
	_bala(a, Vector3(0, 1.1, -5.5), Vector3(0, 0.6, 14), 12)
	await _espera(40)
	_comprueba("un 12 no atraviesa el domo (%.0f)" % j.vida, j.vida == j.vida_maxima)
	domo.suelta(j)
	await _espera(60)


func _golpes() -> void:
	await _limpio(1.5)
	for temple: int in [0, 6]:
		await _limpio(1.5)
		j.temple = temple
		var f := Falso.new(a, 10, Vector3(0, 0, -1.2), 0.5)
		juego.add_child(f)
		var c: Tecnica = j.repertorio.fisico[0]
		j.repertorio.lanza(c, j)
		await _espera(40)
		if temple == 0:
			_comprueba("un golpe sin temple no choca: da igual lo que haya en medio", _choques.is_empty() and a.vida < a.vida_maxima)
		else:
			_comprueba("con temple 6 choca contra un 10, pierde y no llega (%.0f)" % a.vida, _choques.size() == 1 and a.vida == a.vida_maxima)
			_comprueba("y quien lo daba retrocede (%.2f m)" % j.global_position.z, j.global_position.z > 0.25)
	await _limpio(1.5)
	j.temple = 6
	var g := Falso.new(a, 3, Vector3(0, 0, -1.2), 0.5)
	juego.add_child(g)
	j.repertorio.lanza(j.repertorio.fisico[0], j)
	await _espera(40)
	_comprueba("con temple 6 puede con un 3 y da", g.perdio and a.vida < a.vida_maxima)
	j.temple = 0


## Cada habilidad de la lista: contra un ataque de poder 20 no hiere; contra uno de poder 1, lo anula y hiere
func _tabla() -> void:
	var tabla := {}
	for id: String in TABLA:
		if TABLA[id][0] in _frutas():
			tabla[id] = TABLA[id]
	for fruta: String in Frutas.NUEVAS:   # las frutas nuevas traen la suya
		if fruta in _frutas():
			var chocan: Dictionary = Frutas.NUEVAS[fruta][Frutas.CHOCAN]
			for id: String in chocan:
				tabla[id] = [fruta] + (chocan[id] as Array).slice(1)
	_comprueba("la tabla las prueba todas (%d)" % tabla.size(), Frutas.ATAQUES.keys().all(func(k: String) -> bool: return tabla.has(k) or Frutas.ATAQUES[k][0] not in _frutas()))
	for id: String in tabla:
		var f: Array = tabla[id]
		var salen := []
		for poder: int in [20, 1]:
			await _limpio(f[2])
			j.repertorio.come("panal" if f[0] != "panal" else "tinta")   # asi cada una empieza de cero
			j.repertorio.come(f[0])
			await _espera(2)
			var t: Tecnica = j.repertorio.fruta.filter(func(q: Tecnica) -> bool: return q.id == id)[0]
			var x := Falso.new(a, poder, Vector3(0, 0, -float(f[3])), f[4])
			juego.add_child(x)
			await _espera(1)
			j.repertorio.lanza(t, j)
			var minimo := a.vida
			var recarga_vista := 0.0
			for k in int(f[1]):
				await _espera(1)
				minimo = minf(minimo, a.vida)
				recarga_vista = maxf(recarga_vista, t.recarga)
			t.suelta(j)
			for k in 150:
				await _espera(1)
				minimo = minf(minimo, a.vida)
				recarga_vista = maxf(recarga_vista, t.recarga)
			salen.append([minimo, x.perdio, _choques.size()])
			if poder == 20:   # nada puesto, en ninguno de los dos
				var puesto := []
				for l: Luchador in [j, a]:
					for que: String in ["preso", "intocable", "oculto", "retiene"]:
						if l.get(que) == true:
							puesto.append("%s: %s" % ["jugador" if l == j else "enemigo", que])
					if l.tempo != (1.0 if l == j else 0.0):
						puesto.append("tempo %.2f" % l.tempo)
				if j._aturdido > 0.0:
					puesto.append("jugador: aturdido")
				if t.activa:
					puesto.append("sigue activa")
				if t.espera > 0.0 and recarga_vista <= 0.0 and t.id not in ["filo", "latigo"]:
					puesto.append("sin recarga")
				salen.append(puesto)
			x.queue_free()
			await _espera(20)
		var mucho: Array = salen[0]
		var poco: Array = salen[2]
		_comprueba("%-10s contra 20: no hiere (%.0f); contra 1: lo anula y hiere (%.0f)" % [id, mucho[0], poco[0]], mucho[0] == a.vida_maxima and mucho[2] >= 1 and poco[0] < a.vida_maxima and poco[1])
		_comprueba("%-10s tras perder no deja nada puesto y recarga %s" % [id, "" if salen[1].is_empty() else str(salen[1])], salen[1].is_empty())


## Arpon contra Trazo, cada vez con otro desfase: si coinciden en el aire, chocan siempre; nunca se cambian de lado sin tocarse
func _cruce() -> void:
	await _limpio(6.0)
	a.global_position = Vector3(0, 0, 95)
	var b: Bot = juego._bot("tinta", Vector3(0.25, 0, -7))
	b.humano = null
	b.pelea = false
	_base.append(b)
	await _espera(40)
	var juntos := 0
	var chocan := 0
	var pasan := 0
	for desfase in range(-20, 33, 4):
		await _limpio(6.0)
		a.global_position = Vector3(0, 0, 95)
		j.repertorio.come("panal")
		j.repertorio.come("forja")
		b.repertorio.come("panal")
		b.repertorio.come("tinta")
		b.vida = b.vida_maxima
		b.empuje = Vector3.ZERO
		b.preso = false
		b._aturdido = 0.0
		b.global_position = Vector3(0.25, 0, -7)
		b.reset_physics_interpolation()
		b.presa = j
		b.camara.guinada = PI
		b.seleccion.elegido = j
		b.rumbo = 0.0
		await _espera(20)
		_choques.clear()
		var antes := 0.0
		var visto := false
		for k in 120:
			if k == maxi(0, -desfase):
				b.repertorio.lanza(b.repertorio.fruta.filter(func(q: Tecnica) -> bool: return q.id == "trazo")[0], b)
			if k == maxi(0, desfase):
				j.repertorio.lanza(j.repertorio.fruta.filter(func(q: Tecnica) -> bool: return q.id == "arpon")[0], j)
			await _espera(1)
			var z := {}
			for x in Choque._antes:
				if x.vivo or x.corte != Vector3.ZERO:
					z[x.id] = (x.a.y + x.b.y) * 0.5
			if z.has("arpon") and z.has("trazo"):
				visto = true
				var dif: float = z["arpon"] - z["trazo"]
				pasan += int(antes > 0.0 and dif < 0.0 and _choques.is_empty())
				antes = dif
		juntos += int(visto)
		chocan += int(visto and not _choques.is_empty())
	_comprueba("arpon contra trazo en 14 desfases: juntos en el aire %d, chocan %d, se atraviesan %d" % [juntos, chocan, pasan], juntos >= 5 and pasan == 0 and chocan == juntos)
	_base.erase(b)
	juego.bots.erase(b)
	b.queue_free()
	await _espera(5)


func _coste() -> void:
	await _limpio(6.0)
	var l: Array[Choque.Ataque] = []
	for i in 40:
		l.append(Choque.suelto(j if i % 2 == 0 else a, "x", 5))
	var todo: Array[float] = []
	var solo: Array[float] = []
	for v in 400:
		Choque._lista.clear()
		Choque._vacia()
		var t0 := Time.get_ticks_usec()
		for i in 40:   # repartidos por una pelea de 20 m, sin llegar a tocarse
			var p := Vector3(-10.0 + 2.6 * (i % 8), 1.0, -8.0 + 3.6 * (i / 8))
			l[i].paso = -9
			l[i].tramo(p, p + Vector3(0.4, 0, 0.1), 0.2)
		var t1 := Time.get_ticks_usec()
		Choque._cruza()
		var t2 := Time.get_ticks_usec()
		todo.append((t2 - t0) / 1000.0)
		solo.append((t2 - t1) / 1000.0)
	Choque._lista.clear()
	Choque._vacia()
	todo.sort()
	solo.sort()
	_comprueba("40 ataques en el aire: %.3f ms por paso, %.3f de ellos en buscar parejas (tope 0,3)" % [todo[200], solo[200]], todo[200] < 0.3)


## Capturas con habilidades de verdad: el jugador contra un bot quieto que lanza lo que se le dice, y despues todos contra todos
func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	a.global_position = Vector3(0, 0, 95)
	a.reset_physics_interpolation()
	# fruta y habilidad del jugador, pasos que la mantiene, las del bot, metros, pasos que espera el bot (negativo: espera el jugador)
	for f: Array in [
			["1_ganas", "panal", "ariete", 30, "forja", "arpon", 30, 7.0, 0],
			["2_empate", "tinta", "marea", 2, "pendulo", "campanada", 70, 7.5, -52],
			["3_pierdes", "forja", "arpon", 2, "tinta", "trazo", 2, 7.0, 0],
			["4_rayo", "nimbo", "chispazo", 2, "geoda", "grieta", 2, 7.5, -30],
			["5_golpes", "geoda", "punos", 2, "zarza", "latigo", 2, 2.2, 0]]:
		await _escena(f)
	await _todos()


func _escena(f: Array) -> void:
	await _limpio(6.0)
	a.global_position = Vector3(0, 0, 95)
	a.reset_physics_interpolation()
	var b: Bot = juego._bot(f[4], Vector3(0.25, 0, -float(f[7])))
	b.humano = null
	b.pelea = false
	b.presa = j
	b.camara.guinada = PI
	b.seleccion.elegido = j
	b.rumbo = 0.0
	j.repertorio.come("zarza" if f[1] != "zarza" else "tinta")
	j.repertorio.come(f[1])
	await _espera(45)
	var tj: Tecnica = j.repertorio.fruta.filter(func(q: Tecnica) -> bool: return q.id == f[2])[0]
	var tb: Tecnica = b.repertorio.fruta.filter(func(q: Tecnica) -> bool: return q.id == f[5])[0]
	_choques.clear()
	var sale_j := maxi(0, -int(f[8]))
	var sale_b := maxi(0, int(f[8]))
	var k := 0
	while _choques.is_empty() and k < 260:
		if k == sale_j:
			j.repertorio.lanza(tj, j)
		if k == sale_j + int(f[3]):
			tj.suelta(j)
		if k == sale_b:
			b.repertorio.lanza(tb, b)
		if k == sale_b + int(f[6]):
			tb.suelta(b)
		await _espera(1)
		k += 1
	_comprueba("%s: %s choca con %s" % [f[0], f[2], f[5]], not _choques.is_empty())
	for n: int in [2, 5, 7]:
		await _espera(n)
		await _foto("%s_%d" % [f[0], n])
	tj.suelta(j)
	tb.suelta(b)
	await _espera(50)
	juego.bots.erase(b)
	b.queue_free()
	await _espera(20)


## Cuatro peleando de verdad
func _todos() -> void:
	await _limpio(6.0)
	a.global_position = Vector3(0, 0, 95)
	for i in 3:
		var b: Bot = juego._bot(["pendulo", "nimbo", "zarza"][i], Vector3(-3.0 + 3.0 * i, 0, -6.0 - i))
		b.pelea = true
	var hechas := 0
	for k in 1500:
		await _espera(1)
		j.vida = j.vida_maxima
		if not juego.choque._estrellas.is_empty() and k > 60 * (hechas + 1) and hechas < 4:
			hechas += 1
			await _espera(3)
			await _foto("6_todos_%d" % hechas)
	juego.botonera._abierta = true
	await _espera(2)
	await _foto("7_lista")
