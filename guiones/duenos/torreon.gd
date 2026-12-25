class_name Torreon
extends Barrera
## Una de las torres del capitan de la Aldaba: una pieza de ajedrez plantada en su pista. Corta el paso y tapa los ataques de cualquiera. Con ella se enroca (TecnicaEnroque): si esta
## encendida, es que el va a salir ahi. Se hunde, cae donde estaba el, desde alli embiste, y al rato vuelve a brotar en su esquina.

enum Fase { EN_PIE, SE_HUNDE, FUERA, CAE, ASOMA }

const TALLA := 0.8             ## de la pieza de la fruta: entera taparia la camara
const ESTORBA := 0.86          ## radio del obstaculo
const HUNDE := 0.24
const CAE := 0.22
const DESDE := 6.5             ## metros de alto desde los que cae
const ASOMA := 0.8             ## segundos que tarda en salir del todo
const TARDA := 2.4             ## y los que pasa fuera despues de embestir
const LATE := 0.42             ## entre una llamada y la siguiente, encendida
const ORO := Color(1.0, 0.82, 0.26)

var fase := Fase.EN_PIE
var esquina := Vector3.ZERO    ## su sitio
var claro := 0.0               ## 0 ebano, 1 marfil
var guardada := false          ## aun no le toca salir
var llama := false             ## encendida
var ojo: Jugador               ## a quien se le mueve la camara cuando cae

var _t := 0.0
var _espera := 0.0             ## segundos que le quedan fuera; 0: hasta que la llamen
var _late := 0.0
var _luz := 0.0
var _toque := 0.0
var _al_caer := Callable()
var _pieza: GambitoPieza


static func crea(donde: Vector3, claro_: float) -> Torreon:
	var q := Torreon.new()
	q.esquina = donde
	q.claro = claro_
	q.top_level = true
	return q


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pieza = dibujo(claro)
	add_child(_pieza)
	entera()


static func dibujo(claro_: float) -> GambitoPieza:
	var p := GambitoPieza.crea("torre", claro_, true)
	p.scale = Vector3.ONE * TALLA
	return p


func _mundo() -> Node3D:
	return get_parent().get_parent()


func _a(f: Fase) -> void:
	fase = f
	_t = 0.0
	_coloca()


# ---------------------------------------------------------------- lo que estorba

func alto() -> float:
	return GambitoTalla.ALTO["torre"] * TALLA


func en_pie() -> bool:
	return fase == Fase.EN_PIE and visible


## Esta en su esquina, lista para enrocarse
func lista() -> bool:
	return en_pie() and global_position.distance_to(esquina) < 0.1


func bloquea() -> bool:
	return visible and (fase == Fase.EN_PIE or fase == Fase.ASOMA and _t > ASOMA * 0.3)


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	return _fuera_del_pilar(pos, radio_, ESTORBA, alto())


func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	return _corta_el_pilar(a, b, radio_, ESTORBA, alto())


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	_toque = 1.0
	Efectos.chispas(_mundo(), punto, ((punto - global_position) * Vector3(1.0, 0.0, 1.0)).normalized(), GambitoPieza.COLOR_MARFIL, 7)


# ---------------------------------------------------------------- lo que hace

## De pie en su esquina, como si no hubiera pasado nada
func entera() -> void:
	llama = false
	_espera = 0.0
	_al_caer = Callable()
	global_position = esquina
	_a(Fase.FUERA if guardada else Fase.EN_PIE)


## Le toca salir: brota en su esquina
func asoma() -> void:
	guardada = false
	global_position = esquina
	_a(Fase.ASOMA)
	Sonido.toca("gambito_torre", global_position)
	Efectos.aro(_mundo(), global_position + Vector3.UP * 0.03, 1.9, GambitoPieza.COLOR_MARFIL, ASOMA, 0.18)


func se_hunde() -> void:
	llama = false
	_espera = 0.0
	_a(Fase.SE_HUNDE)
	Efectos.humo(_mundo(), global_position + Vector3.UP * 0.1, Color(0.86, 0.80, 0.70), 8, 0.26, 3.0, 0.5, 0.6)


## Cae del cielo en ese sitio y, al dar en el suelo, hace eso
func cae_en(p: Vector3, al_caer: Callable) -> void:
	global_position = Vector3(p.x, esquina.y, p.z)
	_al_caer = al_caer
	_a(Fase.CAE)


## Sale hacia alli, como la de la fruta, y se pierde. Al rato vuelve
func embiste(quien: Luchador, hacia: Vector3) -> void:
	GambitoTorre.suelta(quien, global_position, hacia, claro, TALLA)
	Sonido.toca("gambito_torre", global_position)
	_a(Fase.FUERA)
	_espera = TARDA


## Si no esta en su esquina, vuelve
func a_su_esquina() -> void:
	llama = false
	_al_caer = Callable()
	if guardada or fase == Fase.ASOMA or lista():
		return
	if fase == Fase.EN_PIE or fase == Fase.CAE:
		se_hunde()
	if _espera <= 0.0:
		_espera = 0.6


func _physics_process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	match fase:
		Fase.SE_HUNDE:
			if _t >= HUNDE:
				_a(Fase.FUERA)
		Fase.FUERA:
			if _espera > 0.0:
				_espera -= dt
				if _espera <= 0.0:
					asoma()
		Fase.CAE:
			if _t >= CAE:
				_planta()
		Fase.ASOMA:
			if _t >= ASOMA:
				_a(Fase.EN_PIE)
	if bloquea():
		aparta()
	if llama:
		_late -= dt
		if _late <= 0.0:
			_late = LATE
			Sonido.toca("golpe_madera", global_position)
			Efectos.aro(_mundo(), global_position + Vector3.UP * 0.04, 2.9, ORO, 0.55, 0.26)
	else:
		_late = 0.0


func _planta() -> void:
	if _al_caer.is_valid():
		_al_caer.call()
	_al_caer = Callable()
	_a(Fase.EN_PIE)
	Sonido.toca("gambito_cae", global_position)
	GambitoTrozos.salpica(_mundo(), global_position, ESTORBA, 12, 4.6, 0.22)
	Efectos.humo(_mundo(), global_position + Vector3.UP * 0.1, Color(0.86, 0.80, 0.70), 12, 0.32, 4.4, 0.6, 0.6)
	if is_instance_valid(ojo) and ojo.camara != null:
		ojo.camara.sacude(0.07, 0.35)


# ---------------------------------------------------------------- lo que se ve

func _coloca() -> void:
	if _pieza == null:
		return
	var y := 0.0
	match fase:
		Fase.SE_HUNDE:
			y = -alto() * pow(clampf(_t / HUNDE, 0.0, 1.0), 2.0)
		Fase.CAE:
			y = DESDE * (1.0 - pow(clampf(_t / CAE, 0.0, 1.0), 2.0))
		Fase.ASOMA:
			y = -alto() * pow(1.0 - clampf(_t / ASOMA, 0.0, 1.0), 3.0)
	_pieza.position.y = y
	_pieza.visible = fase != Fase.FUERA


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_coloca()
	_luz = move_toward(_luz, 1.0 if llama else 0.0, dt * 8.0)
	_toque = maxf(0.0, _toque - dt * 5.0)
	_pieza.destella(maxf(_toque * 0.45, _luz * (0.36 + 0.26 * sin(_late / LATE * TAU))))
	if fase != Fase.FUERA:
		_pieza.despeja(dt, true, 10.0)
