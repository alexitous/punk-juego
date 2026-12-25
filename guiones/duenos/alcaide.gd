class_name Alcaide
extends Dueno
## El capitan de la Aldaba, con la fruta Gambito: no pelea, juega una partida. Lo suyo es enrocarse (TecnicaEnroque): cambia de sitio con una de sus torres (Torreon), que se enciende antes. La
## torre cae donde estaba el. Quien lo espera junto a la encendida lo pilla mareado.

const LLAMADAS := ["Adelante. Mueves tú.", "Llevo tres años con esta partida.", "Las piezas no se tocan.", "¿Blancas o negras?"]
const AY := ["¡¿Ya estabas aquí?!", "Eso no venía en el libro.", "¿Me lees el pensamiento?"]
const TORRES := 3              ## la tercera no sale hasta la ultima fase
const A_CUANTO := 7.0          ## metros del centro de su pista a cada torre
const PILLADO := 2.8           ## segundos que se queda vendido si lo esperan...
const TIERNO := 1.35           ## ...y por cuanto se multiplica lo que recibe mientras
const HONDO := 2.1             ## metros que baja para no verse
const ORO := Color(1.0, 0.82, 0.26)

static var enrocan: Array[Alcaide] = []      ## los que van a salir en una torre (Piloto)

var torres: Array[Torreon] = []
var pillados := 0              ## veces que lo han esperado, y que una torre ha caido encima de alguien (pruebas)
var aplastados := 0

var _bajo := 0.0               ## 0..1, lo que se ha hundido en el suelo
var _bajo_meta := 0.0
var _estrellas := 0.0
var _turno := 0


func _init() -> void:
	super()
	nombre = "El capitán de la Aldaba"
	corto = "El capitán"
	primera = "gambito"
	salud = 420.0
	pesa = {"peon": 1.2, "alfil": 1.1, "caballo": 1.0, "enroque": 1.3, "torre": 1.0, "jaque": 0.45}      # equilibrio_dueno, 16 duelos: quien no lee nada le gana cuatro de cada cinco a nivel 49, en 39 s. El jaque, a mas, quitaba tres cuartos de la vida de un golpe


func _ready() -> void:
	super()
	_pon_torres()
	_propios.append_array(torres)      # al volver a su sitio se borra lo que no lo sea


func _exit_tree() -> void:
	enrocan.erase(self)


func _carga_modelo() -> void:
	_piel = Uniforme.pintura("alcaide")
	_modelo = Uniforme.viste(_piel, "alcaide")
	_pinturas = [_piel]
	Uniforme.complementa(_modelo, "alcaide", "alcaide")


func _equipa(id: String) -> void:
	super(id)
	repertorio.fruta[3] = TecnicaEnroque.new()      # en lugar de subirse a la torre: arriba no hay quien le pegue


func _nueva_cabeza() -> Cabeza:
	return CabezaAlcaide.new(self)


func enroque() -> TecnicaEnroque:
	return repertorio.fruta[3]


# ---------------------------------------------------------------- las torres

## En triangulo, girando todas a la vez hasta que quepan
func _pon_torres() -> void:
	var c := pista if pista.is_finite() else global_position
	var sitios: Array[Vector3] = []
	for giro in 12:
		sitios.clear()
		for k in TORRES:
			sitios.append(c + Vector3(0.0, 0.0, -A_CUANTO).rotated(Vector3.UP, TAU * ((k + 0.5) / float(TORRES) + giro / 36.0)))
		if Escenario.actual == null or sitios.all(func(p: Vector3) -> bool: return Escenario.actual.libre(p, 1.3)):
			break
	for k in TORRES:
		var q := Torreon.crea(Escenario.actual.sitio_libre(sitios[k], 1.2) if Escenario.actual else sitios[k], float(k % 2))
		q.guardada = k == TORRES - 1
		q.ojo = humano
		add_child(q)
		torres.append(q)


func hay_torre() -> bool:
	return torres.any(func(q: Torreon) -> bool: return q.lista())


# ---------------------------------------------------------------- enrocarse

func levanta(si: bool) -> void:
	postura(si, 0.0, "invoca")


func se_hunde(si: bool) -> void:
	_bajo_meta = 1.0 if si else 0.0


## Sale en ese sitio
func aparece(p: Vector3) -> void:
	global_position = Vector3(p.x, global_position.y, p.z)
	velocity = Vector3.ZERO
	empuje = Vector3.ZERO
	reset_physics_interpolation()
	if presa != null:
		rumbo = atan2(presa.global_position.x - p.x, presa.global_position.z - p.z)
	_bajo = 1.0
	se_hunde(false)


## Quien pelea con el lo estaba esperando
func lo_pillan() -> void:
	enroque().deja()
	pillados += 1
	Sonido.toca("gambito_jaque", global_position)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 3.0, ORO, 0.5, 0.24)
	dice(AY[(pillados - 1) % AY.size()], 2.2)
	atonta(PILLADO, TIERNO)
	en_aire(true, "agacha")
	_estrellas = 0.3


func _se_repone() -> void:
	super()
	en_aire(false)


func _physics_process(dt: float) -> void:
	super(dt)
	var va := enroque().sale_en.is_finite()
	if va != (self in enrocan):
		if va:
			enrocan.append(self)
		else:
			enrocan.erase(self)
	_bajo = move_toward(_bajo, _bajo_meta, dt * tempo / TecnicaEnroque.BAJA)


## Donde esperarlo: junto a la torre encendida, por el lado del que se viene. INF si no va con el (Piloto)
static func espera_en(e: Luchador) -> Vector3:
	for m in enrocan:
		if not is_instance_valid(m) or m.presa != e:
			continue
		var q := m.enroque().sale_en
		var d := e.global_position - q
		d.y = 0.0
		var cerca := Torreon.ESTORBA + e.radio + 0.45
		return e.global_position if d.length() < cerca + 0.4 else q + d.normalized() * cerca
	return Vector3.INF


# ---------------------------------------------------------------- lo que canta

func anuncia(t: Tecnica, dura: float) -> void:
	super(t, dura)
	if t is TecnicaEnroque:
		enroque().marca(self, dura + TecnicaEnroque.MARCA[mini(fase, TecnicaEnroque.MARCA.size() - 1)])
		levanta(true)


func corta_la_frase() -> void:
	super()
	if not enroque().activa:
		enroque().deja()
	levanta(false)


func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.0)
	_turno += 1


func empieza() -> void:
	super()
	dice("Peón cuatro rey.", 1.5)
	aconseja.emit("Cambia de sitio con la torre que se enciende: espéralo allí.")
	enroque().recarga = 2.5


func lo_deja() -> void:
	dice("Tablas, entonces.", 2.0)


func gana() -> void:
	dice("Jaque mate. ¿La revancha?", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.3)
	dice("Interesante…" if cual == 1 else "¡Esa jugada no la había visto!", 1.5)
	var t := enroque()
	if not t.activa:
		t.recarga = minf(t.recarga, 1.5)
	if cual == 2:
		torres[TORRES - 1].asoma()
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 5.0, GambitoPieza.COLOR_GRANATE, 0.7, 0.30)


func consejo(cual: int) -> String:
	return "Ahora se enroca dos veces seguidas." if cual == 1 else "Tres torres y tres cambios. No las pierdas de vista."


# ---------------------------------------------------------------- lo que se ve

func _process(dt: float) -> void:
	super(dt)
	if en_pie():
		_modelo.position.y = -HONDO * smoothstep(0.0, 1.0, _bajo)
	if _tonto <= 0.0 or not _modelo.visible:
		return
	_estrellas -= dt * tempo
	if _estrellas <= 0.0:
		_estrellas = 0.30
		var a := Time.get_ticks_msec() * 0.006
		Efectos.chispas(get_parent(), global_position + Vector3(cos(a) * 0.35, 1.45, sin(a) * 0.35), Vector3.UP, ORO, 3)


# ---------------------------------------------------------------- recoger

func _recoge() -> void:
	enroque().deja()
	enroque().recarga = 0.0
	se_repone()
	_bajo = 0.0
	_bajo_meta = 0.0
	levanta(false)


## Cuando se va, sus torres con el
func esconde(si: bool) -> void:
	super(si)
	for q in torres:
		q.visible = not si


func a_su_sitio(donde: Vector3) -> void:
	_recoge()
	for k in TORRES:
		torres[k].guardada = k == TORRES - 1
		torres[k].entera()
	super(donde)


## Cae como el rey que se rinde: tieso, despacio y con un rebote
func _se_cae(dt: float) -> void:
	var antes := _caido_t
	super(dt)
	var u := clampf(_caido_t / 0.95, 0.0, 1.0)
	vuelco = _cae_hacia * PI * 0.5 * (u * u * u - 0.07 * sin(clampf((_caido_t - 0.95) / 0.30, 0.0, 1.0) * PI))
	_modelo.position.y = 0.15 * u
	if antes < 0.02 and _caido_t >= 0.02:
		_recoge()
	if antes < 0.95 and _caido_t >= 0.95:
		Sonido.toca("gambito_cae", global_position)
		dice("Me inclino. Buena partida.", 2.6)


static func muestra(padre: Node3D) -> void:
	padre.add_child(Torreon.dibujo(0.0))
