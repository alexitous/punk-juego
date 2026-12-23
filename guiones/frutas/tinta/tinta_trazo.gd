class_name TintaTrazo
extends MeshInstance3D
## Pincelada que vuela: media luna de tinta que atraviesa a los enemigos, una vez a cada uno. Una barrera la para.
## Se reutiliza: al secarse queda libre para el siguiente trazo y, si nadie la usa, se borra sola.

const VUELA := 7.0            ## metros
const RAPIDEZ := 18.0
const PINTA := 0.075          ## segundos en pintarse de punta a punta
const SECA := 0.24
const OCIOSA := 1.2
const MEDIO := 1.1            ## media anchura de la malla
const ABRE := 1.06            ## medio angulo del arco
const PASOS := 26
const LADOS := 8

static var _mallas := {}

var quien: Luchador
var libre := true
var recorrido := 0.0          ## metros que lleva
var _material: ShaderMaterial
var _origen := Vector3.ZERO
var _dir := Vector3.BACK
var _medio := MEDIO
var _dano := 0.0
var _fuerza := 0.0
var _edad := 0.0
var _fin := -1.0
var _tocados: Array[Luchador] = []
var _ficha: Choque.Ataque


static func hazlo() -> TintaTrazo:
	var t := TintaTrazo.new()
	t._material = Tintero.pintura("trazo")
	t.material_override = t._material
	t.mesh = _malla(1)
	return t


## lado: 1 barre de derecha a izquierda; -1, al reves
func lanza(quien_: Luchador, desde: Vector3, dir: Vector3, ancho: float, dano: float, fuerza: float, lado: int) -> void:
	quien = quien_
	libre = false
	mesh = _malla(lado)
	_origen = desde
	_dir = dir
	_medio = ancho * 0.5
	_dano = dano
	_fuerza = fuerza
	_edad = 0.0
	_fin = -1.0
	recorrido = 0.0
	_tocados.clear()
	_ficha = Choque.nuevo(quien, "trazo", _anula)
	scale = Vector3.ONE * (_medio / MEDIO)
	rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
	global_position = desde + dir * 0.35
	reset_physics_interpolation()
	_material.set_shader_parameter("semilla", randf())
	_material.set_shader_parameter("nace", 0.0)
	_material.set_shader_parameter("seca", 0.0)
	_material.set_shader_parameter("edad", 0.0)
	visible = true
	set_physics_process(true)
	set_process(true)


func _physics_process(dt: float) -> void:
	_edad += dt
	if libre:
		if _edad > OCIOSA:
			queue_free()
		return
	if _fin >= 0.0:   # ya no hiere: frena mientras se deshilacha
		_fin += dt
		global_position += _dir * RAPIDEZ * 0.35 * maxf(0.0, 1.0 - _fin / SECA) * dt
		if _fin >= SECA:
			libre = true
			visible = false
			_edad = 0.0
		return
	var antes := recorrido
	recorrido = minf(recorrido + RAPIDEZ * dt, VUELA)
	var lateral := _dir.cross(Vector3.UP)
	for x: float in [0.0, -0.7, 0.7]:
		var a := _origen + lateral * _medio * x + _dir * antes
		if Barrera.detiene(get_tree(), a, a + _dir * (recorrido - antes), 0.12, quien, 1.0, _ficha, x != 0.0) != null:
			_revienta()
			return
	global_position = _origen + _dir * recorrido
	_ficha.frente(_origen + _dir * antes, global_position, lateral * _medio * 0.85, 0.25, 0.8)
	_hiere(antes, lateral)
	if recorrido >= VUELA:
		_fin = 0.0


func _revienta() -> void:
	TintaSalpica.lanza(get_parent(), _origen + _dir * recorrido, -_dir + Vector3.UP * 0.5, 4.2, 1.1, 0.9)
	_fin = SECA * 0.35


## Ha perdido contra otro ataque
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	if not libre and _fin < 0.0:
		_revienta()


func _hiere(antes: float, lateral: Vector3) -> void:
	var talla := _medio / MEDIO
	for e in Tintero.enemigos(quien):
		if e in _tocados:
			continue
		var d := e.global_position - _origen
		var x := d.dot(lateral)
		if absf(x) > _medio + e.radio * 0.6 or d.y > 0.5 * talla or d.y + e.alto + 0.5 * talla < 0.0:
			continue
		# las puntas de la media luna llegan un poco despues que el centro
		var z := d.dot(_dir) + 0.56 * talla * minf(1.0, x * x / (_medio * _medio))
		if z < antes - e.radio or z > recorrido + e.radio:
			continue
		if not _ficha.ahora():
			return
		_tocados.append(e)
		Tintero.hiere(e, _dano, _dir, _fuerza)
		var donde := Vector3(e.global_position.x, clampf(_origen.y, e.global_position.y + 0.3, e.global_position.y + e.alto), e.global_position.z)
		TintaSalpica.lanza(get_parent(), donde - _dir * 0.25, _dir * 0.7 + Vector3.UP * 0.55, 3.6 * talla, talla * 1.15, 0.85, 0.7)
		var j := quien as Jugador
		if j:
			j.camara.sacude(0.02 if talla < 1.2 else 0.05)


func _process(_dt: float) -> void:
	if libre:
		return
	_material.set_shader_parameter("nace", clampf(_edad / PINTA, 0.0, 1.0))
	_material.set_shader_parameter("seca", clampf(_fin / SECA, 0.0, 1.0))
	_material.set_shader_parameter("edad", _edad)


## Cinta curva de seccion ovalada, inclinada para que se vea desde detras y desde arriba, y unas gotas sueltas que la siguen
static func _malla(lado: int) -> ArrayMesh:
	if _mallas.has(lado):
		return _mallas[lado]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var extra := PackedFloat32Array()
	var ind := PackedInt32Array()
	var curva := MEDIO / sin(ABRE)
	for i in PASOS + 1:
		var s := float(i) / PASOS
		var fi := lerpf(-ABRE, ABRE, s) * lado
		var fuera := Vector3(sin(fi), 0.0, cos(fi))
		var c := Vector3(sin(fi) * curva, (s - 0.5) * 0.46, (cos(fi) - 1.0) * curva)
		var largo := 0.40 * smoothstep(-0.03, 0.24, s) * lerpf(1.0, 0.66, s) * (1.0 - 0.55 * smoothstep(0.80, 1.0, s))
		var grueso := largo * 0.34
		var tau := lerpf(0.75, 1.05, s)
		var a := fuera * cos(tau) + Vector3.UP * sin(tau)
		var b := fuera * -sin(tau) + Vector3.UP * cos(tau)
		for k in LADOS + 1:
			var q := TAU * k / LADOS
			v.append(c + a * largo * cos(q) + b * grueso * sin(q))
			n.append((a * grueso * cos(q) + b * largo * sin(q)).normalized())
			uv.append(Vector2(s, 0.5 + 0.5 * cos(q) + (0.31 if sin(q) < 0.0 else 0.0)))
			extra.append_array([0.0, 0.0, 0.0, 0.0])
	for i in PASOS:
		for k in LADOS:
			var a := i * (LADOS + 1) + k
			var b := a + LADOS + 1
			ind.append_array([a, a + 1, b + 1, a, b + 1, b] if lado > 0 else [a, b + 1, a + 1, a, b, b + 1])
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	var una := Tintero.perla().surface_get_arrays(0)
	for i in 11:
		var s := lerpf(0.12, 1.12, (i + azar.randf() * 0.6) / 11.0)
		var fi := lerpf(-ABRE, ABRE, s) * lado
		var c := Vector3(sin(fi) * curva, (s - 0.5) * 0.46 + azar.randf_range(-0.42, 0.42), (cos(fi) - 1.0) * curva - azar.randf_range(0.18, 0.75))
		var r := azar.randf_range(0.022, 0.060)
		var base := v.size()
		for k in (una[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			var p: Vector3 = una[Mesh.ARRAY_VERTEX][k]
			v.append(c + Vector3(p.x, p.y, p.z * 1.9) * r)
			n.append(una[Mesh.ARRAY_NORMAL][k])
			uv.append(Vector2(minf(s, 0.9), 0.5))
			extra.append_array([c.x, c.y, c.z, azar.randf_range(0.3, 1.0) if k == 0 else extra[extra.size() - 1]])
		for k: int in una[Mesh.ARRAY_INDEX]:
			ind.append(base + k)
	var m := Tintero.malla(v, n, uv, ind, extra)
	m.custom_aabb = AABB(Vector3(-1.6, -1.6, -2.6), Vector3(3.2, 3.2, 3.6))
	_mallas[lado] = m
	return m
