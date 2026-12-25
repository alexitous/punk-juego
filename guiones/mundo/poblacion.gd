class_name Poblacion
extends Node
## Quien hay en la isla: gente normal (Paisano), que pasea, trabaja y charla, y piratas al azar (Pirata) en cuadrillas, que van a lo suyo y solo se defienden (Cuadrilla).
## Se sortea al llegar, y no entra nadie mas: el que cae no vuelve. Al volver a la isla hay otros.
## Islas: `piratas`, cuantos hay; `juntos`, los que van como mucho en una cuadrilla; `paisanos`, si no son los que salen de lo grande que es.

const CADA := 0.2                    ## segundos entre un repaso y el siguiente
const DESPIERTA := 46.0              ## metros a los que un pirata que va a lo suyo empieza a moverse...
const SE_VE := 58.0                  ## ...y a los que se le dibuja
const AL_LADO := 13.0                ## metros del muelle, y de quien juega, a los que nadie se pone de entrada
const LA_PRIMERA: Array[Vector2] = [Vector2(15.0, 27.0), Vector2(27.0, 42.0), Vector2(42.0, 60.0)]      ## y a los que esta la cuadrilla mas a mano: si no cabe, algo mas lejos
const SEPARADAS := 30.0              ## metros entre dos cuadrillas con los que ya no se busca mejor sitio
const HUECO := 1.7                   ## libres alrededor de donde se para una
const METROS := 700.0                ## metros cuadrados de isla por paisano...
const PAISANOS := Vector2i(6, 13)    ## ...entre estos
const JUNTA := 2.5                   ## segundos entre dos que se ponen a charlar
const RENOMBRE_DESDE := 7            ## nivel de la isla, o de quien juega donde no lo hay, desde el que alguno es de renombre

var juego: Node3D                    ## principal.gd
var cuadrillas: Array[Cuadrilla] = []
var paisanos: Array[Paisano] = []
var semilla := -1                    ## las pruebas la ponen

var _r := RandomNumberGenerator.new()
var _isla := ""
var _t := 0.0
var _junta := 0.0
var _frases: Array = []
var _nombres := {}


# ---------------------------------------------------------------- la gente

## Se ha puesto esa isla, con sus vecinos de siempre: ahora, los demas
func pon_isla(id: String) -> void:
	quita_isla()
	_isla = id
	_r.seed = semilla if semilla >= 0 else randi()
	if not Gente.tienen_cuerpo():
		return
	_frases = Charlas.de_paso(id)
	var f := Islas.ficha(id)
	var cuantos := int(f.get("paisanos", clampi(roundi(juego.escenario.pisable() / METROS), PAISANOS.x, PAISANOS.y)))
	var donde := _donde_hay_gente(f)
	var i := 0
	while i < cuantos:
		var p := _sitio_de(donde)
		if not p.is_finite():
			break
		var a := _uno(p, i)
		i += 1
		if i < cuantos and _r.randf() < 0.45:      # de dos en dos, y ya charlando
			var g := _r.randf() * TAU
			var q := p + Vector3(sin(g), 0.0, cos(g)) * Paisano.AL_HABLAR
			if juego.escenario.libre(q, Paisano.HUECO):
				a.charla(_uno(q, i), _r.randf_range(Paisano.CHARLA.x, Paisano.CHARLA.y))
				i += 1


func _uno(donde: Vector3, i: int) -> Paisano:
	var p := Paisano.new(Paisano.alguien(_r, (i + _r.randi_range(0, 1)) % 2 == 0, _nombres), donde, _r.randf() * TAU, self)
	p.name = "Paisano_%d" % i
	juego.add_child(p)
	paisanos.append(p)
	juego.gente.vecinos.append(p)
	return p


## Junto a los vecinos con nombre, el muelle, el tablon y la plaza es donde mas gente hay
func _donde_hay_gente(f: Dictionary) -> Array[Vector3]:
	var l: Array[Vector3] = []
	for v: Vecino in juego.gente.vecinos:
		l.append(v.position)
	for que: String in ["muelle", "tablon_ante", "pista"]:
		if f.has(que):
			l.append(f[que])
	return l


func _sitio_de(donde: Array[Vector3]) -> Vector3:
	if not donde.is_empty() and _r.randf() < 0.65:
		var p := sitio(donde[_r.randi() % donde.size()], Vector2(3.5, 17.0), Paisano.HUECO)
		if p.is_finite():
			return p
	return _donde_sea(Paisano.HUECO)


## Lo siguiente que dice uno de ellos: no se repite hasta que se acaban
func frase() -> String:
	if _frases.is_empty():
		_frases = Charlas.de_paso(_isla)
	return _frases.pop_at(_r.randi() % mini(_frases.size(), 8))      # las de la isla van delante: salen antes


# ---------------------------------------------------------------- los piratas

## Los de esta isla, repartidos en cuadrillas. La primera, no lejos de quien juega; las demas, por todas partes
func pon_piratas(cuantos: int) -> void:
	var f := Islas.ficha(_isla)
	var juntos := clampi(int(f.get("juntos", 3)), 1, 6)
	var suyo: Vector2i = f.get("nivel", Vector2i.ZERO)
	var tuyo: int = juego.jugador.talentos.nivel if juego.jugador.talentos != null else 1
	var sale := (suyo.y if suyo != Vector2i.ZERO else tuyo) >= RENOMBRE_DESDE and cuantos >= 5
	var cual := _r.randi() % cuantos if sale and cuantos > 0 else -1      # uno como mucho en cada visita
	var van := 0
	while van < cuantos:
		var n := mini(cuantos - van, _de_cuantos(juntos))
		var c := Cuadrilla.new(_lugar(), _r)
		cuadrillas.append(c)
		var suyos: Array[Pirata] = []
		for i in n:
			var b := Pirata.new(_r.randi(), _aspecto(f.get("arma", "")), van == cual)
			while _nombres.has(b.nombre):
				b.otro_nombre()
			_nombres[b.nombre] = true
			c.mete(b)
			suyos.append(b)
			van += 1
		c.coloca()
		for b in suyos:
			juego.pon_pirata(b)


## Uno al azar. En las islas en que todos llevan la misma arma, uno que pueda con ella: al grande, el fusil no le cabe
func _aspecto(arma: String) -> Dictionary:
	var d := Uniforme.pirata_al_azar(_r)
	for k in 20:
		if arma == "" or d["arma"] == arma:
			break
		d = Uniforme.pirata_al_azar(_r)
	return d


func _de_cuantos(juntos: int) -> int:
	return mini(juntos, [1, 2, 2, 3, 3, 4][_r.randi() % 6] if juntos < 5 else _r.randi_range(2, juntos))


func _lugar() -> Vector3:
	var otros: Array = cuadrillas.map(func(c: Cuadrilla) -> Vector3: return c.sitio)
	var aqui: Vector3 = juego.jugador.global_position
	if otros.is_empty():
		for tramo in LA_PRIMERA:
			var p := sitio(aqui, tramo, HUECO)
			if p.is_finite():
				return p
	var mejor := Vector3.INF
	var nota := -INF
	for k in 14:
		var p := _donde_sea(HUECO if k < 10 else 1.2)
		if not p.is_finite():
			continue
		var n := SEPARADAS
		for q: Vector3 in otros:
			n = minf(n, p.distance_to(q))
		if p.distance_to(aqui) < AL_LADO:
			n -= 40.0
		if n > nota:
			nota = n
			mejor = p
		if n >= SEPARADAS:
			break
	return mejor if mejor.is_finite() else juego.escenario.sitio_libre(aqui + Vector3(AL_LADO, 0.0, 0.0), 0.6)


## Los que siguen en pie
func quedan() -> int:
	return cuadrillas.reduce(func(n: int, c: Cuadrilla) -> int: return n + c.en_pie().size(), 0)


# ---------------------------------------------------------------- sitios

## Uno libre a esa distancia de otro, al que se llega andando; INF si no lo encuentra
func sitio(desde: Vector3, lejos: Vector2, hueco: float) -> Vector3:
	for k in 16:
		var a := _r.randf() * TAU
		var p := Vector3(desde.x, 0.0, desde.z) + Vector3(sin(a), 0.0, cos(a)) * _r.randf_range(lejos.x, lejos.y)
		if juego.escenario.libre(p, hueco) and not _ocupado(p):
			return p
	return Vector3.INF


## Como el anterior, pero alejandose de ahi
func lejos_de(que: Vector3, desde: Vector3, lejos: Vector2) -> Vector3:
	var d := desde - que if que.is_finite() else Vector3.BACK
	var a := atan2(d.x, d.z)
	for k in 14:
		var b := a + _r.randf_range(-0.5, 0.5) * (1.0 + 0.25 * k)
		var p := Vector3(desde.x, 0.0, desde.z) + Vector3(sin(b), 0.0, cos(b)) * _r.randf_range(lejos.x, lejos.y) * (1.0 - 0.04 * k)
		if juego.escenario.libre(p, Paisano.HUECO):
			return p
	return Vector3.INF


## Cualquiera de la isla
func _donde_sea(hueco: float) -> Vector3:
	var s: Rect2 = juego.escenario.datos.suelo
	for k in 90:
		var p := Vector3(_r.randf_range(s.position.x, s.end.x), 0.0, _r.randf_range(s.position.y, s.end.y))
		if juego.escenario.libre(p, hueco) and not _ocupado(p):
			return p
	return Vector3.INF


## Donde se embarca, se lee el tablon, se abre el cofre o se habla con un vecino no se planta nadie; ni en medio de una pelea
func _ocupado(p: Vector3) -> bool:
	var f := Islas.ficha(_isla)
	for que: String in ["muelle", "tablon_ante", "cofre", "faro", "taller"] + Llave.QUE.keys():
		if f.has(que) and (f[que] as Vector3).distance_squared_to(p) < 7.0:
			return true
	for v: Vecino in juego.gente.vecinos:
		if not v is Paisano and v.position.distance_squared_to(p) < 4.0:
			return true
	for c in cuadrillas:
		if c.sitio.distance_squared_to(p) < (180.0 if c.enfadados() else 12.0):
			return true
	return false


# ---------------------------------------------------------------- cada poco

func _process(dt: float) -> void:
	_t += dt
	if _t < CADA or _isla == "" or juego.escenario == null:
		return
	var paso := _t
	_t = 0.0
	var j: Jugador = juego.jugador
	for c in cuadrillas:
		c.paso(paso, sitio, j)
		for b in c.suyos:
			var lejos := b.global_position.distance_to(j.global_position)
			var fuera := not b.en_pie() and b.deshecho()
			b.visible = not fuera and lejos < SE_VE
			b.duerme(fuera or b.tranquilo() and lejos > DESPIERTA)
	_junta += paso
	if _junta > JUNTA:
		_junta = 0.0
		_pon_a_charlar(j.global_position)


## De vez en cuando, dos que estan cerca y no hacen nada
func _pon_a_charlar(aqui: Vector3) -> void:
	var l := paisanos.filter(func(p: Paisano) -> bool: return p.libre() and p.global_position.distance_to(aqui) < Vecino.DUERME)
	if l.size() < 2:
		return
	var a: Paisano = l[_r.randi() % l.size()]
	for b: Paisano in l:
		if b != a and b.global_position.distance_to(a.global_position) < 12.0:
			a.va_con(b)
			return


## Han tumbado a quien juega: los que quedaban, a lo suyo y enteros. Los que han caido no vuelven
func calma() -> void:
	for c in cuadrillas:
		c.calma()


## Se van los piratas (los nodos los quita principal.gd)
func se_van() -> void:
	cuadrillas.clear()


func quita_isla() -> void:
	_isla = ""
	_nombres.clear()
	cuadrillas.clear()
	paisanos.clear()


## Lo leen las pruebas del navegador
func estado() -> Dictionary:
	return {"piratas": quedan(), "de": cuadrillas.reduce(func(n: int, c: Cuadrilla) -> int: return n + c.suyos.size(), 0), "enfadados": cuadrillas.filter(func(c: Cuadrilla) -> bool: return c.enfadados()).size(),
		"cuadrillas": cuadrillas.size(), "paisanos": paisanos.size()}
