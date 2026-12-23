class_name EclipseSol
extends Node3D
## Sol que baja del cielo, se posa de golpe y se pone como en un ocaso, hundiendose en el suelo que deja ardiendo.

enum Fase { BAJA, POSADO, ROTO }

const RADIO := 4.0             ## alcance del golpe
const DANO := 34.0
const EMPUJE := 7.0
const ALCANZA_ALTO := 2.8      ## a quien tenga los pies mas arriba no le llega
const TALLA := 1.2             ## radio del sol
const CORONA := 0.80
const DESDE := 8.0             ## altura a la que aparece
const POSA := 1.0              ## y a la que se queda su centro
const TARDA := 0.62            ## segundos hasta que se posa
const ASOMA := 0.16            ## los ultimos, en que ya choca con otros ataques
const AGUANTA := 0.30          ## segundos posado antes de hundirse
const SE_PONE := 0.80
const ARDE := 4.0
const APAGA := 0.8             ## los ultimos segundos del fuego, en que ya se retira
const CADA := 0.5
const DANO_ARDE := 3.0
const RADIO_ARDE := 3.5

var quien: Luchador
var fase := Fase.BAJA
var quemados := 0              ## veces que ha quemado, para las pruebas
var _t := 0.0
var _y := DESDE
var _toca := CADA
var _ficha: Choque.Ataque
var _sol: EclipseDisco
var _suelo: EclipseDisco


static func lanza(quien_: Jugador, donde: Vector3) -> EclipseSol:
	var s := EclipseSol.new()
	s.quien = quien_
	s._ficha = Choque.nuevo(quien_, "mediodia", s._anula)
	s._monta()
	s.position = Vector3(donde.x, 0.0, donde.z)
	quien_.get_parent().add_child(s)
	return s


func _monta() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_suelo = EclipseDisco.crea(RADIO_ARDE, 1.0, 0.0, true, 22.0)
	_suelo.pon("velo", 0.26)
	_suelo.pon("gira", 0.02)
	_suelo.pon("hay", 0.0)
	_suelo.position.y = 0.021
	add_child(_suelo)
	_sol = EclipseDisco.crea(TALLA, CORONA, 1.0, false, 16.0)
	_sol.pon("mira", 1.0)
	_sol.pon("gira", 0.09)
	_sol.position.y = DESDE
	_sol.pintura.render_priority = 2
	add_child(_sol)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	_t += dt
	match fase:
		Fase.BAJA:
			var antes := _y
			var u := clampf(_t / TARDA, 0.0, 1.0)
			_y = lerpf(DESDE, POSA, u * u)
			# una barrera en el camino lo apaga en el aire
			if Barrera.detiene(get_tree(), global_position + Vector3.UP * antes, global_position + Vector3.UP * _y, 0.4, quien, 1.4, _ficha) != null:
				_rompe()
				return
			if _t > TARDA - ASOMA:
				_ficha.disco(global_position, RADIO, 2.6)
			if u >= 1.0 and _ficha.ahora():
				_ficha.vivo = false
				_posa()
		Fase.POSADO:
			_toca -= dt
			if _toca <= 0.0 and quemados < roundi(ARDE / CADA):
				_toca += CADA
				quemados += 1
				for e in EclipseComun.cerca(quien, global_position, RADIO_ARDE):
					if e.global_position.y < 0.6 and not EclipseComun.tapado(quien, global_position + Vector3.UP * 0.3, e.pecho()):
						e.recibe(EclipseComun.dano(quien, DANO_ARDE), Vector3.ZERO, 0.0)
			if _t >= ARDE + 0.35:
				queue_free()
		Fase.ROTO:
			if _t >= 0.3:
				queue_free()


func _posa() -> void:
	fase = Fase.POSADO
	_t = 0.0
	_y = POSA
	var mundo: Node3D = get_parent()
	var alto := global_position + Vector3.UP * 1.0
	for e in EclipseComun.cerca(quien, global_position, RADIO + 0.2):
		if e.global_position.y > ALCANZA_ALTO or not EclipseComun.pared(quien, alto, e.pecho()).is_empty() or Barrera.detiene(get_tree(), alto, e.pecho(), 0.0, quien, 1.4, _ficha) != null:
			continue
		var d := EclipseComun.llano(e.global_position - global_position)
		e.recibe(EclipseComun.dano(quien, DANO), d if d.length() > 0.05 else Vector3.BACK, EMPUJE)
	_suelo.pon("modo", 2.0)
	_suelo.pon("gira", 0.03)
	Efectos.aro(mundo, global_position, RADIO + 0.9, EclipseComun.ORO, 0.45, 0.20)
	Efectos.humo(mundo, global_position + Vector3.UP * 0.2, EclipseComun.HUMO, 9, 0.34, 5.0, 0.7, 0.8)
	# ocho lanzas a ras de suelo: la silueta de un sol que revienta
	var rayos := EclipseRayos.de(mundo)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var d := Vector3(cos(a), 0.0, sin(a))
		rayos.rayo(global_position + d * 0.9 + Vector3.UP * 0.7, global_position + d * (RADIO + 0.6) + Vector3.UP * 0.35, 0.50, 0.0, 0.0, 0.32, 0.0, 0.0, 0.0)
	var j := quien as Jugador
	j.camara.sacude(clampf(0.15 - j.global_position.distance_to(global_position) * 0.006, 0.05, 0.13), 0.5)


## Una barrera o un ataque mas fuerte lo apagan en el aire: ni golpe ni fuego
func _rompe() -> void:
	_ficha.vivo = false
	fase = Fase.ROTO
	_t = 0.0
	EclipseRayos.de(get_parent()).destello(global_position + Vector3.UP * maxf(_y, 1.2), 2.0, 0.34)
	Efectos.chispas(get_parent(), global_position + Vector3.UP * maxf(_y, 1.2), Vector3.UP, EclipseComun.ORO, 18)


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	if fase == Fase.BAJA:
		_rompe()


func _process(_dt: float) -> void:
	match fase:
		Fase.BAJA:
			var u := clampf(_t / TARDA, 0.0, 1.0)
			_sol.position.y = lerpf(DESDE, POSA, u * u)
			_sol.pon("hay", clampf(_t / 0.14, 0.05, 1.0))
			_suelo.pon("hay", clampf(u * 1.5, 0.02, 1.0))
		Fase.POSADO:
			var bota := exp(-_t * 11.0) * cos(_t * 30.0) * 0.20
			_sol.pon("golpe", maxf(0.0, 1.0 - _t * 3.0))
			_sol.position.y = POSA + bota - smoothstep(0.0, 1.0, (_t - AGUANTA) / SE_PONE) * (POSA + TALLA + CORONA + 0.3)
			_sol.visible = _t < AGUANTA + SE_PONE
			_suelo.pon("hay", 1.0)
			_suelo.pon("golpe", maxf(0.0, 1.0 - _t * 2.5) * 0.5)
			_suelo.pon("seca", clampf((_t - ARDE + APAGA) / (APAGA + 0.35), 0.0, 1.0))
		Fase.ROTO:
			var v := 1.0 - clampf(_t / 0.22, 0.0, 1.0)
			_sol.pon("hay", v * 0.8)
			_suelo.pon("hay", v)


static func muestra(padre: Node3D) -> void:
	var s := EclipseSol.new()
	s._monta()
	padre.add_child(s)
	s.set_process(false)
	s.set_physics_process(false)
	s._sol.position = Vector3.ZERO
	s._suelo.position = Vector3.ZERO
	s._suelo.pon("hay", 1.0)
	s._suelo.pon("modo", 2.0)
