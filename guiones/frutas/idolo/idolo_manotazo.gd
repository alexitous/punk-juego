class_name IdoloManotazo
extends Node3D
## Lo que se ve de un manotazo: la mano se arma a un lado, toma impulso, barre por delante y se deshace al otro. El tercero son los dos
## punos, que suben abiertos, se cierran y caen. Va con el personaje; la tecnica pregunta por donde anda (angulo) para saber a quien da.

const SALE := 0.15             ## segundos en que se arma y toma impulso
const BARRE := 0.22            ## lo que tarda en cruzar por delante
const SIGUE := 0.16            ## y en pararse al otro lado
const CAE := 0.46              ## segundo en que los dos punos llegan al suelo: el del gesto "mazazo"
const SUBE := 0.33             ## hasta entonces suben
const APRIETA := 0.24          ## lo que se quedan clavados
const DESHACE := 0.42
const LEJOS := 2.7             ## metros del personaje al centro de la palma
const DELANTE := 2.9           ## donde caen los punos
const CLAVA := 0.055           ## segundos que se frena la mano al dar en alguien: pesa
const COLA := 0.13             ## segundos que llevan de retraso los trazos que deja

var quien: Jugador
var paso := 0                  ## 0 derecha, 1 izquierda, 2 las dos
var parada := -1.0             ## segundo en que algo la ha parado en seco
var _t := 0.0
var _manos: Array[IdoloMano] = []
var _centro := Vector3.ZERO
var _giro := 0.0
var _clavada := 0.0
var _atraso := 0.0             ## lo que ha perdido al clavarse: lo recupera despues
var _estela: MeshInstance3D
var _q: ShaderMaterial
static var _trazos: ArrayMesh


static func crea(quien_: Jugador, paso_: int) -> IdoloManotazo:
	var g := IdoloManotazo.new()
	g.quien = quien_
	g.paso = paso_
	g._monta()
	g._centro = _pies(quien_)
	g._giro = quien_.rumbo
	quien_.get_parent().add_child(g)
	g._coloca()
	return g


func _monta() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for derecha: bool in ([true] if paso == 0 else ([false] if paso == 1 else [true, false])):
		var m := IdoloMano.crea(derecha)
		m.suelta = 1.0
		_manos.append(m)
		add_child(m)
	if paso < 2:
		_estela = estela()
		_q = _estela.material_override
		_q.set_shader_parameter("lado", 1.0 if paso == 0 else -1.0)
		add_child(_estela)


static func estela() -> MeshInstance3D:
	if _trazos == null:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		# radio, altura, medio ancho, lava
		for t: Array in [[1.75, 0.95, 0.085, 0.0], [2.30, 1.95, 0.055, 1.0], [2.75, 1.30, 0.130, 0.0], [3.15, 2.45, 0.075, 0.0], [3.45, 1.05, 0.060, 1.0], [3.80, 1.75, 0.095, 0.0]]:
			s.set_color(Color(t[0] / 6.0, t[1] / 4.0, t[2] / 0.4, t[3]))
			s.set_normal(Vector3.BACK)
			for i in 14:
				for p: Vector2 in [Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(0, -1), Vector2(1, 1), Vector2(0, 1)]:
					s.set_uv(Vector2((i + p.x) / 14.0, p.y))
					s.add_vertex(Vector3(0.0, p.y * 0.01, 0.01 * i))
		_trazos = s.commit()
	var m := MeshInstance3D.new()
	m.mesh = _trazos
	m.material_override = ShaderMaterial.new()
	(m.material_override as ShaderMaterial).shader = load("res://sombreadores/idolo_estela.gdshader")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.custom_aabb = AABB(Vector3(-6.0, -1.0, -6.0), Vector3(12.0, 8.0, 12.0))
	return m


static func _pies(j: Jugador) -> Vector3:
	var p := j.get_global_transform_interpolated().origin
	return Vector3(p.x, 0.0, p.z)


## Grados de la mano alrededor del personaje: 0 al frente y positivo hacia el lado del que sale
static func angulo(t: float) -> float:
	var toma := smoothstep(0.0, 1.0, t / SALE)
	var u := clampf((t - SALE) / BARRE, 0.0, 1.0)
	var frena := clampf((t - SALE - BARRE) / SIGUE, 0.0, 1.0)
	return lerpf(lerpf(84.0, 108.0, toma), -66.0, u * u * (3.0 - 2.0 * u)) - 16.0 * (1.0 - (1.0 - frena) * (1.0 - frena))


## Segundo en que acaba el golpe y empieza a deshacerse
func fin() -> float:
	return parada + 0.10 if parada >= 0.0 else (CAE + APRIETA if paso == 2 else SALE + BARRE + SIGUE)


## Choca con algo que no se mueve: se queda ahi y se rompe
func para() -> void:
	if parada < 0.0:
		parada = _t
		for m in _manos:
			m.destello = 1.0


## Acaba de dar en alguien
func clava() -> void:
	_clavada = CLAVA


func _process(dt: float) -> void:
	if _clavada > 0.0:
		_clavada -= dt
		_atraso += dt * 0.88
		dt *= 0.12
	elif _atraso > 0.0:
		var gana := minf(_atraso, dt * 0.45)
		_atraso -= gana
		dt += gana
	_t += dt
	if _t > fin() + DESHACE:
		queue_free()
		return
	_coloca()


func _coloca() -> void:
	if is_instance_valid(quien) and _t < fin():
		_centro = _pies(quien)
		_giro = lerp_angle(_giro, quien.rumbo, 0.5)
	var frente := Vector3(sin(_giro), 0.0, cos(_giro))
	var derecha := frente.cross(Vector3.UP)
	var t := minf(_t, parada) if parada >= 0.0 else _t
	var deshecha := clampf((_t - fin()) / DESHACE, 0.0, 1.0)
	var arma := clampf(_t / 0.13, 0.0, 1.0)
	for m in _manos:
		m.suelta = deshecha if deshecha > 0.0 else 1.0 - arma
		m.destello = maxf(0.0, m.destello - 0.08)
	if paso < 2:
		_barre(_manos[0], frente, derecha * (1.0 if paso == 0 else -1.0), t)
	else:
		_cae(frente, derecha, t)


## lado: de donde sale la mano
func _barre(m: IdoloMano, frente: Vector3, lado: Vector3, t: float) -> void:
	var a := deg_to_rad(angulo(t))
	var u := clampf((t - SALE) / BARRE, 0.0, 1.0)
	var fuera := frente * cos(a) + lado * sin(a)
	var va := frente * sin(a) - lado * cos(a)     # hacia donde se mueve
	# baja al pasar por delante y vuelve a subir: el peso de algo que cuelga de un brazo larguisimo
	var alto := 1.05 + 1.15 * absf(a) * absf(a) * 0.55
	var centro := _centro + fuera * LEJOS + Vector3.UP * alto
	var ladea := a * 0.62 - 0.12 + 0.34 * sin(u * PI)     # la punta de los dedos se queda atras y luego latiguea
	var dedos := Vector3.UP * cos(ladea) + lado * sin(ladea) + frente * 0.25
	m.transform = IdoloMano.en(centro, dedos, va * 0.72 + frente * 0.80)
	m.pon(IdoloMano.SUELTA)
	m.pon(IdoloMano.ABIERTA, smoothstep(0.0, 0.5, u))
	_estela.position = _centro
	_estela.rotation.y = _giro
	_q.set_shader_parameter("cabeza", deg_to_rad(angulo(_t - 0.02)))
	_q.set_shader_parameter("cola", deg_to_rad(angulo(_t - 0.02 - COLA)))
	_estela.visible = _t > SALE and _t < SALE + BARRE + COLA + 0.06 and parada < 0.0


func _cae(frente: Vector3, derecha: Vector3, t: float) -> void:
	var sube := clampf(t / SUBE, 0.0, 1.0)
	sube = 1.0 - (1.0 - sube) * (1.0 - sube)
	var cae := clampf((t - SUBE) / (CAE - SUBE), 0.0, 1.0)
	cae *= cae
	var pasa := t - CAE
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var m := _manos[i]
		var arriba := _centro + frente * lerpf(0.6, 2.2, sube) + derecha * s * lerpf(1.9, 1.05, sube) + Vector3.UP * lerpf(0.9, 4.1, sube)
		var abajo := _centro + frente * DELANTE + derecha * s * 0.70 + Vector3.UP * 0.52
		var donde := arriba.lerp(abajo, cae)
		if pasa > 0.0:   # rebota una pizca y se asienta
			donde.y += 0.16 * exp(-pasa * 16.0) * absf(sin(pasa * 30.0))
		# suben con los dedos al cielo y caen de nudillos: voltean por encima, como un mazazo
		var vuelta := (0.42 * smoothstep(0.35, 1.0, sube) + 0.58 * cae) * PI
		m.transform = IdoloMano.en(donde, Vector3.UP * cos(vuelta) + frente * sin(vuelta), frente * cos(vuelta) - Vector3.UP * sin(vuelta))
		m.pon(IdoloMano.SUELTA)
		m.pon(IdoloMano.PUNO, smoothstep(0.35, 0.85, sube))
