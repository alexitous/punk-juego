class_name ZarzaTorreta
extends Node3D
## La planta de la Vaina: cae la semilla, brota un tallo con cabeza de bulbo, se gira hacia el enemigo mas cercano y le escupe espinas.
## Se ocupa de si misma: vive sus segundos, se marchita y se hunde, aunque el jugador cambie de fruta.

const VUELA := 0.32              ## segundos que tarda la semilla en caer
const NACE := 0.70               ## y en volverse planta
const VIVE := 12.0
const MUERE := 0.9
const ALCANCE := 11.0
const CADA := 0.9                ## segundos entre espinas
const DANO := 5.0
const CUELLO := 0.70             ## metros de tallo; con la cabeza mide 1,1
const CULATAZO := 0.30           ## metros que se echa atras la cabeza
const APUNTA := 0.22             ## radianes de error con los que ya dispara

static var _tallo: ArrayMesh
static var _bulbo: ArrayMesh
static var _semilla: ArrayMesh

var quien: Luchador
var sale := Vector3.ZERO         ## de donde sale la semilla, en el mundo
var disparos := 0

var _t := 0.0
var _fin := -1.0
var _enfria := 0.25
var _golpe := 0.0                ## 1 al disparar; baja solo
var _mira := 0.0                 ## hacia donde apunta la cabeza
var _alza := 0.0
var _blanco: Luchador
var _planta: ZarzaPlanta
var _cabeza: ZarzaPlanta
var _pipa: ZarzaPlanta
var _suelo: ZarzaSuelo


static func tallo() -> ArrayMesh:
	if _tallo == null:
		var m := ZarzaMalla.new(21).recto(16, 0.115, 0.066, 9, 0.19, 7)
		for i in 5:
			var a := TAU * i / 5.0 + 0.3
			var d := Vector3(cos(a), 0.0, sin(a))
			m.hoja(d * 0.07 + Vector3.UP * 0.03, d + Vector3.UP * 0.55, 0.46, 0.26, 0.03, ZarzaMalla.HOJA, Vector3.ZERO, Vector3.UP, 0.42)
		for i in 2:
			var d := Vector3(1.0 if i == 0 else -1.0, 0.0, 0.25)
			m.hoja(d * 0.05, d + Vector3.UP * 0.8, 0.30, 0.19, 0.52 + 0.14 * i, ZarzaMalla.HOJA, Vector3.ZERO)
		_tallo = m.malla()
	return _tallo


## Cabeza mirando hacia +Z, con el cuello en el origen
static func bulbo() -> ArrayMesh:
	if _bulbo == null:
		var m := ZarzaMalla.new(22)
		var g := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
		var v := ZarzaMalla.TALLO.lerp(ZarzaMalla.HOJA, 0.35)
		m.torno(PackedVector2Array([Vector2(0, -0.27), Vector2(0.13, -0.24), Vector2(0.235, -0.12), Vector2(0.265, 0.02), Vector2(0.225, 0.16), Vector2(0.15, 0.26), Vector2(0.125, 0.31), Vector2(0.085, 0.27), Vector2(0, 0.16)]),
			Transform3D(g, Vector3(0, 0.10, 0.06)), [ZarzaMalla.TALLO, v, v, ZarzaMalla.HOJA, ZarzaMalla.HOJA, ZarzaMalla.FLOR, ZarzaMalla.FLOR, Color(0.35, 0.08, 0.20), Color(0.35, 0.08, 0.20)], Vector3.ZERO, 0.2, 10)
		# collar de petalos alrededor de la boca y la espina que espera dentro
		var boca := Vector3(0, 0.10, 0.27)
		for i in 6:
			var a := TAU * i / 6.0 + PI / 6.0
			var s := Vector3(cos(a), sin(a), 0.0)
			m.hoja(boca + s * 0.10, s + Vector3.BACK * 0.42, 0.33, 0.25, 0.55, ZarzaMalla.FLOR, Vector3.ZERO, Vector3.BACK, 0.35)
		m.torno(PackedVector2Array([Vector2(0.135, 0.0), Vector2(0.15, 0.035), Vector2(0.115, 0.07), Vector2(0.09, 0.04)]), Transform3D(g, boca), [ZarzaMalla.CENTRO], Vector3.ZERO, 0.6, 10)
		m.espina(Vector3(0, 0.10, 0.20), Vector3.BACK, 0.27, Vector3.ZERO, 0.7, ZarzaMalla.ESPINA, 0.24)
		# cresta de espinas
		for i in 4:
			m.espina(Vector3(0, 0.10 + 0.235 - absf(i - 1.0) * 0.03, 0.12 - i * 0.12), Vector3(0, 1.0, -0.5 - i * 0.35), 0.25 - i * 0.022, Vector3.ZERO, 0.75, ZarzaMalla.ESPINA, 0.24)
		for s: float in [-1.0, 1.0]:
			m.espina(Vector3(s * 0.22, 0.13, 0.02), Vector3(s, 0.25, -0.55), 0.21, Vector3.ZERO, 0.75, ZarzaMalla.ESPINA, 0.24)
			m.hoja(Vector3(s * 0.06, -0.06, -0.02), Vector3(s, -0.10, -0.35), 0.30, 0.18, 0.4, ZarzaMalla.HOJA, Vector3.ZERO)
		_bulbo = m.malla()
	return _bulbo


static func semilla() -> ArrayMesh:
	if _semilla == null:
		var m := ZarzaMalla.new(23).torno(PackedVector2Array([Vector2(0, -0.15), Vector2(0.09, -0.11), Vector2(0.125, 0.0), Vector2(0.08, 0.11), Vector2(0, 0.17)]), Transform3D(), [Color(0.50, 0.33, 0.20)], Vector3.ZERO, 0.0, 8)
		for i in 5:
			var a := TAU * i / 5.0
			m.espina(Vector3(cos(a) * 0.10, 0.0, sin(a) * 0.10), Vector3(cos(a), 0.5, sin(a)), 0.11, Vector3.ZERO, 0.0, ZarzaMalla.ESPINA, 0.3)
		_semilla = m.malla()
	return _semilla


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_suelo = ZarzaSuelo.crea(1.9, {"tierra": 0.42, "radio": 0.90, "ramas": 8.0, "gordo": 0.10}, 0.0)
	add_child(_suelo)
	_planta = ZarzaPlanta.crea(tallo(), 0.0, true, 0.0032, true)
	_planta.estira(CUELLO)
	add_child(_planta)
	_cabeza = ZarzaPlanta.crea(bulbo(), 0.0, false, 0.0032, true)
	add_child(_cabeza)
	_pipa = ZarzaPlanta.crea(semilla())
	add_child(_pipa)
	_pinta()


func viva() -> bool:
	return _fin < 0.0


func adulta() -> bool:
	return viva() and _t >= VUELA + NACE


func marchita() -> void:
	if _fin < 0.0:
		_fin = 0.0


## Altura a la que llega ahora la planta
func altura() -> float:
	return _cabeza.position.y + 0.38 * _cabeza.scale.y


func boca() -> Vector3:
	return _cabeza.global_transform * Vector3(0, 0.10, 0.42)


func _busca() -> Luchador:
	var mejor: Luchador = null
	var cerca := ALCANCE
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.oculto or e.intocable:
			continue
		var d := Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length()
		if d < cerca:
			cerca = d
			mejor = e
	return mejor


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	var antes := _t
	_t += dt
	if _t >= VUELA and antes < VUELA:
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.1, Color(0.74, 0.66, 0.55), 6, 0.17, 1.8, 0.5)
	if _fin >= 0.0:
		_fin += dt
		if _fin >= MUERE:
			queue_free()
		return
	if _t > VUELA + NACE + VIVE:
		marchita()
		return
	_blanco = _busca()
	if _blanco == null or _t < VUELA + 0.35:
		return
	var d := _blanco.pecho() - (global_position + Vector3.UP * (CUELLO + 0.1))
	d += _blanco.velocity * Vector3(1, 0, 1) * d.length() / ZarzaEspina.RAPIDEZ * 0.8
	var quiere := atan2(d.x, d.z)
	_mira = lerp_angle(_mira, quiere, 1.0 - exp(-9.0 * dt))
	_alza = lerpf(_alza, clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.7), 1.0 - exp(-9.0 * dt))
	_enfria -= dt
	if adulta() and _enfria <= 0.0 and absf(wrapf(quiere - _mira, -PI, PI)) < APUNTA:
		_enfria = CADA
		_escupe(d)


func _escupe(hacia: Vector3) -> void:
	disparos += 1
	_golpe = 1.0
	var e := ZarzaEspina.new()
	e.de = quien
	e.dano = DANO
	e.position = global_position + Vector3.UP * (CUELLO + 0.12) + hacia.normalized() * 0.45
	e.velocidad = hacia.normalized() * ZarzaEspina.RAPIDEZ
	get_parent().add_child(e)
	Efectos.chispas(get_parent(), e.position, hacia.normalized(), ZarzaMalla.CENTRO, 5)


func _process(dt: float) -> void:
	_golpe *= exp(-7.5 * dt)
	_pinta()


func _pinta() -> void:
	var vuelo := clampf(_t / VUELA, 0.0, 1.0)
	_pipa.visible = _t < VUELA + 0.12
	if vuelo < 1.0:
		var q := to_local(sale).lerp(Vector3.ZERO, vuelo)
		q.y += 1.5 * 4.0 * vuelo * (1.0 - vuelo) * 0.55
		_pipa.position = q
		_pipa.rotation = Vector3(_t * 17.0, 0.0, _t * 11.0)
		return
	var nace := clampf((_t - VUELA) / NACE, 0.0, 1.0)
	var seca := clampf(_fin / MUERE, 0.0, 1.0)
	var f := Vector3(sin(_mira), 0.0, cos(_mira))
	# justo antes de disparar se hincha y se echa un poco adelante
	var coge := smoothstep(0.20, 0.0, _enfria) if _blanco != null and adulta() else 0.0
	var alto := CUELLO * smoothstep(0.0, 0.85, nace) * (1.0 - 0.25 * smoothstep(0.0, 0.6, seca))
	var cede := _golpe * CULATAZO
	var brisa := sin(_t * 2.3) * 0.022
	var p := PackedVector3Array()
	for i in ZarzaPlanta.PUNTOS:
		var u := float(i) / (ZarzaPlanta.PUNTOS - 1)
		var s := -0.17 * sin(u * PI) + 0.12 * u * u - cede * u * u + 0.05 * coge * u + 0.34 * smoothstep(0.0, 0.7, seca) * u * u
		p.append(f * s + Vector3(brisa * u, alto * u - 0.10 * _golpe * u * u - 0.22 * smoothstep(0.1, 0.7, seca) * u * u * u, 0.0))
	_planta.dobla(p, f.cross(Vector3.UP))
	_planta.crece = smoothstep(0.0, 0.75, nace)
	_cabeza.crece = smoothstep(0.35, 1.0, nace)
	_cabeza.position = p[ZarzaPlanta.PUNTOS - 1]
	var hincha := 1.0 + 0.13 * coge - 0.10 * _golpe + 0.18 * sin(clampf((nace - 0.6) / 0.4, 0.0, 1.0) * PI)
	_cabeza.basis = Basis(Vector3.UP, _mira) * Basis(Vector3.RIGHT, -_alza - 0.42 * _golpe + 1.0 * smoothstep(0.0, 0.7, seca)) * Basis.from_scale(Vector3(hincha, hincha, 1.0 + 0.10 * coge - 0.20 * _golpe))
	_suelo.abre = smoothstep(0.0, 0.3, nace)
	for q: ZarzaPlanta in [_planta, _cabeza]:
		q.seca = smoothstep(0.0, 0.5, seca)
	var hunde := -1.3 * smoothstep(0.45, 1.0, seca)
	_planta.position.y = hunde
	_cabeza.position.y += hunde
	_suelo.borra = smoothstep(0.6, 1.0, seca)


static func muestra(padre: Node3D) -> void:
	for m: ArrayMesh in [bulbo(), semilla()]:
		padre.add_child(ZarzaPlanta.crea(m))
	var t := ZarzaPlanta.crea(tallo(), 1.0, true)
	t.estira(CUELLO)
	padre.add_child(t)
	var e := MeshInstance3D.new()
	e.mesh = ZarzaEspina.malla()
	e.material_override = ZarzaEspina._tinte
	padre.add_child(e)
