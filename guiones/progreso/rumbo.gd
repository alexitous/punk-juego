class_name Rumbo
extends RefCounted
## Lo siguiente del camino principal: a que isla ir y a que. Sale de lo que lleva hecho la partida, asi que no se guarda. Se lee en un renglon, encima de los
## encargos (RenglonesEncargos) y en el mar (MandosMar), y la carta de navegar pone una estrella en esa isla.

## isla, la lista de Progreso que dice si ya esta hecho, a que se va, y si hace falta para cruzar a otro mar o volver de el. Lo que no, se salta cuando le queda pequeno.
## Una isla puede salir dos veces: por Yunque se pasa a conocer a la herrera y se vuelve con el cobre
const CAMINO := [
	["migas", "cofres", "busca el cofre", false],
	["faro_tuerto", "faros", "enciende el faro", false],
	["cascabel", "duenos", "la feria", false],
	["luna_nacar", "llaves", "la carta de mareas", true],
	["cuartilla", "duenos", "el mapa del otro mar", false],
	["quilla_vieja", "llaves", "una quilla para el barco", true],
	["fuerte_cerrojo", "llaves", "baja la cadena", true],
	["candil", "pisadas", "cruza La Bisagra", true],
	["ovillo", "duenos", "la sastra", false],
	["cubilete", "cofres", "el cofre del trile", false],
	["yunque", "duenos", "la herrera", false],
	["luna_cobre", "llaves", "corta el cobre", true],
	["yunque", "llaves", "forra el casco", true],
	["fuerte_aldaba", "llaves", "llama a la puerta", true],
	["vispera", "llaves", "clava tu remo", false],
	["sirga", "llaves", "pon en marcha los cables", true],
]
const SOBRA := 3               ## niveles por encima de los de la isla con los que ya no se le manda


## {} si aun lleva el primer encargo, que ya le dice adonde ir, o si no queda nada. `pronto`: esa isla aun no esta hecha. `pide`: el nivel, si va corto
static func siguiente(p: Progreso) -> Dictionary:
	if p.encargos.cogidos().any(func(e: Dictionary) -> bool: return e["tipo"] == "llega"):
		return {}
	for paso: Array in CAMINO:
		var isla: String = paso[0]
		if (p.get(paso[1]) as Array).has(isla):
			continue
		var nombre: String = CartaDatos.ISLAS[isla]["nombre"]
		if not Islas.hecha(isla):
			return {"isla": isla, "dice": "%s, muy pronto" % nombre, "pide": 0, "aqui": false, "pronto": true}
		var suyo: Vector2i = Islas.ficha(isla)["nivel"]
		if not paso[3] and p.talentos.nivel > suyo.y + SOBRA:
			continue
		if Encargos.aqui() == isla:
			return {"isla": isla, "dice": _aqui(isla, paso[2], p), "pide": 0, "aqui": true, "pronto": false}
		return {"isla": isla, "dice": "%s: %s" % [nombre, paso[2]], "pide": suyo.x if p.talentos.nivel < suyo.x else 0, "aqui": false, "pronto": false}
	return {}


## Ya en la isla, lo que toca hacer en ella: primero, quien manda
static func _aqui(isla: String, que: String, p: Progreso) -> String:
	var f := Islas.ficha(isla)
	if f.has("dueno") and not p.duenos.has(isla):
		return "Tumba " + Progreso.a_quien(f["dueno"]["quien"])
	return que.left(1).to_upper() + que.substr(1)
