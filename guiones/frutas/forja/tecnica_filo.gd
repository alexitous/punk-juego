class_name TecnicaFilo
extends Tecnica
## El antebrazo derecho se vuelve una hoja ancha. Cada toque da un tajo y los siguientes lo encadenan, hasta tres; el ultimo cae desde arriba y empuja.

const HUESO := "lowerarm_r"
const ALCANCE := 2.3           ## metros, de centro a centro
const ARCO := 130.0            ## grados que barre por delante
const BUSCA := 3.2             ## se vuelve hacia el enemigo mas cercano que haya a esta distancia
const GUARDA := 1.2            ## segundos sin tocar hasta que el brazo vuelve a su forma
const ESPERA := 1.0            ## recarga, solo al completar la cadena
const PASO := 0.25
const ADELANTA := 0.14         ## segundos antes del golpe en que da el paso
const AVANCE := 0.32           ## metros que avanza si no hay nadie delante
const AVANCE_MAXIMO := 0.75    ## y como mucho, si tiene que llegar hasta el enemigo
const CERCA := 1.25            ## no se arrima mas que esto

## Segundos medidos en la propia animacion, fotograma a fotograma: la hoja cruza por delante en 0,233, 0,247 y 0,667. "golpe" es justo antes, cuando
## llega al enemigo; "estela", el tramo rapido; desde "encadena" vale el siguiente toque; en "acaba" se corta la toma. "desde" y "ritmo": por
## donde empieza y a que velocidad va (tajo3 dura dos segundos: solo sirve hasta poco despues de caer). lado: hacia donde aparta, 1 su izquierda
const TAJOS: Array[Dictionary] = [
	{"toma": "tajo1", "desde": 0.0, "ritmo": 1.0, "golpe": 0.228, "estela": [0.178, 0.300], "encadena": 0.335, "acaba": 0.42, "dano": 14.0, "empuje": 1.8, "lado": 0.8, "sacude": 0.014},
	{"toma": "tajo2", "desde": 0.0, "ritmo": 1.0, "golpe": 0.243, "estela": [0.200, 0.308], "encadena": 0.350, "acaba": 0.45, "dano": 14.0, "empuje": 1.8, "lado": -0.8, "sacude": 0.014},
	{"toma": "tajo3", "desde": 0.06, "ritmo": 1.3, "golpe": 0.660, "estela": [0.610, 0.745], "encadena": 9.0, "acaba": 0.98, "dano": 24.0, "empuje": 8.5, "lado": 0.25, "sacude": 0.05},
]

## La pincelada de la estela
const TRAMOS := 44
const DENTRO := 0.40           ## por donde empieza, en metros desde el codo
const VUELO := 0.36            ## lo que se sale de la punta en mitad del tajo
const CHISPAS := 16

static var _caminos := {}      ## toma -> {malla, giro, hacia}: la pincelada, como poner la hoja y hacia donde pasa al golpear

var _arma: Cuchillas
var _paso := -1
var _s := 0.0                  ## segundo de la animacion
var _cola := 0                 ## toques guardados
var _sin_tocar := 0.0
var _salido := false
var _dado := false
var _ficha: Choque.Ataque


func _init() -> void:
	super("filo", "Filo")


func puede() -> bool:
	return lista and recarga <= 0.0   # tambien durante un tajo: guarda el toque para el siguiente


func pulsa(quien: Luchador) -> void:
	_sin_tocar = 0.0
	if activa:
		_cola = mini(_cola + 1, TAJOS.size() - 1 - _paso)
	else:
		_empieza(quien as Jugador, _paso + 1 if _armado() else 0)


func _armado() -> bool:
	return _paso >= 0 and is_instance_valid(_arma) and _arma.puesta()


func _empieza(j: Jugador, i: int) -> void:
	if i == 0:
		_arma = Cuchillas.saca(j, HUESO, camino(j, 0)["giro"])
	elif activa:
		j.deja_gesto(TAJOS[_paso]["toma"])
	_paso = i
	activa = true
	_salido = false
	_dado = false
	_ficha = Choque.nuevo(j, "filo", _anula.bind(j), Choque.GOLPE)
	_ficha.vence = Cuchillas.parte.bind(j)
	var d := TAJOS[i]
	_s = float(d["desde"]) - float(d["ritmo"]) / Engine.physics_ticks_per_second   # la animacion sale un paso despues
	_arma.giro = camino(j, i)["giro"]
	_apunta(j)
	_recorta(j, d)
	j.gesto(d["toma"])
	var e := Estela.new()
	e.quien = j
	e.dato = d
	e.camino = camino(j, i)
	j.get_parent().add_child(e)


## Otro ataque se lo ha llevado: el tajo no llega
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	_dado = true
	Choque.recula(j, punto)


## Hacia el enemigo cercano; si no hay, hacia donde diga el joystick
func _apunta(j: Jugador) -> void:
	j.encara(BUSCA)
	var v := j.entrada.vector if j.entrada else Vector2.ZERO
	if v.length() > 0.0 and Cuchillas.al_alcance(j, BUSCA).is_empty():
		var d := Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, j.camara.guinada)
		j._encarar = atan2(d.x, d.z)


## La toma empieza en su tramo bueno, va a su ritmo y aguanta la ultima postura hasta que se corta
func _recorta(j: Jugador, d: Dictionary) -> void:
	var a := (j._arbol.tree_root as AnimationNodeBlendTree).get_node(d["toma"]) as AnimationNodeAnimation
	var ritmo: float = d["ritmo"]
	a.use_custom_timeline = true
	a.stretch_time_scale = ritmo != 1.0
	a.timeline_length = _toma(j, d["toma"]).length / ritmo if ritmo != 1.0 else 1.2
	a.start_offset = float(d["desde"]) / ritmo


## Segundo de la animacion que se esta viendo
static func segundo(j: Jugador, d: Dictionary) -> float:
	return float(d["desde"]) + float(j._arbol.get("parameters/%s/current_position" % d["toma"])) * float(d["ritmo"])


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_sin_tocar += dt
	if not activa:
		if _paso >= 0:
			if _sin_tocar > GUARDA or not _armado():
				_recoge()
			else:
				_arma.renueva()
		return
	var j := quien as Jugador
	var d := TAJOS[_paso]
	_s += dt * float(d["ritmo"])
	Cuchillas.aguanta(j, dt)
	# para el remate la hoja vuelve a encenderse
	_arma.renueva(0.55 if _paso == 2 and not _dado else 0.0)
	var golpe: float = d["golpe"]
	if not _salido and _s >= golpe - ADELANTA * float(d["ritmo"]):
		_salido = true
		_avanza(j)
	if _salido and _s <= d["estela"][1]:
		_ficha.arco(j.global_position, j.global_basis.z, ALCANCE + 0.2, cos(deg_to_rad(ARCO * 0.5)))
	if not Choque.activo and _s >= d["estela"][0] and _s <= d["estela"][1]:
		Cuchillas.parte_proyectiles(j, ALCANCE + 0.2, cos(deg_to_rad(ARCO * 0.5)))
	if not _dado and _s >= golpe:
		_dado = true
		_pega(j, d)
	if _cola > 0 and _s >= d["encadena"]:
		_cola -= 1
		_empieza(j, _paso + 1)
	elif _s >= d["acaba"]:
		activa = false
		j.deja_gesto(d["toma"])
		_arma.giro = camino(j, 0)["giro"]   # con el brazo caido, la que ensena la cara ancha
		if _paso == TAJOS.size() - 1:
			recarga = ESPERA
			espera = ESPERA
			_recoge()


## Un paso hacia delante con el tajo: lo justo para llegar al enemigo sin echarsele encima
func _avanza(j: Jugador) -> void:
	var metros := AVANCE
	var cerca := BUSCA
	for e in Cuchillas.al_alcance(j, BUSCA, 0.6):
		cerca = minf(cerca, Vector2(e.global_position.x - j.global_position.x, e.global_position.z - j.global_position.z).length())
	if cerca < BUSCA:
		metros = clampf(cerca - CERCA, 0.0, AVANCE_MAXIMO)
	j.empuje += j.global_basis.z * sqrt(2.0 * 16.0 * metros)   # Luchador frena los empujones a 16 m/s2


func _pega(j: Jugador, d: Dictionary) -> void:
	j.camara.sacude(d["sacude"], 0.35 if _paso == 2 else 0.18)
	var tajo: Vector3 = j.global_basis * camino(j, _paso)["hacia"]
	var hay := Cuchillas.al_alcance(j, ALCANCE, cos(deg_to_rad(ARCO * 0.5)))
	if hay.is_empty():
		_ficha.ahora()      # sin nadie delante, el tajo se lo lleva lo que haya
	for e in hay:
		var hacia := e.global_position - j.global_position
		hacia.y = 0.0
		Cuchillas.corta(j, e, d["dano"], hacia.normalized() + j.global_basis.x * float(d["lado"]), d["empuje"], tajo, 1.35 if _paso == 2 else 1.0, _ficha)


func _recoge() -> void:
	if is_instance_valid(_arma):
		_arma.guarda()
	_arma = null
	_paso = -1
	_cola = 0


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	Cuchillas.ensena(padre)
	for n in padre.get_tree().get_nodes_in_group(Luchador.GRUPO):
		if n is Jugador:
			for i in TAJOS.size():
				var e := Estela.new()
				e.camino = camino(n, i)
				padre.add_child(e)
				e.set_process(false)
				e.visible = true
			return


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var a := Vector2(0.62, -0.785)          # hacia la punta
	var b := Vector2(-a.y, a.x)             # hacia el filo
	var o := c + (a * -0.06 - b * 0.10) * r
	var p := func(x: float, y: float) -> Vector2: return o + (a * x + b * y) * r
	l.draw_colored_polygon(PackedVector2Array([p.call(-0.40, -0.15), p.call(0.66, -0.19), p.call(1.08, 0.04), p.call(0.74, 0.27), p.call(0.20, 0.29), p.call(-0.14, 0.17), p.call(-0.40, 0.13)]), col)
	l.draw_line(p.call(-0.52, -0.30), p.call(-0.52, 0.28), col, r * 0.15, true)
	l.draw_line(p.call(-0.66, -0.01), p.call(-0.98, -0.01), col, r * 0.27, true)
	# el arco del tajo, afilado por los dos lados
	var fuera := PackedVector2Array()
	var dentro := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		var g := lerpf(-0.42, 1.62, u)
		fuera.append(c + Vector2.from_angle(g) * r * 1.04)
		dentro.insert(0, c + Vector2.from_angle(g) * r * (1.03 - 0.20 * sin(PI * u)))
	l.draw_colored_polygon(fuera + dentro, col)
	return true


static func _toma(j: Jugador, nombre_: String) -> Animation:
	return (j._modelo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation(nombre_)


## Lo que se sabe de cada tajo por su animacion: por donde pasa la punta, como hay que girar la hoja para que el filo vaya delante y hacia donde corta.
## Sale de las curvas de los huesos, asi que la estela es igual de fina a 20 fps que a 60
static func camino(j: Jugador, i: int) -> Dictionary:
	var d := TAJOS[i]
	if not _caminos.has(d["toma"]):
		var brazo := Brazo.new(j, _toma(j, d["toma"]), HUESO)
		var g: float = d["golpe"]
		var v := (brazo.punta(g + 0.004) - brazo.punta(g - 0.004)).normalized()
		var local := brazo.en(g).basis.inverse() * v
		_caminos[d["toma"]] = {"malla": _pincelada(brazo, d), "giro": atan2(-local.z, local.x), "hacia": v}
	return _caminos[d["toma"]]


## Malla de la estela: una cinta que va de la hoja a un poco mas alla de la punta, afilada en los extremos, y las chispas que suelta
static func _pincelada(brazo: Brazo, d: Dictionary) -> ArrayMesh:
	var de: float = d["estela"][0]
	var a: float = d["estela"][1]
	var fuera := PackedVector3Array()
	var dentro := PackedVector3Array()
	var metros := PackedFloat32Array()
	for i in TRAMOS + 1:
		var u := float(i) / TRAMOS
		var s := lerpf(de, a, u)
		var lleno := smoothstep(0.0, 0.42, u) * (1.0 - 0.94 * smoothstep(0.62, 1.0, u))
		fuera.append(brazo.punta(s, Cuchillas.LARGO + VUELO * lleno))
		dentro.append(brazo.punta(s, lerpf(Cuchillas.LARGO - 0.04, DENTRO, lleno)))
		metros.append(0.0 if i == 0 else metros[i - 1] + fuera[i].distance_to(fuera[i - 1]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for i in TRAMOS:
		for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
			var k := i + q.x
			st.set_custom(0, Color(0.0, 0.0, 0.0, -1.0))
			st.set_uv(Vector2(float(k) / TRAMOS, q.y))
			st.set_uv2(Vector2(metros[k], 0.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(fuera[k] if q.y == 1 else dentro[k])
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(d["toma"])
	for i in CHISPAS:
		var u := azar.randf_range(0.12, 0.92)
		var s := lerpf(de, a, u)
		var y := azar.randf_range(0.6, 1.08) * Cuchillas.LARGO
		var v := (brazo.punta(s + 0.003, y) - brazo.punta(s, y)) / 0.003 * azar.randf_range(0.05, 0.16)
		v += Vector3(azar.randf_range(-1.0, 1.0), azar.randf_range(0.2, 1.8), azar.randf_range(-1.0, 1.0))
		_chispa(st, brazo.punta(s, y), v, u, azar.randf_range(0.16, 0.38), azar.randf_range(0.013, 0.030))
	return st.commit()


## Un rombo alargado en el sentido en que vuela
static func _chispa(st: SurfaceTool, donde: Vector3, v: Vector3, cuando: float, vida: float, talla: float) -> void:
	var t := v.normalized()
	var x := t.cross(Vector3.UP).normalized()
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var p := [t * s, x.rotated(t, PI * 0.5 * k), x.rotated(t, PI * 0.5 * (k + 1))]
			for m in 3:
				st.set_custom(0, Color(v.x, v.y, v.z, cuando))
				st.set_uv(Vector2.ZERO)
				st.set_uv2(Vector2(vida, talla * (2.6 if m == 0 else 0.62)))
				st.set_normal(p[m])
				st.add_vertex(donde)


## Lee de una animacion donde esta un hueso en cada momento, respecto al personaje
class Brazo:
	extends RefCounted

	var _toma: Animation
	var _respecto := Transform3D()
	var _cadena := []          # [pista de posicion, pista de giro, reposo], de la cadera al hueso

	func _init(j: Jugador, toma: Animation, hueso: String) -> void:
		_toma = toma
		var esq := j.transforma.get_skeleton()
		var n: Node = esq
		while n != j._modelo:
			_respecto = (n as Node3D).transform * _respecto
			n = n.get_parent()
		var pistas := {}
		for i in toma.get_track_count():
			pistas["%s/%d" % [toma.track_get_path(i).get_concatenated_subnames(), toma.track_get_type(i)]] = i
		var b := esq.find_bone(hueso)
		while b >= 0:
			var nombre := esq.get_bone_name(b)
			_cadena.push_front([pistas.get("%s/%d" % [nombre, Animation.TYPE_POSITION_3D], -1), pistas.get("%s/%d" % [nombre, Animation.TYPE_ROTATION_3D], -1), esq.get_bone_rest(b)])
			b = esq.get_bone_parent(b)

	func en(t: float) -> Transform3D:
		var g := _respecto
		for c: Array in _cadena:
			var r: Transform3D = c[2]
			g *= Transform3D(Basis(_toma.rotation_track_interpolate(c[1], t)) if c[1] >= 0 else r.basis, _toma.position_track_interpolate(c[0], t) if c[0] >= 0 else r.origin)
		return g.orthonormalized()

	## Un punto de la hoja, a tantos metros del codo
	func punta(t: float, y := Cuchillas.LARGO) -> Vector3:
		return en(t) * Vector3(0.0, y, 0.0)


## La pincelada en marcha: va con el personaje, se descubre hasta donde esta la hoja y, al acabar el tajo, se queda en el sitio y se deshace
class Estela:
	extends MeshInstance3D

	const APAGA := 0.26
	const RESTO := 0.18          ## lo que duran todavia las ultimas chispas

	var quien: Jugador
	var dato: Dictionary
	var camino: Dictionary

	var _pintura := ShaderMaterial.new()
	var _edad := 0.0
	var _reloj := 0.0
	var _fin := -1.0

	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		visible = false
		mesh = camino["malla"]
		extra_cull_margin = 1.0
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pintura.shader = load("res://sombreadores/tajo.gdshader")
		_pintura.render_priority = 2
		_pintura.set_shader_parameter("semilla", randf() * 20.0)
		if not dato.is_empty():
			_pintura.set_shader_parameter("dura", (float(dato["estela"][1]) - float(dato["estela"][0])) / float(dato["ritmo"]))
		material_override = _pintura

	func _process(dt: float) -> void:
		_edad += dt
		if _fin >= 0.0:
			_fin += dt
			if _fin > APAGA + RESTO:
				queue_free()
		elif not is_instance_valid(quien):      # se han llevado a quien daba el tajo
			queue_free()
			return
		else:
			var s := TecnicaFilo.segundo(quien, dato)
			var de: float = dato["estela"][0]
			var a: float = dato["estela"][1]
			if not visible and (s < de or s > a):
				if _edad > 1.5:
					queue_free()
				return
			visible = true
			global_transform = quien.get_global_transform_interpolated()
			_pintura.set_shader_parameter("avance", clampf(inverse_lerp(de, a, s), 0.0, 1.0))
			if s >= a:
				_fin = 0.0
		_reloj += dt
		_pintura.set_shader_parameter("reloj", _reloj)
		_pintura.set_shader_parameter("apaga", clampf(_fin / APAGA, 0.0, 1.0))
