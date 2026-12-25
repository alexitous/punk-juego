class_name Malaquita
extends Barrera
## Una columna de mineral de la pista del capitan de la mina. Corta el paso y tapa los ataques de cualquiera, y es lo que lo para a el cuando embiste (TecnicaTopetazo): se la
## lleva por delante, y al rato vuelve a brotar. Encendida, es que esta en su camino.

const ESTORBA := 0.55          ## radio del obstaculo
const ALTO := 2.3              ## mas alta taparia la camara
const TARDA := 6.5             ## segundos desde que la rompen hasta que asoma otra vez...
const CRECE := 1.3             ## ...y los que tarda en salir del todo
const ASOMA := 0.35            ## parte de su altura a la que ya estorba
const VERDE := Color(0.24, 0.72, 0.48)
const TINTES := {
	"claro": Color(0.60, 0.93, 0.72), "medio": Color(0.17, 0.66, 0.46), "oscuro": Color(0.05, 0.36, 0.30), "canto": Color(0.90, 1.0, 0.94),
	"magenta_claro": Color(1.0, 0.78, 0.54), "magenta_medio": Color(0.88, 0.48, 0.24), "magenta_oscuro": Color(0.52, 0.22, 0.12),
	"vivo_claro": Color(1.0, 1.0, 0.84), "vivo_medio": Color(0.80, 1.0, 0.50), "vivo_oscuro": Color(0.36, 0.84, 0.36),
}

static var _malla: ArrayMesh

var talla := 1.0               ## 0..1, lo que ha salido del suelo
var llama := false             ## esta en el camino de la embestida
var rotas := 0                 ## veces que la han roto (pruebas)
var ojo: Jugador               ## quien juega: si lo tapa, se clarea

var _espera := 0.0
var _luz := 0.0
var _toque := 0.0
var _clarea := 0.0
var _q: ShaderMaterial
var _cristal: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cristal = dibujo()
	_q = _cristal.material_override
	add_child(_cristal)


static func dibujo() -> MeshInstance3D:
	if _malla == null:
		_malla = GeodaCristal.new() \
			.cristal(GeodaCristal.en(Vector3.ZERO), 0.45, ALTO, 0.24, 6, 301, GeodaCristal.AMATISTA, 0.92, false, 0.3) \
			.cristal(GeodaCristal.en(Vector3(0.30, 0.0, 0.14), Vector3(0.26, 1.0, 0.12), 0.4), 0.25, 1.50, 0.30, 5, 302, GeodaCristal.AMATISTA, 0.86, false, 0.3) \
			.cristal(GeodaCristal.en(Vector3(-0.32, 0.0, 0.08), Vector3(-0.32, 1.0, 0.08), 0.9), 0.22, 1.08, 0.32, 5, 303, GeodaCristal.MAGENTA, 0.86, false, 0.3) \
			.cristal(GeodaCristal.en(Vector3(0.02, 0.0, -0.33), Vector3(0.04, 1.0, -0.30), 0.2), 0.24, 1.26, 0.30, 5, 304, GeodaCristal.AMATISTA, 0.86, false, 0.3) \
			.cristal(GeodaCristal.en(Vector3(-0.08, 0.0, 0.36), Vector3(-0.10, 1.0, 0.42), 0.6), 0.17, 0.74, 0.36, 5, 305, GeodaCristal.MAGENTA, 0.86, false, 0.3) \
			.bloque(GeodaCristal.en(Vector3(0.44, -0.06, -0.26), Vector3(0.2, 1.0, -0.1), 0.3), Vector3(0.52, 0.26, 0.44), 306) \
			.bloque(GeodaCristal.en(Vector3(-0.42, -0.06, -0.30), Vector3(-0.2, 1.0, -0.1), 1.1), Vector3(0.46, 0.22, 0.50), 307) \
			.bloque(GeodaCristal.en(Vector3(0.24, -0.06, 0.46), Vector3(0.1, 1.0, 0.2), 2.0), Vector3(0.50, 0.20, 0.40), 308) \
			.malla()
	var q := GeodaCristal.pintura(0.0050)
	q.shader = load("res://sombreadores/geoda_cristal_claro.gdshader")
	q.set_shader_parameter("linea", 0.017)
	q.set_shader_parameter("vetas", 1.0)
	tine(q)
	var m := MeshInstance3D.new()
	m.mesh = _malla
	m.material_override = q
	m.extra_cull_margin = 0.6
	return m


## Del verde de la malaquita y el naranja del cobre, en vez de amatista
static func tine(q: ShaderMaterial) -> void:
	for cual: String in TINTES:
		q.set_shader_parameter(cual, TINTES[cual])


func entera() -> void:
	talla = 1.0
	_espera = 0.0
	llama = false


func bloquea() -> bool:
	return talla >= ASOMA and visible


func _ancho() -> float:
	return ESTORBA * lerpf(0.3, 1.0, clampf((talla - ASOMA) / 0.4, 0.0, 1.0))


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	return _fuera_del_pilar(pos, radio_, _ancho(), ALTO)


func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	return _corta_el_pilar(a, b, radio_, _ancho(), ALTO * talla)


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	_toque = 1.0
	Efectos.chispas(_mundo(), punto, ((punto - global_position) * Vector3(1.0, 0.0, 1.0)).normalized(), TINTES["claro"], 7)


func _mundo() -> Node3D:
	return get_parent().get_parent()


## Se la lleva por delante, hacia ese lado
func rompe(hacia: Vector3) -> void:
	rotas += 1
	var lista := []
	for i in 22:
		var h := (i + 0.5) / 22.0
		var a := i * 2.4
		var d := Vector3(cos(a), 0.0, sin(a))
		var k := randf_range(0.7, 1.2) * (1.0 - 0.3 * h)
		lista.append([global_position + Vector3.UP * (0.2 + h * (ALTO - 0.4)) + d * 0.30, d * randf_range(1.5, 3.4) + hacia * randf_range(2.0, 6.0) + Vector3.UP * randf_range(0.6, 3.0), 0.17 * k, 0.56 * k, GeodaCristal.MAGENTA if i % 4 == 0 else GeodaCristal.AMATISTA])
	tine(GeodaTrozos.lanza(_mundo(), lista, 1.5).material_override)
	Efectos.humo(_mundo(), global_position + Vector3.UP * 0.3, Color(0.62, 0.74, 0.66), 12, 0.34, 3.6, 0.7, 0.8)
	talla = 0.0
	llama = false
	_espera = TARDA


func _physics_process(dt: float) -> void:
	if not visible:
		return
	if _espera > 0.0:
		_espera -= dt
		if _espera <= 0.0:
			Sonido.toca("geoda_crece", global_position)
			Efectos.aro(_mundo(), global_position + Vector3.UP * 0.03, 1.5, VERDE, CRECE, 0.16)
	elif talla < 1.0:
		talla = minf(1.0, talla + dt / CRECE)
	if bloquea():
		aparta()


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_cristal.visible = talla > 0.02
	var k := 1.0 - pow(1.0 - talla, 3.0) + 0.12 * sin(talla * PI) if talla < 1.0 else 1.0      # se pasa un poco y vuelve
	_cristal.scale = Vector3(lerpf(0.55, 1.0, k), maxf(0.02, k), lerpf(0.55, 1.0, k))
	_luz = move_toward(_luz, 1.0 if llama else 0.0, dt * 7.0)
	_toque = maxf(0.0, _toque - dt * 5.0)
	_q.set_shader_parameter("encendido", 0.1 * _luz * (0.78 + 0.22 * sin(Time.get_ticks_msec() * 0.018)))
	_q.set_shader_parameter("destello", _toque * 0.45)
	_clarea = move_toward(_clarea, 0.8 if _lo_tapa() else 0.0, dt * 5.0)
	_q.set_shader_parameter("clarea", _clarea)


## Esta entre la camara y quien juega
func _lo_tapa() -> bool:
	if not is_instance_valid(ojo) or ojo.camara == null or ojo.camara.lente == null:
		return false
	var plano := Vector3(1.0, 0.0, 1.0)
	var c := global_position * plano
	return Geometry3D.get_closest_point_to_segment(c, ojo.camara.lente.global_position * plano, ojo.global_position * plano).distance_to(c) < ESTORBA + 0.1
