class_name PenduloCampanada
extends Node3D
## Reloj gigante en el suelo. Mientras se carga, las agujas corren hacia las doce y se van llenando tres campanas; al soltar
## suenan una tras otra: cada una es una onda que barre el circulo, y la ultima empuja.

const RADIO := 6.0
const CARGA := 0.8           ## segundos por campanada
const TOPE := 3
const CADA := 0.35           ## entre una y la siguiente al soltar
const BARRE := 0.40          ## lo que tarda la onda en llegar al borde
const DANO := 11.0
const ATURDE := 0.7
const EMPUJE := 8.0
const NACE := 0.40
const MUERE := 0.55
const ALTO_CAMPANAS := 2.45

signal campana(cual: int)    ## acaba de sonar una

var quien: Luchador
var cargadas := 0
var _t := 0.0
var _suena := -1.0           ## segundos desde que se solto
var _dadas := 0
var _fin := -1.0
var _ondas: Array[Dictionary] = []
var _latido := 0.0
var _reloj: ShaderMaterial
var _campanas: MultiMeshInstance3D
var _paredes: MultiMeshInstance3D
var _edad: Array[float] = [-1.0, -1.0, -1.0]      ## de cada campana desde que se cargo
var _toque: Array[float] = [-1.0, -1.0, -1.0]     ## y desde que sono
static var _campana: ArrayMesh
static var _anillo: ArrayMesh
static var _luz: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var e := PenduloPiezas.esfera(RADIO, {"opaco": 0.34, "opaco_lleno": 0.62, "lleno": Color(0.86, 0.68, 0.34), "con_minutos": 1.0, "trazo": 0.85, "forma": 0.0})
	e.position.y = 0.013
	_reloj = e.material_override
	add_child(e)
	_hazlas()
	_campanas = PenduloPiezas.copias(_campana, TOPE, PenduloPiezas.pintura())
	_paredes = PenduloPiezas.copias(_anillo, TOPE, _luz)
	add_child(_paredes)
	add_child(_campanas)


static func _hazlas() -> void:
	if _campana != null:
		return
	var asa := TorusMesh.new()
	asa.inner_radius = 0.030
	asa.outer_radius = 0.062
	asa.rings = 9
	asa.ring_segments = 5
	var badajo := SphereMesh.new()
	badajo.radius = 0.055
	badajo.height = 0.11
	badajo.radial_segments = 8
	badajo.rings = 4
	_campana = PenduloPiezas.funde(Forjado.new() \
		.torno("laton", PackedVector2Array([Vector2(0.0, 0.05), Vector2(0.15, 0.04), Vector2(0.175, 0.0), Vector2(0.215, 0.0), Vector2(0.205, 0.05), Vector2(0.155, 0.12), Vector2(0.130, 0.22), Vector2(0.105, 0.29), Vector2(0.055, 0.335), Vector2(0.0, 0.345)]), Transform3D(), 14) \
		.torno("noche", PackedVector2Array([Vector2(0.150, 0.135), Vector2(0.162, 0.135), Vector2(0.153, 0.170), Vector2(0.140, 0.170)]), Transform3D(), 14) \
		.suma("noche", badajo, Forjado.en(Vector3(0.0, -0.015, 0.0))) \
		.suma("laton", asa, Forjado.en(Vector3(0.0, 0.385, 0.0), Vector3(90.0, 0.0, 0.0))) \
		.malla(), {"laton": PenduloPiezas.LATON.lightened(0.12), "noche": PenduloPiezas.NOCHE})
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var k := PackedInt32Array()
	const LADOS := 60
	for i in LADOS + 1:
		var d := Vector3(cos(TAU * i / LADOS), 0.0, sin(TAU * i / LADOS))
		for q: Array in [[d * 0.80, 0.0], [d, 0.5], [d + Vector3.UP, 1.0]]:
			v.append(q[0])
			u.append(Vector2(float(i) / LADOS, q[1]))
		if i < LADOS:
			for f in 2:
				var a := i * 3 + f
				k.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = k
	_anillo = ArrayMesh.new()
	_anillo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_luz = ShaderMaterial.new()
	_luz.shader = load("res://sombreadores/pendulo_onda.gdshader")
	_luz.render_priority = 1


## Suelta lo cargado. Devuelve cuantas campanadas van a sonar; con ninguna, el reloj se deshace
func suena() -> int:
	if cargadas == 0:
		_fin = 0.0
	else:
		_suena = 0.0
	return cargadas


func _physics_process(dt: float) -> void:
	if _fin >= 0.0:
		return
	if _suena < 0.0:
		_t += dt
		if cargadas < TOPE and _t >= CARGA * (cargadas + 1):
			_edad[cargadas] = 0.0
			cargadas += 1
			_latido = 1.0
			if quien.marcador:
				quien.marcador.texto(global_position + Vector3.UP * (ALTO_CAMPANAS + 0.75), str(cargadas), PenduloPiezas.NOCHE)
			(quien as Jugador).camara.sacude(0.012, 0.2)
		return
	_suena += dt
	while _dadas < cargadas and _suena >= CADA * _dadas:
		_toque[_dadas] = 0.0
		_dadas += 1
		_latido = 1.0
		var ultima := _dadas == cargadas
		_ondas.append({"t": 0.0, "ultima": ultima, "heridos": {}, "ficha": Choque.nuevo(quien, "campanada", _anula.bind(_dadas - 1))})
		(quien as Jugador).camara.sacude(0.07 if ultima else 0.035, 0.35)
		campana.emit(_dadas)
	for o in _ondas:
		o["t"] += dt
		_barre(o)
	if _dadas == cargadas and _ondas[-1]["t"] > BARRE:
		_fin = 0.0


static func _frente(t: float) -> float:
	var k := clampf(t / BARRE, 0.0, 1.0)
	return RADIO * (1.0 - (1.0 - k) * (1.0 - k))


## A esa onda la ha roto otro ataque; las que falten suenan igual
func _anula(_punto: Vector3, _por: Choque.Ataque, cual: int) -> void:
	_ondas[cual]["t"] = BARRE * 1.2


func _barre(o: Dictionary) -> void:
	if o["t"] > BARRE + 0.05:
		return
	var ficha: Choque.Ataque = o["ficha"]
	if o["t"] <= BARRE:
		ficha.disco(global_position, _frente(o["t"]))
	for e in PenduloPiezas.rivales(quien, global_position, minf(_frente(o["t"]) + 0.2, RADIO)):
		if o["heridos"].has(e) or e.global_position.y > global_position.y + 1.2:
			continue
		o["heridos"][e] = true
		if Barrera.detiene(get_tree(), global_position + Vector3.UP * 0.6, e.pecho(), 0.0, quien, 1.0, ficha) != null:
			continue
		if not ficha.ahora():
			return
		var d := e.global_position - global_position
		e.recibe(DANO, d, EMPUJE if o["ultima"] else 0.0)
		e.aturde(ATURDE)
		Efectos.chispas(get_parent(), e.pecho(), Vector3.UP, PenduloPiezas.LATON, 9)


func _process(dt: float) -> void:
	_latido = maxf(0.0, _latido - dt * 4.0)
	for i in TOPE:
		if _edad[i] >= 0.0:
			_edad[i] += dt
		if _toque[i] >= 0.0:
			_toque[i] += dt
	if _fin >= 0.0:
		_fin += dt
		if _fin > MUERE:
			queue_free()
			return
	_pinta()


func _pinta() -> void:
	var rompe := clampf(_fin / MUERE, 0.0, 1.0)
	var lleno := _t / CARGA
	_reloj.set_shader_parameter("forma", clampf(_t / NACE, 0.0, 1.0))
	_reloj.set_shader_parameter("rompe", rompe)
	# la larga da una vuelta por campanada; la corta va de las nueve a las doce
	_reloj.set_shader_parameter("minuto", fposmod(lleno, 1.0) if lleno < TOPE else 0.0)
	_reloj.set_shader_parameter("hora", 0.75 + 0.25 * minf(lleno / TOPE, 1.0))
	_reloj.set_shader_parameter("llena", float(cargadas - _dadas) / TOPE)
	_reloj.set_shader_parameter("opaco", 0.34 + 0.40 * _latido)
	var camara := get_viewport().get_camera_3d()
	var lado := camara.global_basis.x if camara else Vector3.RIGHT
	lado.y = 0.0
	lado = lado.normalized()
	var mira := Basis(lado, Vector3.UP, lado.cross(Vector3.UP))
	var mm := _campanas.multimesh
	mm.visible_instance_count = TOPE
	for i in TOPE:
		var hay := _edad[i] >= 0.0
		var talla := 0.62
		var giro := 0.0
		var destello := 0.0
		if hay:   # se hincha al cargarse
			talla = lerpf(0.62, 1.30, smoothstep(0.0, 0.10, _edad[i])) + 0.45 * sin(clampf(_edad[i] / 0.24, 0.0, 1.0) * PI)
			destello = 1.0 - smoothstep(0.0, 0.25, _edad[i])
			giro = sin(_edad[i] * 14.0) * 0.22 * exp(-_edad[i] * 3.0)
		if _toque[i] >= 0.0:   # suena: se balancea y se deshace
			giro = sin(_toque[i] * 22.0) * 0.75 * exp(-_toque[i] * 3.5)
			destello = 1.0 - smoothstep(0.0, 0.18, _toque[i])
			talla *= 1.0 + 0.35 * exp(-_toque[i] * 9.0) - smoothstep(0.32, 0.62, _toque[i])
		talla *= smoothstep(0.0, 0.22, _t - 0.05 * i) * (1.0 - smoothstep(0.0, 0.5, rompe) if _toque[i] < 0.0 else 1.0)
		var p := global_position + lado * (0.78 * (i - 1)) + Vector3.UP * (ALTO_CAMPANAS + (0.16 if i == 1 else 0.0) + 0.03 * sin(_t * 3.0 + i * 1.7))
		# cuelga del asa: gira desde arriba
		var b := mira * Basis(Vector3.BACK, giro)
		mm.set_instance_transform(i, global_transform.affine_inverse() * Transform3D(b.scaled_local(Vector3.ONE * maxf(talla, 0.001)), p + Vector3.UP * 0.4 - b.y * 0.4 * talla))
		mm.set_instance_custom_data(i, Color(0.0 if hay else 1.0, destello * 0.9, 0.0, 0.0))
	var n := 0
	for o in _ondas:
		var k: float = o["t"] / BARRE
		if k <= 1.12 and n < TOPE:
			var r := maxf(_frente(o["t"]), 0.05)
			var alto := (1.25 if o["ultima"] else 0.80) * (1.0 - 0.55 * clampf(k, 0.0, 1.0))
			_paredes.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(r, alto, r)), Vector3.UP * 0.02))
			_paredes.multimesh.set_instance_custom_data(n, Color(clampf(k / 1.12, 0.0, 1.0), 1.0 if o["ultima"] else 0.0, 0.0, 0.0))
			n += 1
	_paredes.multimesh.visible_instance_count = n


static func muestra(padre: Node3D) -> void:
	var c := PenduloCampanada.new()
	padre.add_child(c)
	c.set_process(false)
	c.set_physics_process(false)
	c._reloj.set_shader_parameter("forma", 1.0)
	for n: MultiMeshInstance3D in [c._campanas, c._paredes]:
		n.multimesh.visible_instance_count = 1
		n.multimesh.set_instance_transform(0, Transform3D())
		n.multimesh.set_instance_custom_data(0, Color(0.5, 0.5, 0.0, 0.0))
