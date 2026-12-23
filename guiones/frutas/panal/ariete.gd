class_name Ariete
extends Muro
## Muro lanzado. Mientras se carga va delante de su duenno y las celdas se llenan de miel; despues sale disparado,
## hiere una vez a cada enemigo que pilla y se lo lleva por delante hasta que se rompe.

const RECORRIDO := 14.0
const SALIDA := 6.0            ## m/s con los que arranca
const ACELERA := 42.0
const PUNTA := 17.0
const DANO := 28.0
const EMPUJON := 11.0          ## m/s que lleva el enemigo cuando el muro lo suelta
const TEMBLOR := 0.030         ## metros, con la carga completa
const RECULA := 0.22           ## metros que se recoge justo antes de salir
const TRAZOS := 26             ## lineas de velocidad
const MIEL := Color(0.86, 0.44, 0.06)

static var _trazos: ArrayMesh

var carga := 0.0               ## 0..1, la lleva la tecnica
var volando := false
var rapidez := 0.0
var recorrido := 0.0

var _tocados := {}             ## enemigo -> segundos desde el ultimo tambaleo
var _guia: MeshInstance3D
var _camino: ShaderMaterial
var _estela: MeshInstance3D
var _rastro: ShaderMaterial


func _ready() -> void:
	_guia = _en_suelo(Vector2(ANCHO, RECORRIDO + 1.0), RECORRIDO * 0.5, "res://sombreadores/muro_guia.gdshader")
	_camino = _guia.material_override
	_camino.set_shader_parameter("curva", CURVA)
	_camino.set_shader_parameter("medio", sin(ABRE) * CURVA)
	_camino.set_shader_parameter("largo", RECORRIDO)
	if _trazos == null:
		_trazos = _hace_trazos()
	_estela = MeshInstance3D.new()
	_estela.mesh = _trazos
	_estela.extra_cull_margin = 4.0
	_estela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rastro = ShaderMaterial.new()
	_rastro.shader = load("res://sombreadores/muro_estela.gdshader")
	_estela.material_override = _rastro
	_estela.visible = duenno == null   # la muestra lo ensena todo; en juego sale al volar
	add_child(_estela)
	super()


## Triangulos muy finos repartidos por el muro, mas juntos hacia los bordes. El sombreador los estira hacia atras
static func _hace_trazos() -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for i in TRAZOS:
		var x := (1.0 - pow(azar.randf(), 2.0)) * (1.0 if i % 2 == 0 else -1.0) * ANCHO * 0.48
		var p := Celdas.dobla(Vector2(x, azar.randf_range(0.12, ALTO - 0.15)), -GROSOR, CURVA)
		st.set_custom(0, Color(0.0, 0.0, 0.0, azar.randf()))
		st.set_uv2(Vector2(azar.randf_range(2.0, 4.8), azar.randf_range(0.025, 0.060)))
		for v in [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(1.0, 0.0)]:
			st.set_uv(v)
			st.add_vertex(p)
	return st.commit()


func lanza() -> void:
	carga = 1.0
	volando = true
	rapidez = SALIDA
	_estela.visible = true
	# el camino se queda en el suelo mientras el muro lo recorre
	_guia.top_level = true
	_guia.global_transform = sitio
	# esquirlas que saltan del pie al arrancar
	for x: float in [-1.7, 0.0, 1.7]:
		Efectos.chispas(get_parent(), sitio * (_cerca(Vector3(x, 0.12, 0.0)) - Vector3(0.0, 0.0, 0.15)), (Vector3.UP - sitio.basis.z).normalized(), MIEL, 12)


func _avanza(dt: float) -> void:
	if not volando:
		sitio = _delante(LEJOS - RECULA * smoothstep(0.90, 1.0, carga))
		return
	rapidez = minf(PUNTA, rapidez + ACELERA * dt)
	var paso := minf(rapidez * dt, RECORRIDO - recorrido)
	recorrido += paso
	sitio.origin += sitio.basis.z * paso
	_hiere(dt)
	if recorrido >= RECORRIDO - 0.001:
		deshace()


## Al volar no aparta hacia los lados: se lleva por delante a quien tiene en la cara de fuera
func expulsa(pos: Vector3, radio_: float) -> Vector3:
	if volando:
		var p := sitio.affine_inverse() * pos
		var r := CURVA + GROSOR * 0.5 + radio_
		if p.y <= ALTO and _hondo(p) >= 0.0 and _hondo(p) < r - CURVA and _abarca(p):
			return sitio * Vector3(p.x, p.y, sqrt(r * r - p.x * p.x) - CURVA)
	return super(pos, radio_)


## Toca a alguien si lo tiene encima o si lo ha saltado en este mismo paso
func _toca(e: Luchador) -> bool:
	var p := sitio.affine_inverse() * e.global_position
	if p.y > ALTO:
		return false
	var c := _cerca(p)
	if Vector2(p.x - c.x, p.z - c.z).length() < GROSOR * 0.5 + e.radio + 0.02:
		return true
	return _vistos.has(e) and _hondo(_vistos[e]) >= 0.0 and _hondo(p) < 0.0 and _abarca(p)


func _hiere(dt: float) -> void:
	var hacia := sitio.basis.z
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == duenno or e.bando == duenno.bando or not _toca(e):
			continue
		if not _tocados.has(e):
			if not e.en_pie():
				continue
			_tocados[e] = 0.0
			e.recibe(DANO, hacia, EMPUJON)
			e.apartado(self, hacia, true)
			var p := _cerca(sitio.affine_inverse() * e.pecho())
			_onda(p, 1.4)
			_esquirlas(p, MIEL, 18)
		_tocados[e] += dt
		if _tocados[e] > 0.5:   # sigue tambaleandose mientras el muro lo arrastra
			_tocados[e] = 0.0
			e.apartado(self, hacia, true)
		e.empuje = hacia * EMPUJON


func _pinta() -> void:
	super()
	var rompe := clampf(_fin / MUERE, 0.0, 1.0)
	for q in _caras:
		q.set_shader_parameter("carga", carga)
		q.set_shader_parameter("temblor", TEMBLOR * (0.35 if volando else carga * carga) * (1.0 - rompe))
		q.set_shader_parameter("arrastre", Vector3(0.0, 0.0, 2.6 if volando else 0.0))
	_piso.set_shader_parameter("carga", carga)
	_camino.set_shader_parameter("carga", carga)
	_camino.set_shader_parameter("avance", recorrido)
	_camino.set_shader_parameter("nace", clampf(_edad / 0.35, 0.0, 1.0))
	_camino.set_shader_parameter("rompe", rompe)
	_rastro.set_shader_parameter("fuerza", clampf(rapidez / PUNTA, 0.0, 1.0) * (1.0 - rompe) if volando else 0.0)
