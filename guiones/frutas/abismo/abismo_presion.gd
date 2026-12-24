class_name AbismoPresion
extends Node3D
## Presion: una gota negra vuela hasta el rival, se lo traga y lo aprieta en tres pulsos. Lo suelta pase lo que pase: al acabar, si cae o si este nodo desaparece.

const VUELA := 15.0             ## m/s
const LARGO := 15.0             ## metros que llega
const GOTA := 0.50              ## radio de la gota mientras vuela
const TRAGA := 0.22             ## segundos en envolverlo
const PULSOS := [0.50, 0.98, 1.50]
const DANOS := [8.0, 8.0, 14.0]
const RADIOS := [1.52, 1.24, 1.00, 0.72]   ## al tragar y despues de cada pulso
const SUELTA := 1.60            ## segundos preso
const FLOTA := 0.45             ## lo que lo levanta
const EMPUJE := 5.0
const ROMPE := 0.30
const ALEJA := 0.7              ## metros que se aparta la camara mientras lo aprieta

var quien: Luchador
var blanco: Luchador
var hacia := Vector3.BACK
var preso: Luchador:
	get:
		return preso if is_instance_valid(preso) else null
var dados := 0

var _t := 0.0
var _dentro := -1.0             ## segundos desde que lo trago
var _fin := -1.0
var _recorrido := 0.0
var _golpe := 0.0
var _radio := 0.12
var _radio_fin := 1.0
var _suelo_y := 0.0
var _ladeada := false
var _gota: MeshInstance3D
var _piso: AbismoSuelo
var _ficha: Choque.Ataque


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_gota = _agua()
	add_child(_gota)
	_ficha = Choque.nuevo(quien, "presion", _anula)
	_pinta()


static func _agua() -> MeshInstance3D:
	return AbismoMalla.agua({"espesa": 0.72, "corrientes": 1.0, "tiembla": 0.05, "agua": Color(0.012, 0.125, 0.165)})


func _physics_process(dt: float) -> void:
	_t += dt
	if _fin >= 0.0:
		_fin += dt
		if _fin >= ROMPE + 0.25:
			queue_free()
		return
	if not is_instance_valid(quien):
		_deshaz()
	elif _dentro < 0.0:
		_vuela(dt)
	else:
		_aprieta(dt)


func _vuela(dt: float) -> void:
	_ladeada = true
	AbismoMira.pon(self, AbismoMira.de(quien), ALEJA)
	if is_instance_valid(blanco) and blanco.en_pie() and not blanco.oculto:
		var d := blanco.pecho() - global_position
		hacia = hacia.lerp(d.normalized(), 1.0 - exp(-7.0 * dt)).normalized()
	var a := global_position
	var b := a + hacia * VUELA * smoothstep(0.0, 0.12, _t) * dt
	_recorrido += a.distance_to(b)
	if Barrera.detiene(get_tree(), a, b, GOTA * 0.8, quien, 1.5, _ficha) != null or not AbismoMalla.pared(self, a, b, GOTA * 0.5).is_empty():
		_deshaz()
		return
	_ficha.tramo(a, b, GOTA)
	global_position = b
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable or e.preso:
			continue
		var eje := Vector3(e.global_position.x, clampf(b.y, e.global_position.y + 0.2, e.global_position.y + e.alto), e.global_position.z)
		if eje.distance_to(b) < e.radio + GOTA:
			if _ficha.ahora():
				_ficha.vivo = false
				_traga(e)
			return
	if _recorrido > LARGO or b.y < 0.1:
		_deshaz()


func _traga(e: Luchador) -> void:
	preso = e
	_dentro = 0.0
	_suelo_y = e.global_position.y
	e.preso = true
	_piso = AbismoSuelo.crea(1.5, 4.4)
	_piso.top_level = true
	get_parent().add_child(_piso)
	_piso.global_position = Vector3(e.global_position.x, AbismoSuelo.ALTO, e.global_position.z)
	AbismoCorona.lanza(get_parent(), Vector3(e.global_position.x, 0.0, e.global_position.z), 1.35, 1.25, 0.55, 9.0)
	_sacude(0.03, 0.25)


func _aprieta(dt: float) -> void:
	_dentro += dt
	_ladeada = true
	AbismoMira.pon(self, AbismoMira.de(quien), ALEJA)
	var e := preso
	if e == null or not e.en_pie() or not e.preso:
		_deshaz()
		return
	e.global_position = Vector3(_piso.global_position.x, _suelo_y + FLOTA * smoothstep(0.0, 0.30, _dentro) + 0.05 * sin(_dentro * 6.0), _piso.global_position.z)
	if dados == 2:   # el ultimo apreton lo dobla
		e.techo = lerpf(e.alto, 1.15, smoothstep(0.0, 1.0, (_dentro - PULSOS[1]) / 0.40))
	if dados < PULSOS.size() and _dentro >= PULSOS[dados]:
		var ultimo := dados == PULSOS.size() - 1
		_golpe = 1.0
		dados += 1
		var centro := global_position
		AbismoCorona.gotas(get_parent(), centro, 9 if ultimo else 6, 0.13, 3.6, 0.5)
		Efectos.aro(get_parent(), Vector3(centro.x, 0.0, centro.z), 2.1 if ultimo else 1.7, AbismoMalla.PIEL.lightened(0.15), 0.35, 0.24)
		_sacude(0.055 if ultimo else 0.025, 0.25)
		e.recibe(DANOS[dados - 1], Vector3.ZERO, 0.0)
		Destrozos.sacude(centro, 2.1 if ultimo else 1.4, quien, "presion", 0.5 if ultimo else 0.0)
	if _dentro >= SUELTA:
		_escupe()


## Revienta y lo deja caer hacia fuera
func _escupe() -> void:
	var e := preso
	_libra()
	if e != null and e.en_pie():
		var d := e.global_position - quien.global_position
		d.y = 0.0
		e.empuje = d.normalized() * EMPUJE * e.aplomo
	AbismoCorona.lanza(get_parent(), Vector3(global_position.x, 0.0, global_position.z), 1.9, 1.7, 0.7, 9.0)
	_deshaz()


func _libra() -> void:
	if _ladeada:
		_ladeada = false
		AbismoMira.quita(self, AbismoMira.de(quien))
	var e := preso
	if e != null and e.preso:
		e.techo = INF
		e.preso = false
	preso = null


## Un ataque mas fuerte la revienta en el aire
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_deshaz()


func _deshaz() -> void:
	if _fin >= 0.0:
		return
	_libra()
	_fin = 0.0
	_radio_fin = _radio
	_ficha.vivo = false
	AbismoCorona.gotas(get_parent(), global_position, 8, 0.15, 3.6, 0.55)


func _exit_tree() -> void:
	_libra()
	if is_instance_valid(_piso):
		_piso.queue_free()


func _sacude(fuerza: float, dura: float) -> void:
	if quien is Jugador:
		(quien as Jugador).camara.sacude(fuerza, dura)


func _process(dt: float) -> void:
	_golpe = maxf(0.0, _golpe - dt * 5.0)
	_pinta()


func _pinta() -> void:
	var talla := Vector3.ONE
	if _fin >= 0.0:
		_radio = _radio_fin
		_gota.material_override.set_shader_parameter("rompe", clampf(_fin / ROMPE, 0.0, 1.0))
		_gota.visible = _fin < ROMPE
	elif _dentro < 0.0:
		_radio = lerpf(0.14, GOTA, smoothstep(0.0, 0.20, _t))
		talla = Vector3(0.90, 0.90, 1.28)
		if hacia.length() > 0.5 and is_inside_tree():
			_gota.global_basis = Basis.looking_at(hacia, Vector3.UP if absf(hacia.y) < 0.95 else Vector3.RIGHT)
	else:
		_gota.basis = Basis()
		var i := dados
		var desde: float = RADIOS[maxi(i - 1, 0)] if i > 0 else GOTA
		var a: float = RADIOS[i]
		var cuando: float = PULSOS[i - 1] if i > 0 else 0.0
		var s := _dentro - cuando
		var u := clampf(s / (0.09 if i > 0 else TRAGA), 0.0, 1.0)
		_radio = lerpf(desde, a, u * u * (3.0 - 2.0 * u))
		if i > 0:   # se pasa de apretada y rebota
			_radio *= 1.0 - 0.20 * exp(-s * 9.0) * cos(s * 24.0) * u
		if i < PULSOS.size():   # antes de cada pulso coge aire
			_radio *= 1.0 + 0.09 * smoothstep(PULSOS[i] - 0.16, PULSOS[i] - 0.01, _dentro)
		var cual := preso
		if cual != null:
			global_position = cual.global_position + Vector3.UP * lerpf(cual.alto * 0.52, minf(cual.techo, cual.alto) * 0.52, 0.8)
		_piso.abre = smoothstep(0.0, 0.25, _dentro)
	_gota.scale = talla * _radio if _dentro >= 0.0 or _fin >= 0.0 else Vector3.ONE
	if _dentro < 0.0 and _fin < 0.0:
		_gota.basis = _gota.basis.orthonormalized() * Basis.from_scale(talla * _radio)
	_gota.material_override.set_shader_parameter("golpe", _golpe)
	_gota.material_override.set_shader_parameter("deprisa", 1.0 + 0.8 * dados)
	if is_instance_valid(_piso) and _fin >= 0.0:
		_piso.borra = clampf(_fin / (ROMPE + 0.2), 0.0, 1.0)


static func muestra(padre: Node3D) -> void:
	padre.add_child(_agua())
	padre.add_child(AbismoSuelo.crea(1.0, 2.0, 1.0))
	AbismoCorona.muestra(padre)
