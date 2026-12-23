class_name EclipseLuna
extends Node3D
## Media luna negra de filo dorado: crece junto a la mano, sale girando, atraviesa a todos y vuelve. Hiere una vez a la ida y otra a la vuelta.
## Contra una barrera o una pared rebota y vuelve; si la topa al volver, se rompe.

enum Fase { NACE, VA, VUELVE, ACABA }

const LARGO := 10.0
const RADIO := 1.5
const CRECE := 0.17            ## segundos junto a la mano antes de salir
const TARDA := 0.52            ## los de la ida: sale deprisa y se frena
const ACELERA := 64.0          ## m/s2 a la vuelta
const TOPE := 24.0
const PACIENCIA := 2.5         ## segundos volviendo; si no llega, se deshace
const DANO := 16.0
const EMPUJE := 2.4
const ALTURA := 1.15
const RECUESTA := 0.78         ## radianes que se inclina hacia quien la lanza: tumbada, desde la camara seria una raya
const GIRA := 17.0             ## radianes por segundo
const MUERE := 0.22
const GRUESO := 0.17

static var _malla: ArrayMesh
static var _pinturas: Array[ShaderMaterial] = []
static var _hueco: ShaderMaterial

var quien: Luchador
var fase := Fase.NACE
var _t := 0.0
var _dir := Vector3.FORWARD
var _origen := Vector3.ZERO
var _fin := Vector3.ZERO
var _v := 0.0
var _dados: Array[Luchador] = []
var _ficha: Choque.Ataque
var _pieza: MeshInstance3D
var _sombra: EclipseDisco


static func lanza(quien_: Jugador, dir: Vector3) -> EclipseLuna:
	var l := EclipseLuna.new()
	l.quien = quien_
	l._dir = dir
	l._ficha = Choque.nuevo(quien_, "menguante", l._anula)
	l._monta()
	l.position = l._junto_a_la_mano()
	l._pieza.scale = Vector3.ONE * 0.1
	quien_.get_parent().add_child(l)
	return l


func _monta() -> void:
	if _malla == null:
		_malla = _forja_luna()
		for c: Array in [[EclipseComun.ORO, 0.25, 0.0075], [EclipseComun.NEGRO, 0.55, 0.0045]]:
			var m := Aspecto.liso(c[0], 0.0)
			m.set_shader_parameter("metal", c[1])
			m.set_shader_parameter("color_sombra", Color(0.86, 0.56, 0.42) if c[0] == EclipseComun.ORO else Color(0.55, 0.42, 0.62))
			var borde := ShaderMaterial.new()
			borde.shader = load("res://sombreadores/forja_tinta.gdshader")
			borde.set_shader_parameter("grosor", c[2])
			m.next_pass = borde
			_pinturas.append(m)
		_hueco = ShaderMaterial.new()
		_hueco.shader = load("res://sombreadores/eclipse_halo.gdshader")
		_hueco.render_priority = -128
	_pieza = MeshInstance3D.new()
	_pieza.mesh = _malla
	_pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in _pinturas.size():
		_pieza.set_surface_override_material(i, _pinturas[i])
	_pieza.material_overlay = _hueco
	add_child(_pieza)
	_sombra = EclipseDisco.crea(RADIO * 0.82, 0.0, 3.0, true)
	_sombra.pon("aro", 0.0)
	_sombra.pon("borde", 0.0)
	_sombra.pon("velo", 0.34)
	_sombra.set_process(false)
	_sombra.position.y = 0.02 - ALTURA
	add_child(_sombra)
	_coloca()


## Oro por fuera y negro por dentro, algo mas grueso. Detras del cuerno de cola, un rizo de oro que se afina
static func _forja_luna() -> ArrayMesh:
	var f := Forjado.new()
	f.placa("oro", EclipseComun.silueta_luna(RADIO, RADIO * 0.26, RADIO * 0.85, 22), GRUESO * 0.55, Transform3D(), 0.02)
	f.placa("negro", EclipseComun.silueta_luna(RADIO - 0.10, RADIO * 0.26, RADIO * 0.85 + 0.10, 22), GRUESO, Transform3D(), 0.015)
	var rizo := PackedVector2Array()
	for i in 11:
		rizo.append(Vector2.from_angle(lerpf(0.72, -0.75, i / 10.0)) * RADIO)
	for i in range(9, -1, -1):
		rizo.append(Vector2.from_angle(lerpf(0.72, -0.75, i / 10.0)) * (RADIO - 0.17 * (1.0 - i / 10.0) - 0.012))
	f.placa("oro", rizo, 0.03, Transform3D(), 0.002)
	return f.malla()


## Gira en un plano recostado hacia quien la lanza
func _coloca() -> void:
	var atras := -_dir
	var n := (Vector3.UP * cos(RECUESTA) + atras * sin(RECUESTA)).normalized()
	var x := Vector3.UP.cross(n).normalized()
	_pieza.basis = Basis(x, n.cross(x), n).rotated(n, _t * GIRA).scaled_local(_pieza.scale)


func _junto_a_la_mano() -> Vector3:
	var lado := Vector3(-_dir.z, 0.0, _dir.x)
	return quien.global_position + lado * 0.95 + _dir * 0.35 + Vector3.UP * (ALTURA + 0.25)


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien):
		queue_free()
		return
	var talla := 1.0
	match fase:
		Fase.NACE:
			talla = lerpf(0.1, 1.0, minf(_t / CRECE, 1.0))
			global_position = _junto_a_la_mano()
			if _t >= CRECE:
				fase = Fase.VA
				_t = 0.0
				_origen = global_position
				_fin = quien.global_position + _dir * (LARGO + 0.35) + Vector3.UP * ALTURA
				_ficha.tramo(_origen, _origen, RADIO * 0.6)
		Fase.VA:
			var u := minf(_t / TARDA, 1.0)
			_avanza(_origen.lerp(_fin, 1.0 - (1.0 - u) * (1.0 - u)))
			if fase == Fase.VA and u >= 1.0:
				_da_la_vuelta()
		Fase.VUELVE:
			var meta := quien.global_position + Vector3.UP * ALTURA
			var d := meta - global_position
			_v = minf(TOPE, _v + ACELERA * dt)
			if not quien.en_pie() or _t > PACIENCIA:
				_acaba()
			elif d.length() < 0.7 + _v * dt:
				_avanza(meta - d.normalized() * minf(0.7, d.length()))
				if fase == Fase.VUELVE:
					_recoge()
			else:
				_avanza(global_position + d.normalized() * _v * dt)
		Fase.ACABA:
			talla = 1.0 - minf(_t / MUERE, 1.0)
			if _t >= MUERE:
				queue_free()
				return
	_pieza.scale = Vector3.ONE * maxf(talla, 0.02)
	_sombra.pon("hay", clampf(talla, 0.0, 1.0))
	_coloca()


func _avanza(ahora: Vector3) -> void:
	var antes := global_position
	var va := ahora - antes
	if va.length() < 0.0001:
		return
	var choca := not EclipseComun.pared(quien, antes, ahora + va.normalized() * 0.5).is_empty()
	if choca or Barrera.detiene(get_tree(), antes, ahora, 0.5, quien, 1.2, _ficha) != null:
		Efectos.chispas(get_parent(), antes, -va.normalized(), EclipseComun.ORO, 12)
		if fase == Fase.VA:
			_da_la_vuelta()
		else:
			_rompe(antes)
		return
	global_position = ahora
	_ficha.tramo(antes, ahora, RADIO * 0.6)
	for e in EclipseComun.cerca(quien, ahora, RADIO + 3.0):
		if e in _dados or EclipseComun.roza(e, antes, ahora).y > RADIO + e.radio * 0.6 or absf(e.global_position.y + e.alto * 0.5 - ahora.y) > e.alto * 0.5 + 1.0:
			continue
		if EclipseComun.tapado(quien, ahora, e.pecho()):
			continue
		if not _ficha.ahora():
			return
		_dados.append(e)
		e.recibe(EclipseComun.dano(quien, DANO), va, EMPUJE)
		EclipseRayos.de(get_parent()).destello(e.pecho(), 0.6)
		(quien as Jugador).camara.sacude(0.035, 0.25)


func _da_la_vuelta() -> void:
	fase = Fase.VUELVE
	_t = 0.0
	_v = 0.0
	_dados.clear()


## Vuelve a su mano
func _recoge() -> void:
	var j := quien as Jugador
	EclipseRayos.de(get_parent()).destello(EclipseComun.mano(j), 0.42)
	if j.repertorio.en_marcha() == null:
		j.gesto("lanza")
	_acaba()


func _acaba() -> void:
	_ficha.vivo = false
	fase = Fase.ACABA
	_t = 0.0


## Una barrera a la vuelta o un ataque mas fuerte la hacen pedazos
func _rompe(punto: Vector3) -> void:
	EclipseRayos.de(get_parent()).destello(punto, 0.9, 0.3)
	Efectos.chispas(get_parent(), global_position, Vector3.UP, EclipseComun.ORO, 14)
	Efectos.chispas(get_parent(), global_position, Vector3.UP, EclipseComun.NEGRO, 14)
	_acaba()


func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	if fase != Fase.ACABA:
		_rompe(punto)


static func muestra(padre: Node3D) -> void:
	var l := EclipseLuna.new()
	l._monta()
	padre.add_child(l)
	l.set_physics_process(false)
	l._pieza.position = Vector3.ZERO
	l._sombra.position = Vector3.ZERO
