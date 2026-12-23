class_name TecnicaTorbellino
extends Tecnica
## Los dos antebrazos se vuelven hojas y gira como una peonza mientras se mantiene pulsado: hiere a los que tiene alrededor, parte lo que le lanzan y se mueve.

const DURA := 3.5              ## segundos como mucho
const MINIMO := 0.4            ## con un toque suelto da al menos una vuelta
const ARRANQUE := 0.25
const BROTAN := 0.13           ## segundos hasta que las hojas estan fuera y los brazos en cruz
const VUELTAS := Vector2(2.6, 3.3)   ## vueltas por segundo: al acabar el arranque y al final
const FRENA := Vector2(0.30, 0.45)   ## segundos que tarda en pararse, segun lo que le falte para quedar mirando al frente
const FALTA := 1.1             ## radianes que gira como poco mientras frena
const BAJA := 0.14             ## segundos antes de pararse en que empieza a bajar los brazos
const PASO := 0.9
const ALCANCE := 2.1           ## metros, de centro a centro
const DANO := 7.0
const CADA := 0.35             ## segundos entre dos cortes al mismo enemigo
const EMPUJE := 1.2
const ESPERA := Vector2(2.0, 6.0)    ## recarga: con un toque y despues de los 3,5 s
const CALOR := Vector2(0.15, 0.85)   ## el metal, al empezar y al final
const ALEJA := 0.8             ## metros que se retira la camara
const BAMBOLEO := 0.07         ## inclinacion de peonza, en radianes

## hueso -> giro de la hoja para que el filo vaya delante y un poco levantado: con los brazos en cruz, uno corta hacia +Z y el otro hacia -Z
const BRAZOS := {"lowerarm_r": -1.45, "lowerarm_l": 2.10}

var _armas: Array[Cuchillas] = []
var _remolino: Remolino
var _t := 0.0
var _rapidez := 0.0            ## radianes por segundo
var _soltado := false
var _frena := -1.0             ## segundos frenando; negativo, todavia gira
var _tarda := 0.3
var _desde := 0.0
var _resto := 0.0
var _toca := {}                ## enemigo -> segundo en que le toca el siguiente corte
var _ficha: Choque.Ataque


func _init() -> void:
	super("torbellino", "Torbellino")


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_rapidez = 0.0
	_soltado = false
	_frena = -1.0
	_toca.clear()
	_armas.clear()
	for h: String in BRAZOS:
		_armas.append(Cuchillas.saca(j, h, BRAZOS[h]))
	j._encarar = NAN   # si viene de un tajo, que el joystick mande desde el primer paso
	j.en_aire(true, "cruz")
	j.camara.aleja = ALEJA
	_remolino = Remolino.new()
	_remolino.quien = j
	j.get_parent().add_child(_remolino)
	_ficha = Choque.nuevo(j, "torbellino", _anula.bind(j))
	_ficha.vence = Cuchillas.parte.bind(j)


## Otro ataque lo para en seco
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	if activa and _frena < 0.0:
		_empieza_a_frenar(j)
		Choque.recula(j, punto)


func suelta(_quien: Luchador) -> void:
	_soltado = true


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	Cuchillas.aguanta(j, dt)
	var u := clampf((_t - ARRANQUE) / (DURA - ARRANQUE), 0.0, 1.0)
	for a in _armas:
		a.renueva(lerpf(CALOR.x, CALOR.y, u))
	if _frena < 0.0:
		_rapidez = TAU * (VUELTAS.x * smoothstep(0.0, 1.0, _t / ARRANQUE) if _t < ARRANQUE else lerpf(VUELTAS.x, VUELTAS.y, u))
		j.vuelta += _rapidez * dt
		j.vuelco = BAMBOLEO * minf(1.0, _t / ARRANQUE)
		if _t >= BROTAN:
			_ficha.disco(j.global_position, ALCANCE)
			_hiere(j)
		if _t >= DURA or (_soltado and _t >= MINIMO):
			_empieza_a_frenar(j)
	else:
		_frena += dt
		var s := clampf(_frena / _tarda, 0.0, 1.0)
		# empieza a la velocidad que llevaba y se para justo mirando al frente
		var curva := _rapidez * _tarda / _resto
		j.vuelta = _desde + _resto * (1.0 - pow(1.0 - s, curva))
		j.vuelco = BAMBOLEO * (1.0 - s)
		if _tarda - _frena <= BAJA:
			j.en_aire(false)
		if s >= 1.0:
			_acaba(j)
			return
	if not Choque.activo:
		Cuchillas.parte_proyectiles(j, ALCANCE + 0.3)
	if is_instance_valid(_remolino):   # con el tiempo parado se deshace antes que el
		_remolino.fuerza = smoothstep(BROTAN, BROTAN + 0.18, _t)   # hasta que los brazos no estan en cruz no hay estela
		_remolino.calor = u


func _hiere(j: Jugador) -> void:
	for e in Cuchillas.al_alcance(j, ALCANCE):
		if _t < float(_toca.get(e, 0.0)):
			continue
		_toca[e] = _t + CADA
		var d := e.global_position - j.global_position
		d = Vector3(d.x, 0.0, d.z).normalized()
		var tajo := Vector3.UP.cross(d)   # por donde le pasa la hoja
		if Cuchillas.corta(j, e, DANO, d * 0.8 + tajo * 0.6, EMPUJE, tajo, 0.8, _ficha):
			j.camara.sacude(0.010, 0.12)


func _empieza_a_frenar(j: Jugador) -> void:
	_frena = 0.0
	_desde = j.vuelta
	_resto = ceilf((_desde + FALTA) / TAU) * TAU - _desde
	_tarda = clampf(_resto * 1.15 / _rapidez, FRENA.x, FRENA.y)
	_remolino.deshace(_tarda)


func _acaba(j: Jugador) -> void:
	activa = false
	j.vuelta = 0.0   # iba por un numero entero de vueltas: no se nota
	j.vuelco = 0.0
	j.en_aire(false)
	j.camara.aleja = 0.0
	for a in _armas:
		a.guarda()
	_armas.clear()
	_remolino = null
	recarga = lerpf(ESPERA.x, ESPERA.y, clampf((_t - _tarda) / DURA, 0.0, 1.0))
	espera = recarga


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	var r := Remolino.new()
	padre.add_child(r)
	r.set_process(false)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# visto desde arriba: la cabeza, las dos hojas y el giro
	l.draw_circle(c, r * 0.24, col)
	for s: float in [-1.0, 1.0]:
		l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.18, -0.14) * r * s, c + Vector2(0.62, -0.26) * r * s, c + Vector2(1.14, 0.08) * r * s, c + Vector2(0.62, 0.16) * r * s, c + Vector2(0.18, 0.12) * r * s]), col)
		var g := 0.0 if s > 0.0 else PI
		var fuera := PackedVector2Array()
		var dentro := PackedVector2Array()
		for i in 11:
			var u := i / 10.0
			var a := g + lerpf(2.45, 0.55, u)   # afilada por detras y gorda hacia la hoja que la deja
			fuera.append(c + Vector2.from_angle(a) * r * (0.88 + 0.12 * u))
			dentro.insert(0, c + Vector2.from_angle(a) * r * (0.87 - 0.14 * u))
		l.draw_colored_polygon(fuera + dentro, col)
	return true


## Lo que levanta al girar: la estela de las dos hojas, el aire que sube por las piernas y el polvo del suelo. Gira con el modelo
class Remolino:
	extends Node3D

	const ALTO := 1.41           ## altura de los brazos en cruz
	const RADIO := Vector2(0.50, 1.86)
	const APAGA := 0.8           ## segundos hasta que se borra: lo que tarda en posarse el polvo

	static var _malla: ArrayMesh
	static var _nube: ArrayMesh
	static var _pintura_polvo: ShaderMaterial
	static var _crece: Curve

	var quien: Jugador
	var fuerza := 0.0
	var calor := 0.0

	var _aire := MeshInstance3D.new()
	var _polvo := CPUParticles3D.new()
	var _pintura := ShaderMaterial.new()
	var _fin := -1.0
	var _tarda := 0.3

	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_pintura.shader = load("res://sombreadores/torbellino.gdshader")
		_pintura.render_priority = 1
		_aire.mesh = malla()
		_aire.material_override = _pintura
		_aire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_aire)
		_prepara_polvo()
		add_child(_polvo)
		if quien:
			_coloca()
			_pintura.set_shader_parameter("fuerza", 0.0)
			_polvo.position = global_transform.affine_inverse() * quien.global_position

	func _prepara_polvo() -> void:
		if _nube == null:
			# una nube de dibujo: tres bolas en una sola malla, y el contorno solo se ve por fuera
			var bola := SphereMesh.new()
			bola.radius = 0.5
			bola.height = 1.0
			bola.radial_segments = 8
			bola.rings = 4
			_nube = Forjado.new().suma("polvo", bola, Forjado.en(Vector3(0.0, 0.08, 0.0))).suma("polvo", bola, Forjado.en(Vector3(0.46, -0.10, 0.10), Vector3(0.0, 40.0, 0.0), Vector3.ONE * 0.70)) \
				.suma("polvo", bola, Forjado.en(Vector3(-0.44, -0.12, -0.08), Vector3(0.0, 70.0, 0.0), Vector3.ONE * 0.62)).malla()
			_pintura_polvo = Aspecto.liso(Color(0.86, 0.80, 0.70), 0.045)
			(_pintura_polvo.next_pass as ShaderMaterial).set_shader_parameter("tinta", Color(0.34, 0.26, 0.21))
			_crece = Curve.new()
			_crece.add_point(Vector2(0.0, 0.25))
			_crece.add_point(Vector2(0.35, 1.0))
			_crece.add_point(Vector2(1.0, 0.0))
		_polvo.mesh = _nube
		_polvo.material_override = _pintura_polvo
		_polvo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_polvo.amount = 18
		_polvo.lifetime = 0.55
		_polvo.local_coords = false
		_polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_polvo.emission_ring_axis = Vector3.UP
		_polvo.emission_ring_radius = 1.35
		_polvo.emission_ring_inner_radius = 0.75
		_polvo.emission_ring_height = 0.04
		_polvo.direction = Vector3.UP
		_polvo.spread = 60.0
		_polvo.initial_velocity_min = 0.4
		_polvo.initial_velocity_max = 1.3
		_polvo.gravity = Vector3(0.0, 0.4, 0.0)
		_polvo.radial_accel_min = 2.0
		_polvo.radial_accel_max = 5.0
		_polvo.tangential_accel_min = 3.0
		_polvo.tangential_accel_max = 7.0
		_polvo.angle_min = -30.0
		_polvo.angle_max = 30.0
		_polvo.scale_amount_min = 0.09
		_polvo.scale_amount_max = 0.24
		_polvo.scale_amount_curve = _crece

	func deshace(tarda: float) -> void:
		_fin = 0.0
		_tarda = tarda
		_polvo.emitting = false

	## En el sitio y con el giro con que se esta viendo el modelo en este fotograma
	func _coloca() -> void:
		var m := quien._modelo.get_global_transform_interpolated()
		_aire.global_transform = Transform3D(m.basis.orthonormalized(), m.origin)

	func _process(dt: float) -> void:
		_coloca()
		_polvo.global_position = _aire.global_position + Vector3.UP * 0.05
		if _fin >= 0.0:
			_fin += dt
			_aire.visible = _fin < _tarda
			_pintura.set_shader_parameter("apaga", clampf(_fin / _tarda, 0.0, 1.0))
			if _fin > APAGA:
				queue_free()
		_pintura.set_shader_parameter("fuerza", fuerza)
		_pintura.set_shader_parameter("calor", calor)

	## Una sola malla. UV: a lo largo del trazo (0 en la hoja) y de dentro afuera; UV2: metros recorridos y que pieza es
	static func malla() -> ArrayMesh:
		if _malla != null:
			return _malla
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# detras de cada hoja, media vuelta de estela que va cayendo: asi se ve tambien de lado
		for brazo: float in [-PI * 0.5, PI * 0.5]:
			var fuera := PackedVector3Array()
			var dentro := PackedVector3Array()
			for i in 41:
				var u := i / 40.0
				var d := Vector3(sin(brazo - PI * u), 0.0, cos(brazo - PI * u))
				fuera.append(d * RADIO.y + Vector3.UP * (ALTO + 0.07 - 0.20 * u))
				dentro.append(d * RADIO.x + Vector3.UP * (ALTO - 0.16 - 0.34 * u))
			_cinta(st, dentro, fuera, PI * RADIO.y, 0.0)
		# el aire que enrosca hacia abajo, como el cono de una peonza
		for k in 5:
			var arriba := PackedVector3Array()
			var abajo := PackedVector3Array()
			for i in 25:
				var u := i / 24.0
				var g := TAU * k / 5.0 + 0.35 * (k % 2) - 2.5 * u
				var d := Vector3(sin(g), 0.0, cos(g)) * lerpf(1.42 - 0.12 * (k % 2), 0.62, pow(u, 0.85))
				var y := lerpf(1.08 - 0.14 * (k % 3), 0.10, u)
				var ancho := 0.012 + 0.075 * sin(PI * u)
				arriba.append(d + Vector3.UP * (y + ancho))
				abajo.append(d + Vector3.UP * (y - ancho))
			_cinta(st, abajo, arriba, 2.6, 1.0)
		# en el suelo, hasta donde alcanza
		var lejos := PackedVector3Array()
		var cerca := PackedVector3Array()
		for i in 61:
			var g := -TAU * i / 60.0
			lejos.append(Vector3(sin(g) * 1.95, 0.022, cos(g) * 1.95))
			cerca.append(Vector3(sin(g) * 1.45, 0.022, cos(g) * 1.45))
		_cinta(st, cerca, lejos, TAU * 1.9, 2.0)
		_malla = st.commit()
		return _malla

	static func _cinta(st: SurfaceTool, dentro: PackedVector3Array, fuera: PackedVector3Array, metros: float, pieza: float) -> void:
		var n := dentro.size() - 1
		for i in n:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var k := i + q.x
				st.set_uv(Vector2(float(k) / n, q.y))
				st.set_uv2(Vector2(metros * k / n, pieza))
				st.set_normal(Vector3.UP)
				st.add_vertex(fuera[k] if q.y == 1 else dentro[k])
