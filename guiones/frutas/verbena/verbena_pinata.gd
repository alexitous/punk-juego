class_name VerbenaPinata
extends Luchador
## Pinata: una estrella de siete picos que baja del cielo colgada de una cuerda. Los rivales cercanos la prefieren a su duenno.
## Con veinte de dano se rompe y suelta seis caramelos. Si nadie la rompe, tiran de la cuerda y se la llevan.

const GRUPO_PROPIO := "verbena_pinatas"
const VIDA := 20.0
const DURA := 9.0                ## segundos colgada
const LLAMA := 10.0              ## metros a los que distrae
const CENTRO := 1.62             ## altura del centro de la estrella
const TALLA := 0.92
const CIELO := 11.0              ## desde donde baja la cuerda
const PENDULO := 3.3             ## rapidez del balanceo, en radianes por segundo
const ROMPE := 0.09              ## entre el ultimo golpe y el estallido
const SE_VA := 0.75
const CEDE := 0.62               ## metros que baja de mas al llegar, antes de que la cuerda la devuelva: que no toque el suelo

var quien: Luchador
var _edad := 0.0
var _fin := -1.0                 ## segundos desde que se rompio, o desde que se la llevan
var _rota := false
var _llevan := false
var _mira := 0.0
var _y := CIELO - 2.0            ## metros por encima de su sitio
var _vy := -9.0
var _x := Vector2.ZERO           ## balanceo: metros que se aparta la estrella
var _vx := Vector2.ZERO
var _giro := 0.9                 ## la cuerda se retuerce y se destuerce
var _vgiro := 0.0
var _golpe := 0.0
var _estrella: MeshInstance3D
var _cuerda: MeshInstance3D
var _suelo: VerbenaSuelo
var _q: ShaderMaterial


## La cuelga ahi. mira: hacia donde da la cara
static func cuelga(j: Luchador, donde: Vector3, mira: float) -> VerbenaPinata:
	for n in j.get_tree().get_nodes_in_group(GRUPO_PROPIO):
		if (n as VerbenaPinata).quien == j:
			(n as VerbenaPinata).se_la_llevan()
	var p := VerbenaPinata.new()
	p.quien = j
	p.bando = j.bando
	p.marcador = j.marcador
	p.position = Vector3(donde.x, donde.y if j.is_on_floor() else 0.0, donde.z)
	p.rotation.y = mira
	j.get_parent().add_child(p)
	return p


func _ready() -> void:
	add_to_group(GRUPO_PROPIO)
	vida_maxima = VIDA
	vida = VIDA
	aplomo = 0.0
	radio = 0.55
	alto = 2.3
	collision_layer = 0
	collision_mask = 0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_estrella = VerbenaPiezas.pieza("pinata")
	_q = VerbenaPiezas.pintura().duplicate()
	_estrella.material_override = _q
	add_child(_estrella)
	_cuerda = VerbenaPiezas.pieza("cuerda")
	add_child(_cuerda)
	_suelo = VerbenaSuelo.crea(VerbenaSuelo.BANDERINES, 1.25, 0.0)
	add_child(_suelo)
	_pinta(0.0)


static func muestra(padre: Node3D) -> void:
	VerbenaPiezas.muestra(padre, ["pinata", "cuerda"])
	for c: String in ["pico", "caramelo"]:
		var m := VerbenaPiezas.varias(c, 1)
		m.multimesh.set_instance_transform(0, Transform3D())
		padre.add_child(m)


func pecho() -> Vector3:
	return global_position + Vector3.UP * CENTRO


func _llama() -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando != bando and e.en_pie() and Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() < LLAMA:
			e.distrae(self, quien)


## No se mueve del sitio: se balancea y gira
func recibe(cantidad: float, direccion: Vector3, fuerza := 3.0) -> void:
	if not en_pie() or _llevan:
		return
	var d := Vector2(direccion.x, direccion.z).normalized().rotated(rotation.y)
	_vx += d * (2.6 + minf(cantidad, 20.0) * 0.12)
	_vgiro += 13.0 * (1.0 if randf() < 0.5 else -1.0)
	super(cantidad, direccion, fuerza)


func _al_recibir(cantidad: float) -> void:
	_golpe = 1.0
	VerbenaPapeles.lanza(get_parent(), pecho(), Vector3.UP, clampi(roundi(cantidad), 3, 8), 5.0, 1.6, 1.5, 0.75)
	if vida <= 0.0:
		_rota = true
		_fin = 0.0


## Se acaba el tiempo: tiran de la cuerda hacia arriba
func se_la_llevan() -> void:
	if _fin < 0.0:
		_llevan = true
		_fin = 0.0
		vida = 0.0
		_vy = -1.6


func _physics_process(dt: float) -> void:
	_edad += dt
	if _fin >= 0.0:
		var antes := _fin
		_fin += dt
		if _rota and antes < ROMPE and _fin >= ROMPE:
			_estalla()
		if _fin >= SE_VA:
			queue_free()
		return
	if _edad >= DURA or not is_instance_valid(quien):
		se_la_llevan()
		return
	_mira -= dt
	if _mira <= 0.0 and _edad > 0.2:
		_mira = 0.25
		_llama()


func _estalla() -> void:
	Sonido.toca("verbena_petardo", global_position)
	_estrella.visible = false
	var c := pecho() + global_basis * Vector3(_x.x, 0.0, _x.y)
	VerbenaPapeles.lanza(get_parent(), c, Vector3.UP, 40, 11.0, 2.2, 3.2, 1.1)
	VerbenaPedazos.lanza(get_parent(), Transform3D(global_basis, c))
	VerbenaCaramelos.lanza(get_parent(), c)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.02, 3.0, VerbenaPiezas.AMARILLO, 0.45)
	if is_instance_valid(quien) and quien is Jugador:
		(quien as Jugador).camara.sacude(0.06, 0.35)


func _process(dt: float) -> void:
	_pinta(minf(dt, 0.05))


func _pinta(dt: float) -> void:
	_golpe = maxf(0.0, _golpe - dt * 5.0)
	_q.set_shader_parameter("destello", _golpe)
	for paso in 2:
		var h := dt * 0.5
		if _llevan:
			_vy += (70.0 if _fin > 0.14 else 0.0) * h
		elif _rota:
			_vy += 60.0 * h if _fin > ROMPE else 0.0
		else:
			_vy += (-_y * 95.0 - _vy * 8.0) * h
		_y += _vy * h
		if _y < -CEDE:
			_y = -CEDE
			_vy = absf(_vy) * 0.45
		_vx += (-_x * PENDULO * PENDULO - _vx * 0.9) * h
		_x += _vx * h
		_vgiro += (-_giro * 9.0 - _vgiro * 1.3) * h
		_giro += _vgiro * h
	_x = _x.limit_length(1.1)
	var c := Vector3(_x.x, CENTRO + _y + _x.length_squared() * 0.12, _x.y)
	var estira := clampf(-_vy * 0.012, -0.12, 0.2)
	_estrella.transform = Transform3D(Basis(Vector3.BACK, -_x.x * 0.55) * Basis(Vector3.RIGHT, _x.y * 0.55) * Basis(Vector3.UP, _giro + 0.35 * sin(_edad * 1.3)) * Basis.from_scale(Vector3(1.0 - estira, 1.0 + estira, 1.0) * TALLA), c)
	var arriba := Vector3(0.0, CIELO, 0.0)
	var pie := c + (arriba - c).normalized() * (0.55 * TALLA if _estrella.visible else 0.0)
	var u := arriba - pie
	var largo := maxf(u.length(), 0.05)
	u /= largo
	var l := u.cross(Vector3.BACK).normalized()
	_cuerda.transform = Transform3D(Basis(l * 0.030, u * largo, l.cross(u) * 0.030), pie)
	_cuerda.visible = pie.y < CIELO - 0.1
	_suelo.abre = clampf(_edad / 0.3, 0.0, 1.0)
	_suelo.borra = clampf(_fin / 0.4, 0.0, 1.0)
