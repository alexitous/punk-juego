class_name EclipseEscudo
extends Barrera
## Disco negro con corona plantado delante de su duenno, siempre vuelto hacia el rival. Lo que llega por ese lado se queda en el
## y vuelve convertido en un rayo contra quien lo mando. Por los lados y por detras no protege.

const RADIO := 1.22
const CORONA := 0.44
const LEJOS := 0.95            ## metros por delante de su duenno
const ALTO := 1.22             ## altura del centro
const NACE := 0.17             ## segundos que tarda en abrirse; protege desde el primero
const MUERE := 0.36
const SE_VUELVE := 12.0
const ALCANCE := 16.0
const DANO := 10.0
const EMPUJE := 2.0
const TARDA := 0.13            ## segundos entre el golpe y el rayo
const CADA := 0.40             ## y entre dos rayos al mismo rival, como poco: hay ataques que golpean en cada paso
const DENTRO := 0.10           ## quien ataca desde mas atras que esto ya no esta delante

var angulo := 0.0              ## hacia donde mira
var devueltos := 0
var _disco: EclipseDisco
var _sombra: EclipseDisco
var _edad := 0.0
var _fin := -1.0
var _golpe := 0.0
var _de_donde := Vector3.ZERO  ## de donde venia lo ultimo que ha parado
var _vuelven: Array[Dictionary] = []
var _ultimos := {}             ## rival -> cuando se le devolvio el ultimo


static func crea(quien: Jugador) -> EclipseEscudo:
	var s := EclipseEscudo.new()
	s.duenno = quien
	s.angulo = s._hacia(quien)
	s._monta()
	s.position = quien.global_position
	s.rotation.y = s.angulo
	quien.get_parent().add_child(s)
	return s


func _monta() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_disco = EclipseDisco.crea(RADIO, CORONA, 0.0, false, 18.0)
	_disco.pon("velo", 0.50)
	_disco.pon("hay", 0.05)
	_disco.position = Vector3(0.0, ALTO, LEJOS)
	add_child(_disco)
	_sombra = EclipseDisco.crea(RADIO * 0.85, 0.0, 3.0, true)
	_sombra.pon("aro", 0.0)
	_sombra.pon("borde", 0.0)
	_sombra.pon("velo", 0.34)
	_sombra.set_process(false)
	_sombra.scale.z *= 0.22
	_sombra.position = Vector3(0.0, 0.018, LEJOS)
	add_child(_sombra)


func bloquea() -> bool:
	return _fin < 0.0


func _hacia(j: Jugador) -> float:
	var e := j.blanco(ALCANCE, 0.1)
	var d := e.global_position - j.global_position if e != null else EclipseComun.frente(j)
	return atan2(d.x, d.z) if EclipseComun.llano(d).length() > 0.05 else angulo


func mira() -> Vector3:
	return Vector3(sin(angulo), 0.0, cos(angulo))


func centro() -> Vector3:
	return duenno.global_position + mira() * LEJOS + Vector3.UP * ALTO


## Las cuentas van desde los pies de su duenno: `delante` hacia el rival y `lado` a lo ancho. A lo alto tapa desde el suelo
func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	if not is_instance_valid(duenno):
		return {}
	var n := mira()
	var o := duenno.global_position
	var da := (a - o).dot(n)
	var db := (b - o).dot(n)
	if da < DENTRO or db >= da:
		return {}
	var p := a
	if da > LEJOS + radio_:
		if db > LEJOS + radio_:
			return {}
		p = a.lerp(b, (da - LEJOS - radio_) / (da - db))
	var lado := (p - o).dot(Vector3(n.z, 0.0, -n.x))
	if absf(lado) > RADIO + radio_ or p.y > o.y + ALTO + RADIO + radio_ + 0.25:
		return {}
	_de_donde = a
	return {"punto": o + n * LEJOS + Vector3(n.z, 0.0, -n.x) * clampf(lado, -RADIO, RADIO) + Vector3.UP * clampf(p.y - o.y, 0.1, ALTO + RADIO), "normal": n}


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	_golpe = 1.0
	Efectos.chispas(get_parent(), punto + mira() * 0.06, mira(), EclipseComun.ORO, 10)
	if duenno.marcador:
		duenno.marcador.texto(punto + mira() * 0.2 + Vector3.UP * 0.2, "BLOQUEADO", EclipseComun.CARMESI)
	var e := _culpable(_de_donde)
	var clave := e.get_instance_id() if e != null else 0
	if _edad - float(_ultimos.get(clave, -9.0)) >= CADA:
		_ultimos[clave] = _edad
		_vuelven.append({"falta": TARDA, "a": e})


## De quien era lo que ha parado: del duenno del disparo que hay ahi o, si no, del que este en esa direccion
func _culpable(p: Vector3) -> Luchador:
	for n in get_tree().get_nodes_in_group(Proyectil.GRUPO):
		var q := n as Proyectil
		if q != null and q.global_position.distance_to(p) < 1.3 and is_instance_valid(q.de) and q.de.bando != duenno.bando:
			return q.de
	var hacia := EclipseComun.llano(p - duenno.global_position)
	var mejor: Luchador = null
	var nota := INF
	for e in EclipseComun.cerca(duenno, duenno.global_position, ALCANCE):
		var d := EclipseComun.llano(e.global_position - duenno.global_position)
		if d.dot(mira()) < 0.0:
			continue
		var x := absf(d.angle_to(hacia)) * 8.0 + d.length() * 0.25
		if e is Jugador and (e as Jugador).lanzo_hace < 1.5:
			x -= 3.0
		if x < nota:
			nota = x
			mejor = e
	return mejor


func deshace() -> void:
	if _fin < 0.0:
		_fin = 0.0


func _physics_process(dt: float) -> void:
	if not is_instance_valid(duenno):
		queue_free()
		return
	_edad += dt
	if bloquea():
		angulo = lerp_angle(angulo, _hacia(duenno as Jugador), 1.0 - exp(-SE_VUELVE * dt))
	for i in range(_vuelven.size() - 1, -1, -1):
		_vuelven[i]["falta"] -= dt
		if _vuelven[i]["falta"] <= 0.0:
			var e: Variant = _vuelven[i]["a"]
			_vuelven.remove_at(i)
			_devuelve(e if is_instance_valid(e) else null)


func _devuelve(e: Luchador) -> void:
	devueltos += 1
	var a := centro() + mira() * 0.12
	var hay := e != null and e.en_pie()
	var b := e.pecho() if hay else a + mira() * 9.0
	var fin := EclipseComun.llega(duenno, a, b, 0.05)
	EclipseRayos.de(get_parent()).rayo(a, fin, 0.34, 1.0, 0.62, 0.32)
	(duenno as Jugador).camara.sacude(0.03, 0.2)
	if hay and fin.distance_to(b) < 0.05:
		e.recibe(EclipseComun.dano(duenno, DANO), b - a, EMPUJE)


func _process(dt: float) -> void:
	if is_instance_valid(duenno):
		global_position = duenno.get_global_transform_interpolated().origin
	rotation.y = angulo
	_golpe = maxf(0.0, _golpe - dt * 3.6)
	_disco.pon("golpe", _golpe)
	if _fin >= 0.0:
		_fin += dt
		if _fin > MUERE:
			queue_free()
			return
	var hay := clampf(_edad / NACE, 0.05, 1.0) * (1.0 - clampf(_fin / MUERE, 0.0, 1.0))
	_disco.pon("hay", hay)
	_sombra.pon("hay", hay)


static func muestra(padre: Node3D) -> void:
	var s := EclipseEscudo.new()
	s._monta()
	padre.add_child(s)
	s.remove_from_group(Barrera.GRUPO)
	s.set_process(false)
	s.set_physics_process(false)
	s._disco.position = Vector3.ZERO
	s._disco.pon("hay", 1.0)
	s._sombra.position = Vector3.ZERO
