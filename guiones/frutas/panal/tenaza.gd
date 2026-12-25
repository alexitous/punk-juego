class_name Tenaza
extends Node3D
## Dos barreras cuadradas que nacen a los lados de un enemigo, se cierran sobre el y lo aplastan. Tambien pillan a quien este en medio.

const LADO := 2.6
const SEPARA := 2.7            ## metros de cada losa al enemigo al nacer
const TOMA := 0.25             ## metros que se echan atras antes de cerrarse
const AVISA := 0.18            ## segundos hasta que empiezan a cerrarse
const CIERRA := 0.42           ## lo que tardan en juntarse, cada vez mas deprisa
const APRIETA := 0.30          ## lo que siguen apretando
const HUECO := 0.15            ## metros de cada losa al centro cuando se juntan
const ABRE := 0.62             ## radianes que nacen vueltas hacia la camara, para que se vean de frente y no de canto
const DANO := 34.0
const ATURDE := 0.9
const FOGONAZO := 0.20

static var _cuadro: QuadMesh

var quien: Luchador
var presa: Luchador
var eje := Vector3.RIGHT       ## de una losa a la otra: el ancho de la pantalla, para que se vea bien

var _losas: Array[Losa] = []
var _presos: Array[Luchador] = []
var _t := 0.0
var _dado := false
var _suelto := false
var _estrella: MeshInstance3D
var _ficha: Choque.Ataque      ## las dos losas y lo que hay entre ellas, hasta que aplastan


func _ready() -> void:
	if _cuadro == null:
		_cuadro = QuadMesh.new()
		_cuadro.size = Vector2.ONE * 2.0
	var luz := ShaderMaterial.new()
	luz.shader = load("res://sombreadores/prensa_destello.gdshader")
	luz.render_priority = 2
	_estrella = MeshInstance3D.new()
	_estrella.mesh = _cuadro
	_estrella.material_override = luz
	_estrella.extra_cull_margin = 2.0
	_estrella.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_estrella.position.y = 1.15
	_estrella.visible = presa == null   # la muestra lo ensenna todo
	add_child(_estrella)
	if presa:
		# el ancho de la pantalla de quien mira, tambien cuando la lanza un bot
		var x := get_viewport().get_camera_3d().global_basis.x
		eje = Vector3(x.x, 0.0, x.z).normalized()
		_ficha = Choque.nuevo(quien, "tenaza", _anula)
		var entra := not _en_un_domo()   # si no, las losas se rompen contra el
		for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
			var e := n as Luchador
			if not entra:
				break
			if not e.intocable and (e == presa or (e.bando != quien.bando and e.en_pie() and not e.preso and _entre(e.global_position))):
				_presos.append(e)
				e.preso = true
	for s: float in [-1.0, 1.0]:
		var l := Losa.new()
		l.duenno = quien
		l.lado = LADO
		l.canto = Vidrio.MIEL
		l.nace = 0.12
		l.salvo = _presos
		l.choque = _ficha
		l.sitio = _puesto(s, SEPARA, ABRE)
		_losas.append(l)
		add_child(l)


## La presa esta cubierta por los dos lados con una barrera de las que paran todo
func _en_un_domo() -> bool:
	var c := presa.pecho()
	for s: float in [-1.0, 1.0]:
		if Barrera.detiene(get_tree(), c + eje * SEPARA * s, c, 0.0, quien, 1.4, _ficha) == null:
			return false
	return true


## Un ataque mas fuerte la rompe: suelta a todos sin haberlos tocado
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	for e in _presos:
		if is_instance_valid(e):
			e.preso = false
	_abre()


func _fondo() -> Vector3:
	return eje.cross(Vector3.UP)   # hacia la camara


func _entre(p: Vector3) -> bool:
	var d := p - global_position
	return absf(d.dot(eje)) < SEPARA - 0.2 and absf(d.dot(_fondo())) < LADO * 0.5 and absf(d.y) < LADO


## Losa de ese lado (-1 o 1) a esa distancia del centro, de cara a el y vuelta esos radianes hacia la camara
func _puesto(s: float, lejos: float, vuelta: float) -> Transform3D:
	var z := -eje * s * cos(vuelta) + _fondo() * sin(vuelta)
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), global_position + eje * s * lejos)


func _exit_tree() -> void:
	_suelta()


func _suelta() -> void:
	for e in _presos:
		if is_instance_valid(e) and e.preso:
			e.preso = false
			e.aturde(ATURDE)
	_presos.clear()


## Ya ha aplastado y soltado, o se ha quedado sin presa
func abierta() -> bool:
	return _suelto


func _physics_process(dt: float) -> void:
	_t += dt
	var u := clampf((_t - AVISA) / CIERRA, 0.0, 1.0)
	var lejos := lerpf(SEPARA + TOMA * smoothstep(0.0, AVISA, _t), HUECO, pow(u, 2.4))
	if not _suelto:
		for i in 2:
			_losas[i].sitio = _puesto(-1.0 if i == 0 else 1.0, lejos, ABRE * (1.0 - smoothstep(0.0, 0.85, u)))
		if not _dado and not _presos.is_empty():
			_ficha.tramo(global_position - eje * lejos, global_position + eje * lejos, LADO * 0.5)
			_ficha.alto = global_position.y + LADO
	# el Doble de la tinta puede deshacerse aqui dentro. Con erase() no sale: la lista no admite uno que ya no existe
	_presos.assign(_presos.filter(func(e: Variant) -> bool: return is_instance_valid(e)))
	for e in _presos.duplicate():
		if not e.en_pie() and not _dado:   # ha caido antes de tiempo
			e.preso = false
			_presos.erase(e)
		else:
			_estrecha(e, lejos, u)
	if not _suelto:
		if not _dado and _presos.is_empty():
			_abre()
		elif not _dado and u >= 1.0:
			if _ficha.ahora():
				_ficha.vivo = false
				_aplasta()
		elif _t > AVISA + CIERRA + APRIETA:
			_abre()
	if _t > AVISA + CIERRA + APRIETA + Losa.MUERE + 0.1:
		queue_free()


## Entre las dos losas cabe cada vez menos; al final queda de cara a la camara y chafado
func _estrecha(e: Luchador, lejos: float, u: float) -> void:
	var x := (e.global_position - global_position).dot(eje)
	var cabe := maxf(0.0, lejos - Losa.GROSOR * 0.5 - e.radio)
	e.global_position += eje * (clampf(x, -cabe, cabe) - x)
	if u > 0.55:
		e.rotation.y = atan2(_fondo().x, _fondo().z)
	if u > 0.0:
		var k := clampf((lejos - Losa.GROSOR * 0.5) / e.radio, 0.2, 1.0)
		e.chafa(Vector3(k, 1.0 + (1.0 - k) * 0.10, 1.0 + (1.0 - k) * 0.25), 0.35)


func _aplasta() -> void:
	_dado = true
	(quien as Jugador).camara.sacude(0.08, 0.35)
	Efectos.aro(get_parent(), global_position, 2.6, Vidrio.MIEL, 0.45)
	for e in _presos:
		e.recibe(DANO, Vector3.ZERO, 0.0)
	for l in _losas:
		l._onda(Vector3(0.0, 1.15, 0.0), 1.4)
	for z: float in [-1.0, 1.0]:
		Efectos.chispas(get_parent(), global_position + _fondo() * z * 0.4 + Vector3.UP * 1.2, _fondo() * z, Vidrio.MIEL.darkened(0.12), 16)


func _abre() -> void:
	_suelto = true
	for l in _losas:
		l.arrastre = Vector3(0.0, 0.0, -1.8)   # los trozos salen hacia fuera, no por encima del enemigo
		l.deshace()
	_suelta()
	_t = maxf(_t, AVISA + CIERRA + APRIETA)


func _process(_dt: float) -> void:
	var pasa := _t - AVISA - CIERRA
	_estrella.visible = _dado and pasa < FOGONAZO
	(_estrella.material_override as ShaderMaterial).set_shader_parameter("edad", clampf(pasa / FOGONAZO, 0.0, 1.0))
