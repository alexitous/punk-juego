class_name Sonido
extends Node
## La unica puerta del sonido. El juego dice que ha pasado (`toca`, `golpe`, `lanza`...) y aqui se decide si se oye, con que toma, a cuanto y de que lado.
## Cuantas voces hay y cual se quita cuando no caben se lleva aqui, igual para todos; mezclar lo hace otro: en la web, web_sonido.js, con un mensaje por cuadro;
## fuera, unos AudioStreamPlayer con los mismos archivos. Sin pantalla (las pruebas) se hacen las cuentas y no suena nada.
## Que suena con cada habilidad, en SonidoHabilidades; los nombres que existen, en IndiceSonidos, que escribe el taller. Como se le pone sonido a algo: docs/SONIDO.md

enum { NADIE, WEB, MOTOR }

const VOCES := 20
const JUNTAS := 0.05           ## segundos en los que el mismo sonido no se oye mas de dos veces
const FLOJO := 0.03            ## lo que llega con menos volumen que esto ni se pide
const CERCA := 3.0             ## metros a los que todo suena entero
const TONO := 0.06             ## lo que cambia el tono de una vez a otra
const LADO := 0.75             ## lo mas que se va a un lado
const A_POR_MI := 0.85         ## lo que hace quien viene a por quien juega, al lado de lo suyo...
const AJENO := 0.42            ## ...y lo que hacen los demas entre ellos: se oye que se pelean, pero no tapa
const MEDIO := 0.09            ## parte de la vida a partir de la que un golpe ya no es flojo...
const FUERTE := 0.24           ## ...y a partir de la que es de los que pesan
const CRATERES := 0.3          ## segundos entre un crater y otro, si no es bastante mayor
## familia -> [metros a los que suena la mitad, por cuanto se multiplica]. La familia de cada nombre la dice el indice
const FAMILIAS := {
	"golpes": [11.0, 1.0], "rompe": [12.0, 1.0], "grande": [26.0, 1.0], "habilidad": [11.0, 0.8], "armas": [15.0, 1.0], "pasos": [5.0, 1.0], "cuerpo": [8.0, 1.0],
	"interfaz": [99.0, 1.0], "voces": [9.0, 1.0], "sitio": [20.0, 1.0],
}

static var uno: Sonido
static var efectos := true     ## lo que ha elegido quien juega (BotonSonido). Se guarda con la partida
static var con_musica := true
static var vibra := true
static var apunta := false     ## las pruebas: guarda en `apuntes` todo lo que se pide
static var apuntes: Array = []
static var faltan := {}        ## nombres que se han pedido y no existen
static var azar := RandomNumberGenerator.new()      ## el suyo: el del juego no se toca, y una pelea con semilla sale igual con sonido que sin el
static var cinta: Variant = null       ## las pruebas: con una lista aqui, [segundo, lo que se le mandaria a la pagina] de cada cuadro (prueba_graba)

var juego: Node3D
var salida := NADIE
var pedidos := 0               ## los que han sonado, desde el principio
var tirados := 0               ## y los que no han cabido, eran repetidos o quedaban lejos
var mensajes := 0

var _js: JavaScriptObject
var _altavoz: SonidoMotor
var _director: SonidoDirector
var _boton: BotonSonido
var _reloj := 1.0
var _cuadro := PackedStringArray()     ## lo que se manda al acabar este cuadro
var _fin := PackedFloat32Array()       ## de cada voz: cuando acaba, y lo fuerte que va
var _peso := PackedFloat32Array()
var _ultima := {}              ## nombre -> [cuando sono, cuantas veces en ese rato, que toma]
var _mira := -1                ## cuadro en que se miro donde estan el oido y la derecha
var _oido := Vector3.ZERO
var _ojo := Vector3.ZERO
var _derecha := Vector3.RIGHT
var _marchan: Array = []       ## habilidades en marcha: [tecnica, quien, lo suyo, cuando le toca repetirse]
var _topo := {}                ## barrera, o habilidad y momento -> cuando puede volver a sonar, y cuantas veces van
var _dice := PackedStringArray()       ## lo que suena en cada voz
var _vibro := 0.0
var _callo := 0.0
var _arrancado := false


## Lo pone principal, con la interfaz ya montada
static func pon(j: Node3D, capa: CanvasLayer) -> void:
	var s := Sonido.new()
	s.name = "Sonido"
	s.juego = j
	j.add_child(s)
	s._boton = BotonSonido.new()
	s._boton.juego = j
	capa.add_child(s._boton)


func _enter_tree() -> void:
	uno = self
	process_mode = Node.PROCESS_MODE_ALWAYS      # con el juego parado (los talentos, los encargos) la interfaz sigue sonando
	process_priority = 1000      # el ultimo: con todo lo del cuadro ya pedido


func _exit_tree() -> void:
	if uno == self:
		uno = null


func _ready() -> void:
	_fin.resize(VOCES)
	_peso.resize(VOCES)
	_dice.resize(VOCES)
	if OS.has_feature("web"):
		if JavaScriptBridge.eval("!!(window.sonido && window.sonido.hay)", true):
			_js = JavaScriptBridge.get_interface("sonido")
			salida = WEB
	elif DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy" and FileAccess.file_exists(SonidoMotor.ARCHIVO):
		_altavoz = SonidoMotor.new()
		add_child(_altavoz)
		salida = MOTOR
	_director = SonidoDirector.new()
	_director.s = self
	add_child(_director)


## Para la pagina: todo lo de un cuadro va junto, en un solo mensaje
func _manda(que: String) -> void:
	if salida == WEB or cinta != null:
		_cuadro.append(que)


# ---------------------------------------------------------------- pedir

## Suena eso. donde: en el mundo; sin decirlo, no viene de ningun sitio (la interfaz). fuerza: por cuanto se multiplica su volumen. tono: 1, el suyo
static func toca(nombre: String, donde := Vector3.INF, fuerza := 1.0, tono := 1.0) -> bool:
	return uno != null and efectos and uno._pide(nombre, donde, fuerza, tono)


## La musica de fondo: "tierra", "mar", "pelea" o "dueno"; "", ninguna. Cambia fundiendo. La va eligiendo SonidoDirector
static func musica(nombre: String) -> void:
	if uno != null:
		uno._director.suena(nombre)


## Lo que suena de continuo en un sitio (IndiceSonidos.BUCLES), a ese volumen; 0, se apaga
static func ambiente(nombre: String, volumen: float, tono := 1.0) -> void:
	if uno != null:
		uno._ambiente(nombre, volumen, tono)


static func tiembla(milisegundos: int) -> void:
	if uno != null and vibra:
		uno._tiembla(milisegundos)


func _pide(nombre: String, donde: Vector3, fuerza: float, tono: float) -> bool:
	if nombre == "":
		return false
	var f: Array = IndiceSonidos.SONIDOS.get(nombre, [])
	if f.is_empty():
		faltan[nombre] = int(faltan.get(nombre, 0)) + 1
		return false
	if salida == NADIE and OS.has_feature("web"):
		return false
	var suya: Array = FAMILIAS[f[2]]
	var vol := fuerza * float(suya[1])
	var lado := 0.0
	if donde.is_finite():
		if _mira != Engine.get_process_frames():
			_donde_esta()
		vol *= suya[0] / (suya[0] + maxf(0.0, _oido.distance_to(donde) - CERCA))
		var va := donde - _ojo
		lado = clampf(va.dot(_derecha) / maxf(va.length(), 2.5), -1.0, 1.0) * LADO
	if vol < FLOJO:
		tirados += 1
		return false
	vol = minf(vol, 1.0)
	var u: Array = _ultima.get(nombre, [-9.0, 0, -1])
	if _reloj - u[0] < JUNTAS:
		if u[1] >= 2:
			tirados += 1
			return false
		u[1] += 1
	else:
		u[0] = _reloj
		u[1] = 1
	var toma := azar.randi() % int(f[1])
	if toma == u[2] and f[1] > 1:      # dos veces seguidas la misma se nota
		toma = (toma + 1) % int(f[1])
	u[2] = toma
	_ultima[nombre] = u
	var peso := vol * float(f[4])
	var voz := _voz(peso)
	if voz < 0:
		tirados += 1
		return false
	tono *= azar.randf_range(1.0 - TONO, 1.0 + TONO) if f[2] != "interfaz" else 1.0
	_fin[voz] = _reloj + float(f[3]) / tono
	_peso[voz] = peso
	_dice[voz] = nombre
	pedidos += 1
	if apunta:
		apuntes.append([_reloj, nombre, vol, lado, tono, voz])
	_manda("t%d,%d,%d,%d,%d" % [int(f[0]) + toma, voz, vol * 1000.0, lado * 100.0, tono * 1000.0])
	if salida == MOTOR:
		_altavoz.toca(int(f[0]) + toma, voz, vol, tono, donde)
	return true


## Se calla lo que aun quede de eso: una carga que se suelta antes de tiempo
static func corta(nombre: String) -> void:
	if uno == null:
		return
	for i in VOCES:
		if uno._dice[i] == nombre and uno._fin[i] > uno._reloj:
			uno._fin[i] = uno._reloj
			uno._manda("x%d" % i)
			if uno.salida == MOTOR:
				uno._altavoz.calla(i)


## Una libre o, si no la hay, la de lo mas flojo, cuando lo nuevo lo es menos. -1: no cabe
func _voz(peso: float) -> int:
	var floja := -1
	var cuanto := peso
	for i in VOCES:
		if _fin[i] <= _reloj:
			return i
		if _peso[i] < cuanto:
			cuanto = _peso[i]
			floja = i
	return floja


## Se oye desde quien juega, y el lado lo dice la camara
func _donde_esta() -> void:
	_mira = Engine.get_process_frames()
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		_ojo = cam.global_position
		_derecha = cam.global_basis.x
	_oido = juego.jugador.global_position + Vector3.UP if juego.jugador.is_inside_tree() else _ojo


func _ambiente(nombre: String, volumen: float, tono: float) -> void:
	if apunta:
		apuntes.append([_reloj, "~" + nombre, volumen, 0.0, tono, -1])
	_manda("a%s,%d,%d" % [nombre, volumen * 1000.0, tono * 1000.0])
	if salida == MOTOR:
		_altavoz.ambiente(nombre, volumen, tono)


func _tiembla(milisegundos: int) -> void:
	if _reloj < _vibro:
		return
	_vibro = _reloj + 0.25
	_manda("v%d" % milisegundos)
	if salida == MOTOR and OS.has_feature("mobile"):
		Input.vibrate_handheld(milisegundos)


## Lo demas se aparta un instante, para que un golpe fuerte pese. No mas de tres veces por segundo: seguido seria un tartamudeo
func _aparta(cuanto: float, segundos: float) -> void:
	if _reloj < _callo:
		return
	_callo = _reloj + 0.33
	if apunta:
		apuntes.append([_reloj, "!", cuanto, 0.0, segundos, -1])
	_manda("c%d,%d" % [cuanto * 100.0, segundos * 1000.0])


## Los volumenes que ha elegido quien juega
static func volumenes() -> void:
	if uno == null:
		return
	uno._manda("o%d,%d" % [100 if efectos else 0, 100 if con_musica else 0])
	if uno.salida == MOTOR:
		uno._altavoz.volumenes(efectos, con_musica)
	uno._director.han_cambiado()


func _process(dt: float) -> void:
	_reloj += dt / maxf(Engine.time_scale, 0.05)
	if not _marchan.is_empty():
		_siguen()
	if salida == WEB and not _arrancado and juego.listo:      # ya se juega: ahora puede bajar lo suyo
		_arrancado = true
		_js.arranca(IndiceSonidos.VERSION)
	if not _cuadro.is_empty():
		mensajes += 1
		if salida == WEB:
			_js.cuadro(";".join(_cuadro))
		else:
			cinta.append([snappedf(_reloj, 0.001), ";".join(_cuadro)])
		_cuadro.clear()


# ---------------------------------------------------------------- una pelea

## Repertorio.lanza: alguien ha pulsado esa habilidad y ha salido
static func lanza(quien: Luchador, t: Tecnica) -> void:
	if uno == null or not efectos:
		return
	var suyo: Dictionary = SonidoHabilidades.TODAS.get(t.id, {})
	if apunta:
		apuntes.append([uno._reloj, "#lanza " + t.id, 0.0, 0.0, 0.0, -1])
	if suyo.has("pulsa"):
		toca(suyo["pulsa"], quien.pecho(), uno._importa(quien))
	if t.activa and (suyo.has("acaba") or suyo.has("cada") or suyo.has("corta")):
		uno._marchan.append([t, quien, suyo, uno._reloj + float((suyo.get("cada", ["", 99.0]) as Array).slice(1)[-1])])


## Choque.nuevo y Choque.suelto: el ataque sale de verdad (la bola, el tajo, la ola)
static func sale(x: Choque.Ataque) -> void:
	if uno == null or not efectos:
		return
	if apunta:
		apuntes.append([uno._reloj, "#sale " + x.id, 0.0, 0.0, 0.0, -1])
	var suyo: Dictionary = SonidoHabilidades.TODAS.get(x.id, {})
	if suyo.has("sale") and is_instance_valid(x.quien):
		var t := (x.quien as Jugador).repertorio.en_marcha() if x.quien is Jugador else null
		if t != null and SonidoHabilidades.TODAS.get(t.id, {}).get("calla", "") == x.id:
			return
		toca(uno._cual(suyo, "sale", x), x.quien.pecho(), uno._importa(x.quien))


## Choque.Ataque.ahora: va a herir en este instante, de o no de en alguien
static func cae(x: Choque.Ataque) -> void:
	if uno == null or not efectos:
		return
	if apunta:
		apuntes.append([uno._reloj, "#cae " + x.id, 0.0, 0.0, 0.0, -1])
	var suyo: Dictionary = SonidoHabilidades.TODAS.get(x.id, {})
	if suyo.has("cae"):
		var c := (x.a + x.b) * 0.5 if x.forma == Choque.TRAMO else x.a
		toca(uno._cual(suyo, "cae", x), Vector3(c.x, x.bajo + 0.5, c.y), uno._importa(x.quien) if is_instance_valid(x.quien) else 1.0)


## El que toca de esa habilidad en ese momento; "", ninguno: acaba de sonar (cinco fichas de una vez, una por oveja, son un solo ruido)
func _cual(suyo: Dictionary, cuando: String, x: Choque.Ataque) -> String:
	var clave := "%s%s%d" % [cuando, x.id, x.quien.get_instance_id() if is_instance_valid(x.quien) else 0]
	var u: Array = _topo.get(clave, [-9.0, 0])
	if _reloj - u[0] < float(suyo.get("hueco", 0.1)):
		return ""
	var van: int = 0 if _reloj - u[0] > 1.5 else u[1] + 1
	_topo[clave] = [_reloj, van]
	var que: Variant = suyo[cuando]
	return que if que is String else que[mini(van, (que as Array).size() - 1)]


## Cuanto se oye lo que hace ese, segun lo que le vaya en ello a quien juega
func _importa(quien: Luchador) -> float:
	var j: Jugador = juego.jugador
	return 1.0 if quien == j else (A_POR_MI if not quien is Bot or (quien as Bot).presa == j else AJENO)


## Las que siguen en marcha: lo que se repite y, al soltarlas, como acaban
func _siguen() -> void:
	for i in range(_marchan.size() - 1, -1, -1):
		var m: Array = _marchan[i]
		if not is_instance_valid(m[1]):
			_marchan.remove_at(i)
		elif not (m[0] as Tecnica).activa:
			_marchan.remove_at(i)
			if m[2].has("corta"):
				corta(m[2]["pulsa"])
			if m[2].has("acaba") and (m[1] as Luchador).is_inside_tree():
				toca(m[2]["acaba"], (m[1] as Luchador).pecho(), _importa(m[1]))
		elif _reloj >= m[3]:
			m[3] = maxf(m[3] + float(m[2]["cada"][1]), _reloj)
			toca(m[2]["cada"][0], (m[1] as Luchador).pecho(), _importa(m[1]))


## Luchador.recibe. Lo que pesa sale de la parte de la vida que quita, a quien lo recibe o a quien lo da: a un dueno, un mazazo le quita poco y suena igual
static func golpe(a: Luchador, de: Luchador, cuanto: float, empuja: float, id: String) -> void:
	if uno == null or not efectos or cuanto <= 0.0:
		return
	var parte := cuanto / maxf(a.vida_maxima, 1.0)
	if de != null:
		parte = maxf(parte, cuanto / maxf(de.vida_maxima, 1.0) * 0.8)
	parte += 0.012 * maxf(0.0, empuja - 3.0)
	var p := a.pecho()
	var mio: bool = a == uno.juego.jugador or de == uno.juego.jugador
	var suyo: Dictionary = SonidoHabilidades.TODAS.get(id, {})
	var k := 1.0 if mio else AJENO
	if apunta:
		apuntes.append([uno._reloj, "#da " + id, cuanto, parte, 0.0, -1])
	if suyo.has("da"):
		toca(suyo["da"], p, k)
	var tumba := a.vida <= cuanto and not a.retiene
	if a.encaja < 0.7:
		toca(SonidoHabilidades.CUBRE.get((a as Jugador).repertorio.id_fruta if a is Jugador else "", "golpe_bronce"), p, k)
	elif parte < MEDIO and not tumba:
		toca("golpe_flojo", p, k * (0.8 + 2.0 * parte))
	elif parte < FUERTE and not tumba:
		toca("golpe_medio", p, k * (0.75 + 1.1 * parte))
	else:
		if toca("golpe_fuerte", p, k * clampf(0.7 + 0.7 * parte, 0.8, 1.0)) and mio:
			uno._aparta(0.22, 0.09 + 0.12 * minf(parte, 0.5))
			if a == uno.juego.jugador:
				tiembla(28 if parte < 0.4 else 40)
	if tumba:
		toca("remate", p, k)
		if de == uno.juego.jugador:
			tiembla(22)


## Un talento, un arma o una armadura se ha quedado el golpe entero
static func para(a: Luchador) -> void:
	if uno != null:
		toca("parado", a.pecho())


## Barrera.detiene: un ataque da en algo que no lo deja pasar. A una pared, sin ficha, solo se la mira
static func topa(b: Barrera, punto: Vector3, fuerza: float, ficha: Choque.Ataque) -> void:
	if uno == null or not efectos or b is Muralla and ficha == null:
		return
	if uno._reloj < uno._topo.get(b.get_instance_id(), [0.0])[0]:      # un chorro da en cada paso
		return
	if uno._topo.size() > 60:
		uno._topo.clear()
	uno._topo[b.get_instance_id()] = [uno._reloj + 0.16, 0]
	if b is Muralla:
		toca("pared", punto, clampf(0.5 + 0.3 * fuerza, 0.5, 1.0))
	else:
		var f := (b.duenno as Jugador).repertorio.id_fruta if b.duenno is Jugador else ""
		toca(SonidoHabilidades.CUBRE.get(f, "golpe_cristal"), punto, clampf(0.6 + 0.3 * fuerza, 0.6, 1.0))


## Alguien se desploma
static func se_cae(l: Luchador) -> void:
	toca("cae", l.global_position)


# ---------------------------------------------------------------- lo que se rompe

const MATERIALES := ["barro", "madera", "tela", "hierro", "piedra", "planta", "saco", "aleteo"]      ## en el orden de Destrozos.De
const DE_CRISTAL := ["farola", "farol", "invernadero", "ventana", "vitrina", "escaparate", "botella", "lampara", "espejo"]
const DE_PAPEL := ["pliego", "papel", "cartel", "sobres", "libro", "cuaderno", "biombo", "farolillo"]


## Destrozos.rompe. talla: lo alto por lo ancho, en metros
static func rompe(de: int, nombre: String, donde: Vector3, talla: float) -> void:
	if uno == null or not efectos:
		return
	var que: String = MATERIALES[clampi(de, 0, MATERIALES.size() - 1)]
	if DE_CRISTAL.any(func(c: String) -> bool: return nombre.begins_with(c)):
		que = "vidrio"
	elif DE_PAPEL.any(func(c: String) -> bool: return nombre.begins_with(c)):
		que = "papel"
	if que == "madera" and talla > 1.6:
		que = "madera_grande"
	elif que == "piedra" and talla > 1.6:
		que = "piedra_grande"
	toca("rompe_" + que, donde, clampf(0.55 + 0.3 * talla, 0.55, 1.0), clampf(1.12 - 0.1 * talla, 0.8, 1.12))


## Destrozos._retumba: algo cae o revienta en el suelo y lo hunde esos metros
static func crater(donde: Vector3, r: float) -> void:
	if uno == null or r <= 0.5:
		return
	var u: Array = uno._topo.get("crater", [-9.0, 0.0])
	if uno._reloj - u[0] < CRATERES and r < u[1] + 0.8:
		return
	uno._topo["crater"] = [uno._reloj, r]
	if toca("crater", donde, clampf(0.2 + 0.17 * r, 0.3, 1.0), clampf(1.15 - 0.07 * r, 0.75, 1.1)) and r > 2.5 and uno._oido.distance_to(donde) < 12.0:
		tiembla(32)


## Explosion.estalla
static func explota(donde: Vector3, radio: float) -> void:
	if toca("explosion", donde, clampf(0.55 + 0.15 * radio, 0.6, 1.0), clampf(1.18 - 0.06 * radio, 0.8, 1.1)) and uno._oido.distance_to(donde) < 9.0:
		uno._aparta(0.3, 0.12)
		tiembla(30)


# ---------------------------------------------------------------- moverse

## Jugador._anima: `ritmo` son los ciclos de dos pasos por segundo. La cuenta se lleva en quien anda
static func anda(j: Jugador, ritmo: float, dt: float) -> void:
	if uno == null or not efectos or j.rapidez < 0.4:
		return
	var antes := j.pasos
	j.pasos = fmod(antes + absf(ritmo) * dt * 2.0, 1024.0)
	if int(antes) != int(j.pasos) and j.is_on_floor() and j._modelo.visible:
		uno._director.pisa(j)


## Jugador.gesto: los que se oyen
static func gesto(j: Jugador, toma: String) -> void:
	match toma:
		"rueda":
			toca("voltereta", j.global_position)
		"salto":
			toca("salto", j.global_position)
		"aterriza":
			toca("aterriza", j.global_position)


# ---------------------------------------------------------------- hablar

## Gente._di y Dueno: una silaba sin sentido por palabra, con la voz de cada uno
static func habla(quien: String, que: String, donde := Vector3.INF) -> void:
	if uno != null and efectos:
		uno._director.habla(quien, que, donde)


# ---------------------------------------------------------------- la partida

static func a_datos() -> Dictionary:
	return {"efectos": efectos, "musica": con_musica, "vibra": vibra}


static func de_datos(d: Variant) -> void:
	if d is Dictionary:
		efectos = bool(d.get("efectos", true))
		con_musica = bool(d.get("musica", true))
		vibra = bool(d.get("vibra", true))
	volumenes()


## Lo leen las pruebas del navegador
func estado() -> Dictionary:
	return {"salida": salida, "pedidos": pedidos, "tirados": tirados, "mensajes": mensajes, "efectos": efectos, "musica": con_musica, "vibra": vibra, "faltan": faltan.keys(), "suena": _director.puesta, "altavoz": _boton.estado()}
