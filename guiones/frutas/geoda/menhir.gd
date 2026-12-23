class_name GeodaMenhir
extends Barrera
## Cristal gigante que cae del cielo, se clava y se queda de obstaculo. A su duenno le corta el paso, pero no los ataques.
## Al cabo de un rato se agrieta y se rompe; tambien puede estallar antes.

enum Fase { CAE, CLAVADO, ROTO }

const TARDA := 0.45            ## segundos desde que se suelta hasta que se clava
const DESDE := 17.0            ## metros de altura a la que aparece
const ALTO := 3.6              ## lo que asoma del suelo
const HONDO := 0.75
const RADIO := 2.6             ## alcance del golpe al caer
const DANO := 38.0
const DANO_BORDE := 18.0
const EMPUJE := 8.0
const ESTORBA := 0.9           ## radio del obstaculo
const DURA := 6.0
const AGRIETA := 1.1           ## segundos finales en que se raja
const ASOMA := 0.18            ## segundos antes de clavarse en que ya choca con otros ataques
const ESTALLA := 16.0
const RADIO_ESTALLA := 3.5

var fase := Fase.CAE
var _t := 0.0
var _y := DESDE
var _cristal: MeshInstance3D
var _sombra: MeshInstance3D
var _q: ShaderMaterial
var _qs: ShaderMaterial
var _puas: GeodaPuas
var _raja: GeodaRaja
var _luz := 0.0
var _heridas := 0.0            ## rajas que le han hecho los ataques parados
var _clarea := 0.0
var _ficha: Choque.Ataque      ## mientras cae. Clavado ya no es un ataque: es una barrera
static var _malla: ArrayMesh
static var _disco: PlaneMesh


static func lanza(quien: Jugador, donde: Vector3) -> GeodaMenhir:
	var g := GeodaMenhir.new()
	g.duenno = quien
	g.position = Vector3(donde.x, 0.0, donde.z)
	g._monta()
	g._ficha = Choque.nuevo(quien, "menhir", g._anula)
	quien.get_parent().add_child(g)
	return g


func _monta() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _malla == null:
		_malla = GeodaCristal.new() \
			.cristal(GeodaCristal.en(Vector3(0.0, -HONDO, 0.0)), 0.66, ALTO + HONDO, 0.27, 6, 201, GeodaCristal.AMATISTA, 1.06, true) \
			.cristal(GeodaCristal.en(Vector3(0.34, -0.2, 0.16), Vector3(0.20, 1.0, 0.10), 0.4), 0.33, 2.15, 0.30, 5, 202, GeodaCristal.MAGENTA) \
			.cristal(GeodaCristal.en(Vector3(-0.38, -0.2, 0.08), Vector3(-0.24, 1.0, 0.06), 0.9), 0.29, 1.65, 0.32, 5, 203, GeodaCristal.AMATISTA) \
			.cristal(GeodaCristal.en(Vector3(-0.02, -0.2, -0.42), Vector3(0.0, 1.0, -0.26), 0.2), 0.30, 1.85, 0.30, 5, 204, GeodaCristal.AMATISTA) \
			.malla()
	_q = GeodaCristal.pintura(0.0055)
	_q.shader = load("res://sombreadores/geoda_cristal_claro.gdshader")
	_q.set_shader_parameter("linea", 0.020)
	_q.set_shader_parameter("vetas", 1.0)
	_cristal = MeshInstance3D.new()
	_cristal.mesh = _malla
	_cristal.material_override = _q
	_cristal.extra_cull_margin = 2.0
	_cristal.position.y = DESDE
	_cristal.rotation = Vector3(randf_range(-0.09, 0.09), randf() * TAU, randf_range(-0.09, 0.09))
	add_child(_cristal)
	if _disco == null:
		_disco = PlaneMesh.new()
		_disco.size = Vector2(2.0, 2.0)
	_qs = ShaderMaterial.new()
	_qs.shader = load("res://sombreadores/geoda_sombra.gdshader")
	_sombra = MeshInstance3D.new()
	_sombra.mesh = _disco
	_sombra.material_override = _qs
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra.scale = Vector3(RADIO, 1.0, RADIO)
	_sombra.position.y = 0.022
	add_child(_sombra)


func en_pie() -> bool:
	return fase == Fase.CLAVADO


func bloquea() -> bool:
	return fase == Fase.CLAVADO


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	var d := Vector2(pos.x - global_position.x, pos.z - global_position.z)
	var tope := ESTORBA + radio_
	if pos.y > ALTO * 0.8 or d.length_squared() >= tope * tope:
		return pos
	d = d.normalized() if d.length() > 0.01 else Vector2(0.0, 1.0)
	return Vector3(global_position.x + d.x * tope, pos.y, global_position.z + d.y * tope)


## Cilindro de radio ESTORBA y alto ALTO
func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	var r := ESTORBA + radio_
	var o := Vector2(a.x - global_position.x, a.z - global_position.z)
	var d := Vector2(b.x - a.x, b.z - a.z)
	var t := 0.0
	if o.length_squared() > r * r:
		var aa := d.length_squared()
		var bb := o.dot(d)
		var det := bb * bb - aa * (o.length_squared() - r * r)
		if aa < 1e-9 or det < 0.0:
			return {}
		t = (-bb - sqrt(det)) / aa
		if t < 0.0 or t > 1.0:
			return {}
	var p := a.lerp(b, t)
	if p.y > ALTO + radio_ or p.y < -0.1:
		return {}
	var n := Vector3(p.x - global_position.x, 0.0, p.z - global_position.z)
	n = n.normalized() if n.length() > 0.01 else Vector3.BACK
	return {"punto": Vector3(global_position.x, p.y, global_position.z) + n * ESTORBA * 0.75, "normal": n}


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	var n := ((punto - global_position) * Vector3(1.0, 0.0, 1.0)).normalized()
	_luz = 1.0
	_heridas = minf(0.40, _heridas + 0.06 * fuerza)
	Efectos.chispas(get_parent(), punto, n, GeodaCristal.COLOR_CLARA, 9)
	if duenno and duenno.marcador:
		duenno.marcador.texto(punto + n * 0.2 + Vector3.UP * 0.2, "BLOQUEADO", GeodaCristal.COLOR_AMATISTA)


func _physics_process(dt: float) -> void:
	_t += dt
	match fase:
		Fase.CAE:
			var antes := _y
			var u := clampf(_t / TARDA, 0.0, 1.0)
			_y = DESDE * (1.0 - u * u)
			# una barrera en el camino lo rompe en el aire
			var q := Barrera.detiene(get_tree(), global_position + Vector3.UP * (antes + 0.3), global_position + Vector3.UP * maxf(0.0, _y - 0.4), 0.35, duenno, 1.0, _ficha)
			if q != null:
				_anula(global_position, null)
				return
			if _t > TARDA - ASOMA:
				_ficha.disco(global_position, RADIO, 2.6)
			if u >= 1.0 and _ficha.ahora():
				_ficha.vivo = false
				_clava()
		Fase.CLAVADO:
			aparta()
			_corta_el_paso(dt)
			if _t > TARDA + DURA:
				_rompe(1.4, true)


## Una barrera o un ataque mas fuerte lo rompe en el aire
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_y = maxf(_y, 1.5)
	_rompe(3.0, false)


## aparta() se salta al duenno: a el tambien le estorba
func _corta_el_paso(dt: float) -> void:
	var p := expulsa(duenno.global_position, duenno.radio)
	if p.is_equal_approx(duenno.global_position):
		return
	# al andar no pasa ni un centimetro; si le ha caido encima, sale deprisa pero sin dar un salto
	var falta := p.distance_to(duenno.global_position)
	duenno.global_position = p if falta < 0.22 else duenno.global_position.move_toward(p, 9.0 * dt)


func _clava() -> void:
	fase = Fase.CLAVADO
	_y = 0.0
	var mundo: Node3D = get_parent()
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == duenno.bando or not e.en_pie():
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		var lejos := maxf(0.0, d.length() - 0.35)
		if d.length() > RADIO + e.radio * 0.5 or Barrera.detiene(get_tree(), global_position + Vector3.UP * 1.0, e.pecho(), 0.0, duenno) != null:
			continue
		e.recibe(lerpf(DANO, DANO_BORDE, clampf(lejos / (RADIO - 0.35), 0.0, 1.0)), d if d.length() > 0.05 else Vector3.BACK, EMPUJE)
	# el suelo se abre y saltan cristales alrededor
	var lista := []
	for i in 11:
		var a := TAU * (i + randf_range(-0.25, 0.25)) / 11.0
		var fuera := Vector3(cos(a), 0.0, sin(a))
		var alto := randf_range(0.45, 1.05)
		var roca := i % 3 == 1
		lista.append([GeodaPuas.pua(global_position + fuera * randf_range(0.80, 1.05), fuera, randf_range(24.0, 42.0), alto * (0.30 if roca else 0.17), alto * (0.6 if roca else 1.0), a), 0.0, DURA - 0.1, GeodaCristal.ROCA if roca else (GeodaCristal.MAGENTA if i % 4 == 0 else GeodaCristal.AMATISTA)])
	_puas = GeodaPuas.crea(mundo, lista)
	_raja = GeodaRaja.crater(mundo, global_position, RADIO, DURA + 0.1, 0.95)
	Efectos.aro(mundo, global_position, RADIO + 0.7, GeodaCristal.COLOR_AMATISTA, 0.42, 0.22)
	Efectos.humo(mundo, global_position + Vector3.UP * 0.15, Color(0.70, 0.64, 0.72), 11, 0.34, 5.2, 0.75, 0.6)
	var cerca := duenno.global_position.distance_to(global_position)
	(duenno as Jugador).camara.sacude(clampf(0.17 - cerca * 0.008, 0.05, 0.15), 0.5)


## Vuelve a pulsarse el boton: revienta hacia fuera
func estalla() -> void:
	if fase != Fase.CLAVADO:
		return
	var ficha := Choque.nuevo(duenno, "menhir", Callable(), Choque.GOLPE)
	ficha.disco(global_position, RADIO_ESTALLA, 2.6)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == duenno.bando or not e.en_pie():
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		if d.length() > RADIO_ESTALLA or Barrera.detiene(get_tree(), global_position + Vector3.UP * 1.0, e.pecho(), 0.0, duenno) != null:
			continue
		if not ficha.ahora():
			break
		e.recibe(ESTALLA, d if d.length() > 0.05 else Vector3.BACK, 6.0)
	Efectos.aro(get_parent(), global_position, RADIO_ESTALLA, GeodaCristal.COLOR_MAGENTA, 0.42, 0.26)
	(duenno as Jugador).camara.sacude(0.12, 0.45)
	_rompe(8.0, true)


## Se deshace en pedazos a lo largo de toda su altura. fuerza: lo que se abren
func _rompe(fuerza: float, clavado: bool) -> void:
	fase = Fase.ROTO
	set_physics_process(false)
	var base := Vector3(global_position.x, _y, global_position.z)
	var lista := []
	for i in 24:
		var h := (i + 0.5) / 24.0
		var a := i * 2.4
		var d := Vector3(cos(a), 0.0, sin(a))
		var k := randf_range(0.75, 1.25) * (1.0 - 0.35 * h)
		lista.append([base + Vector3.UP * (0.25 + h * (ALTO - 0.5)) + d * 0.34, d * fuerza * randf_range(0.6, 1.1) + Vector3.UP * fuerza * randf_range(0.0, 0.45), 0.21 * k, 0.72 * k, GeodaCristal.MAGENTA if i % 4 == 0 else GeodaCristal.AMATISTA])
	GeodaTrozos.lanza(get_parent(), lista, 1.5)
	if clavado:
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.2, Color(0.70, 0.64, 0.72), 8, 0.28, 3.0, 0.6, 0.6)
	if is_instance_valid(_puas):
		_puas.hunde_ya()
	if is_instance_valid(_raja):
		_raja.cierrate()
	queue_free()


func _process(dt: float) -> void:
	_luz = maxf(0.0, _luz - dt * 5.0)
	_q.set_shader_parameter("destello", _luz * 0.6)
	if fase == Fase.CAE:
		var u := clampf(_t / TARDA, 0.0, 1.0)
		# al caer se estira
		_cristal.position.y = DESDE * (1.0 - u * u)
		_cristal.scale = Vector3(0.86, 1.22, 0.86)
		_qs.set_shader_parameter("t", u)
		return
	_sombra.visible = false
	var pasa := _t - TARDA
	# se aplasta un poco al clavarse y vuelve
	var bota := exp(-pasa * 13.0) * cos(pasa * 34.0) * 0.16
	_cristal.scale = Vector3(1.0 + bota * 0.7, 1.0 - bota, 1.0 + bota * 0.7)
	_cristal.position = Vector3.ZERO
	var fin := clampf((pasa - (DURA - AGRIETA)) / AGRIETA, 0.0, 1.0)
	_q.set_shader_parameter("grietas", maxf(_heridas, fin))
	if fin > 0.0:
		_cristal.position = Vector3(sin(_t * 71.0), 0.0, cos(_t * 57.0)) * 0.022 * fin
	_clarea = move_toward(_clarea, 0.8 if _tapa_al_duenno() else 0.0, dt * 5.0)
	_q.set_shader_parameter("clarea", _clarea)


## Esta entre la camara y el personaje?
func _tapa_al_duenno() -> bool:
	var plano := Vector3(1.0, 0.0, 1.0)
	var c := global_position * plano
	var ojo := (duenno as Jugador).camara.lente.global_position * plano
	return Geometry3D.get_closest_point_to_segment(c, ojo, duenno.global_position * plano).distance_to(c) < ESTORBA + 0.1
