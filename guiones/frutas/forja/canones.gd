class_name Canones
extends Node3D
## Las bocas de fuego de la fruta Forja: el canon giratorio de la mano y el mortero de la espalda. Se ponen en un hueso con Transforma.pon().
## La cuna es la parte que apunta: se orienta sola hacia `hacia`. Los disparos salen de `boca`, hacia su +Y.

const VUELTAS := 32.0        ## radianes por segundo de los tubos a pleno regimen
const BRILLA := 0.05         ## segundos que dura un fogonazo

static var _mallas := {}

var hacia := Vector3.ZERO    ## direccion del mundo a la que apunta; cero: se queda como nace
var regimen := 0.0           ## 0..1: a que velocidad giran los tubos
var fuego := 0.0             ## 0..1: hasta donde estan rojos los tubos, empezando por la boca
var humea := 0.0             ## bocanadas de humo por segundo
var cuna := Node3D.new()
var boca := Node3D.new()
var tubos: MeshInstance3D    ## la parte que gira; el mortero no tiene
var destello: MeshInstance3D

var _reposo := Vector3.UP    ## hacia donde nace mirando la cuna, en ejes del hueso
var _dir := Vector3.UP
var _tope := PI              ## radianes que la cuna puede apartarse de su reposo
var _viveza := 16.0          ## rapidez con la que busca la direccion
var _sitio := Vector3.ZERO
var _culatazo := 0.0         ## metros que recula con cada disparo
var _recula := 0.0
var _brilla := 0.0
var _estrella := 0.3         ## talla del fogonazo
var _humo := 0.0
var _talla_humo := 0.07
var _nube: Explosion.Nube
var _calor := 1.0
var _rojos: Array[ShaderMaterial] = []


## La mano entera: munequera, tambor con rendijas al rojo, cargador de cinta y seis tubos. En la mano que apunta, X es fuera y Z arriba
static func giratorio() -> Canones:
	var c := Canones.new()
	c._tope = 0.55
	c._viveza = 45.0
	c._culatazo = 0.022
	c._monta(_malla("cuerpo"), Vector3(0.0, 0.74, 0.0))
	c.tubos = pieza(_malla("tubos"))
	c.tubos.position.y = 0.20
	c.cuna.add_child(c.tubos)
	return c


## Mortero corto y gordo para la espalda (hueso spine_03): su peana se agarra al hombro derecho y la cuna bascula
static func mortero() -> Canones:
	var c := Canones.new()
	c.add_child(pieza(_malla("peana")))
	c._sitio = Vector3(-0.13, 0.08, -0.31)
	c._reposo = Vector3(0.0, 0.45, -0.89)
	c._viveza = 12.0
	c._culatazo = 0.13
	c._estrella = 0.75
	c._talla_humo = 0.17
	c._monta(_malla("bombarda"), Vector3(0.0, 0.42, 0.0))
	return c


func _monta(malla: Mesh, punta: Vector3) -> void:
	_dir = _reposo.normalized()
	add_child(cuna)
	cuna.transform = Transform3D(_ejes(_dir), _sitio)
	cuna.add_child(pieza(malla))
	boca.position = punta
	cuna.add_child(boca)
	destello = Explosion.fogonazo()
	destello.visible = false
	boca.add_child(destello)


## Los tubos llevan un metal propio, que se enrojece desde la boca. Llamar despues de Transforma.pon(), que viste el arma entera
func viste() -> void:
	for i in tubos.mesh.get_surface_count():
		var metal := tubos.mesh.surface_get_material(i).resource_name
		var m := Aspecto.metal(metal)
		m.shader = load("res://sombreadores/remache_tubos.gdshader")
		m.set_shader_parameter("prende", 1.0 if metal == "acero" else 0.45)   # el eje y las abrazaderas se calientan menos
		tubos.set_surface_override_material(i, m)
		_rojos.append(m)


## Fogonazo y culatazo de un disparo
func dispara() -> void:
	_brilla = BRILLA
	_recula = 1.0
	destello.rotation.y = randf() * TAU
	destello.scale = Vector3.ONE * _estrella * randf_range(0.8, 1.2)
	destello.visible = true


## Suelta de golpe unas bocanadas por la boca
func resopla(cuantas: int, arde := 0.12) -> void:
	for i in cuantas:
		var d := (_adelante() + Vector3(randf_range(-0.5, 0.5), randf_range(-0.4, 0.5), randf_range(-0.5, 0.5))).normalized()
		_bocanada(d * randf_range(1.5, 4.5), randf_range(0.8, 1.5), arde)


func _adelante() -> Vector3:
	return boca.global_basis.y.normalized()


func _bocanada(v: Vector3, talla: float, arde: float) -> void:
	if not is_instance_valid(_nube):
		_nube = Explosion.Nube.crea(get_tree().current_scene, boca.global_position, 22, 4.0, 0.75)
	_nube.bocanada(boca.global_position, v, _talla_humo * talla, randf_range(0.55, 0.95), arde)


func _exit_tree() -> void:
	if is_instance_valid(_nube):
		_nube.acaba()


func _process(dt: float) -> void:
	if hacia != Vector3.ZERO:
		var d := (global_basis.orthonormalized().inverse() * hacia).normalized()
		var r := _reposo.normalized()
		var falta := r.angle_to(d)
		if falta > _tope:
			d = r.slerp(d, _tope / falta)
		_dir = _dir.slerp(d, 1.0 - exp(-_viveza * dt)).normalized()
	_recula = maxf(0.0, _recula - dt * 9.0)
	cuna.transform = Transform3D(_ejes(_dir), _sitio - _dir * _culatazo * _recula * _recula)
	_brilla -= dt
	destello.visible = _brilla > 0.0
	_calor = maxf(0.0, _calor - dt / Transforma.ENFRIA)
	if tubos:
		tubos.rotate_y(VUELTAS * regimen * dt)
	for m in _rojos:
		m.set_shader_parameter("calor", _calor)
		m.set_shader_parameter("fuego", fuego)
	_humo += humea * dt
	while _humo > 1.0:
		_humo -= 1.0
		_bocanada(_adelante() * randf_range(0.1, 0.7) + Vector3(randf_range(-0.4, 0.4), randf_range(0.5, 1.4), randf_range(-0.4, 0.4)), randf_range(0.7, 1.3), 0.0)


static func _ejes(y: Vector3) -> Basis:
	var x := (Vector3.RIGHT - y * y.x).normalized()
	return Basis(x, y, x.cross(y))


static func pieza(malla: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.tree_exiting.connect(Explosion.desviste.bind(m))
	return m


## Cada malla se construye una sola vez
static func _malla(cual: String) -> Mesh:
	if not _mallas.has(cual):
		var f: Forjado
		match cual:
			"cuerpo": f = _forja_cuerpo()
			"tubos": f = _forja_tubos()
			"bombarda": f = _forja_bombarda()
			"peana": f = _forja_peana()
		_mallas[cual] = f.malla()
	return _mallas[cual]


static func _perfil(p: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in range(0, p.size(), 2):
		r.append(Vector2(p[i], p[i + 1]))
	return r


static func _forja_cuerpo() -> Forjado:
	var f := Forjado.new()
	f.torno("laton", _perfil([0.0, -0.085, 0.052, -0.085, 0.070, -0.060, 0.070, -0.012, 0.058, 0.004, 0.0, 0.004]), Transform3D(), 12)
	f.torno("acero_osc", _perfil([0.0, 0.0, 0.082, 0.0, 0.118, 0.034, 0.118, 0.158, 0.096, 0.192, 0.0, 0.192]), Transform3D(), 14)
	f.torno("laton", _perfil([0.110, 0.030, 0.128, 0.036, 0.128, 0.060, 0.110, 0.066]), Transform3D(), 14)
	f.torno("laton", _perfil([0.110, 0.134, 0.128, 0.140, 0.128, 0.160, 0.110, 0.166]), Transform3D(), 14)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		f.caja("brasa", Vector3(0.012, 0.046, 0.030), Forjado.en(Vector3(cos(a), 0.0, sin(a)) * 0.117 + Vector3.UP * 0.100, Vector3(0.0, -rad_to_deg(a), 0.0)), 0.004)
	# cargador por fuera, con la cinta que entra en el tambor por arriba
	f.caja("acero_osc", Vector3(0.105, 0.150, 0.145), Forjado.en(Vector3(0.200, 0.085, -0.035)), 0.016)
	f.caja("laton", Vector3(0.117, 0.028, 0.157), Forjado.en(Vector3(0.200, 0.128, -0.035)), 0.008)
	f.caja("laton", Vector3(0.117, 0.028, 0.157), Forjado.en(Vector3(0.200, 0.040, -0.035)), 0.008)
	for i in 5:
		var a := lerpf(0.42, 1.70, i / 4.0)
		var p := Vector3(0.118 + cos(a) * 0.085, 0.085, 0.030 + sin(a) * 0.092)
		f.torno("laton", _perfil([0.0, -0.040, 0.016, -0.040, 0.016, 0.022, 0.0, 0.046]), Forjado.en(p), 6)
	# mira
	f.placa("acero_osc", _perfil([-0.030, 0.0, 0.110, 0.0, 0.085, 0.052, 0.050, 0.052, 0.036, 0.026, -0.020, 0.022]), 0.022, Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), Vector3(0.0, 0.045, 0.114)), 0.005)
	return f


static func _forja_tubos() -> Forjado:
	var f := Forjado.new()
	f.torno("acero_osc", _perfil([0.0, -0.02, 0.028, -0.02, 0.028, 0.44, 0.012, 0.47, 0.0, 0.47]), Transform3D(), 8)
	for i in 6:
		var a := TAU * i / 6.0
		f.torno("acero", _perfil([0.022, -0.01, 0.022, 0.475, 0.029, 0.485, 0.029, 0.530, 0.024, 0.538, 0.014, 0.538, 0.014, 0.440, 0.0, 0.440]), Forjado.en(Vector3(cos(a), 0.0, sin(a)) * 0.062), 8)
	for y: float in [0.030, 0.255, 0.420]:
		f.torno("acero_osc", _perfil([0.0, y - 0.014, 0.086, y - 0.014, 0.094, y - 0.006, 0.094, y + 0.012, 0.086, y + 0.020, 0.0, y + 0.020]), Transform3D(), 14)
	return f


static func _forja_bombarda() -> Forjado:
	var f := Forjado.new()
	f.torno("acero_osc", _perfil([0.0, -0.225, 0.060, -0.222, 0.125, -0.185, 0.168, -0.115, 0.180, -0.040, 0.176, 0.200, 0.172, 0.300, 0.200, 0.330, 0.232, 0.345, 0.232, 0.400, 0.212, 0.420, 0.158, 0.420, 0.150, 0.390, 0.150, 0.180, 0.0, 0.180]), Transform3D(), 18)
	f.torno("laton", _perfil([0.168, -0.092, 0.198, -0.084, 0.198, -0.040, 0.168, -0.032]), Transform3D(), 18)
	f.torno("laton", _perfil([0.168, 0.150, 0.196, 0.158, 0.196, 0.205, 0.168, 0.213]), Transform3D(), 18)
	f.torno("brasa", _perfil([0.151, 0.375, 0.146, 0.370, 0.146, 0.200, 0.0, 0.200]), Transform3D(), 14)
	# munones en los que bascula, y mecha en la culata
	f.torno("laton", _perfil([0.0, -0.262, 0.045, -0.262, 0.056, -0.250, 0.056, 0.250, 0.045, 0.262, 0.0, 0.262]), Forjado.en(Vector3(0.0, 0.055, 0.0), Vector3(0.0, 0.0, 90.0)), 10)
	f.torno("laton", _perfil([0.0, -0.275, 0.030, -0.270, 0.040, -0.248, 0.030, -0.215, 0.0, -0.210]), Transform3D(), 10)
	for i in 8:
		var a := TAU * i / 8.0
		var s := SphereMesh.new()
		s.radius = 0.017
		s.height = 0.034
		s.radial_segments = 6
		s.rings = 2
		f.suma("laton", s, Forjado.en(Vector3(cos(a), 0.0, sin(a)) * 0.230 + Vector3.UP * 0.373))
	return f


## En ejes de spine_03: X izquierda, Y arriba, -Z la espalda. Dos orejas suben hasta los munones
static func _forja_peana() -> Forjado:
	var f := Forjado.new()
	f.caja("acero_osc", Vector3(0.36, 0.30, 0.05), Forjado.en(Vector3(-0.13, 0.05, -0.135)), 0.016)
	f.caja("laton", Vector3(0.30, 0.055, 0.03), Forjado.en(Vector3(-0.13, 0.145, -0.165)), 0.008)
	f.caja("laton", Vector3(0.30, 0.055, 0.03), Forjado.en(Vector3(-0.13, -0.045, -0.165)), 0.008)
	for s: float in [-1.0, 1.0]:
		f.placa("acero", _perfil([-0.105, 0.0, 0.105, 0.0, 0.070, 0.140, 0.048, 0.195, 0.0, 0.215, -0.048, 0.195, -0.070, 0.140]), 0.036, Transform3D(Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT), Vector3(-0.13 + s * 0.222, 0.08, -0.145)), 0.008)
	return f
