class_name TecnicaQuiebro
extends Tecnica
## Quiebro: un salto corto hacia donde apunte el joystick y, si esta suelto, hacia el lado. Mientras dura, nada le da ni lo atrapa. Si un ataque estaba a
## punto de alcanzarlo, lo ha clavado: vuelve antes y quien ha fallado ensena el punto flaco. Lo de volver antes no pasa dos veces seguidas, y saltar gasta
## tambien parte del paso al lado: si no, clavandolos todos no habria quien le diera; y si lo gastara entero, usarlo seria peor que estarse quieto
## (medido en la prueba `temple`, parte esquiva).
## Lanzado a la carrera no la pierde: el salto va mas deprisa de lo que venia (a 66 m/s, 30 m en vez de 22) y sale corriendo igual hacia ese lado.

const T := RamaTemple.N
const GANA := 1.25             ## a la carrera, por cuanto multiplica lo que venia corriendo
const JUSTO := 0.15            ## segundos desde que salta en que un ataque que pase por donde estaba cuenta como clavado

var _t := 0.0
var _va := Vector3.BACK
var _clavado := false
var _premiado := false         ## el anterior ya volvio antes
var _desde := Vector3.ZERO     ## donde estaba al saltar
var _de: Jugador
var _venia := 0.0              ## a cuanto corria al saltar
var _iba := Vector3.ZERO       ## y hacia donde
var _corre := 0.0              ## m/s de media durante el salto


func _init() -> void:
	super("quiebro", "Quiebro")
	rama = Autoria.CUERPO
	espera = T["quiebro_recarga"]


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_clavado = false
	var v := j.entrada.vector if j.entrada else Vector2.ZERO
	var cerca := j.blanco(9.0)
	if v.length() > EntradaTactil.MUERTA:
		_va = Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, j.camara.guinada).normalized()
	elif cerca != null:      # de lado, sin perderle la cara
		var d := cerca.global_position - j.global_position
		_va = Vector3(-d.z, 0.0, d.x).normalized() * (1.0 if randf() < 0.5 else -1.0)
	else:
		_va = -j.global_basis.z
	espera = float(T["quiebro_recarga"]) * (1.0 - (j.dotes.t.v("calma") if j.dotes != null else 0.0))
	_de = j
	_desde = j.global_position
	_iba = Vector3(j.velocity.x, 0.0, j.velocity.z)
	_venia = j.rapidez
	_corre = maxf(float(T["quiebro_lejos"]) / float(T["quiebro_dura"]) * (j.dotes.voluntad.salta() if j.dotes != null else 1.0), _venia * GANA)
	j.intocable = true
	if j.dotes != null:
		j.dotes.voluntad.aparta = T["quiebro_dura"]
		j.dotes.voluntad.quiebro = self
		j.dotes.voluntad.espera = maxf(j.dotes.voluntad.espera, j.dotes.voluntad.cada() * float(T["quiebro_gasta"]))
		_mira_si_justo(j)
	j.gesto("salto")
	j.ladea(_va)
	Efectos.humo(j.get_parent(), j.global_position + Vector3.UP * 0.12, RamaTemple.CARDENILLO.lightened(0.4), 8, 0.17, 2.6, 0.5, 0.5)
	Efectos.aro(j.get_parent(), j.global_position, 1.1, RamaTemple.CARDENILLO, 0.3)


## true: es el primer ataque que le pasa por encima en este salto
func clava() -> bool:
	if _clavado or not activa:
		return false
	_clavado = true
	return true


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba(quien as Jugador)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t <= JUSTO:
		_mira_si_justo(quien as Jugador)
	if _t >= float(T["quiebro_dura"]):
		_acaba(quien as Jugador)


## Hay un ataque que ahora mismo le habria dado donde estaba o, si venia corriendo, donde estaria ya?
func _mira_si_justo(j: Jugador) -> void:
	if _clavado or j.dotes == null:
		return
	var x := Voluntad.amenaza(_desde, j)
	if x == null and _venia > 2.0:
		x = Voluntad.amenaza(_desde + _iba * _t, j)
	if x != null and is_instance_valid(x.quien):
		j.dotes.voluntad.clavado(x.quien)


func _acaba(j: Jugador) -> void:
	activa = false
	j.intocable = false
	_premiado = _clavado and not _premiado
	recarga = espera * (float(T["quiebro_premio"]) if _premiado else 1.0)
	if _venia > 2.0 and j.entrada != null and j.entrada.vector.length() > EntradaTactil.MUERTA:      # sigue a lo que venia, ya hacia el otro lado
		j.rapidez = _venia
		j.rumbo = atan2(_va.x, _va.z)
	j.deja_gesto("salto")


func deja() -> void:
	if activa and is_instance_valid(_de):
		_de.intocable = false
	activa = false


## Sale deprisa y se va frenando: recorre lo suyo en lo que dura
func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	var u := clampf(_t / float(T["quiebro_dura"]), 0.0, 1.0)
	var va := _va * _corre * (1.6 - 1.2 * u)
	return Vector3(va.x, v.y, va.z)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["quiebro"], c, r, col)
