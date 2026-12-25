class_name CaracolConcha
extends MoldeEscudo
## La concha con el dentro: nada le hace dano, pero cada golpe la manda rodando. Los que preguntan por barreras dan en ella; los demas, en quien esta dentro
## (TecnicaConcha oye las dos cosas).

const GRANDE := 0.92           ## lo que mide de radio
const LADEA := 1.15            ## radianes que se vuelve al pararse: ensena la espiral y los ojos a quien juega

var al_golpe := Callable()     ## (punto)
var va := Vector3.ZERO         ## metros por segundo a los que rueda: lo dice la tecnica
var _malla: MeshInstance3D
var _ojos: MeshInstance3D
var _rueda := 0.0
var _mira := 0.0               ## hacia donde esta vuelta
var _bota := 0.0
var _quieta := 1.0


static func mete(j: Jugador) -> CaracolConcha:
	var c := CaracolConcha.new()
	c.ancho = 0.80
	c.alto = 1.5
	c.aguanta = 0
	c.color = CaracolPiezas.CARAMELO
	c._mira = j.rotation.y
	c.pon(j)
	return c


func _forma() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_malla = ComunMalla.pieza(CaracolPiezas.concha(), 0.0064)
	_ojos = ComunMalla.pieza(CaracolPiezas.ojos(), 0.0055)
	_ojos.position = Vector3(0.0, -0.46, 0.66)
	_malla.add_child(_ojos)
	add_child(_malla)
	_coloca(0.0)


func _encaja(punto: Vector3, _van: int) -> void:
	_bota = 1.0
	if al_golpe.is_valid():
		al_golpe.call(punto)


func _process(dt: float) -> void:
	if is_instance_valid(duenno):
		global_position = duenno.get_global_transform_interpolated().origin
	global_rotation = Vector3.ZERO
	_coloca(dt)


func _coloca(dt: float) -> void:
	_bota = maxf(0.0, _bota - dt / 0.22)
	var rapidez := va.length()
	if rapidez > 0.4:
		_mira = lerp_angle(_mira, atan2(va.x, va.z), 1.0 - exp(-14.0 * dt))
		_rueda += rapidez * dt / GRANDE
	else:      # se para como cae: la boca abajo otra vez
		_rueda = lerp_angle(wrapf(_rueda, -PI, PI), 0.0, 1.0 - exp(-7.0 * dt))
	# rueda de canto, dando tumbos, y al pararse se ladea
	_quieta = lerpf(_quieta, 1.0 - smoothstep(0.8, 3.0, rapidez), 1.0 - exp(-9.0 * dt))
	var vuelta := _mira + LADEA * _quieta + 0.38 * sin(_rueda * 0.5) * (1.0 - _quieta)
	var nace := maxf(0.001, Comun.brinca(t / 0.18, 0.25))
	var tiembla := 0.02 * sin(t * 43.0) * float(rapidez < 0.4)
	_malla.position = Vector3(0.0, GRANDE + 0.02 + 0.10 * absf(sin(_rueda * 1.5)) * clampf(rapidez / 6.0, 0.0, 1.0), 0.0)
	_malla.basis = Basis(Vector3.UP, vuelta) * Basis(Vector3.RIGHT, _rueda + tiembla) * Basis.from_scale(Vector3(1.0 + 0.2 * _bota, 1.0 - 0.16 * _bota, 1.0 + 0.1 * _bota) * GRANDE * nace)
	# asoman cuando esta quieta, y se esconden en cuanto le dan
	var asoma := clampf((t - 0.35) / 0.2, 0.0, 1.0) * clampf(1.0 - rapidez / 1.5, 0.0, 1.0) * (1.0 - _bota)
	_ojos.visible = asoma > 0.02
	_ojos.scale = Vector3(1.0, 1.0 if fmod(t, 1.7) > 0.12 else 0.25, 1.0) * maxf(0.01, asoma)


func _se_quita() -> void:
	ComunTrozos.revienta(get_parent(), global_position + Vector3.UP * 0.8, "gota", [CaracolPiezas.BABA, CaracolPiezas.BABA_CLARA], 7, 0.15, 3.0, Vector3.ZERO, 0.5)
	queue_free()
