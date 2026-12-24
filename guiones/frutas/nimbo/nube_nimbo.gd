class_name NubeNimbo
extends Node3D
## Nube de tormenta que nace en la mano, vuela hasta ponerse encima de un enemigo, lo persigue lloviendo y le suelta rayos.
## Vive por su cuenta: si su enemigo cae busca a otro, y al acabar el tiempo se deshace.

const ALTURA := 2.9
const DURA := 7.0             ## desde que llega
const CADA := 0.9             ## segundos entre rayos
const AVISA := 0.20           ## se enciende y se encoge antes de cada rayo
const DANO := 7.0
const BUSCA := 10.0           ## hasta donde busca a otro cuando el suyo cae
const VUELA := 15.0           ## metros por segundo hasta el enemigo
const SIGUE := 4.6            ## y siguiendolo: un poco mas que un enemigo al trote
const GOTAS := 18
const BOLAS: Array[Vector4] = [
	Vector4(0.0, 0.20, 0.0, 0.37), Vector4(0.37, 0.13, 0.05, 0.27), Vector4(-0.37, 0.12, 0.03, 0.28),
	Vector4(0.09, 0.09, 0.29, 0.26), Vector4(-0.07, 0.11, -0.29, 0.27), Vector4(0.56, 0.05, -0.06, 0.16),
	Vector4(-0.57, 0.05, -0.05, 0.17), Vector4(0.15, 0.43, -0.03, 0.25), Vector4(-0.20, 0.37, 0.05, 0.23),
]

enum Hace { NACE, VUELA, SIGUE, ROMPE }

static var _cuerpo: ArrayMesh
static var _gotas: ArrayMesh
static var _plano: PlaneMesh

var quien: Jugador
var presa: Luchador
var rayos := 0                ## los que ha soltado
var hace := Hace.NACE
var _t := 0.0
var _toca := 0.0
var _busca := 0.0
var _forma := 0.0
var _destello := 0.0
var _hay := 0.0
var _ficha: Choque.Ataque     ## la del rayo que esta a punto de caer
var _nube: MeshInstance3D
var _lluvia: MeshInstance3D
var _charco: MeshInstance3D


static func crea(j: Jugador, a: Luchador, donde: Vector3) -> NubeNimbo:
	var n := _hazlo()
	n.quien = j
	n.presa = a
	n.position = donde
	n.scale = Vector3.ONE * 0.12
	j.get_parent().add_child(n)
	return n


static func _hazlo() -> NubeNimbo:
	if _cuerpo == null:
		_cuerpo = CumuloNimbo.malla(BOLAS, 16, 6)
		_gotas = _teje()
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.0, 2.0)
	var n := NubeNimbo.new()
	n._nube = CumuloNimbo.pieza(_cuerpo)
	n.add_child(n._nube)
	n._lluvia = n._pieza(_gotas, "res://sombreadores/nimbo_lluvia.gdshader")
	n._lluvia.custom_aabb = AABB(Vector3(-1.0, -4.0, -1.0), Vector3(2.0, 5.0, 2.0))
	n._charco = n._pieza(_plano, "res://sombreadores/nimbo_charco.gdshader")
	n._charco.top_level = true
	return n


func _pieza(m: Mesh, sombreador: String) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := ShaderMaterial.new()
	q.shader = load(sombreador)
	p.material_override = q
	add_child(p)
	return p


static func muestra(padre: Node3D) -> void:
	var n := _hazlo()
	n._charco.top_level = false
	padre.add_child(n)
	n.set_physics_process(false)


## La mano la suelta: sale volando hacia su enemigo
func suelta() -> void:
	hace = Hace.VUELA
	_t = 0.0


func acaba() -> void:
	if hace != Hace.ROMPE:
		hace = Hace.ROMPE
		_t = 0.0


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	_t += dt
	_busca -= dt
	_destello = maxf(0.0, _destello - dt * 7.0)
	if hace != Hace.ROMPE and (not is_instance_valid(presa) or not presa.en_pie()):
		presa = null
		if _busca <= 0.0:
			_busca = 0.15
			var l := TrazosNimbo.cerca(quien, global_position, BUSCA)
			presa = l[0] if not l.is_empty() else null
	match hace:
		Hace.NACE:
			_forma = minf(1.0, _forma + dt / 0.22)
		Hace.VUELA:
			_forma = minf(1.0, _forma + dt / 0.22)
			scale = scale.move_toward(Vector3.ONE, dt * 2.6)
			if presa != null:
				var meta := presa.global_position + Vector3.UP * ALTURA
				# sube antes de avanzar: hace una curva por encima de la cabeza
				var lejos := TrazosNimbo.llano(meta - global_position).length()
				meta.y += minf(lejos, 4.0) * 0.16
				global_position = global_position.move_toward(meta, minf(VUELA, 4.0 + _t * 40.0) * dt)
				if lejos < 0.25 and absf(global_position.y - meta.y) < 0.3:
					hace = Hace.SIGUE
					_t = 0.0
					_toca = 0.45
			elif _t > 1.5:
				acaba()
		Hace.SIGUE:
			scale = scale.move_toward(Vector3.ONE, dt * 2.6)
			_hay = minf(1.0, _hay + dt * 3.0)
			if presa != null:
				var meta := presa.global_position + Vector3.UP * ALTURA
				global_position = global_position.move_toward(meta, minf(SIGUE, global_position.distance_to(meta) * 9.0) * dt)
				_toca -= dt
				if _toca < AVISA:
					if _ficha == null:
						_ficha = Choque.nuevo(quien, "nube", Callable(), Choque.RAYO)
					_ficha.tramo(global_position, presa.pecho(), 0.2)
				if _toca <= 0.0:
					_toca += CADA
					_rayo()
			else:
				_toca = maxf(_toca, AVISA + 0.1)
			if _t >= DURA:
				acaba()
		Hace.ROMPE:
			_hay = maxf(0.0, _hay - dt * 2.4)
			if _t > 0.55:
				queue_free()
				return
	var avisa := clampf(1.0 - _toca / AVISA, 0.0, 1.0) if hace == Hace.SIGUE and presa != null else 0.0
	var q: ShaderMaterial = _nube.material_override
	q.set_shader_parameter("forma", _forma)
	q.set_shader_parameter("rompe", clampf(_t / 0.5, 0.0, 1.0) if hace == Hace.ROMPE else 0.0)
	q.set_shader_parameter("aprieta", avisa)
	q.set_shader_parameter("destello", maxf(_destello, 0.85 if avisa > 0.35 else 0.0))
	q = _lluvia.material_override
	q.set_shader_parameter("fuerza", _hay)
	q.set_shader_parameter("caida", global_position.y)
	_lluvia.visible = _hay > 0.0
	_charco.visible = _hay > 0.0
	_charco.material_override.set_shader_parameter("hay", _hay)
	_charco.global_position = Vector3(global_position.x, 0.013, global_position.z)


func _rayo() -> void:
	rayos += 1
	_destello = 1.0
	var a := global_position + Vector3.UP * 0.05
	var b := presa.pecho()
	var luces := RayosNimbo.de(get_parent())
	var ficha := _ficha
	_ficha = null
	var q := Barrera.detiene(get_tree(), a, b, 0.05, quien, 1.0, ficha)
	if q != null:
		luces.rayo(a, q.corta(a, b, 0.05).get("punto", b), 0.20, 0.0, 0.40, 0.20)
		return
	if not ficha.ahora():
		luces.rayo(a, ficha.corte, 0.20, 0.0, 0.40, 0.20)
		return
	ficha.vivo = false
	# cae por delante del cuerpo, para que se vea entero
	var ojo := TrazosNimbo.llano(quien.camara.lente.global_position - b).normalized()
	luces.rayo(a, b + ojo * 0.30 + Vector3.DOWN * 0.15, 0.22, 0.0, 0.46, 0.20)
	presa.recibe(DANO, TrazosNimbo.llano(b - a), 0.0)
	Destrozos.sacude(presa.global_position, 1.1, quien, "nube", 0.3)


static func _teje() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var cu := PackedFloat32Array()
	var c := PackedInt32Array()
	for k in GOTAS:
		var g := k * 2.399963
		var r := 0.56 * sqrt((k + 0.5) / GOTAS)
		var i := v.size()
		for alto: float in [0.0, 0.72, 1.0]:
			for lado: float in [-1.0, 1.0]:
				v.append(Vector3(cos(g) * r, -alto, sin(g) * r))
				uv.append(Vector2(lado, alto))
				cu.append_array([cos(g) * r, sin(g) * r, fmod(k * 0.618, 1.0), 2.0 + 0.7 * fmod(k * 0.37, 1.0)])
		for q in [i, i + 2]:
			c.append_array([q, q + 1, q + 2, q + 2, q + 1, q + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_CUSTOM0] = cu
	a[Mesh.ARRAY_INDEX] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m
