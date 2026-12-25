class_name Abordaje
extends Control
## La pelea en la cubierta de un barco (Trafico), que empieza quien juega al saltar a ella. La pone Viaje, y guarda dormido el mar del que se viene. La tripulacion es la que es: estan todos en
## cubierta al subir, y el que cae no vuelve a salir. Pelean unos pocos a la vez; los demas aguardan en su puesto a que haya hueco, o a que los molesten. Quien manda es uno mas, algo mas
## fuerte (un mando de Escalafon), y entra el ultimo. Sin nadie en pie baja la bandera, se abre el cofre y en la plancha espera el barco. Antes tambien se puede volver por ella: eso es dejarlo,
## y el otro sigue su ruta con la gente que le quede.

signal acaba(gana: bool)       ## quien juega ha vuelto a la plancha

enum Fase { ENTRA, PELEA, GANADA }

const TINTA := Color(0.06, 0.05, 0.06)
const ENCIMA := 3.6            ## metros a los que quien aguardaba su turno ya no espera mas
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
var gente: Array[Marine] = []  ## los que habia en pie al subir
var bajas: Array[int] = []     ## el puesto de los que han caido, ahora o en otro abordaje al mismo barco (BarcoAjeno.bajas)
var semilla := 0               ## de aqui salen, si son piratas, los que van: si se vuelve a abordar, son los mismos (BarcoAjeno.semilla)
var cofre: Cofre

var _puesto := {}              ## cada uno -> el suyo (Islas.CUBIERTAS: `puestos`)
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
	var puestos: Array = f["puestos"]
	var habia := juego.get_children()
	var dado := RandomNumberGenerator.new()
	dado.seed = semilla
	for i in puestos.size():
		var m := _uno(dado, juego.escenario.sitio_libre(puestos[i], 0.42), i == puestos.size() - 1, i in bajas)
		if m != null:
			_embarca(m, i)
	for q in juego.get_children():      # el humo con que aparece un bot: estos ya estaban a bordo
		if (q is CPUParticles3D or q is MeshInstance3D) and not q in habia:
			q.free()
	cofre = Cofre.pon(juego, cual, f["botin"], f["botin_mira"], juego.jugador)
	cofre.botin = _cobra
	_bandera = Bandera.new(cual, int(f["zona"]))
	_bandera.position = f["bandera"]
	juego.add_child(_bandera)      # con el cofre, se va cuando se quita la cubierta
	_cuenta.draw.connect(_pinta_la_cuenta)
	add_child(_cuenta)
	resized.connect(_cuenta.queue_redraw)


## El de ese puesto. Los piratas, al azar como los de tierra, y quien manda, uno de renombre. El que cayo en otro abordaje solo gasta sus tiradas: los demas siguen siendo los que eran
func _uno(dado: RandomNumberGenerator, donde: Vector3, manda: bool, cayo: bool) -> Marine:
	if Islas.ficha(cual).get("tropa") != "pirata":
		return null if cayo else juego._marine("sable" if manda else "", donde, manda)
	var m := Pirata.new(dado.randi(), Uniforme.pirata_al_azar(dado), manda)
	if cayo:
		m.free()
		return null
	m.cabeza.va_a = donde
	m.cabeza.mira_a = muelle()
	juego.pon_pirata(m)
	m.desenvaina(true)
	return m


func _embarca(m: Marine, puesto: int) -> void:
	m.pelea = false
	m.vuelve = false
	m._nace = 1.0
	m.premia = Pirata.PREMIA      # tampoco estos vuelven
	m.rumbo = atan2(muelle().x - m.global_position.x, muelle().z - m.global_position.z)
	m.rotation.y = m.rumbo
	gente.append(m)
	_puesto[m] = puesto


func muelle() -> Vector3:
	return Islas.ficha(cual)["muelle"]


## Se ha levantado el telon
func empieza() -> void:
	fase = Fase.PELEA
	juego.jugador.a_salvo = A_SALVO


## Los que quedan en pie
func quedan() -> int:
	return (Islas.ficha(cual)["puestos"] as Array).size() - bajas.size()


func _physics_process(dt: float) -> void:
	_t += dt
	if fase != Fase.PELEA:
		return
	var pelean := 0
	for m in gente:
		if m.en_pie():
			pelean += int(m.pelea)
		elif not _puesto[m] in bajas:
			bajas.append(_puesto[m])
			_cuenta.queue_redraw()
	for m in gente:
		if m.en_pie() and not m.pelea and (pelean < int(Islas.ficha(cual)["a_la_vez"]) or _lo_molestan(m)):
			m.pelea = true
			pelean += 1
	if quedan() <= 0:
		_gana()


func _lo_molestan(m: Marine) -> bool:
	return m.vida < m.vida_maxima or m.global_position.distance_to(juego.jugador.global_position) < ENCIMA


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


## Una gorra por cada puesto o, si no son marines, un panuelo de pirata; el ultimo, dorado, el de quien manda
func _pinta_la_cuenta() -> void:
	var son := (Islas.ficha(cual)["puestos"] as Array).size()
	var alta := size.y > size.x
	var marina: bool = Islas.ficha(cual).get("tropa", "marine") == "marine"
	var suyo := Color(0.30, 0.46, 0.80) if marina else Color(0.80, 0.28, 0.18)
	_cuenta.position = Vector2(size.x * 0.5, 336.0 if alta else 40.0)
	for i in son:
		var cae := i in bajas
		var c := Vector2((i - (son - 1) * 0.5) * 42.0, 0.0)
		var a := 0.30 if cae else 1.0
		var color := Escalafon.ORO if i == son - 1 else suyo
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
	return {"cual": cual, "fase": Fase.keys()[fase], "quedan": quedan(), "pelean": gente.filter(func(m: Marine) -> bool: return is_instance_valid(m) and m.en_pie() and m.pelea).size(), "cofre": is_instance_valid(cofre) and cofre.abierto,
		"boton": [snappedf(c.x, 0.0001), snappedf(c.y, 0.0001)] if _boton.visible else []}
