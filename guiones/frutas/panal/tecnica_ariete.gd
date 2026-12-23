class_name TecnicaAriete
extends Tecnica
## Muro lanzado: un toque levanta el muro, que se carga dos segundos delante del personaje y sale disparado hacia donde mire.
## Se apunta andando o, con el joystick quieto, girando la camara.

const RECARGA := 5.0
const CARGA := 2.0             ## segundos
const PASO := 0.6
const COGE := 0.2              ## segundos antes de salir en que recoge el brazo, para que se note el gesto de lanzar
const MIRA := 1.1              ## segundos que la camara sigue lejos despues de lanzarlo

var ariete: Ariete

var _t := 0.0
var _cogido := false
var _guinada := 0.0            ## la de la camara en el paso anterior
var _con_camara := false       ## el personaje se vuelve hacia donde mira la camara
var _mira := 0.0


func _init() -> void:
	super("ariete", "Muro lanzado")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_cogido = false
	_con_camara = false
	_guinada = j.camara.guinada
	ariete = Ariete.new()
	ariete.duenno = quien
	quien.get_parent().add_child(ariete)
	j.postura(true, Muro.lejania(quien.get_viewport()))


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if not activa:
		if _mira > 0.0:
			_mira -= dt
			if _mira <= 0.0 and j.repertorio.en_marcha() == null:
				j.camara.aleja = 0.0
		return
	_t += dt
	_apunta(j, dt)
	ariete.carga = minf(1.0, _t / CARGA)
	if not _cogido and _t >= CARGA - COGE:
		_cogido = true
		_suelta_postura(j)
	if _t >= CARGA:
		activa = false
		recarga = RECARGA
		ariete.lanza()
		ariete = null
		j.gesto("lanza")


## Baja los brazos sin acercar todavia la camara
func _suelta_postura(j: Jugador) -> void:
	var lejos := j.camara.aleja
	j.postura(false)
	j.camara.aleja = lejos
	_mira = MIRA


func _apunta(j: Jugador, dt: float) -> void:
	var g := j.camara.guinada
	if j.entrada and j.entrada.vector != Vector2.ZERO:
		_con_camara = false
	elif not is_equal_approx(g, _guinada):
		_con_camara = true
	_guinada = g
	if _con_camara:
		j.rumbo = wrapf(lerp_angle(j.rumbo, g + PI, 1.0 - exp(-14.0 * dt)), -PI, PI)


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	var a := Ariete.new()
	a.carga = 0.5
	padre.add_child(a)
	a.remove_from_group(Barrera.GRUPO)
	a.set_process(false)
	a.set_physics_process(false)
