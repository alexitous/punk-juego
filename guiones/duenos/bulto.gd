class_name Bulto
extends Node3D
## La carga de la capitana de los cables. Baja colgada de la grua, persigue a quien pelea con ella, se para un momento y cae. En el suelo se ve donde: a rayas mientras lo sigue, entera
## cuando ya no se mueve. Si no le da a nadie y la capitana esta debajo, le cae a ella. Luego el cable se la lleva.

enum Fase { SIGUE, SE_FIJA, CAE, QUEDA }

const RADIO := 1.6             ## metros a los que alcanza
const LADO := 3.0              ## de la marca del suelo
const DESDE := 13.0            ## metros de alto de los que baja...
const CUELGA := 5.2            ## ...y a los que lo sigue
const BAJA := 0.55             ## segundos que tarda en bajar
const RAPIDEZ := 8.0           ## m/s a los que va detras de el
const SE_FIJA := 0.42          ## segundos quieta antes de caer: es el rato para apartarse
const CAE := 0.17
const QUEDA := 1.15            ## y los que pasa en el suelo, con lo que tarda en subir
const SUBE := 0.55
const CABLE := 15.0
const DANO := 18.0
const OTRA_DA := 0.5           ## parte de eso, la segunda y la tercera: quien se queda quieto se las lleva todas
const EMPUJE := 7.0
const POLVO := Color(0.86, 0.80, 0.70)

static var cuelgan: Array[Bulto] = []      ## las que hay en el aire (Piloto)
static var _cajon: ArrayMesh
static var _piano: ArrayMesh
static var _maroma: ArrayMesh
static var _losa: BoxMesh

var de: Capitana
var a: Luchador
var fase := Fase.SIGUE
var sigue := 2.6               ## segundos que lo persigue
var parte := 1.0               ## del dano
var dio := false               ## ha caido encima de quien juega

var _t := 0.0
var _carga: Node3D
var _marca: MeshInstance3D
var _raya: ShaderMaterial
var _va := Vector3.ZERO        ## a lo que se mueve
var _mece := Vector3.ZERO      ## y lo que se retrasa la carga


static func baja(de_: Capitana, a_: Luchador, sigue_: float, piano: bool) -> Bulto:
	var b := Bulto.new()
	b.de = de_
	b.a = a_
	b.sigue = sigue_
	b._carga = dibujo(piano)
	de_.get_parent().add_child(b)
	b.global_position = GambitoMano.llano(a_.global_position)
	return b


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_carga)
	_marca = marca()
	_raya = _marca.material_override
	add_child(_marca)
	cuelgan.append(self)
	_process(0.0)


func _exit_tree() -> void:
	cuelgan.erase(self)


func _a(f: Fase) -> void:
	fase = f
	_t = 0.0


# ---------------------------------------------------------------- lo que hace

func _physics_process(dt: float) -> void:
	if not is_instance_valid(de) or not de.en_pie():
		queue_free()
		return
	_t += dt
	match fase:
		Fase.SIGUE:
			_va = Vector3.ZERO
			if is_instance_valid(a) and a.en_pie():
				var d := GambitoMano.llano(a.global_position - global_position)
				_va = d.normalized() * minf(RAPIDEZ, d.length() * 9.0)
				global_position += _va * dt
			if _t >= sigue:
				_va = Vector3.ZERO
				_a(Fase.SE_FIJA)
				Sonido.toca("hilvan_tensa", global_position)
				de.da_la_orden()
		Fase.SE_FIJA:
			if _t >= SE_FIJA:
				_a(Fase.CAE)
		Fase.CAE:
			if _t >= CAE:
				_da()
		Fase.QUEDA:
			if _t >= QUEDA:
				queue_free()


## Aun puede caer encima de alguien
func en_el_aire() -> bool:
	return fase != Fase.QUEDA


## Ya no se mueve: esta a punto de caer
func fija() -> bool:
	return fase == Fase.SE_FIJA or fase == Fase.CAE


func _da() -> void:
	_a(Fase.QUEDA)
	cuelgan.erase(self)
	var p := global_position
	for e in GambitoMano.rivales(de):
		var d := GambitoMano.llano(e.global_position - p)
		if e.intocable or d.length() > RADIO + e.radio * 0.6 or e.global_position.y > 2.2:
			continue
		dio = true
		Autoria.pon(de, Autoria.ESPADAS, "arria")
		e.recibe(DANO * parte, d.normalized() if d.length() > 0.1 else GambitoMano.llano(p - de.global_position), EMPUJE)
		Autoria.quita()
	Sonido.toca("rompe_madera_grande", p)
	Sonido.toca("golpe_fuerte", p)
	Efectos.humo(get_parent(), p + Vector3.UP * 0.1, POLVO, 14, 0.34, 4.6, 0.6, 0.6)
	Efectos.aro(get_parent(), p + Vector3.UP * 0.03, RADIO + 1.1, POLVO.darkened(0.15), 0.4, 0.22)
	if de.humano != null and de.humano.camara != null:
		de.humano.camara.sacude(0.09, 0.4)
	if not dio and GambitoMano.llano(de.global_position - p).length() < RADIO + de.radio:
		de.le_cae(self)


## Se la llevan sin que caiga
func recoge() -> void:
	if fase != Fase.QUEDA:
		cuelgan.erase(self)
		_a(Fase.QUEDA)
		_t = QUEDA - SUBE
		_mece = Vector3.ZERO


## Adonde ir con una encima: al lado de la capitana cuando ya le queda poco, y lejos de las dos en cuanto se para. INF si no va con el, o si aun hay tiempo (Piloto)
static func lleva(e: Luchador) -> Vector3:
	for b in cuelgan:
		if b.a != e or not is_instance_valid(b.de):
			continue
		var d := GambitoMano.llano(e.global_position - b.de.global_position)
		if b.fase != Fase.SIGUE:
			return b.global_position + (d.normalized() if d.length() > 0.05 else Vector3.BACK) * (RADIO + e.radio + 0.9)
		if b.sigue - b._t < 1.2:
			return b.de.global_position + d.normalized() * 1.0 if d.length() > 1.15 else e.global_position
	return Vector3.INF


# ---------------------------------------------------------------- lo que se ve

func _alto() -> float:
	match fase:
		Fase.SIGUE:
			var u := clampf(_t / BAJA, 0.0, 1.0)
			return lerpf(DESDE, CUELGA, 1.0 - pow(1.0 - u, 3.0)) - 0.9 * clampf((_t - BAJA) / maxf(0.1, sigue - BAJA), 0.0, 1.0)
		Fase.SE_FIJA:      # coge impulso
			return CUELGA - 0.9 + 0.55 * smoothstep(0.0, 1.0, _t / SE_FIJA)
		Fase.CAE:
			return (CUELGA - 0.35) * (1.0 - pow(clampf(_t / CAE, 0.0, 1.0), 2.0))
	return DESDE * pow(clampf((_t - QUEDA + SUBE) / SUBE, 0.0, 1.0), 2.0)


func _process(dt: float) -> void:
	_mece = _mece.lerp(_va * -0.11, 1.0 - exp(-dt * 5.0))
	var p := Vector3.UP * _alto() + _mece
	if fase == Fase.SE_FIJA:
		p += Vector3(sin(_t * 71.0), 0.0, cos(_t * 57.0)) * 0.05
	_carga.position = p
	_carga.rotation = Vector3(_mece.z * 0.35, 0.0, -_mece.x * 0.35)
	var aplasta := sin(clampf(_t / 0.22, 0.0, 1.0) * PI) if fase == Fase.QUEDA else 0.0
	_carga.scale = Vector3(1.0 + 0.10 * aplasta, 1.0 - 0.16 * aplasta, 1.0 + 0.10 * aplasta)
	_marca.visible = fase != Fase.QUEDA
	_raya.set_shader_parameter("fija", 0.0 if fase == Fase.SIGUE else 1.0)
	var crece := smoothstep(0.0, 1.0, clampf(_t / BAJA, 0.0, 1.0)) if fase == Fase.SIGUE else 1.0
	_marca.scale = Vector3(LADO * crece, 0.01, LADO * crece)


static func marca() -> MeshInstance3D:
	if _losa == null:
		_losa = BoxMesh.new()
		_losa.size = Vector3.ONE
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/mira_marine.gdshader")
	q.set_shader_parameter("largo", LADO)
	var m := Armeria._nodo(_losa, q)
	m.position.y = 0.03
	return m


## La carga con su cable, con el suelo a la altura de su base
static func dibujo(piano: bool) -> Node3D:
	if _cajon == null:
		_cajon = Armeria._una(_forja_cajon())
		_piano = Armeria._una(_forja_piano())
		_maroma = Armeria._una(Forjado.new().caja("pavon", Vector3(0.07, CABLE, 0.07), Forjado.en(Vector3(0.0, 2.35 + CABLE * 0.5, 0.0)), 0.01).torno("laton", PackedVector2Array([Vector2(0.0, 2.10), Vector2(0.16, 2.16), Vector2(0.20, 2.28), Vector2(0.10, 2.42), Vector2(0.0, 2.44)]), Transform3D(), 10))
	var n := Node3D.new()
	n.add_child(Armeria._nodo(_piano if piano else _cajon, Armeria.pintura()))
	n.add_child(Armeria._nodo(_maroma, Armeria.pintura()))
	return n


## Cuatro cabos, de las esquinas al gancho
static func _cabos(f: Forjado, x: float, y: float, z: float) -> void:
	for lado in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var de_ := Vector3(x * lado.x, y, z * lado.y)
		var a_ := Vector3(0.0, 2.2, 0.0)
		var d := a_ - de_
		var eje := Quaternion(Vector3.UP, d.normalized())
		f.caja("cuero", Vector3(0.05, d.length(), 0.05), Transform3D(Basis(eje), (de_ + a_) * 0.5), 0.01)


static func _forja_cajon() -> Forjado:
	var f := Forjado.new()
	f.caja("madera", Vector3(1.74, 1.24, 1.54), Forjado.en(Vector3(0.0, 0.66, 0.0)), 0.03)
	for x: float in [-0.88, 0.88]:
		for z: float in [-0.78, 0.78]:
			f.caja("madera_osc", Vector3(0.16, 1.36, 0.16), Forjado.en(Vector3(x, 0.68, z)), 0.02)
	for y: float in [0.10, 1.26]:
		for z: float in [-0.80, 0.80]:
			f.caja("madera_osc", Vector3(1.70, 0.15, 0.10), Forjado.en(Vector3(0.0, y, z)), 0.02)
		for x: float in [-0.90, 0.90]:
			f.caja("madera_osc", Vector3(0.10, 0.15, 1.50), Forjado.en(Vector3(x, y, 0.0)), 0.02)
	for z: float in [-0.80, 0.80]:      # el aspa
		f.caja("madera_osc", Vector3(1.86, 0.14, 0.07), Forjado.en(Vector3(0.0, 0.68, z), Vector3(0.0, 0.0, 32.0)), 0.02)
	for x: float in [-0.90, 0.90]:
		f.caja("madera_osc", Vector3(0.07, 0.14, 1.66), Forjado.en(Vector3(x, 0.68, 0.0), Vector3(36.0, 0.0, 0.0)), 0.02)
	_cabos(f, 0.86, 1.34, 0.76)
	return f


## Un piano de pared, que es lo que siempre cae
static func _forja_piano() -> Forjado:
	var f := Forjado.new()
	f.caja("puno", Vector3(1.90, 1.46, 0.62), Forjado.en(Vector3(0.0, 0.82, -0.22)), 0.03)
	f.caja("madera_osc", Vector3(2.00, 0.10, 0.74), Forjado.en(Vector3(0.0, 1.58, -0.20)), 0.03)
	f.caja("puno", Vector3(1.90, 0.20, 0.52), Forjado.en(Vector3(0.0, 0.80, 0.30)), 0.03)
	f.caja("filo", Vector3(1.66, 0.06, 0.30), Forjado.en(Vector3(0.0, 0.92, 0.36)), 0.01)
	for k in 10:
		if k % 7 in [2, 6]:
			continue
		f.caja("pavon", Vector3(0.08, 0.06, 0.18), Forjado.en(Vector3(-0.74 + k * 0.165, 0.96, 0.30)), 0.01)
	for x: float in [-0.86, 0.86]:
		f.caja("madera_osc", Vector3(0.14, 0.74, 0.14), Forjado.en(Vector3(x, 0.37, 0.46)), 0.03)
		f.torno("laton", PackedVector2Array([Vector2(0.0, 1.10), Vector2(0.06, 1.12), Vector2(0.05, 1.30), Vector2(0.0, 1.36)]), Forjado.en(Vector3(x * 0.72, 0.0, 0.16)), 8)
	f.caja("filo", Vector3(0.62, 0.34, 0.03), Forjado.en(Vector3(0.0, 1.24, 0.13), Vector3(-10.0, 0.0, 0.0)), 0.01)
	_cabos(f, 0.92, 1.60, 0.42)
	return f
