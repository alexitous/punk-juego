class_name AbismoBallena
extends Node3D
## La ballena: una sombra enorme crece bajo el rival, sale del suelo en vertical y lo levanta, se arquea y cae de costado encima de todo.
## Cae siempre de lado respecto a quien mira la pantalla, y aparta la camara lo justo para que quepa entera, en vertical y en horizontal.

const RADIO := 5.0              ## alcance del golpe al caer
const RADIO_SALE := 2.3         ## y del que da al salir
const DANO_SALE := 20.0
const DANO := 46.0
const LEVANTA := 8.4            ## m/s hacia arriba
const APARTA := 6.0             ## y de lado, para que no quede dentro de la ballena
const EMPUJE := 8.5
const DEBAJO := 1.7             ## metros a cada lado de su eje en que, ademas, aplasta
const SIGUE := 0.60             ## segundos en que la sombra persigue al rival...
const NADA := 3.6               ## ...a esta velocidad: andando no se escapa, corriendo si
const SOMBRA := 0.95            ## cuando sale
const SALE := 0.40
const CUELGA := 0.14
const CAE := 0.42
const GOLPEA := SOMBRA + SALE + CUELGA + CAE
const YACE := 0.42
const HUNDE := 0.95
const TOCA := 0.08              ## segundos desde que sale hasta que da
const AVISA := 0.18             ## desde cuanto antes choca con otros ataques
const CHARCO := 4.9
const PUNTOS := 12
const MEDIO := 10               ## de los 22 tramos finos: por donde gira
const ALTA := 7.3               ## metros que hay que ver por encima del suelo...
const ANCHA := 5.6              ## ...y a cada lado cuando cae
const ANCHA_SALE := 3.6         ## mientras sube es mas estrecha: en vertical, la camara se acerca y luego recula con la caida
const MARGEN := 0.030           ## radianes que sobran arriba
const CABECEO := -0.05          ## al salir, la camara mira un poco hacia arriba: impone mas y cabe desde mas cerca
const LEVANTA_OJOS := 0.24      ## segundos antes de salir en que empieza a mirar arriba
const LADEA := 1.5              ## metros que se aparta, para que quien la lanza no la tape
const LADEA_VERTICAL := 1.3     ## con la pantalla en vertical la camara solo aplica la tercera parte
const CERCA := 7.0              ## la de otros, si sale mas lejos que esto de quien juega, no le toca la camara

static var _manda: AbismoBallena  ## la que mueve la camara

var quien: Luchador
var blanco: Luchador
var parada := false
var alcanzados := 0
var caidos := 0

var _t := 0.0
var _hecho := {}
var _cae := Vector3.RIGHT        ## hacia donde cae
var _ojo := Vector3.BACK         ## hacia la camara
var _cuerpo: MeshInstance3D
var _suelo: AbismoSuelo
var _q: ShaderMaterial
var _ficha: Choque.Ataque
var _giro := 0.0
var _camara: CamaraTercera
var _mio := 0.0                 ## cabeceo que ha puesto ella
var _suyo := 0.0                ## y el que tenia


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_giro = randf() * TAU
	_suelo = AbismoSuelo.crea(CHARCO, CHARCO * 2.3)
	add_child(_suelo)
	_cuerpo = _ballena()
	_q = _cuerpo.material_override
	_cuerpo.visible = false
	add_child(_cuerpo)
	_ficha = Choque.nuevo(quien, "ballena", _anula)
	_mira_a_la_camara()
	_pinta()


static func _ballena() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = AbismoMalla.ballena()
	m.material_override = AbismoMalla.piel(AbismoMalla.BALLENA, 0.013)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.custom_aabb = AABB(Vector3(-12.0, -12.0, -12.0), Vector3(24.0, 24.0, 24.0))
	return m


## Cae hacia un lado de la pantalla: de frente o de espaldas no se entenderia que es
func _mira_a_la_camara() -> void:
	var cam := get_viewport().get_camera_3d()
	var hacia := (cam.global_position if cam else quien.global_position) - global_position
	hacia.y = 0.0
	_ojo = hacia.normalized() if hacia.length() > 0.2 else Vector3.BACK
	var derecha := Vector3.UP.cross(_ojo)
	_cae = derecha if randf() < 0.5 else -derecha
	if cam:
		_camara = cam.get_parent() as CamaraTercera


func _una_vez(que: String, cuando: float) -> bool:
	if _t < cuando or _hecho.has(que):
		return false
	_hecho[que] = true
	return true


func _sacude(fuerza: float, dura: float) -> void:
	if quien is Jugador:
		(quien as Jugador).camara.sacude(fuerza, dura)


func centro() -> Vector3:
	return global_position + _cae * 0.6


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien) or _t >= GOLPEA + YACE + HUNDE + 0.15 or (parada and _t >= _hecho["parada"] + 0.8):
		queue_free()
		return
	_encuadra(dt)
	if parada:
		return
	if _t < SIGUE and is_instance_valid(blanco) and blanco.en_pie() and not blanco.oculto:
		var d := blanco.global_position - global_position
		d.y = 0.0
		global_position += d.limit_length(NADA * dt)
	if _una_vez("tiembla", 0.05):
		_sacude(0.022, 0.6)
	if _una_vez("tiembla2", SOMBRA * 0.62):
		_sacude(0.040, 0.5)
		AbismoCorona.gotas(get_parent(), global_position + Vector3.UP * 0.1, 7, 0.16, 3.5, 0.5)
	# al salir
	if _t > SOMBRA + TOCA - AVISA and not _hecho.has("levanta"):
		_ficha.disco(global_position, RADIO_SALE, 3.0)
	if _una_vez("rompe", SOMBRA):
		AbismoCorona.lanza(get_parent(), global_position, 2.5, 3.0, 0.85, 10.0)
		_sacude(0.085, 0.45)
	if _una_vez("levanta", SOMBRA + TOCA) and _ficha.ahora():
		_levanta()
	# al caer
	if _t > GOLPEA - AVISA and not _hecho.has("cae"):
		_ficha.disco(centro(), RADIO, 3.0)
	if _una_vez("cae", GOLPEA) and _ficha.ahora():
		_aplasta()


func _alcanza(e: Luchador, donde: Vector3, radio_: float) -> bool:
	if e.bando == quien.bando or not e.en_pie() or e.intocable or e.global_position.y > 5.5:
		return false
	if Vector2(e.global_position.x - donde.x, e.global_position.z - donde.z).length() > radio_ + e.radio * 0.5:
		return false
	return Barrera.detiene(get_tree(), donde + Vector3.UP * 0.4, e.pecho(), 0.05, quien, 2.0, _ficha) == null


func _levanta() -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if not _alcanza(e, global_position, RADIO_SALE):
			continue
		alcanzados += 1
		# sale por delante de la ballena, donde se le ve, y queda debajo de donde va a caer
		var d := (_ojo * 0.85 + _cae * 0.55).normalized()
		e.recibe(DANO_SALE, d, 0.0)
		e.empuje = d * APARTA * e.aplomo
		e.eleva(LEVANTA)


func _aplasta() -> void:
	_ficha.vivo = false
	var c := centro()
	_sacude(0.17, 0.65)
	var mundo := get_parent()
	AbismoCorona.lanza(mundo, c, 5.6, 3.2, 1.05, 14.0, 0.07)
	Efectos.aro(mundo, Vector3(c.x, 0.0, c.z), RADIO + 1.6, AbismoMalla.PIEL.lightened(0.12), 0.55, 0.22)
	for s: float in [-1.0, 1.0]:
		AbismoCorona.gotas(mundo, c + _cae * 2.2 * s + Vector3.UP * 0.5, 9, 0.26, 7.5, 0.8)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if not _alcanza(e, c, RADIO):
			continue
		caidos += 1
		var d := e.global_position - c
		d.y = 0.0
		e.recibe(DANO, d if d.length() > 0.1 else _ojo, EMPUJE)
		e.aturde(0.7)
		if absf(d.dot(_cae)) < AbismoMalla.LARGO_BALLENA * 0.5 and absf(d.dot(_ojo)) < DEBAJO:
			e.chafa(Vector3(1.35, 0.30, 1.35), 0.30)


## Un ataque mas fuerte la devuelve al fondo
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	parada = true
	_hecho["parada"] = _t
	AbismoCorona.gotas(get_parent(), global_position + Vector3.UP * 0.4, 14, 0.24, 5.5, 0.7)


# ---------------------------------------------------------------- camara

## Metros de camara que hacen falta para que la ballena quepa, segun lo lejos que salga y la forma de la pantalla
func _necesita(c: CamaraTercera) -> float:
	var p := get_viewport().get_visible_rect().size
	var medio := deg_to_rad((CamaraTercera.CAMPO_ALTO if p.x < p.y else CamaraTercera.CAMPO) * 0.5)
	var d := global_position - c.objetivo.global_position
	var frente := Vector3(-sin(c.guinada), 0.0, -cos(c.guinada))
	var lejos := maxf(0.0, d.dot(frente))
	var lado := absf(d.dot(frente.cross(Vector3.UP)))
	var por_alto := (ALTA - CamaraTercera.ALTURA) / tan(medio - CABECEO - MARGEN) - lejos
	var ancha := ANCHA if _t > SOMBRA + SALE * 0.75 else ANCHA_SALE
	var por_ancho := (ancha + lado) / (tan(medio) * p.x / maxf(1.0, p.y)) - lejos
	var falta := maxf(por_alto, por_ancho)
	return (falta - c.distancia * 1.25) / 2.05 if p.x < p.y else falta - c.distancia


## Se encuadra para quien la lanza, para quien la recibe y para quien la tiene encima; nunca si queda a su espalda
func _le_toca(c: CamaraTercera) -> bool:
	if c.objetivo == blanco:
		return true
	var d := global_position - c.objetivo.global_position
	return d.dot(Vector3(-sin(c.guinada), 0.0, -cos(c.guinada))) > 0.5 and (c.objetivo == quien or d.length() < CERCA)


## Una sola manda en la camara: con dos a la vez, cada una tomaria lo que hace la otra por el dedo de quien juega
func _encuadra(dt: float) -> void:
	var c := _camara
	if c == null or not is_instance_valid(c) or c is CamaraBot or not is_instance_valid(c.objetivo) or (is_instance_valid(_manda) and _manda != self):
		return
	var fin := _t > GOLPEA + YACE + HUNDE * 0.72 or parada
	if _manda == null:
		if fin or not _le_toca(c):
			return
		_manda = self
		_mio = c.cabeceo
		_suyo = c.cabeceo
	_suyo = clampf(_suyo + c.cabeceo - _mio, CamaraTercera.CABECEO_MIN, CamaraTercera.CABECEO_MAX)   # lo que haya movido el dedo
	if fin:
		AbismoMira.quita(self, c)
		c.cabeceo = lerpf(c.cabeceo, _suyo, 1.0 - exp(-5.0 * dt))
		_mio = c.cabeceo
		return
	var p := get_viewport().get_visible_rect().size
	var derecha := Vector3(cos(c.guinada), 0.0, -sin(c.guinada))
	AbismoMira.pon(self, c, clampf(_necesita(c), 0.0, 9.0), (LADEA if p.x >= p.y else LADEA_VERTICAL) * (1.0 if _cae.dot(derecha) > 0.0 else -1.0))
	# la sombra se ve desde arriba; al salir se levanta la vista y al caer vuelve a bajar con ella
	var arriba := _t > SOMBRA - LEVANTA_OJOS and _t < SOMBRA + SALE + CUELGA + CAE * 0.45
	c.cabeceo = lerpf(c.cabeceo, minf(CABECEO, _suyo) if arriba else _suyo, 1.0 - exp(-(11.0 if arriba else 5.0) * dt))
	_mio = c.cabeceo


func _exit_tree() -> void:
	if _manda == self:
		_manda = null
		if is_instance_valid(_camara):
			AbismoMira.quita(self, _camara)
			_camara.cabeceo = _suyo


# ---------------------------------------------------------------- dibujo

func _process(_dt: float) -> void:
	_pinta()


func _pinta() -> void:
	var fin := maxf(0.0, _t - GOLPEA - YACE)
	var cierra := smoothstep(0.50, 1.0, fin / HUNDE)
	if parada:
		cierra = clampf((_t - float(_hecho["parada"])) / 0.7, 0.0, 1.0)
	var u := clampf(_t / SOMBRA, 0.0, 1.0)
	_suelo.abre = lerpf(0.22, 1.0, 1.0 - pow(1.0 - u, 2.0)) * (1.0 - cierra)
	_suelo.pon("hondo", lerpf(0.55, 0.92, u))
	_suelo.pon("bicho", lerpf(0.22, 0.98, u * u) * float(_t < SOMBRA + 0.05))
	# nada en la direccion en que va a caer: quien se fija ya sabe hacia donde
	_suelo.pon("rumbo", -PI * 0.5 - atan2(_cae.z, _cae.x) + 0.30 * sin(_giro + 4.0 * u))
	_suelo.pon("onda", clampf((_t - GOLPEA) / 0.6, 0.0, 1.0) if _t > GOLPEA and _t < GOLPEA + 0.6 else 0.0)
	_cuerpo.visible = _t > SOMBRA - 0.02 and not (parada and cierra > 0.5)
	if _cuerpo.visible:
		_dobla()


## La curva del espinazo. Gira por su mitad, como todo lo que cae
func _dobla() -> void:
	var s := _t - SOMBRA
	var y: float
	var x: float
	var a: float
	var arco: float
	var ladeo := 0.62
	var aletea := 0.10
	if s < SALE:
		var u := clampf(s / SALE, 0.0, 1.0)
		var v := 1.0 - (1.0 - u) * (1.0 - u)
		y = lerpf(-5.4, 2.55, v)
		x = -0.55
		a = lerpf(-0.20, 0.06, v)
		arco = lerpf(-0.10, 0.10, v)
		aletea = lerpf(0.9, -0.5, v)
	elif s < SALE + CUELGA + CAE:
		var u := (s - SALE) / (CUELGA + CAE)
		var v := pow(u, 2.3)
		y = 2.55 + 0.45 * sin(minf(u * 2.2, PI)) - 1.85 * v
		x = lerpf(-0.55, 1.05, v)
		a = lerpf(0.06, PI * 0.5, v)
		arco = 0.10 + 0.42 * sin(u * PI) * (1.0 - 0.3 * u) - 0.10 * u
		ladeo = lerpf(0.62, 1.02, smoothstep(0.2, 1.0, u))
		aletea = lerpf(-0.5, 0.7, u)
	else:
		var q := s - SALE - CUELGA - CAE
		var h := clampf((q - YACE) / HUNDE, 0.0, 1.0)
		y = 0.70 + 0.34 * exp(-q * 7.0) * sin(q * 17.0) - 5.2 * h * h
		x = 1.05
		a = PI * 0.5 - 0.10 * h
		arco = -0.16 * exp(-q * 6.0) * cos(q * 15.0) + 0.34 * h
		ladeo = 1.02
		aletea = 0.7 * exp(-q * 5.0) * cos(q * 13.0)
	if parada:
		y -= 7.0 * pow(clampf((_t - float(_hecho["parada"])) / 0.5, 0.0, 1.0), 2.0)
	var fino := PackedVector3Array()
	var p := Vector3.ZERO
	fino.append(p)
	var paso := AbismoMalla.LARGO_BALLENA / 22.0
	for k in 22:
		var an := a + arco * (MEDIO - k - 0.5) / 11.0
		p -= (_cae * sin(an) + Vector3.UP * cos(an)) * paso
		fino.append(p)
	var lleva := _cae * x + Vector3.UP * y - fino[MEDIO]
	var puntos := PackedVector3Array()
	var lados := PackedVector3Array()
	for k in PUNTOS:
		var i := k * 2
		var an := a + arco * (MEDIO - i) / 11.0
		var t := -(_cae * sin(an) + Vector3.UP * cos(an))
		var lomo := (_cae * cos(an) - Vector3.UP * sin(an)) * cos(ladeo) - _ojo * sin(ladeo)
		puntos.append(fino[i] + lleva)
		lados.append(t.cross(lomo))
	_q.set_shader_parameter("puntos", puntos)
	_q.set_shader_parameter("lados", lados)
	_q.set_shader_parameter("clarea", _dentro(puntos))
	_q.set_shader_parameter("aleteo", aletea)
	_q.set_shader_parameter("brilla", exp(-maxf(0.0, _t - GOLPEA) * 3.0) if _t > GOLPEA else 0.25)


## 1 si la camara ha quedado dentro de la ballena: por dentro es todo tinta y taparia la pantalla
func _dentro(puntos: PackedVector3Array) -> float:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return 0.0
	var ojo := cam.global_position - global_position
	var cerca := INF
	for i in PUNTOS - 1:
		cerca = minf(cerca, ojo.distance_to(Geometry3D.get_closest_point_to_segment(ojo, puntos[i], puntos[i + 1])))
	return 1.0 - smoothstep(1.35, 2.3, cerca)


static func muestra(padre: Node3D) -> void:
	var m := _ballena()
	var p := PackedVector3Array()
	var l := PackedVector3Array()
	for k in PUNTOS:
		p.append(Vector3(0.0, 0.5 - k / 11.0, 0.0))
		l.append(Vector3.BACK)
	m.material_override.set_shader_parameter("puntos", p)
	m.material_override.set_shader_parameter("lados", l)
	padre.add_child(m)
	padre.add_child(AbismoSuelo.crea(1.0, 2.0, 1.0))
	AbismoCorona.muestra(padre)
