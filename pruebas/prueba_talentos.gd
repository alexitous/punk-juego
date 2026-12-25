extends "res://pruebas/base_prueba.gd"
## Los talentos por dentro: datos bien formados, todo alcanzable, cada uno cambia algo, sin ellos el juego de siempre, guardar, cargar, reiniciar y
## experiencia. Los golpes de verdad los da el jugador a un marine quieto.

## claves de "da" que solo son numeros: lo que cambia la forma de jugar es lo demas
const NUMEROS := ["dano_cuerpo", "dano_espadas", "dano_fuego", "dano_fruta", "prisa_espadas", "prisa_fuego", "prisa_fruta", "ritmo_espadas", "apunta", "vida", "temple",
	"menos_dano", "firme", "robo_espadas", "robo_fruta", "poder_espadas", "poder_fruta", "puntilla", "guardia", "compas", "quieto",
	"diana", "metralla", "presa", "cascara", "empacho", "racimo", "latido_dano", "contagio", "encadena", "corte", "empuje_espadas",
	"ligero", "enmovimiento", "calma", "rodillas", "aire", "poder_fuego"]

var j: Jugador
var m: Marine
var codigo := ""


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	await _espera(5)
	for c in ["progreso/dotes.gd", "progreso/voluntad.gd", "armas/tecnica_mandato.gd", "armas/tecnica_quiebro.gd", "jugador.gd", "combate/combo.gd", "combate/choque.gd", "marines/tecnica_sable.gd", "marines/tecnica_fusil.gd", "progreso/ficha_poder.gd"]:
		codigo += FileAccess.get_file_as_string("res://guiones/" + c)
	_datos()
	_alcanzables()
	await _sin_nada()
	await _pelea_con_talentos()
	await _posturas()
	_partidas()
	await _experiencia()


# ---------------------------------------------------------------- datos

func _datos() -> void:
	var de := {}
	var repetidos := []
	for r: Script in Ramas.TODAS:
		for id: String in r.TALENTOS:
			if de.has(id):
				repetidos.append("%s: %s y %s" % [id, de[id], r.NOMBRE])
			de[id] = r.NOMBRE
	_comprueba("ninguna rama repite el id de un talento de otra %s" % [repetidos], repetidos.is_empty())
	var icono := FileAccess.get_file_as_string("res://guiones/interfaz/iconos_talentos.gd")
	for r: Script in Ramas.TODAS:
		var malos := []
		var sitios := {}
		var cierran := 0
		var cumbres := 0
		var juegan := 0
		for id: String in r.TALENTOS:
			var f: Dictionary = r.TALENTOS[id]
			var s: Vector2i = f["sitio"]
			if s in sitios or s.x < 0 or s.x >= Ramas.columnas(r) or s.y < 0 or s.y >= Ramas.FILAS.size():
				malos.append(id + ": sitio")
			sitios[s] = id
			for q: String in f.get("pide", []) + f.get("uno", []):
				if not r.TALENTOS.has(q) or r.TALENTOS[q]["sitio"].y >= s.y:
					malos.append("%s: pide %s" % [id, q])
			var otro: String = f.get("cierra", "")
			if otro != "":
				cierran += 1
				if r.TALENTOS.get(otro, {}).get("cierra", "") != id or r.TALENTOS[otro]["sitio"].y != s.y:
					malos.append("%s: cierra %s y no al reves" % [id, otro])
			if f.get("cumbre", false):
				cumbres += 1
			if f.get("tecnica", false) or f.get("da", {}).keys().any(func(k: String) -> bool: return not k in NUMEROS):
				juegan += 1
			for i: String in f["icono"]:
				if not "\"%s\":" % i in icono:
					malos.append("%s: icono %s" % [id, i])
			if f.get("tecnica", false) and not id in r.TECNICAS:
				malos.append(id + ": da una habilidad que no esta en TECNICAS")
			for k: String in f.get("da", {}):
				var compuesta := ["dano_", "prisa_", "robo_", "poder_", "empuje_"].any(func(c: String) -> bool: return k.begins_with(c) and "\"%s\" +" % c in codigo and StringName(k.trim_prefix(c)) in [Autoria.CUERPO, Autoria.ESPADAS, Autoria.FUEGO, Autoria.FRUTA])
				if not "\"%s\"" % k in codigo and not compuesta:
					malos.append("%s: nadie usa %s" % [id, k])
			var texto := PantallaTalentos.texto(r, id)
			if "{" in texto or texto.length() < 10:
				malos.append(id + ": texto")
		for t: String in r.TECNICAS:
			if r.tecnica(t) == null or not r.TALENTOS.has(t):
				malos.append(t + ": tecnica")
		_comprueba("%s: %d talentos, %d bifurcaciones, %d cumbres y %d que cambian como se juega %s" % [r.NOMBRE, r.TALENTOS.size(), cierran / 2, cumbres, juegan, malos],
			malos.is_empty() and r.TALENTOS.size() >= 16 and cierran >= 4 and cumbres in [1, 2, 3] and juegan >= 6)
		for g: String in Ramas.grupos(r):
			if g != "":
				_grupo(r, g)


## Cada una de las tres de Temple: entre 10 y 12 talentos, una bifurcacion, una cumbre y seis o mas que cambian como se juega
func _grupo(r: Script, g: String) -> void:
	var suyos: Array = r.TALENTOS.keys().filter(func(id: String) -> bool: return Ramas.grupo(id) == g)
	var fichas: Array = suyos.map(func(id: String) -> Dictionary: return r.TALENTOS[id])
	var juegan := fichas.filter(func(f: Dictionary) -> bool: return f.get("tecnica", false) or f.get("da", {}).keys().any(func(k: String) -> bool: return not k in NUMEROS)).size()
	var cierran := fichas.filter(func(f: Dictionary) -> bool: return f.has("cierra")).size() / 2
	var cumbres := fichas.filter(func(f: Dictionary) -> bool: return f.get("cumbre", false)).size()
	var fuera := suyos.filter(func(id: String) -> bool:      # todo lo que pide un talento es de su misma rama
		return (r.TALENTOS[id].get("pide", []) + r.TALENTOS[id].get("uno", []) + ([r.TALENTOS[id]["cierra"]] if r.TALENTOS[id].has("cierra") else [])).any(func(p: String) -> bool: return not p in suyos))
	_comprueba("   %s: %d talentos y %d puntos, %d bifurcaciones, %d cumbre y %d que cambian como se juega %s" % [Ramas.grupos(r)[g]["nombre"], suyos.size(), Ramas.caben(r, g), cierran, cumbres, juegan, fuera],
		suyos.size() >= 10 and suyos.size() <= 12 and cierran >= 1 and cumbres == 1 and juegan >= 6 and fuera.is_empty())


## Todo talento se puede aprender gastando solo en su rama
func _alcanzables() -> void:
	for r: Script in Ramas.TODAS:
		var no := []
		var mas := 0
		for id: String in r.TALENTOS:
			var t := _hasta(r, id)
			if not t.tiene(id):
				no.append(id)
			mas = maxi(mas, t.gastados())
		_comprueba("%s: todo se puede aprender (la mas lejana pide %d puntos) %s" % [r.NOMBRE, mas, no], no.is_empty())
		var lleno := Talentos.new()
		lleno.nivel = 100
		lleno.sigue_plan(r.TALENTOS.keys())
		_comprueba("%s: entera son %d puntos y su maestria es %.2f" % [r.NOMBRE, Ramas.caben(r), lleno.maestria(r)], lleno.maestria(r) >= 0.999)


## Aprende lo que haga falta para llegar a ese, y nada mas de lo necesario
func _hasta(r: Script, id: String) -> Talentos:
	var t := Talentos.new()
	t.nivel = 100
	var camino := _camino(r, id, [])
	for vuelta in 40:
		if t.pega(id) == "":
			t.aprende(id)
			break
		var algo := false
		for p: String in camino:
			if t.pega(p) == "":
				t.aprende(p)
				algo = true
		if algo:
			continue
		var quiere := Ramas.grupo(id)      # los puntos, en su misma rama; si pide otras, primero en ellas
		var pide: Dictionary = Ramas.ficha_grupo(id).get("pide", {})
		for g: String in pide:
			if t.gastados(r, g) < int(pide[g]):
				quiere = g
		for p: String in r.TALENTOS:      # puntos para abrir la fila: lo que no cierre nada del camino
			var cierra: String = r.TALENTOS[p].get("cierra", "")
			if Ramas.grupo(p) == quiere and (cierra == "" or not cierra in camino) and t.pega(p) == "":
				t.aprende(p)
				algo = true
				break
		if not algo:
			break
	return t


func _camino(r: Script, id: String, ya: Array) -> Array:
	var f: Dictionary = r.TALENTOS[id]
	var c := [id]
	for p: String in f.get("pide", []):
		c.append_array(_camino(r, p, ya + c))
	for p: String in f.get("uno", []):
		var suyo := _camino(r, p, ya + c)
		if suyo.all(func(q: String) -> bool: return not r.TALENTOS[q].get("cierra", "") in ya + c):
			c.append_array(suyo)
			break
	return c


# ---------------------------------------------------------------- en la pelea

func _sin_nada() -> void:
	_comprueba("sin talentos: 100 de vida, sin temple, sin Dotes y dos posturas (%s)" % [j.repertorio.modos()],
		j.vida_maxima == 100.0 and j.temple == 0 and j.dotes == null and j.repertorio.modos() == [0, 1] and j.arsenal == null)
	m = juego._marine("sable", j.global_position + j.global_basis.z * 1.1)
	m.pelea = false
	await _espera(20)
	var antes := m.vida
	await _golpes(4)
	_comprueba("y el combo quita lo de siempre: %.0f" % (antes - m.vida), is_equal_approx(antes - m.vida, 34.0))


func _golpes(n: int) -> void:
	j.repertorio.cambia(Repertorio.Modo.FISICO)
	_coloca(1.1)
	for i in n:
		juego.botonera._pulsa(0)
		await _espera(14)
		juego.botonera._suelta(0)
		await _espera(16)
	await _espera(30)


func _coloca(lejos: float) -> void:
	m.vida = m.vida_maxima
	m._caido_t = -1.0
	m.global_position = j.global_position + j.global_basis.z * lejos
	m.empuje = Vector3.ZERO
	m.reset_physics_interpolation()


## Le da esos talentos con nivel 100
func _con(ids: Array) -> Talentos:
	var t := Talentos.new()
	t.nivel = 100
	t.libre = true
	for id: String in ids:
		for i in Ramas.rangos(id):
			t.aprende(id)
	j.pon_talentos(t)
	return t


func _pelea_con_talentos() -> void:
	# el nivel solo
	var t := _con([])
	_comprueba("nivel 100: vida %d y dano x%.2f" % [j.vida_maxima, j.dotes._nivel], j.vida_maxima == roundf(100.0 * (1.0 + 99.0 * Estadisticas.DA[Estadisticas.VIDA])) and is_equal_approx(j.dotes._nivel, 1.0 + 99.0 * Estadisticas.DA[Estadisticas.FUERZA]))
	t = _con(["nudillos"])
	_coloca(1.1)
	var antes := m.vida
	await _golpes(1)
	_comprueba("Nudillos: el primer punetazo quita %.1f" % (antes - m.vida), absf(antes - m.vida - 6.0 * j.dotes._nivel * (1.0 + _da("nudillos", "dano_cuerpo"))) < 0.05)
	_con(["ligero"])
	_comprueba("Pies ligeros: corre x%.2f" % j.velocidad, is_equal_approx(j.velocidad, t.cuerpo.veces(Estadisticas.VELOCIDAD) * (1.0 + _da("ligero", "ligero"))))
	_con(["pulso"])
	_comprueba("Pulso: temple %d y los punos chocan" % j.temple, j.temple == 2 and Choque.suelto(j, "golpe", j.temple, Callable()).poder == 2)
	j.dotes.latidos = 5
	_coloca(1.1)
	antes = m.vida
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	m.recibe(6.0, Vector3.BACK)
	Autoria.quita()
	var mas := (antes - m.vida) / (6.0 * j.dotes._nivel) - 1.0
	_comprueba("cinco latidos: +%d %%" % roundi(100.0 * mas), absf(mas - 5.0 * _da("pulso", "latido_dano")) < 0.01)
	_con(["pulso", "fria"])
	j.dotes.latidos = j.dotes.tope
	var v := j.vida
	j.recibe(20.0, Vector3.BACK)
	_comprueba("Sangre fría: con todos los latidos, el golpe llega a la mitad (%.1f)" % (v - j.vida), is_equal_approx(v - j.vida, 10.0) and j.dotes.latidos <= 1)
	_con(["nimuerto"])
	j.vida = 5.0
	j.recibe(500.0, Vector3.BACK)
	_comprueba("Ni un paso atrás: el golpe que lo tumbaba no lo tumba (%.0f)" % j.vida, j.vida > 5.0)
	await _espera(100)
	# espadas y fuego
	_con(["sable", "ligera"])
	_coloca(1.2)
	m.recibe(0.0, Vector3.BACK)
	Autoria.pon(j, Autoria.ESPADAS, "sable")
	antes = m.vida
	m.vida = m.vida_maxima
	antes = m.vida
	m.recibe(1.0, Vector3.BACK)
	Autoria.quita()
	var golpe := antes - m.vida
	await _espera(244)
	_comprueba("Mano ligera: un corte sangra %.1f más" % (antes - golpe - m.vida), absf(antes - golpe - m.vida - golpe * _da("ligera", "corte")) < 0.3)
	# fruta: savia, cosecha, semilla
	await _come("panal")
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	_con(["savia"])
	var q := j.repertorio.fruta[0]
	q.recarga = 5.0
	await _espera(60)
	_comprueba("Savia: en un segundo se recargan %.2f" % (5.0 - q.recarga), absf(5.0 - q.recarga - (1.0 + _da("savia", "prisa_fruta")) * j.presteza()) < 0.06)
	_con(["cosecha"])
	q.recarga = 5.0
	j.repertorio.fruta[1].recarga = 7.0
	j.dotes.ha_chocado(q.id, Autoria.FRUTA, true)
	_comprueba("Cosecha: ganar un choque recarga esa y adelanta las demás", q.recarga == 0.0 and is_equal_approx(j.repertorio.fruta[1].recarga, 4.0))
	_con(["pulpa", "semilla"])
	_coloca(4.0)
	m.vida = m.vida_maxima
	for i in 3:
		Autoria.pon(j, Autoria.FRUTA, "h%d" % i)
		m.recibe(1.0, Vector3.BACK)
	Autoria.quita()
	_comprueba("Semilla: a la tercera habilidad brotan (%.0f)" % (m.vida_maxima - m.vida), m.vida_maxima - m.vida > 20.0)
	_con(["prohibida", "madura"])
	_comprueba("Lo prohibido y la madura cambian el daño de la fruta (%.2f)" % j.dotes.dano(m, 1.0, Autoria.FRUTA, j.dotes._la_lenta()), j.dotes.dano(m, 1.0, Autoria.FRUTA, j.dotes._la_lenta()) > 1.7)
	j.pon_talentos(null)
	_comprueba("al quitarlos vuelve a ser el de siempre", j.vida_maxima == 100.0 and j.dotes == null)


## Lo que da entero ese talento en esa clave
func _da(id: String, clave: String) -> float:
	return float(Ramas.ficha(id)["da"][clave]) * Ramas.rangos(id)


func _modo(id: String) -> int:
	for i in j.repertorio.posturas.size():
		if j.repertorio.posturas[i]["id"] == id:
			return i + 2
	return -1


func _posturas() -> void:
	var t := _con(["sable", "fusil"])
	_comprueba("con el sable y el fusil hay cuatro posturas %s" % [j.repertorio.modos()], j.repertorio.modos() == [0, 1, 2, 3])
	j.repertorio.cambia(_modo("espada"))
	await _espera(5)
	_comprueba("en la de espada lleva el sable", j.empunna(Arsenal.SABLE) and j.arsenal.sable.visible and not j.arsenal.fusil.visible)
	_coloca(1.2)
	var antes := m.vida
	for i in 3:
		juego.botonera._pulsa(0)
		await _espera(12)
		juego.botonera._suelta(0)
		await _espera(26)
	await _espera(40)
	_comprueba("tres tajos quitan %.0f" % (antes - m.vida), antes - m.vida > 30.0)
	j.repertorio.cambia(_modo("fusil"))
	await _espera(5)
	_coloca(8.0)
	antes = m.vida
	juego.botonera._pulsa(0)
	await _espera(120)
	juego.botonera._suelta(0)
	_comprueba("el fusil dispara a 8 m y quita %.0f" % (antes - m.vida), antes - m.vida > 15.0 and j.empunna(Arsenal.FUSIL))
	t.reinicia()
	await _espera(5)
	_comprueba("al reiniciar se quedan las dos posturas de siempre %s y el arma se guarda" % [j.repertorio.modos()], j.repertorio.modos() == [0, 1] and not j.arsenal.sable.visible and not j.arsenal.fusil.visible)
	j.pon_talentos(null)
	await _come("panal")


# ---------------------------------------------------------------- partida

func _partidas() -> void:
	Partida.archivo = "user://prueba_talentos_%d.json" % OS.get_process_id()
	Partida.borra()
	var p := Progreso.new(j)
	p.talentos.nivel = 30
	for id in ["pulso", "nudillos", "nudillos", "sable", "afilar"]:
		p.talentos.aprende(id)
	p.xp = 12.5
	_comprueba("guarda", Partida.guarda(p.a_datos()))
	var q := Progreso.new(j)
	q.de_datos(Partida.lee())
	_comprueba("y al cargar es lo mismo: nivel %d, %s, xp %.1f" % [q.talentos.nivel, q.talentos.rangos, q.xp], q.talentos.nivel == 30 and q.talentos.rangos == p.talentos.rangos and is_equal_approx(q.xp, 12.5))
	for roto in ["", "{", "[1, 2]", "{\"nivel\": \"treinta\", \"talentos\": 5}", "null", "{\"nivel\": -4, \"talentos\": {\"pulso\": 99}}"]:
		var f := FileAccess.open(Partida.archivo, FileAccess.WRITE)
		f.store_string(roto)
		f.close()
		q = Progreso.new(j)
		q.de_datos(Partida.lee())
		_comprueba("un archivo roto (%s) empieza de cero: nivel %d, %s" % [roto.left(24), q.talentos.nivel, q.talentos.rangos], q.talentos.nivel == 1 and q.talentos.rangos.is_empty())
	# lo ultimo se apunta en otro sitio al cerrar la pagina: manda el que se guardo despues, y si uno esta roto, el otro
	var vieja := '{"nivel": 3}'
	var archivo := '{"nivel": 5, "vez": 7}'
	var apunte := '{"nivel": 6, "vez": 8}'
	for c: Array in [[archivo, apunte, 6], [apunte, archivo, 6], [archivo, "", 5], ["", apunte, 6], [vieja, apunte, 6], [vieja, "", 3], ["{\"niv", apunte, 6], [archivo, "nada", 5], [archivo, archivo.replace("5", "4"), 5], ["", "", 0], ['{"nivel": 2, "vez": "x"}', archivo, 5]]:
		var ultima := int(Partida.la_ultima(c[0], c[1]).get("nivel", 0))
		_comprueba("entre el archivo %s y el apunte %s, el de nivel %d" % [c[0], c[1], ultima], ultima == c[2])
	var va: int = Partida.lee().get("vez", 0)
	Partida.guarda(p.a_datos())
	var sigue: int = Partida.lee().get("vez", 0)
	Partida.guarda(p.a_datos())
	_comprueba("cada guardado cuenta uno mas: %d, %d" % [sigue, int(Partida.lee()["vez"])], sigue > va and int(Partida.lee()["vez"]) == sigue + 1)
	var r := Progreso.new(j)
	r.guarda = true
	r.suma(5.0)
	var sitio := Partida.archivo
	Partida.archivo = "user://no_hay_tal_carpeta/partida.json"
	r.escribe()
	var pendiente: bool = r._sucio
	Partida.archivo = sitio
	r.escribe()
	_comprueba("si no se puede guardar no se da por guardado, y a la siguiente se guarda: %s, %.0f de experiencia" % [pendiente, float(Partida.lee().get("total", -1.0))], pendiente and not r._sucio and is_equal_approx(float(Partida.lee().get("total", -1.0)), r.total))
	var d := p.a_datos()
	d["talentos"]["desaparecido"] = 3
	q = Progreso.new(j)
	q.de_datos(d)
	_comprueba("un talento que ya no existe devuelve sus puntos: %d libres" % q.talentos.libres(), not q.talentos.rangos.has("desaparecido") and q.talentos.libres() == 29 - 5)
	_partida_vieja()
	q.talentos.reinicia()
	_comprueba("reiniciar devuelve los %d puntos" % q.talentos.libres(), q.talentos.libres() == 29)
	Partida.borra()
	_comprueba("y borrar la partida la quita", Partida.lee().is_empty())
	Partida.archivo = "user://partida.json"


## La de quien ya jugaba con el Temple de una sola rama: lo que sigue existiendo se queda y lo demas vuelve en puntos
func _partida_vieja() -> void:
	var vieja := {"version": 1, "nivel": 40, "xp": 3.0, "total": 9000.0, "talentos": {"pulso": 1, "nudillos": 5, "aguante": 5, "firme": 2, "caliente": 1, "voluntad": 4, "gancho": 1, "plantar": 1,
		"resuello": 3, "remate": 1, "cabezon": 4, "pisoton": 1, "contagio": 3, "hondo": 2, "corazonada": 1, "nimuerto": 1, "sable": 1, "afilar": 2}}
	var q := Progreso.new(j)
	q.de_datos(vieja)
	var t := q.talentos
	var malos := t.rangos.keys().filter(func(id: String) -> bool: return not Ramas.existe(id))
	_comprueba("una partida con el Temple de antes conserva %s y le vuelven %d puntos de 39" % [t.rangos, t.libres()],
		malos.is_empty() and t.nivel == 40 and t.libres() == 39 - t.gastados() and t.rango("pulso") == 1 and t.rango("nudillos") == 4 and t.rango("sable") == 1 and t.libres() >= 25)
	j.pon_talentos(t)
	_comprueba("   y se puede jugar con ella (%d de poder)" % j.poderio(), j.dotes != null and j.vida_maxima > 100.0)
	j.pon_talentos(null)


# ---------------------------------------------------------------- experiencia

func _experiencia() -> void:
	var p := Progreso.new(j)
	j.progreso = p
	j.pon_talentos(p.talentos)
	juego._enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(6, 0, 0))
	var muneco: Enemigo = juego.enemigos[-1]
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	muneco.recibe(10.0, Vector3.BACK)
	_comprueba("un muñeco no da experiencia (%.1f)" % p.total, p.total == 0.0)
	_coloca(1.2)
	var antes := p.total
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	m.recibe(1000.0, Vector3.BACK)
	Autoria.quita()
	_comprueba("tumbar a un raso da %.1f" % (p.total - antes), is_equal_approx(p.total - antes, Experiencia.vale(m.poderio(), j.poderio())))
	_comprueba("a un novato un raso le da %.1f y a uno de 500, %.1f; uno de 300 da %.0f" % [Experiencia.vale(7, 45), Experiencia.vale(7, 500), Experiencia.vale(300, 45)],
		Experiencia.vale(7, 500) < Experiencia.vale(7, 45) and Experiencia.vale(300, 45) > 5.0 * Experiencia.vale(7, 45))
	var subidas := []
	p.sube.connect(func(n: int) -> void: subidas.append(n))
	p.suma(Experiencia.pide(1) + Experiencia.pide(2) + 1.0)
	_comprueba("con lo justo sube dos niveles %s y tiene %d puntos" % [subidas, p.talentos.libres()], subidas == [3] and p.talentos.nivel == 3 and p.talentos.libres() == 2)
	var bajas := 0.0
	var nivel := 1
	var suma := 0.0
	while nivel < 11:
		bajas += 1
		suma += Experiencia.vale(7, FichaPoder.de_jugador(nivel, 5).poderio())
		while nivel < 11 and suma >= Experiencia.pide(nivel):
			suma -= Experiencia.pide(nivel)
			nivel += 1
	_comprueba("tumbando rasos: el primer talento a los %d y diez a los %d" % [ceili(Experiencia.pide(1) / Experiencia.RASO), bajas], bajas < 400)
	j.progreso = null
	j.pon_talentos(null)
	muneco.queue_free()
	m.queue_free()
	await _espera(3)
