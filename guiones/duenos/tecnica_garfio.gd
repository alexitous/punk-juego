class_name TecnicaGarfio
extends Tecnica
## El garfio de la capitana: sale por el carril que ha marcado mientras lo cantaba y, a quien engancha, se lo trae. Si no engancha a nadie se clava en el suelo, y mientras lo arranca
## esta abierta.

const METROS := 10.5
const RAPIDEZ := 34.0          ## m/s
const SALTA := 0.20            ## segundos desde que empieza hasta que sale
const ANCHO := 0.85
const DANO := 9.0
const TRAE := 1.7              ## metros a los que lo deja
const CLAVADO := 1.0           ## segundos que tarda en arrancarlo
const ACABA := 0.35
const RECARGA := 4.4
const ALTO := 0.95

static var _punta: ArrayMesh
static var _cabo: ArrayMesh

var clavado := false           ## no ha enganchado a nadie: lo esta arrancando

var _de: Capitana
var _t := 0.0
var _ido := 0.0
var _hacia := Vector3.BACK
var _vuelve := false
var _acaba_en := INF
var _garfio: Node3D
var _maroma: MeshInstance3D


func _init() -> void:
	super("garfio", "Engancha")
	rama = Autoria.ESPADAS
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	_de = quien as Capitana
	activa = true
	clavado = false
	_t = 0.0
	_ido = 0.0
	_vuelve = false
	_acaba_en = INF
	_hacia = _de.carril.hacia if _de.carril.hacia != Vector3.ZERO else _de.global_basis.z
	_de.apunta = atan2(_hacia.x, _hacia.z)
	_de.gesto("carga")
	Sonido.toca("forja_cadena", _de.pecho())


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		deja()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t < SALTA:
		return
	if _garfio == null:
		_saca()
	if clavado or _acaba_en < INF:
		if _t >= _acaba_en:
			_fin()
		elif not clavado:
			_ido = maxf(0.4, _ido - RAPIDEZ * 0.7 * dt)
	else:
		var antes := _ido
		_ido = minf(METROS, _ido + RAPIDEZ * dt)
		_barre(antes)
	_coloca()


func _barre(antes: float) -> void:
	var a := _de.global_position + Vector3.UP * ALTO + _hacia * antes
	var b := _de.global_position + Vector3.UP * ALTO + _hacia * _ido
	var topa := Barrera.detiene(_de.get_tree(), a, b, 0.1, _de, 1.0)
	for e in GambitoMano.rivales(_de):
		if e.intocable or absf(e.global_position.y - _de.global_position.y) > 1.6 or topa != null:
			continue
		if GambitoMano.lejos(e, a, b) < ANCHO * 0.5 + e.radio:
			_engancha(e)
			return
	if topa != null or _ido >= METROS or Escenario.actual != null and Escenario.actual.tapa(a, b, 0.1):
		_se_clava()


## Lo justo para que acabe delante de ella
func _engancha(e: Luchador) -> void:
	var d := GambitoMano.llano(_de.global_position - e.global_position)
	var trecho := maxf(0.0, d.length() - TRAE)
	Autoria.pon(_de, rama, id)
	e.recibe(DANO, d, 0.0)
	Autoria.quita()
	if is_instance_valid(e) and e.en_pie():
		e.empuje = d.normalized() * sqrt(2.0 * Luchador.FRENA_EMPUJE * trecho) * e.aplomo
		e.aturde(0.35)
	Sonido.toca("forja_vuelta", e.pecho())
	Efectos.chispas(_de.get_parent(), e.pecho(), Vector3.UP, Capitana.AMBAR, 10)
	_de.enganches += 1
	_vuelve = true
	_acaba_en = _t + ACABA


func _se_clava() -> void:
	clavado = true
	_acaba_en = _t + CLAVADO
	Sonido.toca("golpe_piedra", _de.global_position + _hacia * _ido)
	Efectos.humo(_de.get_parent(), _de.global_position + _hacia * _ido + Vector3.UP * 0.1, Bulto.POLVO, 7, 0.2, 2.0, 0.4, 0.4)


func _saca() -> void:
	_garfio = dibujo()
	_maroma = _garfio.get_child(1)
	_garfio.top_level = true
	_de.add_child(_garfio)


func _coloca() -> void:
	if _garfio == null:
		return
	var y := ALTO if not clavado else 0.18
	var p := _de.global_position + _hacia * _ido + Vector3.UP * y
	var mano := _de.global_position + _hacia * 0.35 + Vector3.UP * 1.05
	var d := mano - p
	_garfio.global_transform = Transform3D(Basis.looking_at(-d.normalized() if d.length() > 0.05 else _hacia, Vector3.UP), p)
	_maroma.scale = Vector3(1.0, 1.0, maxf(0.05, d.length()))


## El garfio, con la punta hacia -Z, y detras un metro de maroma
static func dibujo() -> Node3D:
	if _punta == null:
		var f := Forjado.new()
		f.caja("acero", Vector3(0.09, 0.09, 0.34), Forjado.en(Vector3(0.0, 0.0, 0.0)), 0.02)
		f.torno("laton", PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.09, -0.05), Vector2(0.09, 0.05), Vector2(0.0, 0.06)]), Forjado.en(Vector3(0.0, 0.0, 0.20)), 10)
		for k in 3:
			var giro := Basis(Vector3.BACK, TAU * k / 3.0)
			f.caja("pulido", Vector3(0.06, 0.07, 0.30), Transform3D(giro * Basis(Vector3.RIGHT, deg_to_rad(-52.0)), giro * Vector3(0.0, 0.11, -0.22)), 0.02)
			f.caja("filo", Vector3(0.05, 0.05, 0.20), Transform3D(giro * Basis(Vector3.RIGHT, deg_to_rad(38.0)), giro * Vector3(0.0, 0.26, -0.22)), 0.02)
		_punta = Armeria._una(f)
		_cabo = Armeria._una(Forjado.new().caja("pavon", Vector3(0.05, 0.05, 1.0), Forjado.en(Vector3(0.0, 0.0, 0.5)), 0.01))
	var n := Node3D.new()
	n.add_child(Armeria._nodo(_punta, Armeria.pintura()))
	n.add_child(Armeria._nodo(_cabo, Armeria.pintura()))
	return n


func _fin() -> void:
	_recoge()
	activa = false
	recarga = RECARGA


func _recoge() -> void:
	clavado = false
	if is_instance_valid(_garfio):
		_garfio.queue_free()
	_garfio = null
	_maroma = null
	if is_instance_valid(_de):
		_de.apunta = NAN
		_de.carril.quita()


func deja() -> void:
	if activa:
		recarga = RECARGA
	_recoge()
	activa = false


func paso() -> float:
	return 0.0


func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0)


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["embestida"], p, r, col)
