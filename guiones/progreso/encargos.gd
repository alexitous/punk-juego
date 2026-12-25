class_name Encargos
extends RefCounted
## Los encargos del tablon de las bases (Islas: `tablon`). Hay tres papeles; los que se cogen avanzan solos, se este donde se este, y se cobran en el acto, sin
## volver. El papel cumplido se cambia por otro, que sale de cuantos van hechos: la misma partida ve siempre los mismos. Quien empieza ya lleva uno, zarpar a
## Socaire, que es donde esta el tablon.
## Un encargo es un diccionario que va tal cual a la partida: tipo, isla ("" si vale cualquiera), rama (solo "manera"), n (cuantos hacen falta), va, cogido y
## parte: lo que paga, en niveles. 0.3 es el 30 % de lo que pida subir de nivel cuando se cumpla.

signal avanza                  ## ha cambiado algo de lo que se ve
signal cumple(e: Dictionary)

const PAPELES := 3
const SEGUNDOS := 45.0         ## los del encargo contra el reloj
const MANDO_DESDE := 8         ## nivel desde el que se piden mandos. Salen a partir del 6 (Escalafon.DESDE)
const PRIMERO := {"tipo": "llega", "isla": "socaire", "rama": "", "n": 1, "va": 0, "cogido": true, "parte": 0.35}
const PAGA := {"llega": 0.35, "tumba": 0.30, "seguidos": 0.35, "manera": 0.30, "deprisa": 0.35, "rompe": 0.20, "mando": 0.35, "cofre": 0.25, "dueno": 0.45, "faro": 0.30}
const RAMAS := {"cuerpo": ["A puñetazos", "a golpes, sin armas ni fruta"], "fruta": ["Con la fruta", "con la fruta"], "espadas": ["A espada", "con la espada"], "fuego": ["A tiros", "con el fusil"]}
const ARMAS := {"espadas": "sable", "fuego": "fusil"}      ## el talento que pone cada arma en la mano
const DE_MAS := 4.0            ## niveles por debajo del suyo en los que una isla aun le paga entero
const SE_ATREVE := 2           ## y los que puede llevarle de ventaja una isla para mandarlo a ella

var hechos := 0
var papeles: Array[Dictionary] = []

var _de: WeakRef               ## su Progreso, que es quien lo guarda a el: con una referencia normal no se soltarian nunca
var _reloj := 0.0
var _caidos: Array[float] = []      ## cuando ha tumbado a cada uno de los ultimos, para el encargo contra el reloj


func _init(p: Progreso) -> void:
	_de = weakref(p)
	empieza()


func empieza() -> void:
	hechos = 0
	papeles.assign([PRIMERO.duplicate()])
	while papeles.size() < PAPELES:
		papeles.append(_nuevo(papeles.size()))


func cogidos() -> Array[Dictionary]:
	return papeles.filter(func(p: Dictionary) -> bool: return p["cogido"])


func _nivel() -> int:
	return (_de.get_ref() as Progreso).talentos.nivel


func _cofres() -> Array:
	return (_de.get_ref() as Progreso).cofres


func _faros() -> Array:
	return (_de.get_ref() as Progreso).faros


func _duenos() -> Array:
	return (_de.get_ref() as Progreso).duenos


# ---------------------------------------------------------------- que se pide

## Las islas donde hay a quien tumbar
static func _con_enemigos() -> Array:
	return Islas.HECHAS.keys().filter(func(id: String) -> bool: return Islas.hecha(id) and int(Islas.ficha(id)["marines"]) > 0)


## Si puede llegar a esa isla: es del primer mar, o ya tiene todo lo que pide algun paso al suyo
func _alcanza(isla: String) -> bool:
	var mar := int(CartaDatos.ISLAS[isla]["zona"])
	var llaves := (_de.get_ref() as Progreso).llaves
	return mar == 0 or CartaDatos.PASOS.any(func(p: Dictionary) -> bool: return int(p["entre"][1]) == mar and p["llaves"].all(func(id: String) -> bool: return llaves.has(id)))


## Una isla muy por debajo de su nivel paga menos: alli los marines no suben con el
func _merece(isla: String) -> float:
	var suyo: Vector2i = Islas.ficha(isla)["nivel"] if isla != "" else Vector2i.ZERO
	return 1.0 if suyo == Vector2i.ZERO else clampf((suyo.y + DE_MAS) / _nivel(), 0.08, 1.0)


## A quien empieza no se le manda a donde lo van a tumbar: Cuartilla pide nivel 12
func _a_su_alcance(isla: String) -> bool:
	return (Islas.ficha(isla)["nivel"] as Vector2i).x <= _nivel() + SE_ATREVE


func _se_le_manda(isla: String) -> bool:
	return _alcanza(isla) and _a_su_alcance(isla)


## "A espada" y "A tiros", solo a quien lleva esa arma
func _lleva(rama: String) -> bool:
	return not ARMAS.has(rama) or (_de.get_ref() as Progreso).talentos.rango(ARMAS[rama]) > 0


func _nuevo(hueco: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([hechos, hueco, 57])
	var otros := papeles.filter(func(p: Dictionary) -> bool: return papeles.find(p) != hueco)
	var tipos := ["tumba", "seguidos", "manera", "deprisa", "rompe"]
	if _nivel() >= MANDO_DESDE:
		tipos.append("mando")
	var hechas := Islas.HECHAS.keys().filter(func(id: String) -> bool: return Islas.hecha(id) and _se_le_manda(id))
	var cerrados := hechas.filter(func(id: String) -> bool: return Islas.ficha(id).has("cofre") and not _cofres().has(id))
	if not cerrados.is_empty():
		tipos.append_array(["cofre", "cofre"])
	var en_pie := hechas.filter(func(id: String) -> bool: return Islas.ficha(id).has("dueno") and not _duenos().has(id) and _nivel() >= Islas.ficha(id)["nivel"].x - 1)
	if not en_pie.is_empty():
		tipos.append_array(["dueno", "dueno"])
	var apagados := hechas.filter(func(id: String) -> bool: return Islas.ficha(id).has("faro") and not _faros().has(id))
	if not apagados.is_empty():
		tipos.append_array(["faro", "faro"])
	tipos = tipos.filter(func(t: String) -> bool: return not otros.any(func(p: Dictionary) -> bool: return p["tipo"] == t))
	var tipo: String = tipos[r.randi() % tipos.size()]
	var islas := _con_enemigos().filter(_se_le_manda)
	var buenas := islas.filter(func(id: String) -> bool: return _merece(id) >= 0.5)
	if not buenas.is_empty():
		islas = buenas
	var sueltas := islas.filter(func(id: String) -> bool: return not otros.any(func(p: Dictionary) -> bool: return p["isla"] == id))
	if not sueltas.is_empty():
		islas = sueltas
	var isla: String = islas[r.randi() % islas.size()]
	var e := {"tipo": tipo, "isla": isla, "rama": "", "n": 1, "va": 0, "cogido": false, "parte": PAGA[tipo]}
	var pocos: bool = int(Islas.ficha(isla)["marines"]) < 3
	match tipo:
		"tumba":
			e["n"] = (6 if pocos else 8) + r.randi() % 5
		"seguidos":
			e["n"] = (5 if pocos else 6) + r.randi() % 4
		"manera":
			e["isla"] = ""
			var suyas := RAMAS.keys().filter(_lleva)
			e["rama"] = suyas[r.randi() % suyas.size()]
			e["n"] = 5 + r.randi() % 4
		"deprisa":
			e["n"] = 3 if pocos else 4
		"rompe":
			e["n"] = 12 + r.randi() % 9
		"mando":
			e["isla"] = ""
		"cofre":
			e["isla"] = cerrados[r.randi() % cerrados.size()]
		"dueno":
			e["isla"] = en_pie[r.randi() % en_pie.size()]
		"faro":
			e["isla"] = apagados[r.randi() % apagados.size()]
	if not tipo in ["cofre", "faro"]:
		e["parte"] = snappedf(PAGA[tipo] * _merece(e["isla"]), 0.001)
	return e


# ---------------------------------------------------------------- coger y dejar

func coge(i: int) -> void:
	if papeles[i]["cogido"]:
		return
	papeles[i]["cogido"] = true
	papeles[i]["va"] = 0
	avanza.emit()


func deja(i: int) -> void:
	papeles[i]["cogido"] = false
	papeles[i]["va"] = 0
	avanza.emit()


# ---------------------------------------------------------------- lo que va pasando

## La isla en la que se esta
static func aqui() -> String:
	return Escenario.actual.datos.id if is_instance_valid(Escenario.actual) and Escenario.actual.datos != null else ""


## En la cubierta de un barco no se esta en ninguna isla, pero su gente es la misma: valen los de tumbarla, sean de donde sean
func _vale_aqui(p: Dictionary) -> bool:
	var donde := aqui()
	return p["isla"] == "" or p["isla"] == donde or Islas.CUBIERTAS.has(donde) and p["tipo"] in ["tumba", "seguidos", "deprisa"] and Islas.tropa(p["isla"]) == Islas.tropa(donde)


## Ha tumbado a ese con algo de esa rama (Autoria)
func tumba(a: Luchador, rama: StringName) -> void:
	_caidos.append(_reloj)
	for p in cogidos():
		match p["tipo"]:
			"tumba", "seguidos":
				if _vale_aqui(p):
					_suma(p)
			"manera":
				if p["rama"] == String(rama):
					_suma(p)
			"mando":
				if a is Marine and (a as Marine).mando:
					_suma(p)
			"deprisa":
				if _vale_aqui(p):
					_contra_el_reloj(p)


func rompe() -> void:
	for p in cogidos():
		if p["tipo"] == "rompe" and _vale_aqui(p):
			_suma(p)


## Lo han tumbado a el
func cae() -> void:
	for p in cogidos():
		if p["tipo"] == "seguidos" and p["va"] > 0:
			p["va"] = 0
			avanza.emit()


func llega(isla: String) -> void:
	_caidos.clear()
	for p in cogidos():
		if p["tipo"] == "llega" and p["isla"] == isla:
			_suma(p)
	avanza.emit()      # los de esta isla se ven mas que los de las demas


## El de una isla cuyo cofre se abre sin haberlo cogido se quita: ya no se puede cumplir
func abre_cofre(isla: String) -> void:
	_una_vez("cofre", isla)


## Con su dueno, igual. Si se ha cogido despues de tumbarlo una vez, vale volver a hacerlo
func tumba_dueno(isla: String) -> void:
	_una_vez("dueno", isla)


func enciende_faro(isla: String) -> void:
	_una_vez("faro", isla)


func _una_vez(tipo: String, isla: String) -> void:
	for i in papeles.size():
		var p := papeles[i]
		if p["tipo"] == tipo and p["isla"] == isla:
			if p["cogido"]:
				_suma(p)
			else:
				papeles[i] = _nuevo(i)
				avanza.emit()


func paso(dt: float) -> void:
	_reloj += dt
	if _caidos.is_empty() or _reloj - _caidos[0] <= SEGUNDOS:
		return
	while not _caidos.is_empty() and _reloj - _caidos[0] > SEGUNDOS:
		_caidos.pop_front()
	for p in cogidos():
		if p["tipo"] == "deprisa":
			_contra_el_reloj(p)


func _contra_el_reloj(p: Dictionary) -> void:
	p["va"] = mini(_caidos.size(), p["n"])
	if p["va"] >= p["n"]:
		_caidos.clear()
		_acaba(p)
	else:
		avanza.emit()


func _suma(p: Dictionary) -> void:
	p["va"] += 1
	if p["va"] >= p["n"]:
		_acaba(p)
	else:
		avanza.emit()


func _acaba(p: Dictionary) -> void:
	var i := papeles.find(p)
	hechos += 1
	papeles[i] = _nuevo(i)
	cumple.emit(p)
	avanza.emit()


# ---------------------------------------------------------------- lo que se lee

static func _donde(e: Dictionary) -> String:
	return str(CartaDatos.ISLAS[e["isla"]]["nombre"]) if e["isla"] != "" else ""


static func titulo(e: Dictionary) -> String:
	match e["tipo"]:
		"llega":
			return "Zarpa a " + _donde(e)
		"tumba":
			return "Limpiar " + _donde(e)
		"seguidos":
			return "Sin caer ni una vez"
		"manera":
			return RAMAS[e["rama"]][0]
		"deprisa":
			return "Contra el reloj"
		"rompe":
			return "Hacer leña"
		"mando":
			return "Un pez gordo"
		"dueno":
			return "Quien manda en " + _donde(e)
		"faro":
			return "Una luz en " + _donde(e)
	return "Lo que esconde " + _donde(e)


static func texto(e: Dictionary) -> String:
	match e["tipo"]:
		"llega":
			return "Acércate al muelle, embarca y pon rumbo a %s." % _donde(e)
		"tumba":
			return "Tumba a %d %s en %s." % [e["n"], Islas.tropa(e["isla"]), _donde(e)]
		"seguidos":
			return "Tumba a %d %s en %s sin que te tumben a ti." % [e["n"], Islas.tropa(e["isla"]), _donde(e)]
		"manera":
			return "Tumba a %d enemigos %s. Vale en cualquier isla." % [e["n"], RAMAS[e["rama"]][1]]
		"deprisa":
			return "Tumba a %d %s en %d segundos en %s." % [e["n"], Islas.tropa(e["isla"]), roundi(SEGUNDOS), _donde(e)]
		"rompe":
			return "Rompe %d cosas en %s: cajas, barriles, vallas…" % [e["n"], _donde(e)]
		"mando":
			return "Tumba a un mando de la Marina. Llevan el pañuelo dorado."
		"dueno":
			var suyo: String = Islas.ficha(e["isla"]).get("dueno", {}).get("quien", "Quien manda")
			return "Tumba %s, en %s." % [Progreso.a_quien(suyo), _donde(e)]
		"faro":
			return "Zarpa a %s y enciende el faro." % _donde(e)
	return "Busca el cofre de %s y ábrelo." % _donde(e)


## El renglon que se ve jugando
static func corto(e: Dictionary) -> String:
	match e["tipo"]:
		"llega":
			return titulo(e)
		"tumba":
			return "%s en %s" % [Islas.tropa(e["isla"]).capitalize(), _donde(e)]
		"seguidos":
			return "Seguidos en %s" % _donde(e)
		"manera", "mando":
			return titulo(e)
		"deprisa":
			return "En %d s, %s" % [roundi(SEGUNDOS), _donde(e)]
		"rompe":
			return "Rotos en %s" % _donde(e)
		"dueno", "faro":
			return titulo(e)
	return "Cofre de %s" % _donde(e)


## Isla -> lo que se lleva entre manos en ella, para la carta de navegar
func por_islas() -> Dictionary:
	var d := {}
	for p in cogidos():
		if p["isla"] == "":
			continue
		var que: String = {"llega": "Te esperan", "cofre": "El cofre", "dueno": "Quien manda", "faro": "Encenderlo", "tumba": Islas.tropa(p["isla"]).capitalize(), "seguidos": "Seguidos", "rompe": "Rotos", "deprisa": "En %d s" % roundi(SEGUNDOS)}.get(p["tipo"], "")
		d.get_or_add(p["isla"], []).append(que if p["n"] == 1 else "%s %d/%d" % [que, p["va"], p["n"]])
	return d


# ---------------------------------------------------------------- partida

func a_datos() -> Dictionary:
	return {"hechos": hechos, "papeles": papeles.duplicate(true)}


## Lo que no se entienda, o pida ir a una isla que ya no este, se cambia por uno nuevo
func de_datos(d: Variant) -> void:
	empieza()
	if not d is Dictionary or not d.get("papeles") is Array:
		return
	hechos = int(clampf(_numero(d.get("hechos", 0)), 0.0, 1e9))
	var suyos: Array = d["papeles"]
	for i in PAPELES:      # primero los que valen, para que los nuevos no los repitan
		var p := _entiende(suyos[i]) if i < suyos.size() else {}
		papeles[i] = p if not p.is_empty() else {"tipo": "", "isla": "", "cogido": false}
	for i in PAPELES:
		if papeles[i]["tipo"] == "":
			papeles[i] = _nuevo(i)
	avanza.emit()


func _entiende(x: Variant) -> Dictionary:
	if not x is Dictionary or not PAGA.has(x.get("tipo")) or not x.get("isla") is String:
		return {}
	var e := {"tipo": x["tipo"], "isla": x["isla"], "rama": str(x.get("rama", "")), "n": int(clampf(_numero(x.get("n", 0)), 0.0, 999.0)), "va": 0, "cogido": x.get("cogido") == true,
		"parte": clampf(_numero(x.get("parte", 0.0)), 0.0, 0.5)}
	if e["n"] < 1 or (e["isla"] != "" and not Islas.hecha(e["isla"])) or (e["isla"] == "" and not e["tipo"] in ["manera", "mando"]) or (e["tipo"] == "manera" and (not RAMAS.has(e["rama"]) or not e["cogido"] and not _lleva(e["rama"]))):
		return {}
	if e["tipo"] == "cofre" and _cofres().has(e["isla"]) or e["tipo"] == "dueno" and (_duenos().has(e["isla"]) or not Islas.ficha(e["isla"]).has("dueno")) \
			or e["tipo"] == "faro" and (_faros().has(e["isla"]) or not Islas.ficha(e["isla"]).has("faro")):
		return {}
	if e["cogido"] and e["tipo"] != "deprisa":
		e["va"] = int(clampf(_numero(x.get("va", 0)), 0.0, e["n"] - 1.0))
	return e


static func _numero(x: Variant) -> float:
	return float(x) if (x is int or x is float) and is_finite(float(x)) else 0.0
