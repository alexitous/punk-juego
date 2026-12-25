class_name Abordaje
extends Control
## La pelea en la cubierta de un barco que ha salido al paso (Encuentro). La pone Viaje, y guarda dormido el mar del que se viene. A bordo van unos rasos y quien los manda (Islas.CUBIERTAS),
## en dos tandas: los que esperan en cubierta y, cuando de esos queda uno, quien manda con los que faltan, por la puerta de popa. Sin nadie en pie baja la bandera, se abre el cofre y en la
## plancha espera el barco. Antes tambien se puede volver por ella, pero eso es dejarlo: la patrullera se va como si hubiera ganado, y no se pierde nada.

signal acaba(gana: bool)       ## quien juega ha vuelto a la plancha

enum Fase { ENTRA, PELEA, GANADA }

const TINTA := Color(0.06, 0.05, 0.06)
const QUEDA_UNO := 1           ## los que quedan en pie de la primera tanda cuando sale la segunda
const EN_FILA := 0.8           ## segundos entre uno y el siguiente, que salen por la misma puerta
const DE_CUANTOS := 2.0        ## un marine descansa entre golpe y golpe lo justo para que vengan de tres en tres (CabezaMarine): siendo mas, a proporcion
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
var gente: Array[Marine] = []
var jefe: Marine               ## quien los manda; null hasta que sale
var caidos := 0
var cofre: Cofre

var _por_salir := 0            ## rasos que faltan por salir, en la segunda tanda...
var _fila := 0.0               ## ...y lo que le falta al siguiente
var _muertes := {}             ## marine -> las suyas que ya estan contadas
var _boton := BotonSitio.new()
var _llama: MeshInstance3D     ## la llamada que flota sobre la plancha al ganar
var _bandera: Bandera
var _apartado := false
var _t := 0.0
var _cuenta := Node2D.new()    ## una gorra por cada uno de los que van a bordo: se apagan segun caen


## De que nivel es la gente que se va a encontrar: la de la isla a la que va, sin pasar de PASAN mas que el suyo. Sin rumbo, o si es la primera, como el
static func nivel(destino: String, suyo: int) -> Vector2i:
	var de_alli: Vector2i = Islas.ficha(destino)["nivel"] if Islas.HECHAS.has(destino) else Vector2i.ZERO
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
	_por_salir = int(f["en_total"])
	for i in int(f["marines"]):
		_por_salir -= 1
		_embarca(juego._marine("", juego.escenario.sitio_libre(f["puestos"][i], 0.42)))
	cofre = Cofre.pon(juego, cual, f["botin"], f["botin_mira"], juego.jugador)
	cofre.botin = _cobra
	_bandera = Bandera.new(cual, int(f["zona"]))
	_bandera.position = f["bandera"]
	juego.add_child(_bandera)      # con el cofre, se va cuando se quita la cubierta
	_cuenta.draw.connect(_pinta_la_cuenta)
	add_child(_cuenta)
	resized.connect(_cuenta.queue_redraw)


func _embarca(m: Marine) -> void:
	m.puerta = Islas.ficha(cual)["puerta"]
	m.pelea = false
	m.vuelve = false
	m.rumbo = atan2(muelle().x - m.global_position.x, muelle().z - m.global_position.z)
	m.rotation.y = m.rumbo
	gente.append(m)
	_muertes[m] = 0


func muelle() -> Vector3:
	return Islas.ficha(cual)["muelle"]


## Se ha levantado el telon
func empieza() -> void:
	fase = Fase.PELEA
	juego.jugador.a_salvo = A_SALVO
	for m in gente:
		m.pelea = true


## Los que quedan, contando a quien no ha salido
func quedan() -> int:
	return int(Islas.ficha(cual)["en_total"]) + 1 - caidos


func _physics_process(dt: float) -> void:
	_t += dt
	if fase != Fase.PELEA:
		return
	var en_pie := 0
	for m in gente:
		en_pie += int(m.en_pie())
		if m.muertes == _muertes[m]:
			continue
		_muertes[m] = m.muertes
		m.vuelve = false
		caidos += 1
		_cuenta.queue_redraw()
	for m in gente:
		m.cabeza.respiro = CabezaMarine.RESUELLO * maxf(1.0, en_pie / DE_CUANTOS)
	if jefe == null and en_pie <= QUEDA_UNO:
		_sale_quien_manda()
	elif jefe != null and _por_salir > 0:
		_fila -= dt
		if _fila <= 0.0:
			_sale_otro()
	if quedan() <= 0:
		_gana()


## La segunda tanda la abre el
func _sale_quien_manda() -> void:
	jefe = juego._marine("sable", Islas.ficha(cual)["puerta"], true)
	_embarca(jefe)
	jefe.pelea = true
	_fila = EN_FILA
	Sonido.toca("campana_barco", jefe.global_position, 1.0)
	juego.botonera.avisa("Sale %s" % (jefe.nombre.left(1).to_lower() + jefe.nombre.substr(1)))


## Y detras, los que faltaban: son los primeros que han caido, con otra arma
func _sale_otro() -> void:
	for m in gente:
		if m != jefe and not m.en_pie() and not m.vuelve:
			m.vuelve = true
			_por_salir -= 1
			_fila = EN_FILA
			return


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
	_apartado = _apartado or lejos > SE_APARTA
	_boton.toca = fase != Fase.ENTRA and not juego.viaje.ocupado and (_apartado or fase == Fase.GANADA) and lejos < PLANCHA and j.en_pie() and not j.preso and not juego.minimapa.abierto
	if is_instance_valid(_llama):
		_llama.position = muelle() + Vector3.UP * (2.2 + 0.10 * sin(_t * 2.6))
		_llama.rotation.y = _t * 1.4


func _exit_tree() -> void:
	juego.camara.mece = 0.0


## Los rasos y, al final y con galon dorado, quien los manda
func _pinta_la_cuenta() -> void:
	var son := int(Islas.ficha(cual)["en_total"]) + 1
	var cae_quien_manda := jefe != null and jefe.muertes > 0
	var rasos := caidos - int(cae_quien_manda)
	var alta := size.y > size.x
	_cuenta.position = Vector2(size.x * 0.5, 336.0 if alta else 40.0)
	for i in son:
		var suya := i == son - 1
		var cae := cae_quien_manda if suya else i < rasos
		var c := Vector2((i - (son - 1) * 0.5) * 42.0, 0.0)
		var a := 0.30 if cae else 1.0
		_cuenta.draw_circle(c + Vector2(0.0, -4.0), 14.5, Color(TINTA, a))
		_cuenta.draw_rect(Rect2(c + Vector2(-16.0, -3.0), Vector2(32.0, 14.0)), Color(TINTA, a))
		if cae:
			continue
		_cuenta.draw_circle(c + Vector2(0.0, -4.0), 11.5, Color(0.99, 0.98, 0.95))
		_cuenta.draw_rect(Rect2(c + Vector2(-13.0, 0.0), Vector2(26.0, 8.0)), Escalafon.ORO if suya else Color(0.30, 0.46, 0.80))


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and is_instance_valid(mar) and not mar.is_inside_tree():      # se cierra el juego a mitad: el mar dormido no cuelga de nadie
		mar.free()


## Lo leen las pruebas y la del navegador
func estado() -> Dictionary:
	var c := _boton.caja().get_center() / size if size.x > 0.0 else Vector2.ZERO
	return {"cual": cual, "fase": Fase.keys()[fase], "quedan": quedan(), "en_pie": gente.filter(func(m: Marine) -> bool: return is_instance_valid(m) and m.en_pie()).size(), "jefe": jefe != null, "cofre": is_instance_valid(cofre) and cofre.abierto,
		"boton": [snappedf(c.x, 0.0001), snappedf(c.y, 0.0001)] if _boton.visible else []}
