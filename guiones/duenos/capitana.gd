class_name Capitana
extends DuenoDeSable
## La capitana de los cables, la ultima del Mar de Cobre. No lleva fruta: lleva una grua. Lo suyo es la carga (TecnicaArria, Bulto), que persigue a quien pelea con ella y cae donde este.
## Quien espera al ultimo momento con ella al lado, y se aparta, se la echa encima.

const LLAMADAS := ["¡No te pongas debajo!", "¿Traes los papeles del barco?", "Aquí todo cuelga de mí.", "¡Aparta, que bajo carga!"]
const AY := ["¡Esa era para ti!", "¡¿Quién ha soltado eso?!", "Se me ha ido la polea…"]
const CHAFADA := 2.8           ## segundos que se queda vendida si le cae...
const TIERNA := 1.35           ## ...y por cuanto se multiplica lo que recibe mientras
const PLANA := 0.85            ## los que pasa hecha una oblea
const ABIERTA := 1.25          ## por cuanto, mientras arranca el garfio del suelo
const TINTAS := {"arria": 3, "tensa": 2, "garfio": 1}
const AMBAR := Color(1.0, 0.72, 0.24)

var carril := Carril.new()
var chafadas := 0              ## veces que le ha caido la carga, que ha enganchado a alguien y que lo han azotado los cables (pruebas)
var enganches := 0
var azotes := 0

var _plana_t := INF            ## segundos desde que le cayo
var _estrellas := 0.0
var _abierta := false
var _turno := 0


func _init() -> void:
	super()
	nombre = "La capitana de los cables"
	corto = "La capitana"
	ropa = "capitana"
	salud = 1000.0
	pesa = {"sable": 5.2, "arria": 4.2, "tensa": 6.2, "garfio": 6.0}      # equilibrio_dueno, 12 duelos: quien no lee nada le gana cuatro de cada cinco a nivel 50, en 37 s. Sin fruta, a su nivel, todo va muy multiplicado


func _ready() -> void:
	super()
	add_child(carril)
	_propios.append(carril)      # al volver a su sitio se borra lo que no lo sea


func _nueva_cabeza() -> Cabeza:
	return CabezaCapitana.new(self)


func _saberes() -> Array:
	return [[TecnicaSable.new()], [TecnicaArria.new(), TecnicaTensa.new(), TecnicaGarfio.new()]]


func arria() -> TecnicaArria:
	return repertorio.fruta[0]


func tensa() -> TecnicaTensa:
	return repertorio.fruta[1]


func garfio() -> TecnicaGarfio:
	return repertorio.fruta[2]


func tinte(t: Tecnica) -> Color:
	return TINTES[TINTAS.get(t.id, 4)]


# ---------------------------------------------------------------- la carga

## La grua se ha parado: grita, y mientras cae mira hacia arriba y no se mueve. Es el momento de apartarse
func da_la_orden() -> void:
	(cabeza as CabezaCapitana).mira_la_carga()
	if puede_actuar():
		canta.emit("¡Suelta!", tinte(arria()), Bulto.SE_FIJA + Bulto.CAE + 0.2)
		postura(true, 0.0, "invoca")


# ---------------------------------------------------------------- lo que le pasa

## Le ha caido su propia carga
func le_cae(b: Bulto) -> void:
	_suelta_todo()
	chafadas += 1
	Efectos.aro(get_parent(), b.global_position + Vector3.UP * 0.05, 3.0, AMBAR, 0.5, 0.24)
	dice(AY[(chafadas - 1) % AY.size()], 2.2)
	atonta(CHAFADA, TIERNA)
	en_aire(true, "agacha")
	_plana_t = 0.0
	_estrellas = PLANA


func _se_repone() -> void:
	super()
	en_aire(false)


func _physics_process(dt: float) -> void:
	super(dt)
	tensa().avanza(dt * tempo)
	var va := garfio().clavado
	if va != _abierta:
		_abierta = va
		encaja *= ABIERTA if va else 1.0 / ABIERTA


# ---------------------------------------------------------------- lo que canta

func anuncia(t: Tecnica, dura: float) -> void:
	super(t, dura)
	if t is TecnicaGarfio:
		carril.sigue(self, presa, dura + TecnicaGarfio.SALTA, TecnicaGarfio.METROS)
	elif t is TecnicaTensa:
		tensa()._van = 0
		tensa().marca(self, dura + TecnicaTensa.MARCA)
	postura(true, 0.0, "invoca" if t is TecnicaArria else "cruz" if t is TecnicaTensa else "sable/sable_guardia")


func _grito(t: Tecnica) -> String:
	return "¡Arría!" if t is TecnicaArria else "¡Tensa!" if t is TecnicaTensa else "¡Engancha!" if t is TecnicaGarfio else super(t)


func corta_la_frase() -> void:
	super()
	carril.quita()
	if not tensa().activa:
		tensa().borra()


func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.0)
	_turno += 1


func empieza() -> void:
	super()
	dice("¡A los cables!", 1.5)
	aconseja.emit("La carga te sigue. Llévasela, y al «¡Suelta!», apártate.")
	arria().recarga = 2.5


func lo_deja() -> void:
	dice("Pues aquí te quedas, abajo.", 2.0)


func gana() -> void:
	dice("Carga entregada.", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.3)
	dice("¡Doble turno!" if cual == 1 else "¡Arriadlo TODO!", 1.5)
	if not arria().en_ello():
		arria().recarga = minf(arria().recarga, 1.5)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 5.0, AMBAR, 0.7, 0.30)


func consejo(cual: int) -> String:
	return "Ahora bajan dos, una detrás de otra." if cual == 1 else "Tres cargas, y con más prisa."


# ---------------------------------------------------------------- lo que se ve

func _process(dt: float) -> void:
	super(dt)
	if _plana_t < PLANA + 0.6:      # como una oblea, y luego se hincha con un rebote
		_plana_t += dt * tempo
		var u := clampf((_plana_t - PLANA) / 0.6, 0.0, 1.0)
		var p := 1.0 if u <= 0.0 else pow(1.0 - u, 2.0) * cos(u * 14.0)
		if not en_pie() or _plana_t >= PLANA + 0.6:
			p = 0.0
			_plana_t = INF
		_modelo.scale = Vector3(1.0 + 0.42 * p, 1.0 - 0.74 * p, 1.0 + 0.42 * p)
	if _tonto <= 0.0 or not _modelo.visible:
		return
	_estrellas -= dt * tempo
	if _estrellas <= 0.0:
		_estrellas = 0.30
		var a := Time.get_ticks_msec() * 0.006
		Efectos.chispas(get_parent(), global_position + Vector3(cos(a) * 0.35, 1.45, sin(a) * 0.35), Vector3.UP, AMBAR, 3)


# ---------------------------------------------------------------- recoger

func _suelta_todo() -> void:
	for t in repertorio.fruta:
		t.deja()
	carril.quita()
	postura(false)


func _recoge() -> void:
	_suelta_todo()
	arria().recarga = 0.0
	se_repone()
	if _plana_t < INF:
		_plana_t = INF
		_modelo.scale = Vector3.ONE


func a_su_sitio(donde: Vector3) -> void:
	_recoge()
	super(donde)


func _se_cae(dt: float) -> void:
	var antes := _caido_t
	super(dt)
	if antes < 0.02 and _caido_t >= 0.02:
		_recoge()
	if antes < 0.8 and _caido_t >= 0.8:
		dice("Arriadme a mí… despacito.", 2.6)


static func muestra(padre: Node3D) -> void:
	padre.add_child(Bulto.dibujo(false))
	padre.add_child(Bulto.dibujo(true))
	padre.add_child(Bulto.marca())
	padre.add_child(TecnicaTensa.dibujo())
	padre.add_child(TecnicaGarfio.dibujo())
	padre.add_child(Carril.dibujo())
