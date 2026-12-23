class_name Sendero
extends Node3D
## Lo que se ve de la habilidad: una baldosa bajo cada pisada, la marca de donde va a caer y el golpe del picado.
## Subir, correr, caer y hacer dano lo decide TecnicaSendero.

const RADIO := 3.0             ## alcance del golpe
const TOBILLO := 0.142         ## altura de estos huesos cuando la suela esta apoyada
const PUNTA := 0.058
const APOYA := 0.035           ## la suela a menos de esto del nivel de carrera: esta pisando
const LEVANTA := 0.07          ## y a mas de esto: ha dejado de pisar
const DENTRO := 0.10           ## el centro del pie, al menos a esta distancia del borde de la baldosa
const NIVELA := 1.5            ## m/s a los que la baldosa pisada se pone a la altura del pie
const RADIO_DESCANSO := 0.66   ## baldosa grande para quedarse de pie
const DESCENTRADO := 0.28      ## si un golpe lo mueve mas que esto, necesita otra
const RADIO_ARIETE := 0.62     ## la que lleva bajo los pies al caer
const PARPADEO := Vector2(8.0, 21.0)   ## radianes por segundo del aviso, al empezar y al acabar
const CELDA := 0.26            ## radio de las celdas que saltan con la onda
const CELDA_ENTRE := 0.48      ## metros de una a otra
const CELDA_HUECO := 0.62      ## sin celdas a menos de esto, donde esta el
const MUERE := 1.05            ## segundos que duran los restos del golpe
const TIEMBLA := 0.30          ## segundos de sacudida de la camara
const SACUDIDA := 0.10         ## metros
const TROZOS: Array[Color] = [Color(0.04, 0.24, 0.24), Color(0.05, 0.50, 0.46), Color(0.66, 0.86, 0.20)]   ## chispas del golpe
const CABECEA := 0.20          ## mientras esta arriba la camara mira un poco mas hacia abajo, para ver la marca
const BAJA_LENTE := 0.85       ## y baja estos metros: el personaje queda en la mitad de arriba
const BAJA_LENTE_ALTO := 1.75  ## con la pantalla en vertical, para que los botones no tapen la marca
const SOMBRA_LEJOS := 16.0     ## metros hasta los que el sol dibuja sombras mientras esta arriba: la suya cae lejos de la camara

static var _celdas: ArrayMesh

var jugador: Jugador
var baldosas := Baldosas.new()
var pisa := false              ## los pies crean baldosas
var quieto := false            ## nadie toca el joystick: se queda de pie donde este
var parada := Vector3.ZERO     ## donde se va a parar
var destino := Vector3.ZERO    ## donde caeria si soltara ahora
var fuerza := 1.0
var aviso := -1.0              ## 0..1: se acaba el tiempo; -1: aun no
var pisadas := 0

var _esq: Skeleton3D
var _huesos: Array[PackedInt32Array] = []
var _apoyo: Array[bool] = [false, false]
var _pisada: Array[Baldosas.Baldosa] = [null, null]   ## la que tiene debajo cada pie
var _descanso: Baldosas.Baldosa
var _ariete: Baldosas.Baldosa
var _marca := MeshInstance3D.new()
var _onda := MeshInstance3D.new()
var _corona := MeshInstance3D.new()
var _ver := 0.0
var _cae := 0.0
var _late := 0.0
var _golpe := -1.0             ## segundos desde el golpe
var _fin := false
var _cabeceo := 0.0            ## lo que se ha anadido al cabeceo de la camara
var _lente := 0.0              ## 0..1: encuadre desplazado hacia abajo
var _temblor := Vector2.ZERO
var _sol: DirectionalLight3D
var _sombra := 0.0             ## alcance normal de las sombras


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(baldosas)
	_suelo(_marca, "res://sombreadores/picado_marca.gdshader", 8.0, 0.014, -2)
	_suelo(_onda, "res://sombreadores/picado_onda.gdshader", 9.0, 0.020, -1)
	if _celdas == null:
		_celdas = _crea_celdas()
	_corona.mesh = _celdas
	_corona.material_override = _pintura("res://sombreadores/picado_corona.gdshader", 0)
	_corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corona.extra_cull_margin = 1.0
	add_child(_corona)
	for m: MeshInstance3D in [_marca, _onda, _corona]:
		m.visible = false
	if jugador:
		_esq = jugador.find_children("*", "Skeleton3D", true, false)[0]
		for l in ["l", "r"]:
			_huesos.append(PackedInt32Array([_esq.find_bone("foot_" + l), _esq.find_bone("ball_" + l)]))
		for n in get_parent().find_children("*", "DirectionalLight3D", true, false):
			_sol = n
			_sombra = _sol.get_meta("alcance", _sol.directional_shadow_max_distance)
			_sol.set_meta("alcance", _sombra)


func _suelo(m: MeshInstance3D, sombreador: String, lado: float, altura: float, orden: int) -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * lado
	m.mesh = plano
	m.position.y = altura
	m.material_override = _pintura(sombreador, orden)
	m.material_override.set_shader_parameter("lado", lado)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _pintura(sombreador: String, orden: int) -> ShaderMaterial:
	var p := ShaderMaterial.new()
	p.shader = load(sombreador)
	p.render_priority = orden
	p.set_shader_parameter("radio", RADIO)
	p.set_shader_parameter("celda", CELDA)
	return p


## Una copia quieta de cada cosa, para compilar los sombreadores durante la carga
func ensena() -> void:
	set_process(false)
	baldosas.pon(Vector3.ZERO, Basis.IDENTITY)
	baldosas.avanza(0.2)
	for m: MeshInstance3D in [_marca, _onda, _corona]:
		m.visible = true
		m.material_override.set_shader_parameter("edad", 0.12)


func _process(dt: float) -> void:
	var t := jugador.get_global_transform_interpolated()
	if pisa:
		_mira_descanso(t)
		_mira_pies(t, dt)
	if aviso >= 0.0:
		_late += dt * lerpf(PARPADEO.x, PARPADEO.y, aviso)
		baldosas.aviso = 0.5 - 0.5 * cos(_late)
	if _ariete:
		_lleva_ariete(t, dt)
	baldosas.avanza(dt)
	_pinta_marca(t, dt)
	if _golpe >= 0.0:
		_pinta_golpe(dt)
	_mira_camara(dt)
	if _fin and baldosas.vivas.is_empty() and _ver <= 0.0 and (_golpe < 0.0 or _golpe > MUERE) and _cabeceo == 0.0 and _lente == 0.0:
		queue_free()


func _exit_tree() -> void:
	if is_instance_valid(jugador) and jugador.is_inside_tree() and is_instance_valid(jugador.camara):
		_lente = 0.0
		_temblor = Vector2.ZERO
		_mueve_lente()


# ---- pisadas -------------------------------------------------------------------------------------------------------

## Algun pie apoyado ahora mismo
func apoyado() -> bool:
	return _apoyo[0] or _apoyo[1]


## Centro de la suela de un pie (0 izquierdo, 1 derecho), tal como se esta viendo
func pie(i: int) -> Vector3:
	var g := _esq.get_global_transform_interpolated()
	var a := g * _esq.get_bone_global_pose(_huesos[i][0]).origin
	var b := g * _esq.get_bone_global_pose(_huesos[i][1]).origin
	return Vector3((a.x + b.x) * 0.5, minf(a.y - TOBILLO, b.y - PUNTA), (a.z + b.z) * 0.5)


func _mira_pies(t: Transform3D, dt: float) -> void:
	for i in 2:
		var p := pie(i)
		var alto := p.y - t.origin.y
		p.y = t.origin.y
		if _apoyo[i]:
			_apoyo[i] = alto < LEVANTA
		elif alto < APOYA:
			_apoyo[i] = true
			pisadas += 1
			_pisada[i] = baldosas.bajo(p, DENTRO)
			if _pisada[i] == null:
				_pisada[i] = baldosas.pon(p, t.basis)
			baldosas.pisa(_pisada[i])
		if _apoyo[i]:
			_sostiene(i, p, dt)


## La baldosa no se rompe con el pie encima, y en un giro va con el pie, que resbala, para que no pise fuera
func _sostiene(i: int, p: Vector3, dt: float) -> void:
	if _descanso and _descanso.cubre(p, DENTRO):
		_pisada[i] = _descanso
	var b := _pisada[i]
	b.espera = maxf(b.espera, 0.10)
	var d := Vector3(p.x - b.punto.x, 0.0, p.z - b.punto.z)
	b.punto += d - d.limit_length(b.radio * 0.866 - DENTRO)
	b.punto.y = move_toward(b.punto.y, p.y, NIVELA * dt)


func _mira_descanso(t: Transform3D) -> void:
	var p := Vector3(parada.x, t.origin.y, parada.z)
	if _descanso and (not quieto or _descanso.punto.distance_to(p) > DESCENTRADO):
		_descanso.fija = false
		_descanso = null
	if _descanso or not quieto:
		return
	for b in baldosas.vivas:
		if b.entera() and b.radio >= RADIO_DESCANSO and b.punto.distance_to(p) < DESCENTRADO:
			_descanso = b
	if _descanso == null:
		_descanso = baldosas.pon(p, t.basis, RADIO_DESCANSO)
		# las que quedarian montadas sobre ella se rompen ya
		for b in baldosas.vivas:
			if b != _descanso and b.punto.distance_to(p) < b.radio + RADIO_DESCANSO * 0.8:
				b.espera = minf(b.espera, 0.12)
	baldosas.pisa(_descanso)
	_descanso.fija = true


# ---- picado --------------------------------------------------------------------------------------------------------

## Suelta el sendero y se lleva bajo los pies la baldosa que pisaba
func pica() -> void:
	pisa = false
	_apoyo = [false, false]
	_pisada = [null, null]
	_descanso = null
	aviso = -1.0
	baldosas.aviso = 0.0
	var t := jugador.get_global_transform_interpolated()
	_ariete = baldosas.bajo(t.origin)
	if _ariete == null:
		_ariete = baldosas.pon(t.origin, t.basis)
	baldosas.rompe_todas()
	_ariete.fija = true
	_lleva_ariete(t, 0.0)


func _lleva_ariete(t: Transform3D, dt: float) -> void:
	_ariete.radio = move_toward(_ariete.radio, RADIO_ARIETE, dt * 1.5)
	_ariete.base = t.basis * Basis(Vector3.RIGHT, jugador.vuelco * 0.8)
	_ariete.punto = t.origin + _ariete.base * Vector3(0.0, 0.0, 0.03)
	_ariete.pisada = 1.0


func golpea(punto: Vector3) -> void:
	_golpe = 0.0
	if _ariete:
		_ariete.punto = punto + Vector3.UP * 0.10
		_ariete.base = jugador.global_basis
		_ariete.fija = false
		_ariete.espera = 0.0
		_ariete.estalla = true
		_ariete = null
	for m: MeshInstance3D in [_onda, _corona]:
		m.position.x = punto.x
		m.position.z = punto.z
		m.position.y = punto.y + (0.020 if m == _onda else 0.0)
		m.rotation.y = jugador.rumbo
		m.material_override.set_shader_parameter("fuerza", fuerza)
		m.visible = true
	_pinta_golpe(0.0)
	for i in TROZOS.size():
		var lado := Vector3.BACK.rotated(Vector3.UP, jugador.rumbo + TAU * (i + 0.5) / TROZOS.size())
		salpica(punto + lado * 0.45 + Vector3.UP * 0.25, (Vector3.UP * 1.3 + lado).normalized(), TROZOS[i], roundi(12.0 * (0.4 + 0.6 * fuerza)))


## Chispas en un punto. Cuelgan de un nodo ya colocado: empiezan a salir al entrar en la escena, antes de que Efectos les de su sitio
func salpica(punto: Vector3, normal: Vector3, color: Color, cuantas: int) -> void:
	var sitio := Node3D.new()
	add_child(sitio)
	sitio.global_position = punto
	Efectos.chispas(sitio, punto, normal, color, cuantas)


## Ya no hay nada que seguir: se borra cuando se apague lo que quede
func acaba() -> void:
	_fin = true
	pisa = false


func _pinta_golpe(dt: float) -> void:
	_golpe += dt
	for m: MeshInstance3D in [_onda, _corona]:
		m.material_override.set_shader_parameter("edad", _golpe)
		m.visible = _golpe < MUERE
	var k := maxf(0.0, 1.0 - _golpe / TIEMBLA)
	_temblor = Vector2(sin(_golpe * 97.0), cos(_golpe * 71.0)) * SACUDIDA * k * k * fuerza


func _pinta_marca(t: Transform3D, dt: float) -> void:
	var cayendo := _ariete != null
	_ver = move_toward(_ver, 0.0 if _fin or _golpe >= 0.0 else 1.0, dt * (9.0 if _golpe >= 0.0 else 5.0))
	_cae = move_toward(_cae, 1.0 if cayendo else 0.0, dt * 4.5)
	_marca.visible = _ver > 0.0
	_marca.position = Vector3(destino.x, destino.y + 0.014, destino.z)
	if not cayendo and _golpe < 0.0:
		_marca.rotation.y = t.basis.get_euler().y
	_marca.material_override.set_shader_parameter("ver", _ver)
	_marca.material_override.set_shader_parameter("cae", _cae)
	_marca.material_override.set_shader_parameter("aviso", baldosas.aviso)


# ---- camara --------------------------------------------------------------------------------------------------------

func _mueve_lente() -> void:
	jugador.camara.lente.h_offset = _temblor.x
	jugador.camara.lente.v_offset = _temblor.y - (BAJA_LENTE_ALTO if en_vertical(jugador) else BAJA_LENTE) * _lente
	if is_instance_valid(_sol):
		_sol.directional_shadow_max_distance = lerpf(_sombra, SOMBRA_LEJOS, _lente)


static func en_vertical(n: Node) -> bool:
	var pantalla := n.get_viewport().get_visible_rect().size
	return pantalla.x < pantalla.y


func _hacia(valor: float, meta: float, dt: float) -> float:
	return meta if absf(meta - valor) < 0.004 else lerpf(valor, meta, 1.0 - exp(-5.5 * dt))


## Anade cabeceo poco a poco y luego lo devuelve, sin pisar lo que haga el dedo
func _mira_camara(dt: float) -> void:
	_lente = _hacia(_lente, 1.0 if pisa else 0.0, dt)
	_mueve_lente()
	var cam := jugador.camara
	var paso := _hacia(_cabeceo, CABECEA if pisa else 0.0, dt) - _cabeceo
	var antes := cam.cabeceo
	cam.cabeceo = clampf(antes + paso, CamaraTercera.CABECEO_MIN, CamaraTercera.CABECEO_MAX)
	# si topa con el limite, luego solo devuelve lo que de verdad anadio
	_cabeceo += cam.cabeceo - antes if pisa else paso


# ---- mallas --------------------------------------------------------------------------------------------------------

## Celdas del suelo que saltan con la onda: prismas de altura 1 en un panal alrededor del golpe
static func _crea_celdas() -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 23
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var n := ceili(RADIO / CELDA_ENTRE) + 1
	for q in range(-n, n + 1):
		for r in range(-n, n + 1):
			var c := Vector3(CELDA_ENTRE * (q + r * 0.5), 0.0, CELDA_ENTRE * 0.866 * r)
			var d := c.length()
			if d < CELDA_HUECO or d > RADIO:
				continue
			var contorno := Baldosas.puntas(CELDA)
			for i in 6:
				contorno[i] += c
			Baldosas.losa(st, contorno, 0.0, 1.0, [0, 1, 2, 3, 4, 5], Color(c.x, c.z, d, azar.randf()))
	return st.commit()
