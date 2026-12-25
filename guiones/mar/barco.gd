class_name Barco
extends Node3D
## El bote de vela: su figura (mar/barco.glb, que escribe mar/haz_barco.py) y como se mueve de aspecto: se mece con las olas, se tumba en los giros, levanta la proa al correr
## y la vela se hincha y cambia de lado segun le de el viento. A donde va lo decide Mar. Proa hacia -Z y origen en la linea de flotacion.

const TIMONEL := Vector3(0.0, 0.54, 2.62)      ## donde pisa quien lo lleva
const VIENTO := Vector2(0.50, 0.866)           ## hacia donde sopla (x, z)
const ESLORA := 5.4                            ## entre los dos puntos en que se apoya en el agua
const MANGA := 1.9

const AMARRADOS := &"botes_amarrados"

static var quilla := false     ## tiene la de Quilla Vieja (pon_quilla)
static var forro := false      ## y el casco forrado de cobre en Yunque (pon_forro)

var escora := 0.0              ## lo que se tumba, en radianes; a estribor, positivo
var zarandeo := 0.0            ## lo que lo sacude el agua revuelta, de 0 a 1
var _cabeceo := 0.0
var _lado := 1.0               ## a que banda cae la vela, de -1 a 1
var _abre := 0.6
var _reloj := 0.0
var _rueda_va := 0.0
var _piezas := {}
var _bigotes: Array[MeshInstance3D] = []
var _gotas: CPUParticles3D


func _init(mat: ShaderMaterial) -> void:
	var f := figura(false, mat)
	add_child(f)
	for n in f.get_children():
		_piezas[String(n.name)] = n
	for l: float in [1.0, -1.0]:
		var b := MeshInstance3D.new()
		b.mesh = _bigote(l)
		b.material_override = mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		_bigotes.append(b)
	_gotas = gotas(mat)
	_gotas.position = Vector3(0.0, 0.25, -3.3)
	add_child(_gotas)


## Con la quilla de Quilla Vieja: forro azul, baupres y otro foque. Lo dice quien lleva la partida; los que ya haya amarrados se cambian solos
static func pon_quilla(si: bool) -> void:
	quilla = si
	_cambian()


## Con el forro de Yunque: la obra viva, de cobre. Quien lo tiene ya lleva quilla
static func pon_forro(si: bool) -> void:
	forro = si
	_cambian()


static func _cambian() -> void:
	for n in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(AMARRADOS):
		_viste(n, true)


static func _viste(n: Node, recogida: bool) -> void:
	for q in n.find_children("*", "MeshInstance3D", true, false):
		match String(q.name):
			"vela", "foque":
				q.visible = not recogida
			"recogida":
				q.visible = recogida
			"quilla":
				q.visible = quilla and not forro
			"forro":      # trae dentro lo de la quilla: un dibujo en vez de dos
				q.visible = forro
			"petifoque":
				q.visible = quilla and not recogida
			"enrollado":
				q.visible = quilla and recogida


## El barco sin nada que lo mueva. recogida: con la vela aferrada, para tenerlo amarrado
static func figura(recogida: bool, mat: ShaderMaterial) -> Node3D:
	var n: Node3D = (load("res://mar/barco.glb") as PackedScene).instantiate()
	for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_viste(n, recogida)
	if recogida:
		n.add_to_group(AMARRADOS)
	return n


## La ola que abre la proa por esa banda
static func _bigote(l: float) -> ArrayMesh:
	var t := TallerMar.new()
	var n := 7
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		var p := func(u: float, arriba: float) -> Vector3:
			var alto := sin(PI * minf(1.0, u * 1.15 + 0.10)) * 0.62
			return Vector3(l * (0.16 + 1.55 * u + 0.42 * arriba * (0.3 + u)), alto * arriba - 0.12, -3.5 + 3.3 * u * u + 1.0 * u)
		var c := Color(0.97, 1.0, 1.0) if i % 2 else Color(0.90, 0.98, 0.99)
		var q := [p.call(a, 0.0), p.call(b, 0.0), p.call(b, 1.0), p.call(a, 1.0)]
		t.cara(q[0], q[1], q[2], q[3], c, 0.25, 4)
		t.cara(q[1], q[0], q[3], q[2], c, 0.25, 4)
	t.al_sol()      # la espuma no tiene cara de sombra
	return t.malla(null)


static func gotas(mat: Material) -> CPUParticles3D:
	var t := TallerMar.new()
	t.torno(PackedFloat32Array([-0.5, 0.0, 0.0, 0.0, 0.0, 0.42, 0.5, 0.0, 0.0]), 1.0, Color(0.95, 1.0, 1.0), 0.0, 5)
	var g := CPUParticles3D.new()
	g.mesh = t.malla(mat)
	g.amount = 22
	g.lifetime = 0.62
	g.local_coords = false
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	g.emission_box_extents = Vector3(0.35, 0.05, 0.3)
	g.direction = Vector3(0.0, 1.0, 0.25)
	g.spread = 42.0
	g.gravity = Vector3(0.0, -11.0, 0.0)
	g.initial_velocity_min = 2.6
	g.initial_velocity_max = 5.2
	g.scale_amount_min = 0.10
	g.scale_amount_max = 0.24
	var c := Curve.new()
	c.add_point(Vector2(0.0, 1.0))
	c.add_point(Vector2(1.0, 0.0))
	g.scale_amount_curve = c
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.emitting = false
	return g


## Lo pone en el agua. p: x, z; rumbo como el de Jugador; giro: radianes por segundo; corre: de 0 a 1
func flota(p: Vector2, rumbo: float, giro: float, corre: float, agua: AguaMar, dt: float) -> void:
	_reloj += dt
	var va := Vector2(sin(rumbo), cos(rumbo))
	var de_lado := Vector2(-va.y, va.x)      # a estribor
	var h := func(q: Vector2) -> float: return AguaMar.altura(q, agua.t, agua.zona)
	var proa: float = h.call(p + va * ESLORA * 0.5)
	var popa: float = h.call(p - va * ESLORA * 0.5)
	var est: float = h.call(p + de_lado * MANGA * 0.5)
	var bab: float = h.call(p - de_lado * MANGA * 0.5)
	var ajusta := 1.0 - exp(-6.0 * dt) if dt > 0.0 else 1.0
	# el viento: por que banda entra y cuanto de popa
	var popero := VIENTO.dot(va)
	var banda := VIENTO.dot(de_lado)
	var quiere := signf(_lado) if absf(banda) < 0.10 else signf(banda)
	_lado = move_toward(_lado, quiere, dt * 1.7)
	_abre = lerpf(_abre, remap(popero, -1.0, 1.0, 0.16, 1.22), 1.0 - exp(-1.6 * dt)) if dt > 0.0 else remap(popero, -1.0, 1.0, 0.16, 1.22)
	escora = lerpf(escora, clampf(giro * (0.10 + 0.24 * corre), -0.26, 0.26) + _lado * 0.05 * (0.3 + corre), 1.0 - exp(-3.0 * dt)) if dt > 0.0 else 0.0
	_cabeceo = lerpf(_cabeceo, atan2(proa - popa, ESLORA) * 0.9 + 0.055 * corre * corre + 0.012 * sin(_reloj * 5.3) * corre, ajusta)
	var tumba := atan2(bab - est, MANGA) * 0.55 - escora + sin(_reloj * 6.7) * 0.13 * zarandeo
	position = Vector3(p.x, (proa + popa + est + bab) * 0.25 - 0.02, p.y)
	basis = Basis(Vector3.UP, rumbo + PI) * Basis(Vector3.RIGHT, _cabeceo + sin(_reloj * 5.1 + 1.0) * 0.10 * zarandeo) * Basis(Vector3.BACK, tumba)
	var tiembla := sin(_reloj * 9.0) * 0.03 + sin(_reloj * 3.1) * 0.05
	var suelta := 1.0 - absf(_lado)      # a medio cambiar, flamea
	var vela: Node3D = _piezas["vela"]
	vela.rotation.y = _lado * _abre + sin(_reloj * 1.3) * 0.02
	vela.scale.x = _no_nulo(_lado * (0.72 + 0.28 * corre) + tiembla * (0.6 + 3.0 * suelta))
	var foque: Node3D = _piezas["foque"]
	foque.scale.x = _no_nulo(_lado * (0.8 + 0.3 * corre) + tiembla * 1.2)
	(_piezas["petifoque"] as Node3D).scale.x = _no_nulo(_lado * (0.8 + 0.3 * corre) + sin(_reloj * 8.1 + 1.0) * 0.05)
	var g: Node3D = _piezas["gallardete"]
	g.rotation.y = wrapf(atan2(VIENTO.x, VIENTO.y) - rumbo - PI, -PI, PI) + sin(_reloj * 4.2) * 0.18
	g.scale.x = 1.0 + sin(_reloj * 7.0) * 0.5
	_rueda_va = lerpf(_rueda_va, -giro * 2.4, 1.0 - exp(-7.0 * dt))
	(_piezas["rueda"] as Node3D).rotation.z = _rueda_va
	for i in 2:
		var b := _bigotes[i]
		var s := smoothstep(0.12, 1.0, corre) * (1.0 + 0.12 * sin(_reloj * 11.0 + i * 1.7)) + maxf(0.0, _cabeceo) * 0.4
		b.visible = s > 0.05
		b.scale = Vector3(0.55 + 0.45 * s, maxf(0.05, s), 0.7 + 0.3 * s)
	_gotas.emitting = corre > 0.45 or zarandeo > 0.25


## A que banda cae la vela, de -1 a 1
func banda() -> float:
	return _lado


static func _no_nulo(x: float) -> float:
	return maxf(absf(x), 0.06) * (1.0 if x >= 0.0 else -1.0)
