class_name Abordaje
extends Control
## La pelea en la cubierta de un barco (Trafico), que empieza quien juega al saltar a ella. La pone Viaje, y guarda dormido el mar del que se viene. La tripulacion es la que es: estan todos en
## cubierta al subir, y el que cae no vuelve a salir. Son piratas al azar (Pirata), o los mismos de uniforme en la patrullera, en dos cuadrillas (Cuadrilla) como las de tierra: la de en medio
## defiende el barco en cuanto se sube; la de popa, con quien manda, sigue a lo suyo hasta que la molesten o hasta que de la otra quede uno. Y si no se les da, se les pasa. Quien manda es uno
## mas, algo mas fuerte: uno de renombre. Sin nadie en pie baja la bandera, se abre el cofre y en la plancha espera el barco. Antes tambien se puede volver por ella: eso es dejarlo, y el otro
## sigue su ruta con la gente que le quede.

signal acaba(gana: bool)       ## quien juega ha vuelto a la plancha

enum Fase { ENTRA, PELEA, GANADA }

const TINTA := Color(0.06, 0.05, 0.06)
const PLANCHA := 3.4           ## metros a ella a los que sale el boton
const SE_APARTA := 7.0         ## y los que hay que alejarse, recien llegado, para que salga
const A_SALVO := 1.6           ## segundos sin que nada lo hiera, al llegar y al ganar
const BAJA := 1.9              ## segundos que tarda la bandera
const BOTIN := 0.30            ## parte de un nivel que hay en el cofre: lo que paga un encargo (Encargos.PAGA)
const PASAN := 2               ## niveles que pueden sacarle a quien juega, como mucho
const MECE := 0.012            ## radianes que se balancea la vista: se esta en un barco

var juego: Node3D              ## principal.gd
var cual := ""                 ## Islas.CUBIERTAS
var mar: Mar                   ## dormido
var fase := Fase.ENTRA
var gente: Array[Pirata] = []  ## los que habia en pie al subir. El ultimo, quien manda
var cuadrillas: Array[Cuadrilla] = []
var bajas: Array[int] = []     ## el puesto de los que han caido, ahora o en otro abordaje al mismo barco (BarcoAjeno.bajas)
var semilla := 0               ## de aqui salen los que van: si se vuelve a abordar, son los mismos (BarcoAjeno.semilla)
var cofre: Cofre

var _puesto := {}              ## cada uno -> que numero hace en la tripulacion
var _acuden := false           ## los de popa ya han venido a ayudar
var _boton := BotonSitio.new()
var _llama: MeshInstance3D     ## la llamada que flota sobre la plancha al ganar
var _bandera: Bandera
var _apartado := false
var _t := 0.0
var _cuenta := Node2D.new()    ## una gorra por cada uno de la tripulacion: se apagan segun caen


## De que nivel es su gente: la de la isla a la que va el barco, sin pasar de PASAN mas que quien juega
static func nivel(hacia: String, suyo: int) -> Vector2i:
	var de_alli: Vector2i = Islas.ficha(hacia)["nivel"] if Islas.HECHAS.has(hacia) else Vector2i.ZERO
	if de_alli == Vector2i.ZERO and CartaDatos.ISLAS.has(hacia):
		de_alli = Vector2i(CartaDatos.ISLAS[hacia]["nivel"][0], CartaDatos.ISLAS[hacia]["nivel"][1])
	if de_alli == Vector2i.ZERO:
		de_alli = Vector2i(suyo - 1, suyo)
	return Vector2i(clampi(de_alli.x, 1, suyo + PASAN), clampi(de_alli.y, 1, suyo + PASAN))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boton.icono = juego.viaje._pinta_vela
	_boton.dice = "Volver al barco"
	_boton.pulsado.connect(func() -> void: acaba.emit(fase == Fase.GANADA))
	add_child(_boton)
	var f := Islas.ficha(cual)
	_embarca()
	cofre = Cofre.pon(juego, cual, f["botin"], f["botin_mira"], juego.jugador)
	cofre.botin = _cobra
	_bandera = Bandera.new(cual, int(f["zona"]))
	_bandera.position = f["bandera"]
	juego.add_child(_bandera)      # con el cofre, se va cuando se quita la cubierta
	_cuenta.draw.connect(_pinta_la_cuenta)
	add_child(_cuenta)
	resized.connect(_cuenta.queue_redraw)


## Cuantos lleva, entre las dos cuadrillas
static func son(cual_es: String) -> int:
	return (Islas.ficha(cual_es)["corros"] as Array).reduce(func(n: int, c: Array) -> int: return n + int(c[1]), 0)


## Salen todos de la semilla, tambien los que cayeron en otro abordaje, que ya no suben: asi los demas siguen siendo los que eran
func _embarca() -> void:
	var dado := RandomNumberGenerator.new()
	dado.seed = semilla
	var todos: Array[Pirata] = []
	var nombres := {}
	for i in son(cual):
		var manda := i == son(cual) - 1
		var m := Pirata.new(dado.randi(), _aspecto(dado, manda), manda)
		while nombres.has(m.nombre.get_slice(" ", 0)):
			m.otro_nombre()
		nombres[m.nombre.get_slice(" ", 0)] = true
		todos.append(m)
	var i := 0
	for corro: Array in Islas.ficha(cual)["corros"]:
		var c := Cuadrilla.new(juego.escenario.sitio_libre(corro[0], Cuadrilla.HUECO), dado)
		for k in int(corro[1]):
			var m := todos[i]
			if i in bajas:
				m.free()
			else:
				if _marina():
					m.nombre = "%s %s" % ["Cabo" if m.mando else "Marine", m.nombre.get_slice(" ", 0)]
				c.mete(m)
				gente.append(m)
				_puesto[m] = i
			i += 1
		c.coloca()
		for m: Pirata in c.suyos:
			juego.pon_pirata(m)
		cuadrillas.append(c)
		juego.poblacion.cuadrillas.append(c)      # la lleva como a las de tierra: charlan, cambian de sitio y sanan


func _marina() -> bool:
	return Islas.ficha(cual).has("marina")


## Como va cada uno: al azar, o de uniforme
func _aspecto(dado: RandomNumberGenerator, manda: bool) -> Dictionary:
	if not _marina():
		return Uniforme.pirata_al_azar(dado)
	return {"ropa": "cabo" if manda else "marine", "tinte": Marine.ROJO, "lleva": [], "arma": "sable" if manda or dado.randf() < 0.6 else "fusil"}


func muelle() -> Vector3:
	return Islas.ficha(cual)["muelle"]


## Se ha levantado el telon
func empieza() -> void:
	fase = Fase.PELEA
	juego.jugador.a_salvo = A_SALVO
	_defiende(cuadrillas[0])


## Los que quedan en pie
func quedan() -> int:
	return son(cual) - bajas.size()


## Se les ha subido uno al barco: van a por el
func _defiende(c: Cuadrilla) -> void:
	for m in c.en_pie():
		c.molesta(m, juego.jugador)


func _physics_process(dt: float) -> void:
	_t += dt
	if fase != Fase.PELEA:
		return
	for m in gente:
		if not m.en_pie() and not _puesto[m] in bajas:
			bajas.append(_puesto[m])
			_cuenta.queue_redraw()
	if quedan() <= 0:
		_gana()
	elif not _acuden and cuadrillas[0].en_pie().size() <= 1:
		_acuden = true
		_defiende(cuadrillas[1])


func _gana() -> void:
	fase = Fase.GANADA
	juego.jugador.a_salvo = A_SALVO      # que no lo tire al agua una bala que aun va por el aire
	juego.camara.sacude(0.06, 0.4)
	Sonido.toca("encargo")
	_bandera.baja(BAJA)
	_llama = Tablon.llamada()
	_llama.scale = Vector3.ONE * 1.35
	juego.add_child(_llama)
	await get_tree().create_timer(BAJA * 0.7).timeout
	if is_instance_valid(cofre):
		cofre.abre()


## Lo que habia dentro: experiencia como la de un encargo. Nada que no se pueda repetir
func _cobra() -> void:
	var p: Progreso = juego.jugador.progreso
	if p != null:
		var suyo: Vector2i = Islas.ficha(cual)["nivel"]
		p.botin(BOTIN * clampf((suyo.y + Encargos.DE_MAS) / p.talentos.nivel, 0.08, 1.0), "¡Cubierta limpia!", "El cofre de a bordo")


func _process(_dt: float) -> void:
	juego.camara.mece = MECE * (sin(_t * 0.85) + 0.35 * sin(_t * 1.9))
	var j: Jugador = juego.jugador
	var d := j.global_position - muelle()
	var lejos := Vector2(d.x, d.z).length()
	_apartado = _apartado or lejos > SE_APARTA or fase == Fase.PELEA and _t > 5.0 and not cuadrillas.any(func(c: Cuadrilla) -> bool: return c.enfadados())
	_boton.toca = fase != Fase.ENTRA and not juego.viaje.ocupado and (_apartado or fase == Fase.GANADA) and lejos < PLANCHA and j.en_pie() and not j.preso and not juego.minimapa.abierto
	if is_instance_valid(_llama):
		_llama.position = muelle() + Vector3.UP * (2.2 + 0.10 * sin(_t * 2.6))
		_llama.rotation.y = _t * 1.4


func _exit_tree() -> void:
	juego.camara.mece = 0.0


## Una gorra por cada puesto o, si no son marines, un panuelo de pirata; el ultimo, dorado, el de quien manda
func _pinta_la_cuenta() -> void:
	var n := son(cual)
	var alta := size.y > size.x
	var marina := _marina()
	var suyo := Color(0.30, 0.46, 0.80) if marina else Color(0.80, 0.28, 0.18)
	_cuenta.position = Vector2(size.x * 0.5, 336.0 if alta else 40.0)
	for i in n:
		var cae := i in bajas
		var c := Vector2((i - (n - 1) * 0.5) * 42.0, 0.0)
		var a := 0.30 if cae else 1.0
		var color := Escalafon.ORO if i == n - 1 else suyo
		_cuenta.draw_circle(c + Vector2(0.0, -4.0), 14.5, Color(TINTA, a))
		_cuenta.draw_rect(Rect2(c + Vector2(-16.0, -3.0), Vector2(32.0, 14.0)), Color(TINTA, a))
		if not marina:      # el nudo
			_cuenta.draw_colored_polygon(PackedVector2Array([c + Vector2(13.0, 1.0), c + Vector2(26.0, -7.0), c + Vector2(24.0, 14.0)]), Color(TINTA, a))
		if cae:
			continue
		_cuenta.draw_circle(c + Vector2(0.0, -4.0), 11.5, Color(0.99, 0.98, 0.95) if marina else color)
		_cuenta.draw_rect(Rect2(c + Vector2(-13.0, 0.0), Vector2(26.0, 8.0)), color if marina else color.darkened(0.22))
		if not marina:
			_cuenta.draw_colored_polygon(PackedVector2Array([c + Vector2(15.0, 1.0), c + Vector2(23.0, -3.0), c + Vector2(22.0, 9.5)]), color)


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and is_instance_valid(mar) and not mar.is_inside_tree():      # se cierra el juego a mitad: el mar dormido no cuelga de nadie
		mar.free()


## Lo leen las pruebas y la del navegador
func estado() -> Dictionary:
	var c := _boton.caja().get_center() / size if size.x > 0.0 else Vector2.ZERO
	return {"cual": cual, "fase": Fase.keys()[fase], "quedan": quedan(), "pelean": gente.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.en_pie() and not m.tranquilo()).size(), "cofre": is_instance_valid(cofre) and cofre.abierto,
		"boton": [snappedf(c.x, 0.0001), snappedf(c.y, 0.0001)] if _boton.visible else []}
