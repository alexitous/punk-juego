class_name Talentos
extends RefCounted
## Lo que ha aprendido un personaje: su nivel y los rangos de cada talento, y la suma de todo lo que dan. Lo que pasa en la pelea esta en Dotes.

signal cambia

const NIVEL_MAXIMO := 100

var nivel := 1:
	set(n):
		nivel = n
		cuerpo.al_nivel(n)
var cuerpo := Estadisticas.new()      ## vida, fuerza y velocidad: suben con el nivel
var rangos := {}                ## talento -> rangos aprendidos
var regalo := 0                 ## puntos que no vienen del nivel: uno por cada cofre abierto (Progreso.cofres)
var libre := false              ## ?talentos=libre: se aprende y se quita sin puntos ni orden

var _suma := {}                 ## clave -> total de lo que dan


## Sin nada: el juego de siempre
func vacio() -> bool:
	return nivel <= 1 and rangos.is_empty()


func rango(id: String) -> int:
	return rangos.get(id, 0)


func tiene(id: String) -> bool:
	return rangos.has(id)


## La suma de lo que dan sus talentos en esa clave
func v(clave: String) -> float:
	return _suma.get(clave, 0.0)


func puntos() -> int:
	return nivel - 1 + regalo


func gastados(rama: Script = null, grupo := "") -> int:
	var n := 0
	for id: String in rangos:
		if rama == null or Ramas.de(id) == rama and (grupo == "" or Ramas.grupo(id) == grupo):
			n += rangos[id]
	return n


func libres() -> int:
	return maxi(0, puntos() - gastados())


## Parte de la rama que tiene aprendida, de 0 a 1
func maestria(rama: Script) -> float:
	return clampf(float(gastados(rama)) / Ramas.caben(rama), 0.0, 1.0)


## Por que no se puede aprender un rango mas; vacio si se puede
func pega(id: String) -> String:
	var f := Ramas.ficha(id)
	var r := Ramas.de(id)
	if rango(id) >= Ramas.rangos(id):
		return "Ya lo tienes entero"
	if libre:
		return ""
	var otro: String = f.get("cierra", "")
	if otro != "" and tiene(otro):
		return "Elegiste %s: este camino está cerrado" % r.TALENTOS[otro]["nombre"]
	for p: String in f.get("pide", []):
		if not tiene(p):
			return "Antes tienes que aprender %s" % r.TALENTOS[p]["nombre"]
	var uno: Array = f.get("uno", [])
	if uno and not uno.any(func(p: String) -> bool: return tiene(p)):
		return "Antes tienes que aprender %s" % " o ".join(uno.map(func(p: String) -> String: return r.TALENTOS[p]["nombre"]))
	var suyo := Ramas.ficha_grupo(id)
	var otros: Dictionary = suyo.get("pide", {})
	for g: String in otros:
		var hacen: int = otros[g] - gastados(r, g)
		if hacen > 0:
			return "Gasta %d %s más en %s" % [hacen, "punto" if hacen == 1 else "puntos", Ramas.grupos(r)[g]["nombre"]]
	var faltan: int = suyo["filas"][f["sitio"].y] - gastados(r, Ramas.grupo(id))
	if faltan > 0:
		return "Gasta %d %s más en %s" % [faltan, "punto" if faltan == 1 else "puntos", suyo["nombre"] if suyo["nombre"] != "" else "esta rama"]
	if libres() <= 0:
		return "No te quedan puntos: pelea para subir de nivel"
	return ""


func aprende(id: String) -> bool:
	if not Ramas.existe(id) or pega(id) != "":
		return false
	var otro: String = Ramas.ficha(id).get("cierra", "")
	if otro != "":      # solo llega aqui con los dos en modo libre
		rangos.erase(otro)
	rangos[id] = rango(id) + 1
	rehace()
	return true


## Quita un rango (solo en modo libre)
func quita(id: String) -> bool:
	if not libre or not tiene(id):
		return false
	rangos[id] -= 1
	if rangos[id] <= 0:
		rangos.erase(id)
	rehace()
	return true


## Devuelve todos los puntos
func reinicia() -> void:
	rangos.clear()
	rehace()


func pon_nivel(n: int) -> void:
	nivel = clampi(n, 1, NIVEL_MAXIMO)
	rehace()


func rehace() -> void:
	_suma.clear()
	for id: String in rangos:
		var da: Dictionary = Ramas.ficha(id).get("da", {})
		for clave: String in da:
			_suma[clave] = _suma.get(clave, 0.0) + float(da[clave]) * rangos[id]
	cambia.emit()


## Aprende en ese orden todo lo que pueda, hasta quedarse sin puntos. Con {talento: rangos} se para en esos rangos. Para rivales, mandos y pruebas
func sigue_plan(plan: Array, tope := 999) -> int:
	var antes := gastados()
	for vuelta in 60:
		var algo := false
		for id: String in plan:
			while gastados() - antes < tope and pega(id) == "":
				rangos[id] = rango(id) + 1
				algo = true
		if not algo:
			break
	rehace()
	return gastados() - antes


## Una copia suelta, para calcular que pasaria
func copia() -> Talentos:
	var t := Talentos.new()
	t.nivel = nivel
	t.cuerpo = cuerpo.copia()
	t.libre = libre
	t.regalo = regalo
	t.rangos = rangos.duplicate()
	t.rehace()
	return t


# ---------------------------------------------------------------- guardar

func a_datos() -> Dictionary:
	return {"nivel": nivel, "cuerpo": cuerpo.a_datos(), "talentos": rangos.duplicate()}


## Lee lo guardado, con `regalo` ya puesto. Lo que ya no exista, sobre o no cumpla lo que pide se quita, y sus puntos vuelven solos: libres() se calcula restando
func de_datos(d: Dictionary) -> void:
	nivel = clampi(_entero(d.get("nivel", 1), 1), 1, NIVEL_MAXIMO)
	cuerpo.de_datos(d.get("cuerpo"), nivel)
	rangos.clear()
	var suyos: Variant = d.get("talentos", {})
	var quiere := {}
	if suyos is Dictionary:
		for id: Variant in suyos:
			if id is String and Ramas.existe(id):
				var n := clampi(_entero(suyos[id], 0), 0, Ramas.rangos(id))
				if n > 0:
					quiere[id] = n
	# se vuelven a aprender uno a uno, por el orden en que se abren
	for vuelta in 200:
		var algo := false
		for id: String in quiere:
			while rango(id) < quiere[id] and pega(id) == "":
				rangos[id] = rango(id) + 1
				algo = true
		if not algo:
			break
	rehace()


static func _entero(x: Variant, si_no: int) -> int:
	return int(x) if (x is int or x is float) and is_finite(float(x)) else si_no
