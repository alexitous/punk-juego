class_name Dueno
extends Bot
## El dueno de una isla: un rival con fruta que no la cambia ni vuelve al caer, y que canta cada ataque antes de hacerlo (CabezaDueno). Cada habilidad tiene su
## color, siempre el mismo: eso es lo que se aprende a leer. Donde pelea, cuando empieza y que se gana, en Duelo; lo propio de cada uno, en su clase (Pregonera).

signal canta(dice: String, tinte: Color, dura: float)      ## lo que grita, para el bocadillo
signal se_calla                ## lo han cortado a media frase
signal molestado               ## le han dado antes de empezar
signal cambia_de_fase(cual: int)
signal aconseja(que: String)   ## lo que se lee bajo su barra unos segundos

const VIDA_DUENO := 440.0      ## antes de lo que da el nivel. Con la de rival y medio que pone mundo.json no duraba ni quince segundos (equilibrio_dueno)
const CORPULENCIA := 2.2       ## para su puntuacion: pega mas o menos como quien juega, y aguanta el cuadruple
const FASES := [0.5, 0.2]      ## partes de la vida en las que cambia de fase, si no dice otra cosa (`fases`)
const SE_QUEDA := 3.6          ## segundos que sigue en la pista despues de caer
const SE_PLANTA := 12.0        ## metros al centro de su pista de los que no lo saca ningun golpe...
const VUELVE := Vector2(14.0, 9.0)      ## ...a los que da media vuelta si ha salido detras de quien juega, y hasta donde vuelve
const NEUTRO := Color(1.0, 0.98, 0.93)      ## el bocadillo de lo que no es un ataque: en blanco. Con color, siempre es que viene uno
## Uno por habilidad de la fruta, en su orden. Se distinguen tambien sin ver bien el rojo o el verde: cambia mucho lo claros que son
const TINTES: Array[Color] = [Color(0.10, 0.58, 0.32), Color(0.88, 0.16, 0.50), Color(0.12, 0.44, 0.84), Color(0.93, 0.58, 0.05), Color(0.34, 0.18, 0.12)]

var nombre := ""
var corto := ""                ## como se le nombra en el borde de la pantalla
var nivel := 1
var fase := 0
var a_solas := true             ## al empezar, los demas enemigos se apartan. Si no, se quedan a sus ordenes
var pista := Vector3.INF       ## el centro de donde pelea
var espera := true:            ## aun no ha empezado la pelea: esta en su sitio, mirando a quien se acerca
	set(v):
		espera = v
		pelea = not v
var figura: Tecnica            ## la que anuncia, si en vez de decirla la dibuja en el bocadillo (Encuadernadora)
var cantados := {}             ## id de habilidad -> veces que la ha cantado (pruebas)
var vendidas := 0              ## y las que lo han dejado vendido

var _tonto := 0.0              ## segundos que le quedan vendido (`atonta`)
var _tierno := 1.0
var _de_vuelta := false        ## ha salido de su pista y vuelve a ella
var _casa := Vector3.ZERO      ## por donde: la siguiente esquina
var _casa_en := 0


func _init() -> void:
	super()
	bando = Marine.BANDO
	salud = VIDA_DUENO
	corpulencia = CORPULENCIA
	pelea = false


func _ready() -> void:
	super()
	var t := Talentos.new()
	t.pon_nivel(nivel)
	_aprende(t)
	pon_talentos(t)
	vida = vida_maxima


## En que gasta sus puntos
func _aprende(t: Talentos) -> void:
	t.sigue_plan(RamaFruta.TALENTOS.keys())


func _nueva_cabeza() -> Cabeza:
	return CabezaDueno.new(self)


func _sortea(_tenia: String) -> String:
	return primera


## Con los colores de su ropa: a el no lo tine la fruta
func _equipa(id: String) -> void:
	repertorio.come(id)


func rotulo() -> String:
	return corto


func _physics_process(dt: float) -> void:
	pelea = not espera      # principal despierta a todos al primer toque
	if espera and en_pie() and humano != null:
		var d := humano.global_position - global_position
		apunta = atan2(d.x, d.z)
	_aguanta_en_la_pista()
	super(dt)
	if _tonto > 0.0:
		_tonto -= dt * tempo
		if _tonto <= 0.0:
			_se_repone()


# ---------------------------------------------------------------- su pista

## Del centro a el, por el suelo
func _de_la_pista() -> Vector3:
	return Vector3(global_position.x - pista.x, 0.0, global_position.z - pista.z) if pista.is_finite() else Vector3.ZERO


## A golpes no se lo saca de ella: el empujon lo lleva hasta el borde y ahi se planta. Fuera, quien juega iria detras de el y se acabaria la pelea (Duelo.SE_VA)
func _aguanta_en_la_pista() -> void:
	var d := _de_la_pista()
	var lejos := d.length()
	if lejos < 0.1:
		return
	var fuera := d / lejos
	var sobra := empuje.dot(fuera) - sqrt(2.0 * FRENA_EMPUJE * maxf(0.0, SE_PLANTA - lejos))
	if sobra > 0.0:
		empuje -= fuera * sobra


func se_planta(hacia: Vector3) -> bool:
	var d := _de_la_pista()
	return d.length() > SE_PLANTA and d.dot(hacia) > 0.0


## Si ha salido de ella, hacia donde anda para volver; si no, nada
func a_casa() -> Vector3:
	var lejos := _de_la_pista().length()
	_de_vuelta = lejos > (VUELVE.y if _de_vuelta else VUELVE.x)
	if not _de_vuelta:
		_casa_en = 0
		return Vector3.ZERO
	var ya := Engine.get_physics_frames()
	if ya >= _casa_en:
		_casa_en = ya + 15
		_casa = Escenario.actual.camino(global_position, pista) if Escenario.actual else pista
	var d := _casa - global_position
	d.y = 0.0
	return d.normalized()


## Se queda vendido ese rato: ni se mueve ni se defiende, y lo que reciba se multiplica. Es el premio por hacer bien lo suyo de cada uno
func atonta(dura: float, tierno: float) -> void:
	se_repone()
	vendidas += 1
	_aturdido = dura
	_tonto = dura
	_tierno = tierno
	encaja *= tierno


## Antes de tiempo, si hace falta
func se_repone() -> void:
	if _tonto > 0.0:
		_se_repone()
		_aturdido = 0.0


func _se_repone() -> void:
	_tonto = 0.0
	encaja /= _tierno


# ---------------------------------------------------------------- lo que dice

## Va a hacer eso dentro de `dura` segundos
func anuncia(t: Tecnica, dura: float) -> void:
	cantados[t.id] = cantados.get(t.id, 0) + 1
	canta.emit(_grito(t), tinte(t), dura + 0.3)


func _grito(t: Tecnica) -> String:
	return "¡%s!" % t.nombre


func tinte(t: Tecnica) -> Color:
	return TINTES[posmod(repertorio.fruta.find(t), TINTES.size())]


func dice(que: String, dura := 1.8) -> void:
	canta.emit(que, NEUTRO, dura)


func corta_la_frase() -> void:
	se_calla.emit()


# lo que dice en cada momento: cada dueno, lo suyo
func llama() -> void:
	pass


func empieza() -> void:
	espera = false
	apunta = NAN
	cabeza._pausa = 1.6


func lo_deja() -> void:
	pass


func gana() -> void:
	pass


## Lo que se lee bajo su barra al cambiar de fase
func consejo(_fase: int) -> String:
	return ""


# ---------------------------------------------------------------- vida y muerte

func _al_recibir(cantidad: float) -> void:
	super(cantidad)
	if espera:
		molestado.emit()
	while en_pie() and fase < fases().size() and vida <= vida_maxima * float(fases()[fase]):
		fase += 1
		_cambia(fase)
		cambia_de_fase.emit(fase)


func fases() -> Array:
	return FASES


func _cambia(_fase: int) -> void:
	pass


## Se queda un rato en la pista y se va. No vuelve: hay que desembarcar otra vez
func _caido(dt: float) -> void:
	var antes := _caido_t
	_se_cae(dt)
	if antes < SE_QUEDA and _caido_t >= SE_QUEDA:
		esconde(true)
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.5, color().lightened(0.25), 14, 0.36)


func _se_cae(dt: float) -> void:
	_va_al_suelo(dt)


## Otra vez a su sitio, entero, como si no hubiera pasado nada
func a_su_sitio(donde: Vector3) -> void:
	_suelta_boton()
	_corta()
	_limpia()
	cabeza.olvida()
	global_position = donde
	empuje = Vector3.ZERO
	rapidez = 0.0
	reset_physics_interpolation()
	fase = 0
	espera = true
	vida = vida_maxima
	_estrena(primera)


## Lo que puede sacar y no es de su fruta, para compilar los sombreadores durante la carga
static func muestra(_padre: Node3D) -> void:
	pass
