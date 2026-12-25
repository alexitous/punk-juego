class_name SonidoDirector
extends Node
## Lo que suena sin que nadie lo pida: la musica segun lo que este pasando, el ambiente del sitio, los pasos segun el suelo, las voces de los que hablan y los
## avisos de la partida, que oye por sus senales. Cuelga de Sonido y mira el juego cuatro veces por segundo, no en cada cuadro.

const CADA := 0.25
const PELIGRO := 15.0          ## metros a los que un rival que viene a por quien juega pone la musica de pelea...
const TARDA := 1.2             ## ...si dura este rato...
const SE_CALMA := 9.0          ## ...y los segundos sin nadie tras los que se quita
const ORILLA := 26.0           ## metros de tierra adentro a los que ya no se oye el mar
const ALTO := 3.0              ## a partir de esta altura se oye el viento
const CORRE_VIENTO := 1.7      ## y corriendo, a partir de tantas veces lo que corre cualquiera
const ORGANILLO := Vector2(31.0, 16.0)      ## el tiovivo de Cascabel
const TERCIO := 0.4            ## los pasos de los demas, al lado de los de quien juega

## La voz de cada uno: [timbre, tono, segundos por palabra]. Quien no esta aqui, la de en medio
const VOCES := {
	"encargado": ["voz_grave", 0.98, 0.18], "pregonera": ["voz_aguda", 1.16, 0.15], "cabo": ["voz_grave", 1.08, 0.14], "encuadernadora": ["voz_media", 1.02, 0.17], "comandante": ["voz_grave", 0.84, 0.21], "sereno": ["voz_grave", 0.94, 0.30],
	"barquero": ["voz_grave", 1.0, 0.16], "posadera": ["voz_media", 1.06, 0.13], "pescador": ["voz_grave", 0.9, 0.2], "mariscador": ["voz_grave", 1.12, 0.14], "globera": ["voz_aguda", 1.08, 0.12],
	"quincallera": ["voz_aguda", 0.94, 0.12], "carbonero": ["voz_grave", 1.02, 0.22],
	"farera": ["voz_media", 0.9, 0.17], "arqueologa": ["voz_media", 1.14, 0.14], "cartero": ["voz_grave", 1.18, 0.13], "maestra": ["voz_media", 0.86, 0.17], "desertor": ["voz_grave", 1.04, 0.19], "farolera": ["voz_aguda", 0.92, 0.15],
	"sastra": ["voz_media", 0.95, 0.14], "herrera": ["voz_media", 0.78, 0.16], "aprendiza": ["voz_aguda", 1.02, 0.12], "crupier": ["voz_grave", 1.10, 0.10], "apostador": ["voz_grave", 0.92, 0.26], "damista": ["voz_media", 0.84, 0.19], "trilera": ["voz_aguda", 0.98, 0.13],
	"minero": ["voz_grave", 0.78, 0.18], "alcaide": ["voz_grave", 0.90, 0.08], "capitan": ["voz_grave", 0.90, 0.08], "centinela": ["voz_grave", 1.12, 0.22], "artillera": ["voz_media", 0.96, 0.20], "capitana": ["voz_media", 0.90, 0.22], "cocinera": ["voz_media", 1.06, 0.18], "picador": ["voz_grave", 1.04, 0.28], "tendero": ["voz_grave", 0.87, 0.32], "cantinera": ["voz_media", 1.0, 0.14],
	"cribadora": ["voz_aguda", 0.90, 0.16], "mulero": ["voz_grave", 1.0, 0.24], "siguiente": ["voz_aguda", 0.88, 0.20], "engrasadora": ["voz_media", 1.10, 0.16],
}
const AVISOS := 5              ## colores de los que avisa un dueno, y su golpe de atencion

var s: Sonido
var puesta := ""               ## la musica que suena
var manda := ""                ## la que ha pedido otro con Sonido.musica(); "", elige el

var _t := 0.0
var _peligro := 0.0            ## segundos seguidos con alguien encima; en negativo, los que hace que no
var _calla := 0.0
var _volumen := {}             ## ambiente -> lo ultimo que se ha mandado
var _frase: Array = []         ## silabas por decir: [cuando, timbre, tono, donde]
var _reloj := 0.0
var _progreso: Progreso
var _oidos := {}               ## a quien se le ha cogido ya la senal
var _suelo := ""
var _gaviota := 6.0
var _cruje := 4.0
var _en_mar := false
var _choco := 0.0


func _process(dt: float) -> void:
	dt /= maxf(Engine.time_scale, 0.05)
	_reloj += dt
	while not _frase.is_empty() and _frase[0][0] <= _reloj:
		var q: Array = _frase.pop_front()
		Sonido.toca(q[1], q[3], q[4], q[2])
	_t -= dt
	if _t > 0.0:
		return
	_t = CADA
	_escucha()
	if Sonido.con_musica:
		_pon(_musica() if manda == "" else manda)
	if Sonido.efectos and s.juego.listo:
		_ambiente()


# ---------------------------------------------------------------- lo que avisa solo

## Una vez por cada uno: las senales que ya dan los demas
func _escucha() -> void:
	var j: Jugador = s.juego.jugador
	if j.progreso != null and j.progreso != _progreso:
		_progreso = j.progreso
		_progreso.sube.connect(func(_n: int) -> void: Sonido.toca("nivel"))
		_progreso.encargos.cumple.connect(func(_e: Dictionary) -> void: Sonido.toca("encargo"))
	if not _oidos.has("choque") and s.juego.choque != null:
		_oidos["choque"] = true
		s.juego.choque.chocan.connect(_chocan)
		j.cae.connect(_ha_caido)
		s.juego.viaje.desembarca.connect(func(_i: String) -> void: Sonido.toca("campana_barco", Vector3.INF, 0.7))
	var d: Duelo = s.juego.duelo
	if d != null and is_instance_valid(d.dueno) and not _oidos.has(d.dueno.get_instance_id()):
		_oidos[d.dueno.get_instance_id()] = true
		d.dueno.canta.connect(_canta.bind(d.dueno, str(Islas.ficha(d.isla)["dueno"]["es"])))
		d.dueno.cambia_de_fase.connect(func(_f: int) -> void: Sonido.toca("fase", d.dueno.pecho() if is_instance_valid(d.dueno) else Vector3.INF))


## Dos ataques se han encontrado
func _chocan(a: Choque.Ataque, b: Choque.Ataque, gana: Choque.Ataque, punto: Vector3) -> void:
	if _reloj < _choco:
		return
	_choco = _reloj + 0.12
	var poder := maxi(a.poder, b.poder)
	Sonido.toca("choque_empate" if gana == null else "choque", punto, clampf(0.55 + 0.05 * poder, 0.55, 1.0), clampf(1.1 - 0.02 * poder, 0.85, 1.1))


func _ha_caido() -> void:
	_calla = _reloj + 4.5
	_pon("")
	Sonido.toca("derrota")
	Sonido.tiembla(40)


## Un dueno canta: con color, viene un ataque, y cada color tiene su golpe de atencion. En blanco es charla
func _canta(que: String, tinte: Color, _dura: float, d: Dueno, quien: String) -> void:
	if tinte != Dueno.NEUTRO:
		var cual := Dueno.TINTES.find(tinte)
		Sonido.toca("aviso_%d" % (cual if cual >= 0 else int(tinte.h * 97.0) % AVISOS), d.pecho())
	habla(quien, que, d.pecho())


# ---------------------------------------------------------------- las voces

## Una silaba por palabra, ocho como mucho, y sube al final si pregunta o grita
func habla(quien: String, que: String, donde: Vector3) -> void:
	var v: Array = VOCES.get(quien, ["voz_media", 1.0, 0.16])
	_frase.clear()
	var palabras := que.split(" ", false)
	var n := mini(palabras.size(), 8)
	var sube := que.ends_with("!") or que.ends_with("?") or que.begins_with("¡")
	var t := _reloj + 0.05
	for i in n:
		var u := float(i) / maxf(1.0, n - 1.0)
		var tono: float = v[1] * (1.0 + (0.10 * u if sube else -0.08 * u) + Sonido.azar.randf_range(-0.05, 0.05))
		_frase.append([t, v[0], tono, donde, 0.9 if i == 0 else 0.75])
		t += float(v[2]) * (0.75 + 0.07 * minf(palabras[i].length(), 9.0))


# ---------------------------------------------------------------- la musica

## La ha pedido alguien; "" la suelta y vuelve a elegir el
func suena(nombre: String) -> void:
	manda = nombre
	_pon(nombre if nombre != "" else _musica())


func han_cambiado() -> void:
	if not Sonido.con_musica:
		_pon("")
	if not Sonido.efectos:
		for n: String in _volumen.keys():
			_volumen.erase(n)
			s._ambiente(n, 0.0, 1.0)


func _musica() -> String:
	if _reloj < _calla:
		return ""
	var g := s.juego
	if g.viaje.mar != null:
		return "mar"
	if g.escenario == null or not g.listo:
		return puesta
	if g.duelo != null and g.duelo.fase == Duelo.Fase.PELEA:
		return "dueno"
	var hay := false
	var j: Jugador = g.jugador
	for b: Bot in g.bots:
		if is_instance_valid(b) and b.pelea and b.en_pie() and b.presa == j and b.global_position.distance_to(j.global_position) < PELIGRO:
			hay = true
			break
	_peligro = maxf(0.0, _peligro) + CADA if hay else minf(0.0, _peligro) - CADA
	if puesta == "pelea":
		return "pelea" if _peligro > -SE_CALMA else "tierra"
	return "pelea" if _peligro > TARDA else "tierra"


func _pon(nombre: String) -> void:
	if nombre == puesta or nombre != "" and not Sonido.con_musica:
		return
	puesta = nombre
	if Sonido.apunta:
		Sonido.apuntes.append([s._reloj, "@" + nombre, 1.0, 0.0, 1.0, -1])
	s._manda("m" + nombre)
	if s.salida == Sonido.MOTOR:
		s._altavoz.musica(nombre)


# ---------------------------------------------------------------- el sitio

func _ambiente() -> void:
	var g := s.juego
	var j: Jugador = g.jugador
	var quiere := {}
	var mar: Mar = g.viaje.mar
	var p := j.global_position
	if mar != null and mar.barco != null:
		var corre := clampf(mar.vel.length() / Mar.TOPE, 0.0, 1.0)
		quiere["mar_abierto"] = [0.36, 1.0]      # el agua es ruido seguido: algo por debajo de la musica
		quiere["barco_agua"] = [0.18 + 0.36 * corre, 0.85 + 0.3 * corre]
		_cruje -= CADA
		if _cruje <= 0.0:
			_cruje = Sonido.azar.randf_range(3.0, 8.0)
			Sonido.toca("barco_cruje" if Sonido.azar.randf() < 0.65 else "vela", Vector3.INF, 0.5 + 0.5 * corre)
		if not _en_mar:
			Sonido.toca("campana_barco", Vector3.INF, 0.8)
	elif g.escenario != null:
		var agua := SonidoSuelos.orilla(g.viaje.aqui(), p)
		if agua < ORILLA:
			quiere["mar_orilla"] = [0.85 * pow(1.0 - agua / ORILLA, 1.4), 1.0]
		if p.y > ALTO:
			quiere["viento"] = [clampf((p.y - ALTO) / 9.0, 0.15, 0.9), 1.0]
		if g.viaje.aqui() == "cascabel":
			quiere["organillo"] = [clampf(1.0 - Vector2(p.x, p.z).distance_to(ORGANILLO) / 75.0, 0.12, 0.7), 1.0]
	_en_mar = mar != null
	var veces := j.rapidez / Jugador.CORRE
	if veces > CORRE_VIENTO:
		quiere["viento"] = [clampf(0.18 + 0.35 * log(veces / CORRE_VIENTO), 0.15, 0.85), clampf(0.85 + 0.05 * veces, 0.85, 1.35)]
	_gaviota -= CADA
	if _gaviota <= 0.0:
		_gaviota = Sonido.azar.randf_range(9.0, 24.0)
		if _en_mar or quiere.has("mar_orilla") and quiere["mar_orilla"][0] > 0.12:
			var a := Sonido.azar.randf() * TAU
			Sonido.toca("gaviota", p + Vector3(cos(a) * 16.0, 9.0, sin(a) * 16.0), 0.9)
	for n: String in IndiceSonidos.BUCLES:
		var v: Array = quiere.get(n, [0.0, 1.0])
		var antes: float = _volumen.get(n, 0.0)
		if v[0] == antes or v[0] > 0.0 and antes > 0.0 and absf(v[0] - antes) < 0.03 and n != "viento":
			continue
		if v[0] > 0.0:
			_volumen[n] = v[0]
		else:
			_volumen.erase(n)
		s._ambiente(n, v[0], v[1])


## Un pie de alguien toca el suelo
func pisa(j: Jugador) -> void:
	var mio: bool = j == s.juego.jugador
	if not mio and j.global_position.distance_squared_to(s.juego.jugador.global_position) > 150.0:
		return
	var fuerza := 0.45 + 0.55 * minf(1.0, j.rapidez / Jugador.CORRE)
	Sonido.toca("paso_" + SonidoSuelos.de(s.juego.viaje.aqui(), j.global_position), j.global_position, fuerza if mio else fuerza * TERCIO)
