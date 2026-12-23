class_name TecnicaGlobos
extends Tecnica
## Globos: cinco globos lo suben despacio hasta cuatro metros, donde no llegan los golpes, y puede ir de lado. Cada golpe que recibe pincha uno y baja.
## Sin globos se queda un instante en el aire, y cae sentado. Si cae encima de un rival, lo deja planchado.

enum Fase { NADA, HINCHA, SUBE, SUSPENSO, CAE, CULO }

const ALTURAS: Array[float] = [0.0, 0.9, 1.7, 2.5, 3.3, 4.0]     ## segun los globos que queden
const HINCHA := 0.36             ## segundos antes de despegar
const SUBE := 2.6                ## m/s
const LADO := 3.0                ## m/s hacia donde diga el joystick
const MAXIMO := 6.0              ## segundos en el aire; despues se van pinchando solos...
const SOLOS := 0.32              ## ...uno cada tanto
const SUSPENSO := 0.30           ## lo que tarda en darse cuenta de que ya no hay globos
const CULO := 0.80               ## segundos sentado en el suelo...
const COJIN := 0.45              ## ...o encima de un rival, que es mas blando
const RECARGA := 7.0
const ALEJA := 2.7
const PLANCHA := 4.0             ## dano al rival sobre el que cae
const PLANCHA_A := 1.05          ## y a que distancia del centro cuenta como encima

var racimo: VerbenaRacimo
var planchados := 0

var _fase := Fase.NADA
var _t := 0.0
var _arriba := 0.0               ## segundos en el aire
var _solos := 0.0
var _vy := 0.0
var _v := Vector3.ZERO
var _sentado := false
var _rato := 0.0                 ## segundos que se queda en el suelo
var _alto := 0.0                 ## lo mas alto que ha estado
var _base := 0.0                 ## altura desde la que despego: puede ser un tejado
var _quien: Jugador
var _cuerpo: VerbenaCuerpo


func _init() -> void:
	super("globos", "Globos")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	_quien = quien as Jugador
	activa = true
	_pasa(Fase.HINCHA)
	_arriba = 0.0
	_solos = 0.0
	_vy = 0.0
	_base = _quien.global_position.y
	_alto = _base
	_v = Vector3(_quien.velocity.x, 0.0, _quien.velocity.z)
	_cuerpo = VerbenaCuerpo.de(_quien)
	_cuerpo.pon(VerbenaCuerpo.CUELGA, INF, 0.14)
	racimo = VerbenaRacimo.new()
	racimo.cuerpo = _cuerpo
	racimo.position = _quien.global_position + Vector3.UP * 1.7
	_cuerpo.mano = racimo.position
	_quien.get_parent().add_child(racimo)
	_quien.camara.aleja = ALEJA
	_quien.golpeado.connect(_golpe)


func suelta(_q: Luchador) -> void:
	if _fase == Fase.HINCHA or _fase == Fase.SUBE:
		_deja_los_globos(false)


## Su postura. Un rival puede haberle puesto otra encima (el gorro y el baile del confeti) y esa se borra sola al acabar
func _postura(cual: int, entra: float) -> void:
	if not is_instance_valid(_cuerpo) or _cuerpo.is_queued_for_deletion():
		_cuerpo = VerbenaCuerpo.de(_quien)
		if is_instance_valid(racimo):
			racimo.cuerpo = _cuerpo
	_cuerpo.pon(cual, INF, entra)


func _pasa(f: Fase) -> void:
	_fase = f
	_t = 0.0


func _golpe(_cantidad: float, _direccion: Vector3) -> void:
	if (_fase == Fase.SUBE or _fase == Fase.HINCHA) and is_instance_valid(racimo):
		_pincha()


func _pincha() -> void:
	racimo.pincha()
	_vy = -2.2   # el tiron
	_quien.camara.sacude(0.03, 0.2)
	if racimo.quedan <= 0:
		_deja_los_globos(true)


## sin: se ha quedado sin ellos. Si los suelta el, cae de pie
func _deja_los_globos(sin: bool) -> void:
	if _quien.golpeado.is_connected(_golpe):
		_quien.golpeado.disconnect(_golpe)
	recarga = espera
	_sentado = sin
	if is_instance_valid(racimo):
		racimo.suelta()
	racimo = null
	if sin:
		_postura(VerbenaCuerpo.SUSTO, 0.05)
		_pasa(Fase.SUSPENSO)
	else:
		if is_instance_valid(_cuerpo):
			_cuerpo.quita(VerbenaCuerpo.CUELGA, 0.12)
		_quien.en_aire(true, "agacha")
		_pasa(Fase.CAE)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if _fase == Fase.NADA:
		return
	var j := quien as Jugador
	_t += dt
	_alto = maxf(_alto, j.global_position.y)
	match _fase:
		Fase.HINCHA:
			if _t >= HINCHA:
				_pasa(Fase.SUBE)
				_vy = 3.4   # el primer tiron, de golpe
		Fase.SUBE:
			_arriba += dt
			if not is_instance_valid(_cuerpo) or _cuerpo.postura != VerbenaCuerpo.CUELGA:
				_postura(VerbenaCuerpo.CUELGA, 0.12)
			if _arriba > MAXIMO:
				_solos -= dt
				if _solos <= 0.0:
					_solos = SOLOS
					_pincha()
		Fase.SUSPENSO:
			if _t >= SUSPENSO or j.is_on_floor():
				_pasa(Fase.CAE)
				_postura(VerbenaCuerpo.SENTADO, 0.08)
		Fase.CAE:
			if (j.is_on_floor() and _t > 0.03) or _t > 2.5:
				_aterriza(j)
		Fase.CULO:
			if _t >= _rato:
				_acaba(j)


func _aterriza(j: Jugador) -> void:
	var debajo := _plancha(j) if _alto - j.global_position.y > 1.2 else false
	_pasa(Fase.CULO)
	_rato = COJIN if debajo else (CULO if _sentado else 0.16)
	if _sentado or debajo:
		_postura(VerbenaCuerpo.SENTADO, 0.05)
		_cuerpo._t = 0.0   # rebota
		if not debajo:
			j.aturde(CULO / j.aguante)
		j.camara.sacude(0.07, 0.3)
		Efectos.humo(j.get_parent(), j.global_position + Vector3.UP * 0.12, Color(0.86, 0.80, 0.72), 12, 0.19, 4.2, 0.55)
		Efectos.aro(j.get_parent(), j.global_position + Vector3.UP * 0.02, 1.5, VerbenaPiezas.AMARILLO, 0.35)
	else:
		Efectos.humo(j.get_parent(), j.global_position + Vector3.UP * 0.08, Color(0.86, 0.80, 0.72), 5, 0.16, 2.0, 0.4)


## Quien este debajo le hace de cojin
func _plancha(j: Jugador) -> bool:
	var hay := false
	for n in j.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == j.bando or not e.en_pie() or e.intocable or e.preso:
			continue
		var d := e.global_position - j.global_position
		if Vector2(d.x, d.z).length() > PLANCHA_A or absf(d.y) > 1.2 or Barrera.detiene(j.get_tree(), j.global_position + Vector3.UP * 2.0, e.pecho(), 0.05, j) != null:
			continue
		hay = true
		planchados += 1
		e.recibe(PLANCHA, d, 3.0)
		e.aturde(0.8)
		e.chafa(Vector3(1.55, 0.22, 1.55), 0.55)
	if hay:
		j.camara.sacude(0.09, 0.35)
	return hay


func _acaba(j: Jugador) -> void:
	_fase = Fase.NADA
	activa = false
	j.en_aire(false)
	j.camara.aleja = 0.0
	if is_instance_valid(_cuerpo):
		_cuerpo.quita()
	_cuerpo = null


func deja() -> void:
	if _fase == Fase.NADA or not is_instance_valid(_quien):
		return
	if _quien.golpeado.is_connected(_golpe):
		_quien.golpeado.disconnect(_golpe)
	if is_instance_valid(racimo):
		racimo.suelta()
	racimo = null
	_acaba(_quien)


func mueve(quien: Luchador, v: Vector3, dt: float) -> Vector3:
	var j := quien as Jugador
	match _fase:
		Fase.HINCHA:
			_v = _v.move_toward(Vector3.ZERO, 9.0 * dt)
			return Vector3(_v.x, v.y, _v.z)
		Fase.SUBE:
			var falta: float = ALTURAS[racimo.quedan if is_instance_valid(racimo) else 0] + _base - j.global_position.y
			_vy = lerpf(_vy, clampf(falta * 2.4, -3.0, SUBE), 1.0 - exp(-3.6 * dt))
			var e := j.entrada.vector if j.entrada and j.puede_actuar() else Vector2.ZERO
			var d := Vector3(e.x, 0.0, e.y).limit_length(1.0).rotated(Vector3.UP, j.camara.guinada)
			_v = _v.move_toward(d * LADO, 6.0 * dt)
			return Vector3(_v.x + j.empuje.x, _vy, _v.z + j.empuje.z)
		Fase.SUSPENSO:
			_v = _v.move_toward(Vector3.ZERO, 12.0 * dt)
			return Vector3(_v.x, 0.0, _v.z)
		Fase.CAE:
			return Vector3(_v.x + j.empuje.x, v.y, _v.z + j.empuje.z)
		Fase.CULO:
			return Vector3(j.empuje.x, v.y, j.empuje.z)
	return v


func muestra(padre: Node3D) -> void:
	VerbenaRacimo.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# tres globos con sus hilos, y la mano
	var pie := c + r * Vector2(0.0, 1.02)
	for q: Array in [[Vector2(-0.52, -0.22), 0.36], [Vector2(0.52, -0.22), 0.36], [Vector2(0.0, -0.58), 0.42]]:
		var o: Vector2 = c + r * q[0]
		var s: float = r * q[1]
		l.draw_line(o + Vector2(0.0, s), pie, col, r * 0.08, true)
		var p := PackedVector2Array()
		for i in 22:
			var a := TAU * i / 22.0
			p.append(o + Vector2(cos(a) * s * (0.96 - 0.16 * maxf(0.0, sin(a))), sin(a) * s * 1.14))
		l.draw_colored_polygon(p, col)
		l.draw_colored_polygon(PackedVector2Array([o + Vector2(0.0, s * 1.02), o + Vector2(-s * 0.26, s * 1.42), o + Vector2(s * 0.26, s * 1.42)]), col)
	return true
