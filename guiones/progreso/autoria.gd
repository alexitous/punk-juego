class_name Autoria
extends RefCounted
## Quien esta pegando ahora mismo y con que. `recibe(cantidad, direccion, fuerza)` no lo dice, y son cien llamadas en sesenta archivos: aqui se sabe sin
## tocarlas. Lo apuntan los tres sitios por los que pasa todo golpe:
##  - Choque.Ataque.ahora(), que cada ataque pregunta justo antes de herir;
##  - Jugador, antes de mover cada una de sus tecnicas, y Repertorio, al lanzarla;
##  - y, si nadie ha dicho nada (un charco, una planta, un sol posado en el suelo), `busca` lo deduce: solo puede ser de alguien con fruta.

const FRUTA := &"fruta"
const CUERPO := &"cuerpo"       ## los golpes sin armas
const ESPADAS := &"espadas"
const FUEGO := &"fuego"
const ECO := "eco"              ## dano que sale de un talento y no de un golpe: no lo aumenta nada ni dispara otros talentos

## De que rama es lo que choca sin ser de una fruta
const SUELTOS := {"golpe": CUERPO, "golpelejos": CUERPO, "mandato": CUERPO, "gancho": CUERPO, "pisoton": CUERPO, "sable": ESPADAS, "carga": ESPADAS, "remolino": ESPADAS, "afondo": ESPADAS, "lunas": ESPADAS, "derodillas": ESPADAS, "arria": ESPADAS, "tensa": ESPADAS, "garfio": ESPADAS, "tajofinal": ESPADAS, "medialuna": ESPADAS,
	"bala": FUEGO, "culatazo": FUEGO, "perdigon": FUEGO}

static var rama := &""
static var id := ""
static var _quien: Variant = null       ## sin tipo: se puede haber borrado
static var _paso := -1
static var _nadie := -1                 ## paso en el que lo que pega no es de nadie: una casa que se cae


static func pon(quien: Luchador, rama_: StringName, id_: String) -> void:
	_quien = quien
	rama = rama_
	id = id_
	_paso = Engine.get_physics_frames()


static func quita() -> void:
	_quien = null
	_paso = -1
	_nadie = -1


## Lo que pega ahora no es de nadie, y que no se busque
static func nadie() -> void:
	quita()
	_nadie = Engine.get_physics_frames()


## Quien le pega ahora a esa victima; deja en `rama` y en `id` con que. null: no se sabe, o no es de nadie que gane experiencia
static func busca(victima: Luchador) -> Jugador:
	if _nadie == Engine.get_physics_frames():
		rama = &""
		id = ""
		return null
	if _paso == Engine.get_physics_frames() and is_instance_valid(_quien) and _quien.bando != victima.bando:
		return _quien as Jugador
	# algo que va por su cuenta y no choca: es de una fruta. Con un solo rival que tenga una, es suyo
	var suyos: Array[Jugador] = []
	for n in victima.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var j := n as Jugador
		if j != null and j.bando != victima.bando and j.repertorio.tiene_fruta():
			suyos.append(j)
	rama = FRUTA
	id = ""
	if suyos.size() > 1:
		return _el_mas_cerca(victima, suyos)
	return suyos[0] if suyos else null


## Con varios, el que tenga mas cerca de la victima algo suyo puesto en la escena
static func _el_mas_cerca(victima: Luchador, suyos: Array[Jugador]) -> Jugador:
	var mejor := suyos[0]
	var cuanto := INF
	for n in victima.get_parent().get_children():
		if not n is Node3D or n is Luchador:
			continue
		for que in [&"quien", &"duenno", &"de"]:
			if que in n:
				var suyo: Variant = n.get(que)
				if is_instance_valid(suyo) and suyo is Jugador and suyo in suyos:
					var d: float = (n as Node3D).global_position.distance_squared_to(victima.global_position)
					if d < cuanto:
						cuanto = d
						mejor = suyo
				break
	return mejor
