extends SceneTree
## El equilibrio de los talentos, peleando: bots contra bots, sin pantalla.
##  - ramas: dos personajes del mismo nivel y la misma fruta que han gastado todos sus puntos en ramas distintas. Cada uno deberia ganar entre el 35 y el 65 %.
##    Temple cuenta por cuatro: con los puntos repartidos y con todos en cada una de sus tres ramas (lo que sobre de una llena, en las otras dos).
##  - voluntad: lo mismo, pero solo las parejas en que hay alguna de las tres.
##  - armadura, observacion, conquistador, temple, fuego, espadas o fruta: solo las parejas en que esta esa.
##  - doble: el mismo personaje contra otro con el doble de puntuacion. Este deberia ganar mas del 85 %.
##  - ritmo: un jugador (llevado por un bot) contra tres marines rasos, para medir la experiencia por minuto. Una persona con el movil tumba menos que el.
##  - islas: un jugador del nivel de la isla contra el grupo que le toca en cada zona del mundo (docs/TALENTOS.md, equivalencia).
## godot --headless --path . --fixed-fps 60 -s pruebas/equilibrio.gd -- --escenario equilibrio <carpeta> <duelos por pareja> <parte> <de cuantas> [ramas|voluntad|doble|ritmo|islas]
## Con "resumen" en vez del numero de duelos, suma lo escrito. Todo junto: pruebas/equilibrio.sh <carpeta> [duelos]

const TOPE := 75.0            ## segundos: despues gana el que conserve mas parte de su vida
const PARECIDO := 0.03
const LEJOS := 7.0
const NIVELES := [13, 25, 37]                             ## con uno mas que los puntos que caben en una rama
const BANDOS := ["armadura", "observacion", "conquistador", "temple", "fuego", "espadas", "fruta"]      ## a que se puede dedicar uno
const TRES := ["armadura", "observacion", "conquistador"]
const FRUTAS := ["nimbo", "geoda", "zarza", "forja", "tinta", "orbita", "gambito", "eclipse"]
const BAJOS := [4, 10, 20, 35]                            ## niveles del flojo en los de doble
## nivel de la isla, rasos a la vez, fruta del mando que va con ellos ("": ninguno) y la del jugador. Sin rasos, es el dueno de la isla
const ISLAS := [[3, 2, "", "panal"], [10, 3, "", "forja"], [19, 3, "pliego", "forja"], [20, 0, "pliego", "forja"], [27, 4, "", "geoda"], [38, 3, "forja", "geoda"], [48, 3, "nimbo", "nimbo"], [48, 4, "nimbo", "nimbo"],
	[50, 0, "forja", "geoda"], [72, 5, "", "tinta"], [85, 4, "eclipse", "tinta"], [96, 0, "eclipse", "tinta"], [98, 5, "panal", "idolo"]]
const MANDO := 0.66            ## nivel del mando que va con tropa, respecto al de la isla. El dueno, solo, tiene el de la isla
const RITMOS := [[1, "panal"], [1, "geoda"], [1, "tinta"], [5, "panal"], [10, "panal"], [10, "zarza"]]      ## con Panal se empieza

var juego: Node
var _base: Array[Node] = []
var _dos: Array[Bot] = []


## Un bot que apunta cuanto dano ha hecho con cada rama
class Duelista:
	extends Bot

	var hecho := {}

	func ha_dado(a: Luchador, quita: float, rama: StringName, id: String) -> void:
		var que := String(rama) if id != Autoria.ECO else "talento"
		hecho[que] = snappedf(hecho.get(que, 0.0) + quita, 0.1)
		super(a, quita, rama, id)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("equilibrio")
	var carpeta: String = a[i + 1]
	DirAccess.make_dir_recursive_absolute(carpeta)
	if "resumen" in a:
		_resume(carpeta)
		quit()
		return
	_corre.call_deferred(carpeta, int(a[i + 2]), int(a[i + 3]), int(a[i + 4]), a[i + 5] if a.size() > i + 5 else "")


func _corre(carpeta: String, cuantos: int, parte: int, partes: int, solo: String) -> void:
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
	for n: Node in [juego.jugador, juego.botonera, juego.seleccion, juego.marcador, juego.minimapa, juego.camara]:      # nadie mira: solo gastan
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
	var f := FileAccess.open("%s/%s_%d.jsonl" % [carpeta, solo if solo != "" else "todo", parte], FileAccess.WRITE)
	var n := 0
	var tareas := []
	for k in cuantos:      # por rondas: si se corta a medias, todas las parejas llevan los mismos
		if solo in ["", "ramas", "voluntad"] or solo in BANDOS:
			for nivel: int in NIVELES:
				for x in BANDOS.size():
					for y in range(x + 1, BANDOS.size()):
						if solo in ["", "ramas", BANDOS[x], BANDOS[y]] or (solo == "voluntad" and BANDOS[x] in TRES):
							tareas.append(["ramas", nivel, x, y, k])
		if solo in ["", "doble"]:
			for nivel: int in BAJOS:
				tareas.append(["doble", nivel, k % 4, (k + 1) % 4, k])
	for t: Array in tareas:
		n += 1
		if n % partes != parte:
			continue
		seed(hash(t))
		var fruta: String = FRUTAS[(int(t[4]) + int(t[1])) % FRUTAS.size()]
		var d: Dictionary
		if t[0] == "ramas":
			d = await _duelo(dedicado(t[1], BANDOS[t[2]]), dedicado(t[1], BANDOS[t[3]]), fruta, k_impar(t[4]))
			d.merge({"a": BANDOS[t[2]], "b": BANDOS[t[3]]})
		else:
			var flojo := mezcla(t[1], Ramas.TODAS[t[2]], Ramas.TODAS[t[3]])
			var fuerte := _doble(flojo, fruta, Ramas.TODAS[t[2]], Ramas.TODAS[t[3]])
			d = await _duelo(fuerte, flojo, fruta, k_impar(t[4]))
			d.merge({"a": "doble", "b": "flojo"})
		d.merge({"que": t[0], "nivel": t[1], "fruta": fruta})
		f.store_line(JSON.stringify(d))
		f.flush()
	if solo == "islas":
		for k in cuantos:
			for i in ISLAS.size():
				n += 1
				if n % partes == parte:
					f.store_line(JSON.stringify(await _isla(ISLAS[i], k)))
					f.flush()
	if solo in ["", "ritmo"]:
		for i in RITMOS.size():
			if i % partes == parte:
				f.store_line(JSON.stringify(await _ritmo(RITMOS[i][0], RITMOS[i][1])))
				f.flush()
	f.close()
	quit()


func k_impar(k: int) -> bool:
	return k % 2 == 1


# ---------------------------------------------------------------- personajes

## Todos los puntos en una rama. En cada bifurcacion elige un lado al azar
static func puro(nivel: int, r: Script) -> Talentos:
	var t := Talentos.new()
	t.nivel = nivel
	t.sigue_plan(_plan(r))
	return t


## A una rama entera o a una de las tres de Temple
static func dedicado(nivel: int, a_que: String) -> Talentos:
	if not a_que in TRES:
		return puro(nivel, Ramas.rama(StringName(a_que)))
	var t := Talentos.new()
	t.nivel = nivel
	var plan := _plan(RamaTemple)
	var suyo := func(g: String) -> Array: return plan.filter(func(id: String) -> bool: return Ramas.grupo(id) == g)
	var pide: Dictionary = RamaTemple.GRUPOS[a_que].get("pide", {})
	for g: String in pide:      # lo justo para abrirla
		t.sigue_plan(suyo.call(g), pide[g])
	t.sigue_plan(suyo.call(a_que))
	t.sigue_plan(plan)
	return t


## La mitad en cada una de dos ramas, y lo que sobre, en las demas
static func mezcla(nivel: int, r: Script, s: Script) -> Talentos:
	var t := Talentos.new()
	t.nivel = nivel
	t.sigue_plan(_plan(r), ceili((nivel - 1) * 0.5))
	t.sigue_plan(_plan(s))
	for otra in Ramas.TODAS:
		t.sigue_plan(_plan(otra))
	return t


static func _plan(r: Script) -> Array:
	var fuera := []
	for id: String in r.TALENTOS:
		var otro: String = r.TALENTOS[id].get("cierra", "")
		if otro != "" and id < otro:
			fuera.append(id if randf() < 0.5 else otro)
	var plan: Array = r.TALENTOS.keys().filter(func(id: String) -> bool: return not id in fuera)
	if randf() < 0.5:      # unos llenan cada fila antes de pasar a la siguiente; otros van a salto de mata
		plan.shuffle()
	return plan


## Por que lado ha tirado en cada bifurcacion
static func _caminos(t: Talentos) -> Array:
	return t.rangos.keys().filter(func(id: String) -> bool: return Ramas.ficha(id).has("cierra"))


func puntos(t: Talentos, fruta: String) -> int:
	var f := FichaPoder.new()
	f.nivel = t.nivel
	f.fruta = Frutas.PODER[fruta]
	for r in Ramas.TODAS:
		f.ramas[r.ID] = t.maestria(r)
	return f.poderio()


## El primero, subiendo de nivel, que tiene el doble de puntuacion que ese
func _doble(t: Talentos, fruta: String, r: Script, s: Script) -> Talentos:
	var quiere := 2 * puntos(t, fruta)
	for nivel in range(t.nivel + 1, 101):
		var x := mezcla(nivel, r, s)
		if puntos(x, fruta) >= quiere:
			return x
	return mezcla(100, r, s)


# ---------------------------------------------------------------- peleas

## `vuelta`: cambian de lado y de turno
func _duelo(ta: Talentos, tb: Talentos, fruta: String, vuelta: bool) -> Dictionary:
	var a := _dos[1 if vuelta else 0]
	var b := _dos[0 if vuelta else 1]
	_prepara(a, ta, fruta, Vector3(0, 0, LEJOS * 0.5))
	_prepara(b, tb, fruta, Vector3(0, 0, -LEJOS * 0.5))
	await process_frame
	a.pelea = true
	b.pelea = true
	var t := 0
	while a.en_pie() and b.en_pie() and t < TOPE * 60.0:
		await process_frame
		t += 1
	var va := a.vida / a.vida_maxima
	var vb := b.vida / b.vida_maxima
	var gana := 0.5 if absf(va - vb) < PARECIDO else float(va > vb)
	var d := {"gana": gana, "s": snappedf(t / 60.0, 0.1), "pa": a.poderio(), "pb": b.poderio(), "ua": a.usadas.duplicate(), "ub": b.usadas.duplicate(),
		"va": snappedf(va, 0.01), "vb": snappedf(vb, 0.01), "ha": (a as Duelista).hecho.duplicate(), "hb": (b as Duelista).hecho.duplicate(), "ca": _caminos(ta), "cb": _caminos(tb)}
	for q in _dos:      # lo que quede en el aire es de este duelo
		_calla(q)
	for k in 3:
		await process_frame
	for n in juego.get_children():
		if not n in _base:
			n.queue_free()
	for k in 2:
		await process_frame
	return d


func _prepara(b: Bot, t: Talentos, fruta: String, donde: Vector3) -> void:
	b._limpia()
	b.tempo = 1.0
	b._caido_t = -1.0
	b.presa = null
	b._usa = null
	b._idea = null
	b._elige_en = 0.0
	b.usadas = {}
	b.global_position = donde
	b.rumbo = PI if donde.z > 0.0 else 0.0
	b.reset_physics_interpolation()
	b._estrena(fruta)
	b.pon_talentos(t)
	for q in b.repertorio.todas():
		q.recarga = 0.0
	b.vida = b.vida_maxima
	(b as Duelista).hecho = {}
	if b.dotes != null:
		b.dotes.limpia()


## Un jugador de ese nivel, con lo que ha ido aprendiendo, contra el grupo que hay en una isla de su nivel. Lo lleva un bot, pero con el aguante y la
## regeneracion de quien juega. Gana si los tumba a todos sin caer
func _isla(d: Array, k: int) -> Dictionary:
	seed(hash([d, k]))
	var b := _dos[0]
	var suyas := Ramas.TODAS.duplicate()
	suyas.shuffle()
	_prepara(b, mezcla(d[0], suyas[0], suyas[1]), d[3], Vector3.ZERO)
	_dos[1].global_position = Vector3(0, 0, 600)
	b.regenera = 14.0
	b.aguante = 0.6
	var ellos: Array[Bot] = []
	var caidos: Array[Bot] = []
	for i in int(d[1]):
		var m: Marine = juego._marine("", Vector3(2.5 * (i - 1.5), 0, -9))
		var t := Talentos.new()
		t.nivel = d[0]
		m.pon_talentos(t)
		ellos.append(m)
	if d[2] != "":
		var j: Bot = juego._bot(d[2], Vector3(0, 0, -11))
		j.bando = Marine.BANDO
		j.pon_talentos(mezcla(roundi(d[0] * (MANDO if d[1] > 0 else 1.0)), RamaFruta, RamaTemple))
		j.vida = j.vida_maxima
		ellos.append(j)
	var suma := 0
	for e in ellos:
		e.humano = b
		e.vida = e.vida_maxima
		suma += e.poderio()
	await process_frame
	b.pelea = true
	var t := 0
	while b.en_pie() and not ellos.is_empty() and t < 120 * 60:
		await process_frame
		t += 1
		for e: Bot in ellos.duplicate():
			if not e.en_pie():      # no vuelve: el grupo se acaba. Se borra al final, que lleva encima cosas de quien lo ha tumbado
				ellos.erase(e)
				juego.bots.erase(e)
				_calla(e)
				e.visible = false
				e.process_mode = Node.PROCESS_MODE_DISABLED
				caidos.append(e)
	var r := {"que": "islas", "nivel": d[0], "rasos": d[1], "mando": d[2], "poder": b.poderio(), "suman": suma, "gana": float(ellos.is_empty() and b.en_pie()), "vida": snappedf(b.vida / b.vida_maxima, 0.01), "s": snappedf(t / 60.0, 0.1)}
	for e: Bot in [b] + ellos:
		_calla(e)
	b.regenera = 0.0
	b.aguante = 1.0
	for i in 3:
		await process_frame
	for e in ellos:
		juego.bots.erase(e)
	for n in juego.get_children():      # aqui van tambien los del grupo
		if not n in _base:
			n.queue_free()
	await process_frame
	return r


## Deja de pelear y suelta lo que tuviera en marcha: habilidades nuevas, que las de antes no pueden seguir moviendo lo que se va a borrar
func _calla(q: Bot) -> void:
	q.pelea = false
	q._suelta_boton()
	q._corta()
	if q.repertorio.id_fruta != "":
		q.repertorio.come(q.repertorio.id_fruta)


## Dos minutos de un jugador de ese nivel, con lo que tendria aprendido, contra tres rasos. Lo lleva un bot, pero recupera vida como un jugador
func _ritmo(nivel: int, fruta: String) -> Dictionary:
	seed(nivel)
	var b := _dos[0]
	var t := mezcla(nivel, RamaFruta, RamaEspadas)
	_prepara(b, t, fruta, Vector3.ZERO)
	_dos[1].global_position = Vector3(0, 0, 600)
	b.regenera = 14.0
	b.aguante = 0.6
	var pr := Progreso.new(b)
	pr.talentos = t
	b.progreso = pr
	b.pelea = true
	var suyos: Array[Marine] = []
	for i in 3:
		var m: Marine = juego._marine("", Vector3(3.0 * (i - 1), 0, -8))
		m.humano = b
		suyos.append(m)
	var sube := [0]
	pr.sube.connect(func(_n: int) -> void: sube[0] += 1)
	var caidas := 0
	for k in 60 * 120:
		await process_frame
		if not b.en_pie():
			caidas += 1
			b.vida = b.vida_maxima
			b._caido_t = -1.0
			b._limpia()
	var d := {"que": "ritmo", "nivel": nivel, "fruta": fruta, "por_minuto": snappedf(pr.total / 2.0, 0.1), "bajas": suyos.reduce(func(s: int, m: Marine) -> int: return s + m.muertes, 0) / 2.0,
		"caidas": caidas, "pide": Experiencia.pide(nivel), "subidos": sube[0], "poder": b.poderio()}
	for m in suyos:
		juego.bots.erase(m)
		m.queue_free()
	b.progreso = null
	b.regenera = 0.0
	b.aguante = 1.0
	b.pelea = false
	await process_frame
	return d


# ---------------------------------------------------------------- la tabla

func _resume(carpeta: String) -> void:
	var ramas := {}
	var doble := {}
	var ritmo := []
	var islas := {}
	var usos := {}
	var fuente := {}      # rama -> {con que: dano}
	var segundos := {}
	var margen := {}
	var camino := {}
	for n in DirAccess.get_files_at(carpeta):
		if not n.ends_with(".jsonl"):
			continue
		for l in FileAccess.get_file_as_string(carpeta + "/" + n).split("\n", false):
			var d: Dictionary = JSON.parse_string(l)
			match d["que"]:
				"ritmo":
					ritmo.append(d)
				"islas":
					var c: Array = islas.get_or_add("nivel %2d: %d rasos%s" % [d["nivel"], d["rasos"], (" y un mando con %s" if d["rasos"] > 0 else ", el dueno, con %s") % d["mando"] if d["mando"] != "" else ""], [0.0, 0, 0.0, 0.0, 0.0, 0.0])
					for i in 6:
						c[i] += [d["gana"], 1, d["poder"], d["suman"], d["s"], d["vida"]][i]
				"doble":
					var c: Array = doble.get_or_add(int(d["nivel"]), [0.0, 0, 0.0, 0.0, 0.0])
					c[0] += d["gana"]
					c[1] += 1
					c[2] += d["pa"]
					c[3] += d["pb"]
					c[4] += d["s"]
				"ramas":
					for par: Array in [[d["a"], d["b"], d["gana"], d["pa"], "ua"], [d["b"], d["a"], 1.0 - d["gana"], d["pb"], "ub"]]:
						for clave: Array in [[int(d["nivel"]), par[0], par[1]], [int(d["nivel"]), par[0], "todas"], ["todos", par[0], par[1]], ["todos", par[0], "todas"]]:
							var c: Array = ramas.get_or_add(clave, [0.0, 0, 0.0, 0.0])
							c[0] += par[2]
							c[1] += 1
							c[2] += par[3]
							c[3] += d["s"]
						for u: String in d[par[4]]:
							var s: Dictionary = usos.get_or_add(par[0], {})
							s[u] = s.get(u, 0) + d[par[4]][u]
						var suyo: Array = [d["ha"], d["va"] - d["vb"]] if par[4] == "ua" else [d["hb"], d["vb"] - d["va"]]
						for que: String in suyo[0]:
							var s: Dictionary = fuente.get_or_add(par[0], {})
							s[que] = s.get(que, 0.0) + suyo[0][que]
						segundos[par[0]] = segundos.get(par[0], 0.0) + d["s"]
						for id: String in d["ca" if par[4] == "ua" else "cb"]:
							var q: Array = camino.get_or_add(id, [0.0, 0])
							q[0] += par[2]
							q[1] += 1
						for clave: Array in [[par[0], par[1]], [par[0], int(d["nivel"])]]:
							var m: Array = margen.get_or_add(clave, [0.0, 0])
							m[0] += suyo[1]
							m[1] += 1
	var nombres := BANDOS.filter(func(b: String) -> bool: return ramas.has(["todos", b, "todas"]))
	for nivel: Variant in NIVELES + ["todos"]:
		if nombres.is_empty() or not ramas.has([nivel, nombres[0], "todas"]):
			continue
		print("\nmisma puntuacion, nivel %s" % nivel)
		print("%-12s %5s %6s %6s %6s   %s" % ["rama", "poder", "gana", "duelos", "dura", "  ".join(nombres.map(func(s: String) -> String: return "%7s" % s.left(7)))])
		for a: String in nombres:
			var c: Array = ramas.get([nivel, a, "todas"], [0.0, 1, 0.0, 0.0])
			print("%-12s %5d %5.0f%% %6d %5.0fs   %s" % [a, roundi(c[2] / c[1]), 100.0 * c[0] / c[1], c[1], c[3] / c[1], "  ".join(nombres.map(func(b: String) -> String:
				var x: Array = ramas.get([nivel, a, b], [0.0, 0])
				return "      ." if x[1] == 0 else "%6.0f%%" % (100.0 * x[0] / x[1])))])
	if camino:
		print("\ncada bifurcacion, lo que gana quien va por un lado y por el otro")
		for id: String in camino:
			var otro: String = Ramas.ficha(id)["cierra"]
			if id < otro and camino.has(otro):
				print("%-9s %3.0f%% de %d    %-9s %3.0f%% de %d" % [id, 100.0 * camino[id][0] / camino[id][1], camino[id][1], otro, 100.0 * camino[otro][0] / camino[otro][1], camino[otro][1]])
	if doble:
		print("\nel doble de puntuacion")
		for nivel: int in doble:
			var c: Array = doble[nivel]
			print("nivel %3d: %4d contra %4d, gana el %3.0f%% de %d (%.0f s)" % [nivel, roundi(c[2] / c[1]), roundi(c[3] / c[1]), 100.0 * c[0] / c[1], c[1], c[4] / c[1]])
	if islas:
		print("\nun jugador del nivel de la isla contra el grupo que le toca")
		for que: String in islas:
			var c: Array = islas[que]
			print("%-42s %4d contra %4d entre todos: gana el %3.0f%% de %d (%.0f s, acaba con el %.0f%% de la vida)" % [que, c[2] / c[1], c[3] / c[1], 100.0 * c[0] / c[1], c[1], c[4] / c[1], 100.0 * c[5] / c[1]])
	ritmo.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["nivel"] < y["nivel"])
	for d: Dictionary in ritmo:
		print("ritmo con %s, nivel %d (%d de poder): %.0f de experiencia por minuto, %.1f rasos por minuto, %d caidas; el nivel pide %.0f: %.1f minutos" % [d["fruta"], d["nivel"], d["poder"], d["por_minuto"], d["bajas"], d["caidas"], d["pide"], d["pide"] / maxf(0.1, d["por_minuto"])])
	if "usos" in OS.get_cmdline_user_args():
		for r: String in usos:
			print("%-8s dano por segundo %s" % [r, "  ".join(fuente.get(r, {}).keys().map(func(q: String) -> String: return "%s %.1f" % [q, fuente[r][q] / segundos[r]]))])
			print("         margen de vida %s" % "  ".join(margen.keys().filter(func(q: Array) -> bool: return q[0] == r).map(func(q: Array) -> String: return "%s %+.2f" % [q[1], margen[q][0] / margen[q][1]])))
			print("         usa %s" % ", ".join(usos[r].keys().map(func(u: String) -> String: return "%s %d" % [u, usos[r][u]])))
