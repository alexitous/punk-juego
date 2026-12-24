class_name Estadisticas
extends RefCounted
## Vida, fuerza y velocidad de un personaje. Empiezan en 100 y crecen con las peleas: cada nivel reparte tres puntos entre las tres, la mayor parte por
## igual y el resto segun lo que se haya hecho para llegar a el. Pegar da fuerza; encajar golpes, vida; correr con el enemigo cerca, velocidad.
## La suma depende solo del nivel. Por eso la puntuacion de poder (FichaPoder.cuerpo) no cambia con el reparto.

const VIDA := &"vida"
const FUERZA := &"fuerza"
const VELOCIDAD := &"velocidad"
const CUALES: Array[StringName] = [VIDA, FUERZA, VELOCIDAD]
const NOMBRES := {VIDA: "Vida", FUERZA: "Fuerza", VELOCIDAD: "Velocidad"}

const POR_NIVEL := 3.0
const FIJA := 0.7              ## parte de lo de cada nivel que va a partes iguales
const TOPE := 150.0            ## puntos que caben en una; lo que sobre va a la que menos tenga
## lo que da cada punto: parte de la vida del principio, del dano y de lo que corre. Con los 150, corre diez veces mas que al empezar: 66 m/s
const DA := {VIDA: 0.036, FUERZA: 0.010, VELOCIDAD: 0.060}
const PRESTEZA := 0.0035       ## y lo que cada punto de velocidad adelanta los golpes, la punteria y las recargas. Mucho menos: a diez veces no se verian

var puntos := {VIDA: 0.0, FUERZA: 0.0, VELOCIDAD: 0.0}
var de_prueba := 0.0           ## con ?velocidad=10 corre eso, diga lo que diga su nivel


## Por cuanto se multiplica lo que tenia al empezar
func veces(cual: StringName) -> float:
	if cual == VELOCIDAD and de_prueba > 0.0:
		return de_prueba
	return 1.0 + float(DA[cual]) * float(puntos[cual])


## Como se ensena: 100 al empezar. La vida, la de verdad, sin contar los talentos
func ensena(cual: StringName) -> int:
	return roundi(100.0 * veces(cual))


## Lo deprisa que pega, apunta y recarga
func presteza() -> float:
	return 1.0 + PRESTEZA * float(puntos[VELOCIDAD])


func suma() -> float:
	return float(puntos[VIDA]) + float(puntos[FUERZA]) + float(puntos[VELOCIDAD])


static func pide(nivel: int) -> float:
	return POR_NIVEL * (nivel - 1)


## Un nivel mas. uso: cuanto ha hecho de cada cosa desde el anterior, {cual: cuanto}; vacio, a partes iguales
func sube(uso := {}) -> void:
	_echa(POR_NIVEL * FIJA, {})
	_echa(POR_NIVEL * (1.0 - FIJA), uso)


## Se queda con los puntos de ese nivel: los que falten, a partes iguales; si sobran, menos de todas
func al_nivel(nivel: int) -> void:
	var falta := pide(nivel) - suma()
	if falta > 0.001:
		_echa(falta, {})
	elif falta < -0.001:
		var k := pide(nivel) / suma()
		for c in CUALES:
			puntos[c] = float(puntos[c]) * k


## Todos los de ese nivel de una vez, con ese reparto. Para rivales, mandos y pruebas
func reparte(nivel: int, uso := {}) -> void:
	for c in CUALES:
		puntos[c] = 0.0
	for i in nivel - 1:
		sube(uso)


func copia() -> Estadisticas:
	var e := Estadisticas.new()
	e.puntos = puntos.duplicate()
	e.de_prueba = de_prueba
	return e


func _echa(cuanto: float, uso: Dictionary) -> void:
	var todo := 0.0
	for c in CUALES:
		todo += maxf(0.0, float(uso.get(c, 0.0)))
	var sobra := 0.0
	for c in CUALES:
		var va := cuanto * (maxf(0.0, float(uso.get(c, 0.0))) / todo if todo > 0.0 else 1.0 / CUALES.size())
		var cabe := minf(va, TOPE - float(puntos[c]))
		puntos[c] = float(puntos[c]) + cabe
		sobra += va - cabe
	while sobra > 0.0001:
		var menos := CUALES[0]
		for c in CUALES:
			if float(puntos[c]) < float(puntos[menos]):
				menos = c
		var cabe := minf(sobra, TOPE - float(puntos[menos]))
		if cabe <= 0.0:
			return
		puntos[menos] = float(puntos[menos]) + cabe
		sobra -= cabe


# ---------------------------------------------------------------- guardar

func a_datos() -> Dictionary:
	var d := {}
	for c in CUALES:
		d[String(c)] = snappedf(puntos[c], 0.01)
	return d


## Lee lo guardado. Una partida de antes de que hubiera estadisticas, o con numeros que no cuadran con su nivel, se queda con la suma que le toca
func de_datos(d: Variant, nivel: int) -> void:
	for c in CUALES:
		var x: Variant = d.get(String(c), 0.0) if d is Dictionary else 0.0
		puntos[c] = clampf(float(x), 0.0, TOPE) if (x is int or x is float) and is_finite(float(x)) else 0.0
	al_nivel(nivel)
