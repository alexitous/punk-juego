class_name SiestaRebano
extends Node3D
## Cinco ovejas dormidas que saltan una valla en fila y siguen botando. Cada una hiere una vez a cada rival; a quien le dan tres, se duerme.
## Todas van en una sola llamada de dibujo, y sus sombras en otra.

const CUANTAS := 5
const CADA := 0.27             ## segundos entre oveja y oveja
const PRIMERA := 0.16
const RAPIDEZ := 6.0
const ANTES := 1.35            ## metros de carrera antes de la valla
const LEJOS := 9.0             ## y despues
const ALTO := 1.10             ## salto de la valla
const BOTE := 1.65             ## largo y alto de los demas
const BOTE_ALTO := 0.58
const DANO := 3.0
const EMPUJE := 1.2
const GRUESO := 0.42
const DUERME := 3              ## golpes con los que se duerme
const DUERME_T := 1.2
const TALLA := 1.0

var quien: Luchador
var va := Vector3.BACK         ## hacia donde corren
var golpes := {}               ## rival -> ovejas que le han dado

var _t := 0.0
var _s := PackedFloat32Array()     ## metros recorridos por cada una; -1 antes de salir, INF cuando ya no esta
var _dados: Array[Dictionary] = []
var _fichas: Array[Choque.Ataque] = []
var _bota := PackedFloat32Array()  ## 1 al chocar con alguien
var _yaw := PackedFloat32Array()
var _grupo: MultiMeshInstance3D
var _sombras: MultiMeshInstance3D
var _valla: MeshInstance3D
var _lado := 1.0
var _fin := -1.0


static func crea(quien_: Jugador, donde: Vector3, va_: Vector3) -> SiestaRebano:
	var r := SiestaRebano.new()
	r.quien = quien_
	r.va = va_.normalized()
	r.position = Vector3(donde.x, 0.0, donde.z)
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	r._monta()
	for i in CUANTAS:
		r._fichas.append(Choque.nuevo(quien_, "ovejas", r._anula.bind(i)))
	quien_.get_parent().add_child(r)
	return r


func _monta() -> void:
	_grupo = SiestaMalla.grupo(SiestaPiezas.oveja(), CUANTAS, 0.0060)
	_grupo.top_level = true
	add_child(_grupo)
	_sombras = MultiMeshInstance3D.new()
	_sombras.multimesh = MultiMesh.new()
	_sombras.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var s := SiestaAro.sombra(1.0)
	_sombras.multimesh.mesh = s.mesh
	_sombras.material_override = s.material_override
	s.free()
	_sombras.multimesh.instance_count = CUANTAS
	_sombras.multimesh.custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	_sombras.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombras.top_level = true
	add_child(_sombras)
	_valla = SiestaMalla.nodo(SiestaPiezas.valla(), 0.0056)
	_valla.position = va * ANTES
	_valla.rotation.y = atan2(-va.z, va.x)
	add_child(_valla)
	for i in CUANTAS:
		_s.append(-1.0)
		_bota.append(0.0)
		_yaw.append(INF)
		_dados.append({})
		_sombras.multimesh.set_instance_transform(i, SiestaMalla.NADA)
	_valla.position.y = -1.05


## Sitio de los pies a `s` metros de la salida, y por que parte del salto va (0..1)
func _sitio(s: float) -> Array:
	var u := s / (ANTES * 2.0)
	var alto := ALTO
	if u >= 1.0:
		u = fmod(s - ANTES * 2.0, BOTE) / BOTE
		alto = BOTE_ALTO
	return [global_position + va * s + Vector3.UP * alto * 4.0 * u * (1.0 - u), u]


func vivas() -> int:
	var n := 0
	for s in _s:
		n += int(s != INF)
	return n


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien):
		queue_free()
		return
	var quedan := false
	for i in CUANTAS:
		if _s[i] == INF:
			continue
		quedan = true
		if _t < PRIMERA + CADA * i:
			continue
		var antes := maxf(0.0, _s[i])
		_s[i] = antes + RAPIDEZ * dt
		_corre(i, antes)
	if not quedan and _fin < 0.0:
		_fin = 0.0
	if _fin >= 0.0:
		_fin += dt
		if _fin > 0.45:
			queue_free()


func _corre(i: int, antes: float) -> void:
	var medio := Vector3.UP * 0.55
	var a: Vector3 = _sitio(antes)[0] + medio
	var b: Vector3 = _sitio(_s[i])[0] + medio
	var f := _fichas[i]
	if Barrera.detiene(get_tree(), a, b, 0.25, quien, 1.0, f) != null or SiestaMalla.pared(self, a, b + va * 0.45):
		_deshaz(i)
		return
	f.tramo(a, b, GRUESO)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable or _dados[i].has(e):
			continue
		var d := Vector2(e.global_position.x - b.x, e.global_position.z - b.z)
		if d.length() > GRUESO + e.radio or absf(e.global_position.y + 0.9 - b.y) > 1.5:
			continue
		if not f.ahora():
			return
		_dados[i][e] = true
		_bota[i] = 1.0
		golpes[e] = int(golpes.get(e, 0)) + 1
		e.recibe(DANO, va, EMPUJE)
		Efectos.chispas(get_parent(), b + va * 0.2, -va + Vector3.UP, SiestaMalla.LANA.darkened(0.12), 6)
		if golpes[e] == DUERME and e.en_pie() and not e.preso:
			SiestaSueno.de_quien(e).duerme(DUERME_T)
	if _s[i] >= ANTES + LEJOS:
		_deshaz(i)


func _anula(_punto: Vector3, _por: Choque.Ataque, i: int) -> void:
	_deshaz(i)


## Se vuelve una nubecilla
func _deshaz(i: int) -> void:
	if _s[i] == INF:
		return
	var p: Vector3 = _sitio(maxf(0.0, _s[i]))[0]
	_fichas[i].vivo = false
	_s[i] = INF
	_grupo.multimesh.set_instance_transform(i, SiestaMalla.NADA)
	_sombras.multimesh.set_instance_transform(i, SiestaMalla.NADA)
	Efectos.humo(get_parent(), p + Vector3.UP * 0.5, SiestaMalla.LANA, 6, 0.24, 2.2, 0.55, 0.8)


func _process(dt: float) -> void:
	# la valla brota, y se hunde cuando han pasado todas
	var sale := clampf(_t / 0.18, 0.0, 1.0)
	var y := smoothstep(0.0, 1.0, sale) + 0.22 * sin(sale * PI)
	var pasaron := _t - (PRIMERA + CADA * (CUANTAS - 1) + ANTES * 2.0 / RAPIDEZ)
	y -= smoothstep(0.15, 0.45, pasaron)
	_valla.position.y = (y - 1.0) * 1.05
	_valla.visible = y > 0.02
	var adelanta := Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second * RAPIDEZ - RAPIDEZ / Engine.physics_ticks_per_second
	for i in CUANTAS:
		if _s[i] == INF or _s[i] < 0.0:
			continue
		_bota[i] = maxf(0.0, _bota[i] - dt / 0.28)
		var s := maxf(0.0, _s[i] + adelanta)
		var q := _sitio(s)
		var p: Vector3 = q[0]
		var u: float = q[1]
		var primero := s < ANTES * 2.0
		# de perfil a la camara, una un poco mas ladeada que la otra
		var quiere := SiestaMalla.de_lado(self, p, va, 0.98 + 0.12 * (i % 2), _lado)
		_yaw[i] = quiere if _yaw[i] == INF else lerp_angle(_yaw[i], quiere, 1.0 - exp(-8.0 * dt))
		var cabecea := (0.62 if primero else 0.34) * cos(u * PI)
		var pisa := 1.0 - smoothstep(0.0, 0.16, minf(u, 1.0 - u))      # en el suelo se aplasta
		var hincha := sin(_bota[i] * PI)
		var talla := Vector3(1.0 + 0.20 * pisa - 0.22 * hincha, 1.0 - 0.26 * pisa + 0.26 * hincha, 1.0 + 0.16 * pisa) * TALLA * smoothstep(0.0, 0.45, s + 0.12)
		_grupo.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _yaw[i]) * Basis(Vector3.BACK, cabecea) * Basis.from_scale(talla), p))
		_grupo.multimesh.set_instance_custom_data(i, Color(sin(u * PI) * (1.05 if primero else 0.80) - 0.12, 0.0, 0.0, 0.0))
		var r := 0.52 * (1.0 - 0.38 * clampf(p.y / ALTO, 0.0, 1.0))
		_sombras.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _yaw[i]) * Basis.from_scale(Vector3(r, 1.0, r * 0.62)), Vector3(p.x, 0.024 + 0.001 * i, p.z)))
