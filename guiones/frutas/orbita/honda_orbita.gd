class_name HondaOrbita
extends Node3D
## La gravedad de uno agarra a un rival: lo arrastra en espiral, le hace dar una vuelta entera a su alrededor y lo suelta cuando la curva
## apunta hacia donde mira la camara. Al otro lo suelta siempre, aunque este nodo desaparezca a medias.

const AVISA := 0.12            ## las cintas llegan hasta el; hasta entonces no lo tiene
const ORBITA := 2.15           ## metros a los que le hace dar la vuelta
const SUBE := 0.75             ## lo que lo levanta del suelo
const ACERCA := 7.0            ## con que ganas lo trae: metros por segundo por cada metro que falta
const EMPIEZA := 3.5           ## radianes por segundo al agarrarlo...
const ACABA := 14.5            ## ...y lanzado
const ACELERA := 20.0
const TOPE := 1.9              ## segundos como mucho dando vueltas
const DANO := 16.0
const DANO_CHOQUE := 8.0
const LANZA := 15.5            ## metros por segundo con que sale: unos siete metros y medio
const ALZA := 4.2
const VUELA := 0.75            ## segundos en que todavia puede chocar con otro
const ALCANZA := 0.95          ## metros entre los dos para que choquen
const FIN := 0.35
const TENSA := 6               ## puntos de cada cinta que van de la mano al cuerpo; los demas lo rodean
const VUELTAS := 1.0           ## las que le da cada cinta al cuerpo: con mas vueltas, o mas anchas, se doblan en esquina
const CINTURA := 0.38          ## metros del cuerpo a la cinta que lo rodea

enum { AGARRA, GIRA, VUELO, ACABADO }

var quien: Jugador
var preso: Luchador
var hace := AGARRA
var ficha: Choque.Ataque
var barrido := 0.0             ## radianes que lleva dados
var _t := 0.0
var _a := 0.0                  ## angulo en que esta, visto desde quien lo agarra
var _r := 0.0
var _y := 0.0
var _w := 0.0
var _s := 1.0                  ## sentido de la vuelta
var _cogido := false
var _hacia := Vector3.FORWARD
var _fijo := Vector3.ZERO
var _golpeados := {}
var _rastro := PackedVector3Array()
var _ahora := Vector3.ZERO
var _antes := Vector3.ZERO
var _fin := 0.0
var _suelo: MeshInstance3D
var _q: ShaderMaterial
var _cinta: CintaOrbita


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_physics_priority = 40   # despues de que se hayan movido todos: el sitio del preso lo dice este nodo
	_suelo = PiezasOrbita.suelo(ORBITA + 0.75, {"tira": 1.0, "opaco": 0.30, "brazos": 4.0, "forma": 0.0})
	_suelo.position.y = 0.015
	_q = _suelo.material_override
	add_child(_suelo)
	_cinta = CintaOrbita.crea([PiezasOrbita.NARANJA, PiezasOrbita.COBALTO, PiezasOrbita.CREMA, PiezasOrbita.COBALTO])
	add_child(_cinta)
	if preso == null:
		return
	ficha = Choque.nuevo(quien, "honda", _anula)
	var d := PiezasOrbita.llano(preso.global_position - quien.global_position)
	_a = atan2(d.x, d.z)
	_r = d.length()
	_y = preso.global_position.y
	_ahora = preso.global_position
	_antes = _ahora
	# por el lado en que, dada la vuelta, antes queda la curva hacia donde se quiere lanzar
	_s = 1.0 if _falta(1.0) <= _falta(-1.0) + 0.05 else -1.0


## Hacia donde lo va a lanzar. La camara de un bot sigue siempre a su presa, y no pararia de dar vueltas: el lo decide al agarrarlo
func _destino() -> Vector3:
	if not quien is Bot:
		return PiezasOrbita.frente(quien)
	if _fijo == Vector3.ZERO:
		_fijo = PiezasOrbita.frente(quien)
	return _fijo


## Radianes que faltan para que, girando en ese sentido, la curva apunte hacia ese lado
func _falta(s: float) -> float:
	var h := _destino()
	return fposmod(s * (atan2(h.x, h.z) - s * PI * 0.5 - _a), TAU)


func _dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, cos(a))


func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	_suelta()
	Choque.recula(quien, punto)
	_acaba()


func _vale() -> bool:
	return is_instance_valid(preso) and preso.en_pie()


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien):
		queue_free()
		return
	match hace:
		AGARRA:
			if not _vale() or preso.preso or preso.intocable or not quien.puede_actuar():
				_acaba()
				return
			ficha.tramo(quien.pecho(), preso.pecho(), 0.25)
			_antes = _ahora
			_ahora = preso.global_position
			if _t >= AVISA:
				if Barrera.detiene(get_tree(), quien.pecho(), preso.pecho(), 0.0, quien, 1.0, ficha) != null or not ficha.ahora():
					if ficha.vivo:
						_acaba()
					return
				_coge()
		GIRA:
			if not is_instance_valid(preso) or not preso.preso or not quien.puede_actuar():
				_suelta()   # se lo han quitado, ha caido, o a el le han cortado
				_acaba()
				return
			_gira(dt)
		VUELO:
			_vuelo()
		ACABADO:
			_fin += dt
			if _fin > FIN:
				queue_free()


func _coge() -> void:
	hace = GIRA
	_t = 0.0
	_cogido = true
	_w = EMPIEZA
	var d := PiezasOrbita.llano(preso.global_position - quien.global_position)
	_a = atan2(d.x, d.z)
	_r = d.length()
	preso.preso = true
	Efectos.aro(get_parent(), preso.global_position, 1.3, PiezasOrbita.COBALTO, 0.35, 0.3)
	Efectos.humo(get_parent(), preso.global_position + Vector3.UP * 0.1, Color(0.80, 0.76, 0.70), 6, 0.2, 1.8, 0.5)


func _gira(dt: float) -> void:
	_w = move_toward(_w, ACABA, ACELERA * dt)
	var paso := _w * dt
	_a = wrapf(_a + _s * paso, -PI, PI)
	barrido += paso
	_r = lerpf(_r, ORBITA, 1.0 - exp(-ACERCA * dt))
	_y = lerpf(_y, quien.global_position.y + SUBE, 1.0 - exp(-6.0 * dt))
	var c := quien.global_position
	var meta := c + _dir(_a) * _r
	# si hay una pared, la vuelta se estrecha
	var cabe := PiezasOrbita.libre(quien, c, meta)
	meta = Vector3(cabe.x, _y, cabe.z)
	_antes = _ahora
	_ahora = meta
	preso.global_position = meta
	_tumba(minf(1.0, barrido / 1.2))
	ficha.tramo(_antes + Vector3.UP * 0.6, _ahora + Vector3.UP * 0.6, 0.45)
	_apunta_rastro()
	_da_a_otros(_tangente(), false)
	# el que lo agarra gira con el
	quien.apunta = _a
	quien.rumbo = lerp_angle(quien.rumbo, _a, 1.0 - exp(-30.0 * dt))
	# suelta en cuanto lleva una vuelta y la curva apunta hacia donde mira la camara
	_hacia = _destino()
	var falta := _falta(_s)
	if _t >= TOPE or (barrido >= TAU * 0.98 and (falta < paso or falta > TAU - paso)):
		_lanza()


func _tangente() -> Vector3:
	return _dir(_a + _s * PI * 0.5)


## Tumbado en el aire: los pies hacia fuera y la cabeza hacia el centro
func _tumba(cuanto: float) -> void:
	var arriba := Vector3.UP.slerp((-_dir(_a) + Vector3.UP * 0.35).normalized(), 0.85 * cuanto).normalized()
	var z := _tangente()
	var x := arriba.cross(z).normalized()
	preso.global_basis = Basis(x, arriba, x.cross(arriba)).orthonormalized()


func _suelta() -> void:
	if not _cogido:
		return
	_cogido = false
	if is_instance_valid(preso):
		preso.preso = false
		preso.global_rotation = Vector3(0.0, atan2(_tangente().x, _tangente().z), 0.0)
		if preso is Jugador:
			(preso as Jugador).rumbo = preso.global_rotation.y


func _lanza() -> void:
	if not ficha.ahora():
		return
	ficha.vivo = false
	_suelta()
	hace = VUELO
	_t = 0.0
	if not _vale():
		_acaba()
		return
	preso.recibe(DANO, _hacia, LANZA)
	preso.eleva(ALZA)
	Efectos.chispas(get_parent(), preso.pecho(), _hacia, PiezasOrbita.NARANJA, 14)
	Efectos.aro(get_parent(), quien.global_position, ORBITA + 1.0, PiezasOrbita.NARANJA, 0.38, 0.2)
	quien.camara.sacude(0.06, 0.35)


## Va por el aire: si encuentra a otro, o una pared, le duele mas; y al otro tambien
func _vuelo() -> void:
	if not is_instance_valid(preso) or _t > VUELA:
		_acaba()
		return
	_antes = _ahora
	_ahora = preso.global_position
	_apunta_rastro()
	if _da_a_otros(_hacia, true) or (_t > 0.06 and preso.is_on_wall()):
		if preso.en_pie():
			preso.recibe(DANO_CHOQUE, -_hacia, 2.0)
			preso.empuje *= 0.25
		quien.camara.sacude(0.05, 0.3)
		_acaba()


func _da_a_otros(va: Vector3, sueltos: bool) -> bool:
	for e in PiezasOrbita.rivales(quien, _ahora, ALCANZA):
		if e == preso or _golpeados.has(e) or absf(e.global_position.y - _ahora.y) > 1.6:
			continue
		_golpeados[e] = true
		var d := PiezasOrbita.llano(e.global_position - _ahora).normalized()
		e.recibe(DANO_CHOQUE, va + d * 0.6, 8.0)
		Efectos.chispas(get_parent(), e.pecho() - va * 0.3, -va, PiezasOrbita.CREMA, 12)
		if sueltos:
			return true
	return false


func _acaba() -> void:
	if hace != ACABADO:
		_suelta()
		if ficha != null:
			ficha.vivo = false
		hace = ACABADO
		_fin = 0.0


func corta() -> void:
	if hace in [AGARRA, GIRA]:
		_suelta()
		_acaba()


func _exit_tree() -> void:
	_suelta()


func _apunta_rastro() -> void:
	_rastro.append(_ahora + preso.global_basis.y * 0.85)   # el centro del cuerpo, que va tumbado
	if _rastro.size() > 24:
		_rastro.remove_at(0)


func _process(_dt: float) -> void:
	if not is_instance_valid(quien):
		return
	var f := Engine.get_physics_interpolation_fraction()
	var c := quien.get_global_transform_interpolated().origin
	_suelo.global_position = Vector3(c.x, maxf(0.0, c.y) + 0.015, c.z)
	var abre := clampf(_t / 0.18, 0.0, 1.0) if hace == AGARRA else 1.0
	_q.set_shader_parameter("forma", abre)
	_q.set_shader_parameter("reloj", (_t if hace == AGARRA else barrido * 0.22 + 0.2))
	_q.set_shader_parameter("rompe", clampf(_fin / FIN, 0.0, 1.0) if hace == ACABADO else (clampf(_t / 0.4, 0.0, 1.0) if hace == VUELO else 0.0))
	# el rastro de lo que va dando vueltas
	var n := _rastro.size()
	var apaga := 1.0 - (clampf(_fin / FIN, 0.0, 1.0) if hace == ACABADO else 0.0)
	if n > 5:
		_cinta.rastro(0, _rastro, f if hace != ACABADO else 1.0, 0.72, 0.21 * apaga, 0.0, true, 0.34)
	if hace in [VUELO, ACABADO] or not is_instance_valid(preso):
		_cinta.apaga(1)
		_cinta.apaga(2)
	else:
		_ata(c + Vector3.UP * 1.32 + _dir(_a) * 0.45)
	_cinta.sube()


## Lo que tira de el: dos cintas trenzadas que salen de las manos, llegan al cuerpo y se le enroscan de los hombros a las rodillas
func _ata(mano: Vector3) -> void:
	var cuerpo := preso.get_global_transform_interpolated()
	var eje := cuerpo.basis.y.normalized()
	var x := _tangente()   # siempre de costado al cuerpo, vaya de pie o tumbado
	x = (x - eje * x.dot(eje)).normalized()
	var y := eje.cross(x)
	var llega := clampf(_t / AVISA, 0.05, 1.0) if hace == AGARRA else 1.0
	var l := PackedVector3Array()
	l.resize(CintaOrbita.PUNTOS)
	for k in 2:
		var a := PI * k - _s * _t * 7.0
		var borde := cuerpo.origin + eje * 1.50 + (x * cos(a) + y * sin(a)) * CINTURA
		var d := borde - mano
		var lado := Vector3.UP.cross(d).normalized()
		var alto := d.cross(lado).normalized()
		var ancho := 0.06 + 0.05 * d.length()
		for i in CintaOrbita.PUNTOS:
			var s := float(i) / (CintaOrbita.PUNTOS - 1) * llega
			var u := s * (CintaOrbita.PUNTOS - 1) / (TENSA - 1)
			var q: Vector3
			if u <= 1.0:
				var g := u * PI * 1.2 - _t * 12.0 + PI * k
				q = mano + d * u + (lado * cos(g) + alto * sin(g)) * ancho * sin(PI * u)
			else:
				var v := (u - 1.0) * (TENSA - 1) / (CintaOrbita.PUNTOS - TENSA)
				var g := a + _s * TAU * VUELTAS * v
				q = cuerpo.origin + eje * lerpf(1.50, 0.35, v) + (x * cos(g) + y * sin(g)) * CINTURA * (1.0 - 0.15 * v)
			l[i] = q
		for pasada in 3:   # lima la esquina de donde deja de tirar y empieza a rodear
			var antes := l[0]
			for i in range(1, CintaOrbita.PUNTOS - 1):
				var q := l[i]
				l[i] = (antes + q * 2.0 + l[i + 1]) * 0.25
				antes = q
		for i in CintaOrbita.PUNTOS:
			var s := float(i) / (CintaOrbita.PUNTOS - 1)
			_cinta.pon(k + 1, i, l[i], lerpf(0.085, 0.055, smoothstep(0.18, 0.40, s)) * minf(1.0, 0.25 + s * 7.0) * sqrt(minf(1.0, (1.0 - s) * 5.0)))


static func muestra(padre: Node3D) -> void:
	var h := HondaOrbita.new()
	padre.add_child(h)
	h.set_process(false)
	h.set_physics_process(false)
	h._q.set_shader_parameter("forma", 1.0)
	h._cinta.pon(0, 0, Vector3.ZERO, 0.01)
	h._cinta.pon(0, 1, Vector3.UP * 0.01, 0.01)
	h._cinta.sube()
