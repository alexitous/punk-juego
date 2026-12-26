class_name MoldeGolpes
extends Tecnica
## Golpes de cerca encadenados, con un arma o con lo que sea: cada toque, el siguiente de `golpes`. Se vuelve hacia el rival, se echa encima, barre un arco y da a todos
## los que pille y a lo construido, haya alguien o no. Choca con los golpes y los disparos del otro.
## Cada golpe: {toma, ritmo, da (segundo del impacto), acaba (ya encadena), dano, empuje, alcance, cono (coseno), sacude y, si levanta, eleva}

const ASOMA := 0.15            ## segundos antes del impacto en que ya choca

var golpes: Array[Dictionary] = []
var busca := 3.8               ## metros a los que se vuelve hacia un rival
var cerca := 1.4               ## a los que se queda de el al echarse encima
var echa := 0.9                ## y lo mas que avanza
var encadena := 0.6
var anda := 0.35
var bajo := 1.8                ## diferencia de altura que perdona
var t := 0.0
var va_por := -1
var ficha: Choque.Ataque
var _dado := false
var _otro := false
var _pausa := 0.0
var _j: Jugador


func puede() -> bool:
	return lista and recarga <= 0.0


func pulsa(quien: Luchador) -> void:
	if activa:
		_otro = true
	else:
		_empieza(quien as Jugador, va_por + 1 if _pausa > 0.0 else 0)


func _empieza(j: Jugador, i: int) -> void:
	_j = j
	va_por = i % golpes.size()
	t = 0.0
	_dado = false
	_otro = false
	activa = true
	ficha = Choque.nuevo(j, id, _anula, Choque.GOLPE)
	var g := golpes[va_por]
	j.gesto(g["toma"], g.get("ritmo", 1.0))
	j.encara(busca)
	var b := j.blanco(busca)
	var falta := 0.10
	var hacia := j.global_basis.z
	if b != null:
		var d := Comun.llano(b.global_position - j.global_position)
		j._encarar = atan2(d.x, d.z)
		falta = clampf(d.length() - cerca, 0.04, echa)
		hacia = d.normalized() if d.length() > 0.05 else hacia
	j.empuje += hacia * sqrt(2.0 * Luchador.FRENA_EMPUJE * falta)
	_al_golpear(j, va_por)


## Empieza ese golpe
func _al_golpear(_j_: Jugador, _i: int) -> void:
	pass


## Le da a uno. d: hacia donde lo manda
func _da(_j_: Jugador, _e: Luchador, _i: int, _d: Vector3) -> void:
	pass


## El momento del impacto, con cuantos ha dado
func _pega(_j_: Jugador, _i: int, _cuantos: int) -> void:
	pass


## Lo que hace ese golpe
func _dano(_j_: Jugador, i: int) -> float:
	return golpes[i]["dano"]


func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	_dado = true
	if is_instance_valid(_j):
		Choque.recula(_j, punto)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		_pausa = maxf(0.0, _pausa - dt)
		return
	var j := quien as Jugador
	t += dt
	var g := golpes[va_por]
	if not _dado and t >= float(g["da"]) - ASOMA:
		ficha.arco(j.global_position, j.global_basis.z, float(g["alcance"]) + 0.1, g["cono"])
	if not _dado and t >= float(g["da"]):
		_dado = true
		if ficha.ahora():
			ficha.vivo = false
			_reparte(j, va_por)
	if t >= float(g["acaba"]):
		if _otro and j.puede_actuar():
			_empieza(j, va_por + 1)
		else:
			_acaba(j)


func _reparte(j: Jugador, i: int) -> void:
	var g := golpes[i]
	var frente := j.global_basis.z
	var alcance: float = g["alcance"]
	var tope := alcance
	var cuantos := 0
	for e in Comun.rivales(j):
		var d := Comun.llano(e.global_position - j.global_position)
		if absf(e.global_position.y - j.global_position.y) > bajo or d.length() > alcance + e.radio or (d.length() > 0.3 and d.normalized().dot(frente) < float(g["cono"])):
			continue
		if Barrera.detiene(j.get_tree(), j.pecho(), e.pecho(), 0.0, j, 1.0, ficha) != null:
			tope = minf(tope, d.length())
			continue
		d = d.normalized() if d.length() > 0.05 else frente
		cuantos += 1
		e.recibe(_dano(j, i), d, g["empuje"])
		if float(g.get("eleva", 0.0)) > 0.0:
			e.eleva(g["eleva"])
		_da(j, e, i, d)
	if cuantos == 0:      # que el arma no pase por una barrera, ni por una pared, como si no estuviera
		Barrera.detiene(j.get_tree(), j.pecho(), j.pecho() + frente * tope, 0.12, j, 1.0, ficha)
	j.camara.sacude(float(g.get("sacude", 0.02)) if cuantos > 0 else 0.006, 0.22)
	_pega(j, i, cuantos)


func _acaba(j: Jugador) -> void:
	activa = false
	_pausa = encadena
	j.deja_gesto(golpes[va_por]["toma"])
	_al_acabar(j)


func _al_acabar(_j_: Jugador) -> void:
	pass


func deja() -> void:
	if activa and is_instance_valid(_j):
		_acaba(_j)
	activa = false


func paso() -> float:
	return anda
