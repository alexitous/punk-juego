class_name Progreso
extends RefCounted
## La carrera de quien juega: la experiencia que gana peleando, los niveles que sube y la partida guardada. Los rivales no tienen: a ellos se les dan
## los talentos hechos.

signal sube(nivel: int)        ## ha subido de nivel
signal gana                    ## ha ganado experiencia
signal premia(dice: Array)     ## le han dado algo: titular, que es y de donde
signal avisa(dice: Array)      ## no le han dado nada, pero hay algo que decirle, en los mismos tres renglones

const GUARDA_CADA := 12.0      ## segundos entre dos guardados si solo ha cambiado la experiencia
# lo que cuenta cada cosa para repartir las estadisticas al subir de nivel. Medido con `equilibrio ritmo`: en una pelea corriente, las tres parecido
const PEGAR := 0.5             ## por quitarle toda la vida a un rival
const ENCAJAR := 6.0           ## por perder la vida entera
const CORRER := 0.05           ## por metro andado con un rival cerca; quien corre diez veces mas, por cada diez metros
const RIVAL_CERCA := 14.0      ## metros
const MAPAS := {"cuartilla": [1, "encuadernadora"]}      ## isla -> el mar (CartaDatos.ZONAS) cuyo mapa dan en ella, y el vecino que lo da al hablarle: con el, la carta
                                                        ## dice donde hay cofres en ese mar
const POR_FARO := 0.5          ## la que da encender un faro
const POR_LLAVE := 0.5         ## y conseguir algo de lo que hace falta para cruzar a otro mar
const POR_DUENO := 0.5         ## parte de un nivel que da tumbar al dueno de una isla la primera vez, ademas de lo que valga la pelea

var quien: Jugador
var talentos := Talentos.new()
var xp := 0.0                  ## la que lleva en este nivel
var total := 0.0               ## toda la que ha ganado
var guarda := false            ## se guarda la partida. En las pruebas y con ?nivel o ?talentos, no
var _sucio := false
var _hace := 0.0
var _choque_t := 0.0
var isla := ""                 ## la ultima en la que ha desembarcado
var pisadas: Array[String] = [] ## y todas en las que ha desembarcado alguna vez
var cofres: Array[String] = [] ## las islas cuyo cofre ha abierto
var duenos: Array[String] = [] ## y aquellas a cuyo dueno ha tumbado
var faros: Array[String] = []  ## y las que tienen el faro encendido
var oidas := {}                 ## vecino -> la ultima charla suya que ha oido entera (Charlas.numero)
var llaves: Array[String] = [] ## y donde ha conseguido algo de lo que hace falta para cruzar a otro mar (Llave, CartaDatos.PASOS)
var mapas: Array[String]:       ## las islas en las que le han dado el mapa de otro mar (MAPAS)
	get:
		var l: Array[String] = []
		for id: String in MAPAS:
			if duenos.has(id) or oidas.has(MAPAS[id][1]):      # a quien ya habia tumbado a quien lo guardaba, tambien
				l.append(id)
		return l
var encargos: Encargos
var uso := {}                  ## lo que ha hecho desde que subio de nivel: estadistica -> cuanto
var _en_pelea := false         ## hay un rival cerca
var _mira_t := 0.0


func _init(j: Jugador) -> void:
	quien = j
	encargos = Encargos.new(self)
	encargos.cumple.connect(_paga)
	encargos.avanza.connect(func() -> void: _sucio = true)
	talentos.cambia.connect(func() -> void:
		_sucio = true
		_hace = GUARDA_CADA)


func hasta_subir() -> float:
	return Experiencia.pide(talentos.nivel) if talentos.nivel < Talentos.NIVEL_MAXIMO else 0.0


## Le ha quitado esa vida a un rival. Los munecos de entrenamiento y los senuelos no ensenan nada
func por_dano(e: Luchador, quita: float, rama := &"") -> void:
	if not e is Bot or e.de_papel or quita <= 0.0:
		return
	var parte := Experiencia.POR_DANO * quita / e.vida_maxima + (0.0 if e.en_pie() else 1.0 - Experiencia.POR_DANO)
	_usa(Estadisticas.FUERZA, PEGAR * quita / e.vida_maxima)
	suma(Experiencia.vale(e.poderio(), quien.poderio()) * parte * e.premia)
	if not e.en_pie():
		encargos.tumba(e, rama)


## Ha perdido esa vida
func por_encajar(quita: float) -> void:
	_usa(Estadisticas.VIDA, ENCAJAR * quita / quien.vida_maxima)
	if not quien.en_pie():
		encargos.cae()


## Lo que da un encargo cumplido
func _paga(e: Dictionary) -> void:
	botin(float(e["parte"]), "¡Encargo cumplido!", Encargos.titulo(e))


## Esa parte de un nivel, y nada mas: se puede repetir. Tambien es lo que hay en el cofre de un barco tomado en el mar (Abordaje)
func botin(parte: float, titulo: String, de: String) -> void:
	var cuanta := roundf(parte * Experiencia.pide(talentos.nivel)) if talentos.nivel < Talentos.NIVEL_MAXIMO else 0.0
	premia.emit([titulo, de, "+%d de experiencia" % cuanta if cuanta > 0.0 else ""])
	suma(cuanta)
	_sucio = true
	escribe()


func _usa(cual: StringName, cuanto: float) -> void:
	uso[cual] = uso.get(cual, 0.0) + cuanto


func por_choque(otro: Luchador) -> void:
	if otro is Bot and _choque_t <= 0.0:
		_choque_t = Experiencia.DESCANSA
		suma(Experiencia.vale(otro.poderio(), quien.poderio()) * Experiencia.POR_CHOQUE)


func suma(cuanta: float) -> void:
	if talentos.nivel >= Talentos.NIVEL_MAXIMO or cuanta <= 0.0:
		return
	xp += cuanta
	total += cuanta
	_sucio = true
	var antes := talentos.nivel
	while talentos.nivel < Talentos.NIVEL_MAXIMO and xp >= Experiencia.pide(talentos.nivel):
		xp -= Experiencia.pide(talentos.nivel)
		talentos.cuerpo.sube(uso)
		talentos.nivel += 1
		uso.clear()
	if talentos.nivel >= Talentos.NIVEL_MAXIMO:
		xp = 0.0
	if talentos.nivel != antes:
		talentos.rehace()
		sube.emit(talentos.nivel)
	gana.emit()


func paso(dt: float) -> void:
	encargos.paso(dt)
	_choque_t -= dt
	_hace += dt
	_mira_t -= dt
	if _mira_t <= 0.0:
		_mira_t = 0.3
		_en_pelea = _hay_rival()
	if _en_pelea and quien.rapidez > 0.5:
		_usa(Estadisticas.VELOCIDAD, CORRER * quien.rapidez / quien.velocidad * dt)
	if _sucio and _hace >= GUARDA_CADA:
		escribe()


func _hay_rival() -> bool:
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		if n is Bot and n != quien and n.bando != quien.bando and n.en_pie() and not (n as Bot).tranquilo() and n.global_position.distance_squared_to(quien.global_position) < RIVAL_CERCA * RIVAL_CERCA:
			return true
	return false


# ---------------------------------------------------------------- partida

func escribe() -> void:
	_hace = 0.0
	_sucio = guarda and _sucio and not Partida.guarda(a_datos())      # si no se ha podido, se vuelve a intentar dentro de GUARDA_CADA


## Un punto de talento por el cofre de esa isla, una sola vez
func abre_cofre(cual: String) -> bool:
	if cofres.has(cual):
		return false
	cofres.append(cual)
	_regala()
	_sucio = true
	escribe()
	premia.emit(["¡Un cofre!", "+1 punto de talento", "%d de %d islas" % [cofres.size(), CartaDatos.ISLAS.size()]])
	encargos.abre_cofre(cual)
	return true


## Un punto de talento y medio nivel por el dueno de esa isla, una sola vez
func tumba_dueno(cual: String, quien_es: String) -> bool:
	var nuevo := not duenos.has(cual)
	if nuevo:
		duenos.append(cual)
		_regala()
		premia.emit(["¡Has tumbado %s!" % a_quien(quien_es), "+1 punto de talento",
			"Y el mapa del %s" % CartaDatos.ZONAS[MAPAS[cual][0]]["nombre"] if MAPAS.has(cual) else str(CartaDatos.ISLAS[cual]["nombre"])])
		if talentos.nivel < Talentos.NIVEL_MAXIMO:
			suma(roundf(POR_DUENO * Experiencia.pide(talentos.nivel)))
	_sucio = true
	escribe()
	return nuevo


## "La pregonera" -> "a la pregonera"; "El cabo" -> "al cabo"
static func a_quien(nombre: String) -> String:
	return "al " + nombre.substr(3) if nombre.begins_with("El ") else "a " + nombre.left(1).to_lower() + nombre.substr(1)


## Enciende el faro de esa isla, una sola vez: medio nivel, y la carta ensena desde entonces lo que esconde cada una
func enciende_faro(cual: String) -> bool:
	if faros.has(cual):
		return false
	faros.append(cual)
	premia.emit(["¡El faro está encendido!", "Mira la carta de navegar:", "ya se ve lo que esconde cada isla"])
	if talentos.nivel < Talentos.NIVEL_MAXIMO:
		suma(roundf(POR_FARO * Experiencia.pide(talentos.nivel)))
	encargos.enciende_faro(cual)
	_sucio = true
	escribe()
	return true


## Lo que hay en esa isla y hace falta para cruzar a otro mar, una sola vez: medio nivel
func consigue(cual: String, titulo: String, dice: String) -> bool:
	if llaves.has(cual):
		return false
	llaves.append(cual)
	premia.emit([titulo, dice, str(CartaDatos.ISLAS[cual]["nombre"])])
	if talentos.nivel < Talentos.NIVEL_MAXIMO:
		suma(roundf(POR_LLAVE * Experiencia.pide(talentos.nivel)))
	_sucio = true
	escribe()
	return true


## Ha cambiado lo que quiere oir (BotonSonido)
func apunta_sonido() -> void:
	_sucio = true
	escribe()


## Ha oido entera esa charla de ese vecino: no la vuelve a anunciar
func oye(quien_es: String, cual: int) -> void:
	if oidas.get(quien_es, 0) == cual:
		return
	var tenia := mapas.size()
	oidas[quien_es] = cual
	_sucio = true
	if mapas.size() > tenia:
		for donde: String in MAPAS:
			if MAPAS[donde][1] == quien_es:
				premia.emit(["¡Te han dado un mapa!", "El %s, entero" % CartaDatos.ZONAS[MAPAS[donde][0]]["nombre"], "Míralo en la carta de navegar"])
		escribe()


## Isla -> lo que hay en ella, si se ha encendido algun faro: `cofre` y `dueno`, si aun quedan, y `dice`, para leerlo
func esconden() -> Dictionary:
	var d := {}
	for cual in mapas:
		_mapa_de(MAPAS[cual][0], d)
	if faros.is_empty():
		return d
	for id: String in Islas.HECHAS:
		if not Islas.hecha(id):
			continue
		var f := Islas.ficha(id)
		var l: Array[String] = []
		if f.has("cofre"):
			l.append("cofre ya abierto" if cofres.has(id) else "un cofre sin abrir")
		if f.has("dueno"):
			var suyo: String = f["dueno"]["quien"]
			l.append("has tumbado " + a_quien(suyo) if duenos.has(id) else "manda " + suyo.left(1).to_lower() + suyo.substr(1))
		if f.has("faro"):
			l.append("faro encendido" if faros.has(id) else "un faro apagado")
		if not l.is_empty():
			d[id] = {"cofre": f.has("cofre") and not cofres.has(id), "dueno": f.has("dueno") and not duenos.has(id), "dice": " · ".join(l)}
	return d


## Donde hay cofres en ese mar
func _mapa_de(zona: int, d: Dictionary) -> void:
	for id: String in Islas.HECHAS:
		if int(CartaDatos.ISLAS[id]["zona"]) == zona and Islas.hecha(id) and Islas.ficha(id).has("cofre"):
			d[id] = {"cofre": not cofres.has(id), "dueno": false, "de": "En el mapa", "dice": "cofre ya abierto" if cofres.has(id) else "un cofre sin abrir"}


## Los puntos que no vienen del nivel: uno por cofre y otro por dueno
func _regala() -> void:
	talentos.regalo = cofres.size() + duenos.size()
	talentos.cambia.emit()


## Ha desembarcado ahi: si se cierra el juego, volvera a esa isla
func llega_a(cual: String) -> void:
	isla = cual
	if not pisadas.has(cual):
		pisadas.append(cual)
	encargos.llega(cual)
	_sucio = true
	escribe()


## La pagina se cierra o se va a otra: no hay tiempo para el archivo. Aunque ya este escrito, puede que aun no haya llegado al disco. Si vuelve, seguira como siempre
func se_va() -> void:
	if guarda:
		Partida.apunta(a_datos())


func a_datos() -> Dictionary:
	var d := talentos.a_datos()
	d["xp"] = snappedf(xp, 0.01)
	d["total"] = snappedf(total, 0.01)
	if isla != "":
		d["isla"] = isla
	if not pisadas.is_empty():
		d["pisadas"] = pisadas.duplicate()
	if not cofres.is_empty():
		d["cofres"] = cofres.duplicate()
	if not duenos.is_empty():
		d["duenos"] = duenos.duplicate()
	if not faros.is_empty():
		d["faros"] = faros.duplicate()
	if not llaves.is_empty():
		d["llaves"] = llaves.duplicate()
	if not oidas.is_empty():
		d["oidas"] = oidas.duplicate()
	d["encargos"] = encargos.a_datos()
	d["sonido"] = Sonido.a_datos()
	return d


func de_datos(d: Dictionary) -> void:
	_islas_de(d.get("cofres"), cofres)
	_islas_de(d.get("duenos"), duenos)
	_islas_de(d.get("faros"), faros)
	_islas_de(d.get("llaves"), llaves)
	oidas.clear()
	if d.get("oidas") is Dictionary:
		for q: Variant in d["oidas"]:
			if q is String and Charlas.QUIENES.has(q) and (d["oidas"][q] is int or d["oidas"][q] is float):
				oidas[q] = int(d["oidas"][q])
	talentos.regalo = cofres.size() + duenos.size()      # antes que los talentos, que se vuelven a aprender con los puntos que haya
	talentos.de_datos(d)
	xp = _numero(d.get("xp", 0.0))
	total = _numero(d.get("total", 0.0))
	isla = str(d.get("isla", ""))
	_islas_de(d.get("pisadas"), pisadas)
	if CartaDatos.ISLAS.has(isla) and not pisadas.has(isla):      # una partida de antes de que se apuntaran
		pisadas.append(isla)
	Sonido.de_datos(d.get("sonido"))
	encargos.de_datos(d.get("encargos"))      # despues del nivel y de los cofres: de ellos sale lo que se pide
	if talentos.nivel >= Talentos.NIVEL_MAXIMO:
		xp = 0.0
	elif xp >= Experiencia.pide(talentos.nivel):   # la curva ha cambiado de una version a otra
		suma(0.001)
	_sucio = false


## Las que haya en esa lista, sin repetir y sin lo que no sea una isla
static func _islas_de(x: Variant, en: Array[String]) -> void:
	en.clear()
	if x is Array:
		for id: Variant in x:
			if id is String and CartaDatos.ISLAS.has(id) and not en.has(id):
				en.append(id)


static func _numero(x: Variant) -> float:
	return maxf(0.0, float(x)) if (x is int or x is float) and is_finite(float(x)) else 0.0
