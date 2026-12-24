class_name Progreso
extends RefCounted
## La carrera de quien juega: la experiencia que gana peleando, los niveles que sube y la partida guardada. Los rivales no tienen: a ellos se les dan
## los talentos hechos.

signal sube(nivel: int)        ## ha subido de nivel
signal gana                    ## ha ganado experiencia

const GUARDA_CADA := 12.0      ## segundos entre dos guardados si solo ha cambiado la experiencia

var quien: Jugador
var talentos := Talentos.new()
var xp := 0.0                  ## la que lleva en este nivel
var total := 0.0               ## toda la que ha ganado
var guarda := false            ## se guarda la partida. En las pruebas y con ?nivel o ?talentos, no
var _sucio := false
var _hace := 0.0
var _choque_t := 0.0


func _init(j: Jugador) -> void:
	quien = j
	talentos.cambia.connect(func() -> void:
		_sucio = true
		_hace = GUARDA_CADA)


func hasta_subir() -> float:
	return Experiencia.pide(talentos.nivel) if talentos.nivel < Talentos.NIVEL_MAXIMO else 0.0


## Le ha quitado esa vida a un rival. Los munecos de entrenamiento y los senuelos no ensenan nada
func por_dano(e: Luchador, quita: float) -> void:
	if not e is Bot or quita <= 0.0:
		return
	var parte := Experiencia.POR_DANO * quita / e.vida_maxima + (0.0 if e.en_pie() else 1.0 - Experiencia.POR_DANO)
	suma(Experiencia.vale(e.poderio(), quien.poderio()) * parte)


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
		talentos.nivel += 1
	if talentos.nivel >= Talentos.NIVEL_MAXIMO:
		xp = 0.0
	if talentos.nivel != antes:
		talentos.rehace()
		sube.emit(talentos.nivel)
	gana.emit()


func paso(dt: float) -> void:
	_choque_t -= dt
	_hace += dt
	if _sucio and _hace >= GUARDA_CADA:
		escribe()


# ---------------------------------------------------------------- partida

func escribe() -> void:
	_hace = 0.0
	if guarda and _sucio:
		Partida.guarda(a_datos())
	_sucio = false


func a_datos() -> Dictionary:
	var d := talentos.a_datos()
	d["xp"] = snappedf(xp, 0.01)
	d["total"] = snappedf(total, 0.01)
	return d


func de_datos(d: Dictionary) -> void:
	talentos.de_datos(d)
	xp = _numero(d.get("xp", 0.0))
	total = _numero(d.get("total", 0.0))
	if talentos.nivel >= Talentos.NIVEL_MAXIMO:
		xp = 0.0
	elif xp >= Experiencia.pide(talentos.nivel):   # la curva ha cambiado de una version a otra
		suma(0.001)
	_sucio = false


static func _numero(x: Variant) -> float:
	return maxf(0.0, float(x)) if (x is int or x is float) and is_finite(float(x)) else 0.0
