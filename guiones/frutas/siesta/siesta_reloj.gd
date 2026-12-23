class_name SiestaReloj
extends Node3D
## Despertador con zapatillas: anda solo dos segundos hacia su rival haciendo tictac, se pone a temblar y suelta un timbrazo.
## En el suelo lleva una esfera de reloj que se va llenando: lo que falta y hasta donde llega.

enum Fase { ANDA, TIEMBLA, ROTO }

const ANDA_T := 2.0
const TIEMBLA_T := 0.38
const RAPIDEZ := 4.8
const AL_LADO := 0.95          ## metros a la derecha de su rival a los que se planta: delante lo taparia la espalda de quien lo lanza
const PARA := 0.12
const RADIO := 3.0
const DANO := 14.0
const ATURDE := 0.8
const EMPUJE := 5.5
const GRUESO := 0.45           ## de lo que choca mientras anda
const ASOMA := 0.18            ## segundos antes del timbrazo en que ya choca todo el circulo
const TALLA := 0.94
const TIC := 0.25
const PASO := 0.62             ## metros de cada zancada

var quien: Luchador
var blanco: Luchador
var meta := Vector3.ZERO
var fase := Fase.ANDA

var _t := 0.0
var _va := Vector3.BACK
var _salida := Vector3.ZERO    ## donde estaba quien lo lanzo
var _ido := 0.0
var _anda := 0.0               ## 0 quieto, 1 andando
var _yaw := INF
var _cuerpo: MeshInstance3D
var _suelo: MeshInstance3D
var _ficha: Choque.Ataque


static func lanza(quien_: Luchador, desde: Vector3, meta_: Vector3, blanco_: Luchador) -> SiestaReloj:
	var r := SiestaReloj.new()
	r.quien = quien_
	r.blanco = blanco_
	r.meta = Vector3(meta_.x, 0.0, meta_.z)
	r.position = Vector3(desde.x, 0.0, desde.z)
	r._salida = quien_.global_position
	r._va = (r.meta - r.position).normalized() if r.meta.distance_to(r.position) > 0.1 else quien_.global_basis.z
	r._ficha = Choque.nuevo(quien_, "despertador", r._anula)
	r._monta()
	quien_.get_parent().add_child(r)
	return r


func _monta() -> void:
	_cuerpo = SiestaMalla.nodo(SiestaPiezas.reloj(), 0.0062)
	_cuerpo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	add_child(_cuerpo)
	_cuerpo.scale = Vector3.ONE * 0.01
	_suelo = SiestaAro.sombra(RADIO)
	_suelo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_suelo.position.y = 0.02
	var q := _suelo.material_override as ShaderMaterial
	q.set_shader_parameter("tipo", 1)
	q.set_shader_parameter("radio", RADIO)
	q.set_shader_parameter("color", SiestaMalla.CORAL)
	add_child(_suelo)


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien):
		queue_free()
		return
	match fase:
		Fase.ANDA:
			_camina(dt)
			if _t >= ANDA_T:
				fase = Fase.TIEMBLA
		Fase.TIEMBLA:
			_anda = 0.0
			if _t > ANDA_T + TIEMBLA_T - ASOMA:
				_ficha.disco(global_position, RADIO, 2.2)
			else:
				_ficha.tramo(global_position + Vector3.UP * 0.8, global_position + Vector3.UP * 0.8, GRUESO)
			if _t >= ANDA_T + TIEMBLA_T and _ficha.ahora():
				_ficha.vivo = false
				_suena()


func _camina(dt: float) -> void:
	if is_instance_valid(blanco) and blanco.en_pie() and not blanco.oculto:
		var hacia := blanco.global_position - _salida
		hacia.y = 0.0
		meta = Vector3(blanco.global_position.x, 0.0, blanco.global_position.z) + hacia.normalized().cross(Vector3.UP) * AL_LADO
	var d := meta - global_position
	d.y = 0.0
	var lejos := d.length()
	if lejos > 0.05:
		var ang := lerp_angle(atan2(_va.x, _va.z), atan2(d.x, d.z), 1.0 - exp(-7.0 * dt))
		_va = Vector3(sin(ang), 0.0, cos(ang))
	_anda = move_toward(_anda, 1.0 if lejos > PARA else 0.0, dt * 6.0)
	var a := global_position
	var b := a + _va * minf(RAPIDEZ * _anda * smoothstep(0.0, 0.3, _t) * dt, maxf(0.0, lejos - PARA * 0.5))
	if SiestaMalla.pared(self, a + Vector3.UP * 0.7, b + Vector3.UP * 0.7 + _va * 0.5):
		b = a
	if Barrera.detiene(get_tree(), a + Vector3.UP * 0.8, b + Vector3.UP * 0.8 + _va * 0.05, GRUESO, quien, 1.0, _ficha) != null:
		_rompe()
		return
	_ficha.tramo(a + Vector3.UP * 0.8, b + Vector3.UP * 0.8, GRUESO)
	_ido += a.distance_to(b)
	global_position = b


## Otro ataque lo parte antes de tiempo
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_rompe()


func _rompe() -> void:
	if fase == Fase.ROTO:
		return
	fase = Fase.ROTO
	_ficha.vivo = false
	SiestaTimbre.crea(get_parent(), global_position, RADIO, true)
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.7, SiestaMalla.LAVANDA, 7, 0.26, 2.6, 0.6)
	queue_free()


func _suena() -> void:
	fase = Fase.ROTO
	var mundo := get_parent()
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie():
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		if d.length() > RADIO + e.radio * 0.5 or absf(e.global_position.y) > 2.6 or Barrera.detiene(get_tree(), global_position + Vector3.UP * 0.9, e.pecho(), 0.0, quien, 1.0, _ficha) != null:
			continue
		e.recibe(DANO, d if d.length() > 0.05 else _va, EMPUJE)
		if e.en_pie():
			e.aturde(ATURDE)
	SiestaTimbre.crea(mundo, global_position, RADIO)
	Efectos.aro(mundo, global_position + Vector3.UP * 0.02, RADIO, SiestaMalla.ORO, 0.40, 0.20)
	Efectos.aro(mundo, global_position + Vector3.UP * 0.03, RADIO * 0.72, SiestaMalla.CORAL, 0.55, 0.16)
	Efectos.humo(mundo, global_position + Vector3.UP * 0.8, SiestaMalla.CREMA, 9, 0.34, 4.0, 0.55)
	if quien is Jugador:
		var cerca := quien.global_position.distance_to(global_position)
		(quien as Jugador).camara.sacude(clampf(0.13 - cerca * 0.008, 0.04, 0.12), 0.5)
	queue_free()


func _process(dt: float) -> void:
	if fase == Fase.ROTO:
		return
	var q := _cuerpo.material_override as ShaderMaterial
	var qs := _suelo.material_override as ShaderMaterial
	qs.set_shader_parameter("avance", clampf(_t / (ANDA_T + TIEMBLA_T), 0.0, 1.0))
	# el circulo se abre mientras se aleja: de entrada taparia medio suelo alrededor de quien lo lanza
	var r := RADIO * lerpf(0.36, 1.0, smoothstep(0.15, 1.15, _t))
	_suelo.scale = Vector3(r, 1.0, r)
	qs.set_shader_parameter("radio", r)
	var quiere := SiestaMalla.de_lado(self, global_position, _va, 0.95)
	_yaw = quiere if _yaw == INF else lerp_angle(_yaw, quiere, 1.0 - exp(-9.0 * dt))
	var ciclo := _ido / PASO * PI
	var nace := clampf(_t / 0.22, 0.0, 1.0)
	var k := TALLA * (smoothstep(0.0, 1.0, nace) + 0.25 * sin(nace * PI))
	if fase == Fase.ANDA:
		# patas de tijera, bote en cada paso y un vaiven que marca el tictac
		var tic := int(_t / TIC)
		var vaiven := (1.0 if tic % 2 == 0 else -1.0) * smoothstep(0.0, 0.10, fmod(_t, TIC)) * 0.11
		q.set_shader_parameter("giro", sin(ciclo) * 0.85 * _anda)
		q.set_shader_parameter("hora", float(tic) / 12.0)
		var bote := absf(cos(ciclo)) * 0.10 * _anda + (1.0 - _anda) * 0.05 * absf(sin(_t * 9.0))
		_cuerpo.position = Vector3.UP * bote
		_cuerpo.basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, vaiven - 0.10 * _anda) * Basis.from_scale(Vector3(k, k * (1.0 + bote * 0.6), k).max(Vector3.ONE * 0.001))
	else:
		# tiembla, se hincha y se pone rojo
		var u := clampf((_t - ANDA_T) / TIEMBLA_T, 0.0, 1.0)
		q.set_shader_parameter("giro", 0.12)
		q.set_shader_parameter("hora", _t * 3.0)
		q.set_shader_parameter("destello", 0.55 * absf(sin(u * u * 22.0)))
		var h := TALLA * (1.0 + 0.26 * u * u)
		_cuerpo.position = Vector3(sin(_t * 97.0) * 0.045, 0.06 * absf(sin(_t * 61.0)), cos(_t * 83.0) * 0.03) * (0.4 + u)
		_cuerpo.basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, sin(_t * 88.0) * 0.13 * (0.4 + u)) * Basis.from_scale(Vector3(h, h * (1.0 + 0.10 * sin(_t * 70.0) * u), h))
