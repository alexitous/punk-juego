extends Node3D
## Lo que se mueve en Cascabel: la noria, que no para. La rueda gira y las doce cabinas cuelgan derechas, meciendose un poco. Son tres dibujos: la rueda, lo que tiene
## color propio en cada cabina y lo dorado, que es igual en todas. No choca: los pies, el anden y la taquilla son de la isla.
## Las mallas (noria.glb) las hace islas/cascabel/noria.py del generador, con los mismos vertices que las de la isla: se pintan con el mismo sombreador.

const EJE := Vector3(-25.0, 15.2, -29.0)      ## NORIA en plano.py y ALTO_EJE en cascabel.py
const CARA := 0.40                            ## hacia donde da, en radianes como Jugador.rumbo: GIRO_NORIA
const CUELGAN := 11.5                         ## metros del eje a donde cuelga cada cabina
const CABINAS := 12
const VUELTA := 52.0                          ## segundos en dar una vuelta
const MECE := 0.05                            ## radianes que se mecen las cabinas
const COLORES: Array[Color] = [Color(0.97, 0.58, 0.52), Color(0.99, 0.83, 0.44), Color(0.44, 0.73, 0.75), Color(0.98, 0.70, 0.77), Color(0.62, 0.81, 0.96), Color(0.77, 0.68, 0.94)]
const POR := 16                               ## numeros por cabina: doce del sitio y cuatro del color

var giro := 0.0
var _reloj := 0.0
var _rueda := MeshInstance3D.new()
var _cabinas: Array[MultiMesh] = []
var _color := PackedFloat32Array()         ## los sitios de las cabinas, con su color...
var _liso := PackedFloat32Array()          ## ...y los mismos sin el, para lo dorado


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position = EJE
	rotation.y = CARA
	var mat := _pintura()
	var mallas: Node = load("res://islas/cascabel/noria.glb").instantiate()
	_rueda.mesh = (mallas.find_child("rueda", true, false) as MeshInstance3D).mesh
	_cuelga(_rueda, mat)
	for nombre: String in ["cabina", "dorado"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = (mallas.find_child(nombre, true, false) as MeshInstance3D).mesh
		mm.instance_count = CABINAS
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.custom_aabb = AABB(Vector3(-14.0, -15.0, -1.5), Vector3(28.0, 28.0, 3.0))
		_cuelga(n, mat)
		_cabinas.append(mm)
	_color.resize(CABINAS * POR)
	_color.fill(1.0)
	for i in CABINAS:
		var c := COLORES[i % COLORES.size()]
		for k in 3:
			_color[i * POR + 12 + k] = c[k]
		for k: int in [2, 6, 8, 9, 11]:
			_color[i * POR + k] = 0.0
	_liso = _color.duplicate()
	for i in CABINAS:
		for k in 3:
			_liso[i * POR + 12 + k] = 1.0
	mallas.free()
	_coloca()


func _cuelga(n: GeometryInstance3D, mat: Material) -> void:
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## La de la isla. En UV2 no va un mapa, sino cuanto sol y cuanto cielo le toca a cada vertice: una rampa
func _pintura() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa.gdshader")
	mat.set_shader_parameter("capas", load(IslaDatos.COMUN + "capas.png"))
	if Escenario.actual:
		Escenario.actual._de_isla(mat)
	var im := Image.create(36, 36, false, Image.FORMAT_RG8)
	for y in 36:
		for x in 36:
			im.set_pixel(x, y, Color(x / 35.0, y / 35.0, 0.0))
	mat.set_shader_parameter("luz", ImageTexture.create_from_image(im))
	return mat


func _process(dt: float) -> void:
	_reloj += dt
	giro = fmod(giro + TAU * dt / VUELTA, TAU)
	_coloca()


func _coloca() -> void:
	_rueda.rotation.z = giro
	for i in CABINAS:
		var a := giro + TAU * i / CABINAS
		var m := MECE * sin(_reloj * 1.3 + i * 1.7)
		var j := i * POR
		_pon(j, cos(m))
		_pon(j + 1, -sin(m))
		_pon(j + 3, cos(a) * CUELGAN)
		_pon(j + 4, sin(m))
		_pon(j + 5, cos(m))
		_pon(j + 7, sin(a) * CUELGAN)
	_cabinas[0].buffer = _color
	_cabinas[1].buffer = _liso


func _pon(k: int, v: float) -> void:
	_color[k] = v
	_liso[k] = v
