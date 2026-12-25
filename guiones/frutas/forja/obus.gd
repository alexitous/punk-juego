class_name Obus
extends Node3D
## Bola de hierro con mecha: vuela en arco hasta el centro del aro, dejando humo, y explota. Si una barrera se cruza, explota contra ella.

const VUELO := 0.9           ## segundos en el aire
const PESO := 36.0           ## metros por segundo cada segundo: cuanto mas, mas alto el arco
const RADIO := 0.20
const ALCANZA := 3.0         ## radio de la explosion
const DANO := Vector2(36.0, 14.0)       ## en el centro y en el borde
const EMPUJE := Vector2(9.0, 4.0)
const HUMO := 0.021          ## segundos entre bocanadas

static var _malla: Mesh

var de: Luchador
var destino := Vector3.ZERO
var aro: Aro
var ficha: Choque.Ataque

var _t := 0.0
var _origen := Vector3.ZERO
var _salida := Vector3.ZERO
var _estela: Explosion.Nube
var _sopla := 0.0
var _bola: MeshInstance3D
var _chispa: MeshInstance3D


## Velocidad con la que hay que salir de `a` para caer en `b`
static func tiro(a: Vector3, b: Vector3) -> Vector3:
	return (b - a) / VUELO + Vector3.UP * 0.5 * PESO * VUELO


static func lanza(padre: Node, quien: Luchador, a: Vector3, aro_: Aro) -> Obus:
	var o := Obus.new()
	o.de = quien
	o.aro = aro_
	o.destino = aro_.global_position
	o.destino.y = 0.0
	o._origen = a
	o._salida = tiro(a, o.destino)
	o.position = a
	o.ficha = Choque.nuevo(quien, "bombarda", o._anula)
	padre.add_child(o)
	return o


func _ready() -> void:
	_bola = Canones.pieza(malla())
	Aspecto.forja(_bola)
	add_child(_bola)
	_chispa = Explosion.fogonazo()
	_chispa.position = Vector3(0.045, 0.37, 0.0)
	_bola.add_child(_chispa)
	_bola.scale = Vector3.ONE * 0.7
	_estela = Explosion.Nube.crea(get_parent(), position, 32, 3.0, 0.45)
	reset_physics_interpolation()


## Donde estara a los `t` segundos de salir. Exacto: no depende de los cuadros
func _sitio(t: float) -> Vector3:
	return _origen + _salida * t + Vector3.DOWN * 0.5 * PESO * t * t


func _physics_process(dt: float) -> void:
	var a := _sitio(_t)
	_t = minf(_t + dt, VUELO)
	var b := _sitio(_t)
	var q := Barrera.detiene(get_tree(), a, b, RADIO, de, 1.8, ficha)
	if q != null:
		var c := q.corta(a, b, RADIO)
		_explota((c.get("punto", a) as Vector3) + (c.get("normal", Vector3.UP) as Vector3) * 0.25)
		return
	position = b
	ficha.tramo(a, b, RADIO + 0.12)
	_bola.scale = Vector3.ONE * lerpf(0.7, 1.0, clampf(_t / 0.15, 0.0, 1.0))
	_bola.rotation = Vector3(0.0, atan2(_salida.x, _salida.z), 0.0)
	_bola.rotate_object_local(Vector3.RIGHT, _t * 9.0)
	aro.cae(_t / VUELO)
	_sopla += dt
	while _sopla > HUMO:
		_sopla -= HUMO
		_estela.bocanada(a.lerp(b, randf()), (b - a) / maxf(dt, 0.001) * 0.05 + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3)), randf_range(0.16, 0.26), randf_range(0.40, 0.68), 0.22)
	if _t >= VUELO and ficha.ahora():
		ficha.vivo = false
		_explota(destino)


func _process(_dt: float) -> void:
	_chispa.scale = Vector3.ONE * randf_range(0.14, 0.24)
	_chispa.rotation.y = randf() * TAU


## Ha perdido contra otro ataque: se parte en el aire y no llega a explotar
func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	set_physics_process(false)
	Efectos.humo(get_parent(), punto, Color(0.44, 0.40, 0.43), 9, 0.30, 3.2, 0.6)
	var r := Remaches.crea(get_parent(), punto, 0, 9)
	for i in 9:
		r.trozo(punto, Vector3(randf_range(-4.0, 4.0), randf_range(1.5, 5.0), randf_range(-4.0, 4.0)), randf_range(0.06, 0.12), randf_range(0.7, 1.0))
	r.acaba()
	_estela.acaba()
	aro.borra()
	queue_free()


func _explota(donde: Vector3) -> void:
	var x := Explosion.new()
	x.de = de
	x.radio = ALCANZA
	x.dano = DANO
	x.empuje = EMPUJE
	x.tras = Vector3(_salida.x, 0.0, _salida.z)
	x.position = donde
	get_parent().add_child(x)
	x.estalla()
	_estela.acaba()
	aro.borra()
	queue_free()


static func malla() -> Mesh:
	if _malla == null:
		var s := SphereMesh.new()
		s.radius = RADIO
		s.height = RADIO * 2.0
		s.radial_segments = 16
		s.rings = 9
		var f := Forjado.new().suma("acero_osc", s)
		f.torno("laton", PackedVector2Array([Vector2(0.040, 0.175), Vector2(0.066, 0.182), Vector2(0.066, 0.228), Vector2(0.050, 0.240), Vector2(0.0, 0.240)]), Transform3D(), 10)
		f.torno("laton", PackedVector2Array([Vector2(0.192, -0.028), Vector2(0.212, -0.022), Vector2(0.212, 0.022), Vector2(0.192, 0.028)]), Transform3D(), 16)
		f.torno("acero", PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.014, 0.07), Vector2(0.0, 0.07)]), Forjado.en(Vector3(0.0, 0.235, 0.0), Vector3(0.0, 0.0, -10.0)), 6)
		f.torno("brasa", PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.015, 0.0), Vector2(0.012, 0.07), Vector2(0.0, 0.08)]), Forjado.en(Vector3(0.012, 0.300, 0.0), Vector3(0.0, 0.0, -30.0)), 6)
		_malla = f.malla()
	return _malla


## Aro del suelo donde va a caer la bola
class Aro extends MeshInstance3D:
	const LADO := 7.4
	var _pintura := ShaderMaterial.new()
	var _nace := 0.0
	var _borra := -1.0

	func _init() -> void:
		var plano := PlaneMesh.new()
		plano.size = Vector2.ONE * LADO
		mesh = plano
		_pintura.shader = load("res://sombreadores/mira.gdshader")
		_pintura.set_shader_parameter("radio", Obus.ALCANZA)
		_pintura.set_shader_parameter("lado", LADO)
		_pintura.set_shader_parameter("nace", 0.0)
		material_override = _pintura
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	## Para otra explosion que no mida lo que la suya
	func alcanza(metros: float) -> void:
		_pintura.set_shader_parameter("radio", metros)

	## Cuanto le falta a la bola: de 0 a 1
	func cae(cuanto: float) -> void:
		_pintura.set_shader_parameter("cae", maxf(cuanto, 0.001))

	func borra() -> void:
		_borra = 0.0

	func _exit_tree() -> void:
		material_override = null

	func _process(dt: float) -> void:
		if _nace < 1.0:
			_nace = minf(1.0, _nace + dt / 0.22)
			_pintura.set_shader_parameter("nace", _nace)
		if _borra >= 0.0:
			_borra += dt / 0.12
			_pintura.set_shader_parameter("borra", minf(_borra, 1.0))
			if _borra >= 1.0:
				queue_free()
