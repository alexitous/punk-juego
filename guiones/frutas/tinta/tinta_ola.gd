class_name TintaOla
extends MeshInstance3D
## Ola de tinta: nace detras de quien la llama, pasa a su lado y barre lo que hay delante. Arrastra a los enemigos y los suelta al romper.
## Va por carriles: una barrera de otro corta los suyos donde este y el resto sigue.

const ANCHO := 7.0
const ALTO := 2.6
const RECORRE := 15.0         ## metros
const RAPIDEZ := 12.0
const DETRAS := 1.7           ## metros por detras del personaje donde se levanta
const DANO := 30.0
const CARRILES := 8
const COMBA := 1.15           ## lo que se retrasan los lados respecto al centro
const DELANTE := 0.75         ## donde van los arrastrados respecto al pie de la ola
const CAE := 0.34             ## segundos que tarda en caer un carril cortado
const ROMPE := 0.5
const COLUMNAS := 60
const MONTA := 1.05           ## altura a la que van: asoman por encima de la cresta y se los ve desde detras
## seccion de la ola: [z, y, cuanto estiran ahi los dedos, cuanto sube el lomo de cada dedo], del pie de atras a la cresta, la punta y el pie de delante
const SECCION := [
	[-2.4, 0.0, 0.0, 0.0], [-1.75, 0.16, 0.0, 0.0], [-1.2, 0.52, 0.0, 0.0], [-0.80, 1.05, 0.0, 0.1], [-0.48, 1.62, 0.0, 0.35], [-0.14, 2.10, 0.0, 0.75], [0.24, 2.42, 0.05, 1.0], [0.64, 2.52, 0.25, 0.9],
	[0.99, 2.38, 0.65, 0.5], [1.20, 2.10, 1.0, 0.1], [1.02, 2.08, 0.75, 0.2], [0.68, 2.08, 0.30, 0.6], [0.38, 1.84, 0.05, 0.5], [0.21, 1.40, 0.0, 0.1], [0.18, 0.90, 0.0, 0.0], [0.32, 0.42, 0.0, 0.0], [0.66, 0.0, 0.0, 0.0]]

static var _malla: ArrayMesh

var quien: Jugador
var recorrido := 0.0
var _origen := Vector3.ZERO
var _dir := Vector3.BACK
var _lateral := Vector3.RIGHT
var _edad := 0.0
var _corre := false
var _fin := -1.0
var _crece := 0.0
var _topes := PackedFloat32Array()     ## metros a los que se corto cada carril; 999 si sigue
var _cuando := PackedFloat32Array()    ## y en que segundo
var _lleva := []                       ## arrastrados: [enemigo, lado, delante]
var _hechos: Array[Luchador] = []
var _rastro: TintaRastro
var _q: ShaderMaterial
var _fichas: Array[Choque.Ataque] = []   ## una por carril: lo que choca con la ola abre un hueco, y el resto sigue


## La levanta sin que avance todavia: es el anuncio
static func levanta(j: Jugador, dir: Vector3) -> TintaOla:
	var o := _hazlo()
	o.quien = j
	o._dir = dir
	o._lateral = Vector3.UP.cross(dir)
	o._origen = Vector3(j.global_position.x, 0.0, j.global_position.z) - dir * DETRAS
	o.position = o._origen
	o.rotation.y = atan2(dir.x, dir.z)
	j.get_parent().add_child(o)
	o._rastro = TintaRastro.crea(j.get_parent(), o._origen - dir * 1.2, dir, ANCHO, RECORRE + 1.6, 3.0, 0.45)
	o._rastro.comba = COMBA
	o._rastro.quien = j
	o._rastro.sujeto = true
	return o


static func _hazlo() -> TintaOla:
	if _malla == null:
		_malla = _teje()
	var o := TintaOla.new()
	o.mesh = _malla
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o._topes.resize(CARRILES)
	o._topes.fill(999.0)
	o._cuando.resize(CARRILES)
	o._cuando.fill(0.0)
	o._q = Tintero.pintura("ola")
	o._q.set_shader_parameter("semilla", randf())
	o._q.set_shader_parameter("media", ANCHO * 0.5)
	o._q.set_shader_parameter("crece", 0.0)
	o.material_override = o._q
	return o


static func muestra(padre: Node3D) -> void:
	var o := _hazlo()
	o._q.set_shader_parameter("crece", 1.0)
	padre.add_child(o)
	o.set_process(false)
	o.set_physics_process(false)


func corre() -> void:
	_corre = true
	for i in CARRILES:
		_fichas.append(Choque.nuevo(quien, "marea", _anula.bind(i)))
		_fichas[i].haz = get_instance_id()


## A ese carril lo ha roto otro ataque
func _anula(_punto: Vector3, _por: Choque.Ataque, i: int) -> void:
	if _topes[i] > 900.0 and _fin < 0.0:
		_corta(i)
		if i % 2 == 0:
			TintaSalpica.lanza(get_parent(), _en_carril(i, recorrido), -_dir * 0.6 + Vector3.UP, 5.0, 1.8, 0.8, 0.5, 0.8)


## Pie de la ola en ese carril cuando lleva andados esos metros
func _en_carril(i: int, metros: float) -> Vector3:
	var x := ((i + 0.5) / CARRILES - 0.5) * ANCHO
	return _origen + _lateral * x + _dir * (metros - _comba(x) + 0.3) + Vector3.UP * 0.8


## Retraso del frente a ese lado (metros desde el centro)
func _comba(x: float) -> float:
	var u := 2.0 * x / ANCHO
	return COMBA * u * u


func _carril(x: float) -> int:
	return clampi(int((x / ANCHO + 0.5) * CARRILES), 0, CARRILES - 1)


## No llega a salir: quien la levantaba ha caido o ha cambiado de fruta. Se deshace donde esta
func baja() -> void:
	if not _corre and _fin < 0.0:
		_fin = 0.0
		_rastro.acaba()


func _physics_process(dt: float) -> void:
	if not _corre and _fin < 0.0:
		if not quien.en_pie():
			baja()
			return
		dt *= quien.tempo      # se anuncia al compas de quien la levanta: si le paran el tiempo, espera con el
	_edad += dt
	if _fin >= 0.0:
		_fin += dt
		if _fin > ROMPE:
			queue_free()
		return
	if not _corre:
		_crece = 0.15 * smoothstep(0.0, 0.4, _edad)
		_rastro.avance = 1.2 * smoothstep(0.0, 0.4, _edad)
		return
	var antes := recorrido
	recorrido = minf(recorrido + RAPIDEZ * dt, RECORRE)
	_crece = lerpf(0.15, 1.0, smoothstep(0.3, DETRAS + 3.0, recorrido))
	global_position = _origen + _dir * recorrido
	_rastro.avance = recorrido + 1.2
	var vivos := 0
	for i in CARRILES:
		if _topes[i] < 900.0:
			continue
		var a := _en_carril(i, antes)
		if Barrera.detiene(get_tree(), a, a + _dir * (recorrido - antes), 0.3, quien, 1.0, _fichas[i]) != null:
			_corta(i)
			if i % 2 == 0:
				TintaSalpica.lanza(get_parent(), a, -_dir * 0.6 + Vector3.UP, 5.0, 1.8, 0.8, 0.5, 0.8)
		else:
			vivos += 1
			_fichas[i].tramo(a, a + _dir * (recorrido - antes), ANCHO / CARRILES * 0.6)
			_fichas[i].bajo = 0.0
			_fichas[i].alto = ALTO
	_atrapa(antes)
	_arrastra(dt)
	if recorrido >= RECORRE or vivos == 0:
		_acaba()


func _corta(i: int) -> void:
	_topes[i] = recorrido
	_cuando[i] = _edad
	_rastro.corta(i, recorrido + 1.2 - _comba(((i + 0.5) / CARRILES - 0.5) * ANCHO))
	_suelta_a(func(p: Array) -> bool: return _carril(p[1]) == i)


func _atrapa(antes: float) -> void:
	for e in Tintero.enemigos(quien):
		if e in _hechos or e.intocable:
			continue
		var d := e.global_position - _origen
		var x := d.dot(_lateral)
		if absf(x) > ANCHO * 0.47 + e.radio * 0.5 or d.y > ALTO * maxf(_crece, 0.4) or _topes[_carril(x)] < 900.0:
			continue
		var z := d.dot(_dir) + _comba(x)
		if z < antes - 0.9 or z > recorrido + DELANTE:
			continue
		if Tintero.tapado(quien, _origen + _lateral * x + _dir * (antes - _comba(x)) + Vector3.UP * 0.8, e.pecho()):
			continue
		if not _fichas[_carril(x)].ahora():
			continue
		_hechos.append(e)
		Tintero.hiere(e, DANO, _dir, 0.0)
		TintaSalpica.lanza(get_parent(), e.pecho(), _dir * 0.5 + Vector3.UP, 4.5, 1.7, 0.9, 0.7, 0.8)
		quien.camara.sacude(0.05)
		if e.en_pie() and not e.preso:
			e.preso = true
			_lleva.append([e, x, z - recorrido])
		else:   # cae al primer golpe: sale rodando por delante
			e.empuje = _dir * 6.5
			e.eleva(2.5)


func _arrastra(dt: float) -> void:
	_suelta_a(func(p: Array) -> bool: return not (p[0] as Luchador).en_pie() or (p[0] as Luchador).se_planta(_dir))
	for p: Array in _lleva:
		var l: Luchador = p[0]
		var x: float = p[1]
		var z := lerpf(p[2], DELANTE, 1.0 - exp(-14.0 * dt))
		p[2] = z
		var donde := _origen + _lateral * x + _dir * (recorrido - _comba(x) + z)
		l.global_position = Vector3(donde.x, move_toward(l.global_position.y, MONTA + 0.18 * sin(_edad * 8.0 + x * 3.0), 6.5 * dt), donde.z)


## Deja libres a los arrastrados que cumplan `cual` (y olvida a los que ya no existan)
func _suelta_a(cual: Callable) -> void:
	for i in range(_lleva.size() - 1, -1, -1):
		var p: Array = _lleva[i]
		if not is_instance_valid(p[0]):
			_lleva.remove_at(i)
			continue
		if not cual.call(p):
			continue
		_lleva.remove_at(i)
		var l: Luchador = p[0]
		l.preso = false
		if not l.is_inside_tree():   # se esta cerrando la escena
			continue
		if l.en_pie():
			l.aturde(0.9)
		l.empuje = _dir * 5.0
		l.eleva(2.6)


func _acaba() -> void:
	_fin = 0.0
	_suelta_a(func(_p: Array) -> bool: return true)
	_rastro.acaba()
	for x: float in [-2.2, 0.0, 2.2]:
		if _topes[_carril(x)] > 900.0:
			TintaSalpica.lanza(get_parent(), global_position + _lateral * x + _dir * 0.8 + Vector3.UP * 1.1, _dir * 0.9 + Vector3.UP * 0.7, 6.5, 2.2, 0.9, 1.0, 0.95)
	quien.camara.sacude(0.08, 0.4)


func _exit_tree() -> void:
	if is_instance_valid(_rastro):
		_rastro.acaba()
	_suelta_a(func(_p: Array) -> bool: return true)   # si se borra a medias, nadie se queda preso


func _process(_dt: float) -> void:
	var caidos := PackedFloat32Array()
	var atras := PackedFloat32Array()
	for i in CARRILES:
		var cortado := _topes[i] < 900.0
		caidos.append(clampf((_edad - _cuando[i]) / CAE, 0.0, 1.0) if cortado else 0.0)
		atras.append(recorrido - _topes[i] if cortado else 0.0)
	_q.set_shader_parameter("caidos", caidos)
	_q.set_shader_parameter("atras", atras)
	_q.set_shader_parameter("crece", _crece)
	_q.set_shader_parameter("rompe", clampf(_fin / ROMPE, 0.0, 1.0))
	if quien:
		var d := quien.global_position - global_position
		_q.set_shader_parameter("hueco", Vector2(d.dot(_lateral), d.dot(_dir)))


static func _teje() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var extra := PackedFloat32Array()
	var ind := PackedInt32Array()
	var filas := SECCION.size()
	for i in COLUMNAS + 1:
		var u := float(i) / COLUMNAS
		for k in filas:
			var s: Array = SECCION[k]
			var a: Array = SECCION[maxi(k - 1, 0)]
			var b: Array = SECCION[mini(k + 1, filas - 1)]
			v.append(Vector3((u - 0.5) * ANCHO, s[1], s[0]))
			n.append(Vector3(0.0, b[0] - a[0], a[1] - b[1]).normalized())
			uv.append(Vector2(u, float(k) / (filas - 1)))
			uv2.append(Vector2(s[2], s[3]))
			extra.append_array([0.0, 0.0, 0.0, 0.0])
	for i in COLUMNAS:
		for k in filas - 1:
			var a := i * filas + k
			var b := a + filas
			ind.append_array([a, b, a + 1, a + 1, b, b + 1])
	# gotas que saltan por delante de la cresta
	var azar := RandomNumberGenerator.new()
	azar.seed = 9
	var una := Tintero.perla().surface_get_arrays(0)
	for i in 16:
		var u := lerpf(0.08, 0.90, (i + azar.randf() * 0.7) / 16.0)
		var c := Vector3((u - 0.5) * ANCHO, azar.randf_range(1.7, 3.0), azar.randf_range(1.2, 2.0))
		var r := azar.randf_range(0.045, 0.115)
		var numero := azar.randf_range(0.1, 1.0)
		var base := v.size()
		for k in (una[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			v.append(c + una[Mesh.ARRAY_VERTEX][k] * r)
			n.append(una[Mesh.ARRAY_NORMAL][k])
			uv.append(Vector2(u, 0.5))
			uv2.append(Vector2.ZERO)
			extra.append_array([c.x, c.y, c.z, numero])
		for k: int in una[Mesh.ARRAY_INDEX]:
			ind.append(base + k)
	var m := Tintero.malla(v, n, uv, ind, extra, uv2)
	m.custom_aabb = AABB(Vector3(-4.5, -0.5, -18.0), Vector3(9.0, 5.0, 23.0))
	return m
