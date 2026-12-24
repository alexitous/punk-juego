class_name Progreso
extends RefCounted
## La carrera de quien juega: la experiencia que gana peleando, los niveles que sube y la partida guardada. Los rivales no tienen: a ellos se les dan
## los talentos hechos.

signal sube(nivel: int)        ## ha subido de nivel
signal gana                    ## ha ganado experiencia
signal premia(dice: Array)     ## le han dado algo: titular, que es y de donde

const GUARDA_CADA := 12.0      ## segundos entre dos guardados si solo ha cambiado la experiencia
# lo que cuenta cada cosa para repartir las estadisticas al subir de nivel. Medido con `equilibrio ritmo`: en una pelea corriente, las tres parecido
const PEGAR := 0.5             ## por quitarle toda la vida a un rival
const ENCAJAR := 6.0           ## por perder la vida entera
const CORRER := 0.05           ## por metro andado con un rival cerca; quien corre diez veces mas, por cada diez metros
const RIVAL_CERCA := 14.0      ## metros

var quien: Jugador
var talentos := Talentos.new()
var xp := 0.0                  ## la que lleva en este nivel
var total := 0.0               ## toda la que ha ganado
var guarda := false            ## se guarda la partida. En las pruebas y con ?nivel o ?talentos, no
var _sucio := false
var _hace := 0.0
var _choque_t := 0.0
var isla := ""                 ## la ultima en la que ha desembarcado
var cofres: Array[String] = [] ## las islas cuyo cofre ha abierto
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
	if not e is Bot or quita <= 0.0:
		return
	var parte := Experiencia.POR_DANO * quita / e.vida_maxima + (0.0 if e.en_pie() else 1.0 - Experiencia.POR_DANO)
	_usa(Estadisticas.FUERZA, PEGAR * quita / e.vida_maxima)
	suma(Experiencia.vale(e.poderio(), quien.poderio()) * parte)
	if not e.en_pie():
		encargos.tumba(e, rama)


## Ha perdido esa vida
func por_encajar(quita: float) -> void:
	_usa(Estadisticas.VIDA, ENCAJAR * quita / quien.vida_maxima)
	if not quien.en_pie():
		encargos.cae()


## Lo que da un encargo cumplido
func _paga(e: Dictionary) -> void:
	var cuanta := roundf(float(e["parte"]) * Experiencia.pide(talentos.nivel)) if talentos.nivel < Talentos.NIVEL_MAXIMO else 0.0
	premia.emit(["¡Encargo cumplido!", Encargos.titulo(e), "+%d de experiencia" % cuanta if cuanta > 0.0 else ""])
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
		if n is Bot and n != quien and n.bando != quien.bando and n.en_pie() and n.global_position.distance_squared_to(quien.global_position) < RIVAL_CERCA * RIVAL_CERCA:
			return true
	return false


# ---------------------------------------------------------------- partida

func escribe() -> void:
	_hace = 0.0
	if guarda and _sucio:
		Partida.guarda(a_datos())
	_sucio = false


## Un punto de talento por el cofre de esa isla, una sola vez
func abre_cofre(cual: String) -> bool:
	if cofres.has(cual):
		return false
	cofres.append(cual)
	talentos.regalo = cofres.size()
	talentos.cambia.emit()
	_sucio = true
	escribe()
	premia.emit(["¡Un cofre!", "+1 punto de talento", "%d de %d islas" % [cofres.size(), CartaDatos.ISLAS.size()]])
	encargos.abre_cofre(cual)
	return true


## Ha desembarcado ahi: si se cierra el juego, volvera a esa isla
func llega_a(cual: String) -> void:
	isla = cual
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
	if not cofres.is_empty():
		d["cofres"] = cofres.duplicate()
	d["encargos"] = encargos.a_datos()
	return d


func de_datos(d: Dictionary) -> void:
	cofres.clear()
	var suyos: Variant = d.get("cofres", [])
	if suyos is Array:
		for id: Variant in suyos:
			if id is String and CartaDatos.ISLAS.has(id) and not cofres.has(id):
				cofres.append(id)
	talentos.regalo = cofres.size()      # antes que los talentos, que se vuelven a aprender con los puntos que haya
	talentos.de_datos(d)
	xp = _numero(d.get("xp", 0.0))
	total = _numero(d.get("total", 0.0))
	isla = str(d.get("isla", ""))
	encargos.de_datos(d.get("encargos"))      # despues del nivel y de los cofres: de ellos sale lo que se pide
	if talentos.nivel >= Talentos.NIVEL_MAXIMO:
		xp = 0.0
	elif xp >= Experiencia.pide(talentos.nivel):   # la curva ha cambiado de una version a otra
		suma(0.001)
	_sucio = false


static func _numero(x: Variant) -> float:
	return maxf(0.0, float(x)) if (x is int or x is float) and is_finite(float(x)) else 0.0
