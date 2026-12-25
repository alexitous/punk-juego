class_name Ariete
extends Losa
## Muro lanzado: sale disparado nada mas aparecer, hiere una vez a cada enemigo que pilla y se lo lleva por delante hasta romperse.

const LADO := 3.4
const LEJOS := 1.1             ## metros por delante de quien lo lanza
const RECORRIDO := 14.0
const RAPIDEZ := 24.0          ## m/s desde el primer momento
const DANO := 28.0
const EMPUJON := 11.0          ## m/s que lleva el enemigo cuando el muro lo suelta
const TRAZOS := 26             ## lineas de velocidad

static var _trazos: ArrayMesh

var recorrido := 0.0

var _tocados := {}             ## enemigo -> segundos desde el ultimo tambaleo
var _rastro: ShaderMaterial


func _ready() -> void:
	lado = LADO
	canto = Vidrio.MIEL
	nace = 0.05
	if duenno:
		sitio = Muro.delante(duenno, LEJOS)
		barre = LEJOS - 0.2
		choque = Choque.nuevo(duenno, "ariete", _anula)
		choque.vence = _aguanta
	if _trazos == null:
		_trazos = _hace_trazos()
	var e := MeshInstance3D.new()
	e.mesh = _trazos
	e.extra_cull_margin = 4.0
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rastro = ShaderMaterial.new()
	_rastro.shader = load("res://sombreadores/muro_estela.gdshader")
	e.material_override = _rastro
	add_child(e)
	super()


## Triangulos muy finos repartidos por el muro, mas juntos hacia los bordes. El sombreador los estira hacia atras
static func _hace_trazos() -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for i in TRAZOS:
		var x := (1.0 - pow(azar.randf(), 2.0)) * (1.0 if i % 2 == 0 else -1.0) * LADO * 0.48
		st.set_custom(0, Color(0.0, 0.0, 0.0, azar.randf()))
		st.set_uv2(Vector2(azar.randf_range(2.0, 4.8), azar.randf_range(0.025, 0.060)))
		var p := Vector3(x, azar.randf_range(0.12, LADO - 0.15), -GROSOR)
		for v: Vector2 in [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(1.0, 0.0)]:
			st.set_uv(v)
			st.add_vertex(p)
	return st.commit()


func _avanza(dt: float) -> void:
	var paso := minf(RAPIDEZ * dt, RECORRIDO - recorrido)
	var antes := sitio.origin
	recorrido += paso
	sitio.origin += sitio.basis.z * paso
	var medio := sitio.basis.x * LADO * 0.5
	# domos y muros paran cualquier ataque, tambien este
	for x: float in [0.0, -0.7, 0.7]:
		var p := medio * x + Vector3.UP * 1.2
		if Barrera.detiene(get_tree(), antes + p, sitio.origin + p, 0.05, duenno, 1.6, choque, x != 0.0) != null:
			_acaba(-1.2)
			return
	choque.frente(antes, sitio.origin, medio, GROSOR, LADO)
	_hiere(dt)
	if choque.vivo and recorrido >= RECORRIDO - 0.001:
		_acaba(2.6)


## Se rompe. sigue: m/s que llevan los trozos hacia delante
func _acaba(sigue: float) -> void:
	choque.vivo = false
	arrastre = Vector3(0.0, 0.0, sigue)
	deshace()
	# si ya hay otra habilidad en marcha, la camara es cosa suya
	var j := duenno as Jugador
	if j and j.repertorio.en_marcha() == null:
		j.camara.aleja = 0.0


## Un ataque mas fuerte lo rompe
func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	_onda(sitio.affine_inverse() * punto, 1.6)
	_acaba(-1.6)


## Uno mas debil se estrella contra el
func _aguanta(_otro: Choque.Ataque, punto: Vector3) -> bool:
	paradas += 1
	_onda(sitio.affine_inverse() * punto, 0.8)
	return false


## No aparta hacia los lados: se lleva por delante a quien tiene en la cara de fuera
func expulsa(pos: Vector3, radio_: float) -> Vector3:
	var p := sitio.affine_inverse() * pos
	var tope := GROSOR * 0.5 + radio_
	if p.y <= lado and p.z >= 0.0 and p.z < tope and _abarca(p):
		return sitio * Vector3(p.x, p.y, tope)
	return super(pos, radio_)


## Toca a alguien si lo tiene encima o si lo ha saltado en este mismo paso
func _toca(e: Luchador) -> bool:
	var p := sitio.affine_inverse() * e.global_position
	if p.y > lado:
		return false
	var c := _cerca(p)
	if Vector2(p.x - c.x, p.z - c.z).length() < GROSOR * 0.5 + e.radio + 0.02:
		return true
	return _vistos.has(e) and _vistos[e].z >= 0.0 and p.z < 0.0 and _abarca(p)


func _hiere(dt: float) -> void:
	var hacia := sitio.basis.z
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == duenno or e.bando == duenno.bando or e.intocable or not _toca(e):
			continue
		if not _tocados.has(e):
			if not e.en_pie():
				continue
			if not choque.ahora():
				return
			_tocados[e] = 0.0
			e.recibe(DANO, hacia, EMPUJON)
			e.apartado(self, hacia, true)
			var p := _cerca(sitio.affine_inverse() * e.pecho())
			_onda(p, 1.4)
			_esquirlas(p, Vidrio.MIEL.darkened(0.12), 18)
			if duenno is Jugador:
				(duenno as Jugador).camara.sacude(0.05, 0.25)
		_tocados[e] += dt
		if _tocados[e] > 0.5:   # sigue tambaleandose mientras el muro lo arrastra
			_tocados[e] = 0.0
			e.apartado(self, hacia, true)
		e.empuje = hacia * EMPUJON
		if e.se_planta(hacia):      # se rompe contra el
			_onda(_cerca(sitio.affine_inverse() * e.pecho()), 1.6)
			_acaba(-1.2)
			return


func _pinta() -> void:
	super()
	var fuerza := 1.0   # la muestra lo ensenna todo
	if duenno:
		fuerza = clampf(recorrido / 2.0, 0.0, 1.0) * (1.0 - clampf(_fin / MUERE * 2.0, 0.0, 1.0))
	_rastro.set_shader_parameter("fuerza", fuerza)
