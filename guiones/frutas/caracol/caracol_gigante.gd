class_name CaracolGigante
extends MoldeCorre
## Ya viene: un caracol de cuatro metros y medio que sale del suelo y pasa sin prisa. Aplasta a quien no se aparte, tambien a quien lo ha llamado.

const TALLA := 3.95            ## cuatro metros y medio
const PASO := 1.7
const LARGO := 11.0
const NACE := 0.55             ## segundos en salir del suelo
const SE_VA := 0.60
const DANO := 8.0
const AL_QUE_LLAMA := 4.0
const PLANCHADO := 1.6         ## segundos aturdido
const PAPEL := 1.3             ## y los que sigue plano despues de pasarle la cola: debajo de el no lo veria nadie
const COLA := 0.72 * TALLA
const CADA := 0.9
const CHARCO := 1.5
const SECA := 9.0

var _malla: MeshInstance3D
var _ultimo := 0.0
var _yo := false               ## ya ha pisado a quien lo llamo
var _fin := -1.0
var _late := 0.0
var _clarea := 0.0


static func llama(j: Jugador, donde: Vector3, hacia: Vector3) -> CaracolGigante:
	var c := CaracolGigante.new()
	c.rapidez = 0.2
	c.largo = LARGO
	c.radio = 1.35
	c.alto = 3.4
	c.aire = 3.0
	c.dano = DANO
	c.empuje = 0.4
	c.fuerza = 3.0
	c.atraviesa = true
	c.sale(j, "yaviene", donde, hacia)
	return c


func _forma() -> void:
	_malla = ComunMalla.pieza(CaracolPiezas.gigante(), 0.0075)
	_malla.position.y = -5.0
	_malla.scale = Vector3.ONE * TALLA
	add_child(_malla)


func _ready() -> void:
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.2, Comun.POLVO, 14, 0.40, 4.6, 0.8, 0.8)
	Comun.sacude(quien, global_position, 0.05, 0.5)


func _anda(dt: float) -> void:
	rapidez = PASO * smoothstep(NACE * 0.6, NACE + 0.2, t) * (0.70 + 0.60 * maxf(0.0, sin(t * 4.2))) + 0.02
	if t < 3.4:
		Comun.mira(self, quien, 2.6)
	else:
		Comun.deja_de_mirar(self, quien)
	if fmod(t, 1.5) < dt and t > NACE:
		_late = 1.0
		Comun.sacude(quien, global_position, 0.022, 0.3)
	if andado - _ultimo > CADA:
		_ultimo = andado
		CaracolBaba.suya(quien).vierte(global_position - va * 1.4, CHARCO, SECA)
	if not _yo and t > NACE and not quien.intocable and not quien.preso and quien.en_pie() and quien.global_position.y < 1.5 and Comun.llano(quien.global_position - global_position).length() < radio * 0.85 + quien.radio:
		_yo = true
		quien.recibe(AL_QUE_LLAMA, va, 0.4)
		_plancha(quien)


func _da(e: Luchador) -> void:
	_plancha(e)


func _plancha(e: Luchador) -> void:
	e.aturde(PLANCHADO)
	var falta := (Comun.llano(e.global_position - global_position).dot(va) + COLA) / (PASO * 0.89)
	e.chafa(Vector3(3.1, 0.07, 3.1), maxf(PLANCHADO, falta + PAPEL))      # ancho: que asome por los lados del caracol y de quien juega
	Efectos.aro(get_parent(), Comun.llano(e.global_position) + Vector3.UP * 0.03, 1.5, CaracolPiezas.BABA, 0.36, 0.24)
	Comun.sacude(quien, e.global_position, 0.045, 0.25)


func _process(dt: float) -> void:
	_late = maxf(0.0, _late - dt / 0.5)
	var hondo := 5.0 * pow(1.0 - clampf(t / NACE, 0.0, 1.0), 2.2)
	if _fin >= 0.0:
		_fin += dt
		hondo = 5.2 * pow(clampf(_fin / SE_VA, 0.0, 1.0), 1.8)
		if _fin >= SE_VA:
			queue_free()
			return
	var s := sin(t * 4.2)
	_malla.position.y = -hondo
	_malla.scale = Vector3(1.0 - 0.03 * s, 1.0 - 0.045 * s, 1.0 + 0.075 * s) * TALLA
	_malla.rotation = Vector3(0.0, 0.05 * sin(t * 1.3), 0.02 * sin(t * 2.1))
	_clarea = ComunMalla.despeja(_malla, 1.7, _clarea, dt)


func _llega() -> void:
	_hunde()


## Contra una pared que aguanta, o contra un ataque mas fuerte: se mete en el suelo
func _rompe() -> void:
	_hunde()


func _hunde() -> void:
	Comun.deja_de_mirar(self, quien)
	if _fin < 0.0:
		_fin = 0.0
		if is_inside_tree():
			Efectos.humo(get_parent(), global_position + Vector3.UP * 0.2, Comun.POLVO, 12, 0.36, 4.0, 0.7, 0.6)


func _exit_tree() -> void:
	Comun.deja_de_mirar(self, quien)
