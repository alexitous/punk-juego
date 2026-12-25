extends Node3D
## Lo que se mueve en Faro Tuerto: la linterna, que es un ojo, su haz de luz y las olas que rompen por el lado del mar abierto. Tres dibujos, y no choca nada.
## Al empezar esta dormido y mira al muelle; de vez en cuando da una cabezada. enciende(true) le abre el ojo y pone el haz a dar vueltas; enciende(false) lo vuelve a dormir.
## Las mallas (linterna.glb) las hace islas/faro_tuerto/linterna.py del generador y se pintan con el sombreador de la isla. El haz no estrena ninguno: lleva
## el de los aros de Efectos en un abanico plano que gira sobre su eje para dar la cara a la camara, con siete capas casi transparentes, cada una mas estrecha y mas corta
## que la anterior. Con conos de verdad eran 22 capas: en la peor vista, dibujar costaba la mitad mas.

const EJE := Vector3(5.53, 25.57, -16.72)     ## donde gira: EJE_L de faro_tuerto.py
const OJO := Vector3(0.0, 2.15, 2.60)         ## el cristal, desde el eje
const VUELTA := 20.0                          ## segundos en dar una vuelta
const LARGO := 74.0                           ## metros de haz
const ABRE := 0.105                           ## lo que se abre: metros a cada lado por metro de largo
const CAE := 0.05                             ## y lo que baja
const AMARILLO := Color(1.0, 0.955, 0.73)
const TENUE := 0.895                          ## la `t` del aro: de 0.55, macizo, a 1, nada. Cada capa tapa un 14 %
const CAPAS := 7
const DESPIERTA := 2.2                        ## segundos en encenderse del todo
const CABEZADA := 7.0                         ## cada cuanto cierra el ojo del todo mientras duerme
const ROMPE := 6.4                            ## segundos entre dos olas en el mismo sitio
const OLAS: Array[Vector4] = [Vector4(-36.0, 7.7, 3.4, 0.00), Vector4(-37.8, -1.3, 4.6, 0.38), Vector4(-35.0, -10.0, 3.9, 0.75), Vector4(-25.6, -23.0, 3.4, 0.13), Vector4(-18.5, -29.7, 4.6, 0.51), Vector4(-9.9, -39.9, 3.9, 0.89), Vector4(-0.0, -41.9, 3.4, 0.26), Vector4(9.8, -39.4, 4.6, 0.64), Vector4(17.4, -32.7, 3.9, 0.02), Vector4(27.3, -21.4, 3.4, 0.39), Vector4(-30.5, -31.0, 5.2, 0.62)]               ## x, z, alto y a que parte del ciclo le toca
const BUFADERO := Vector4(-13.6, -26.8, 5.8, 0.22)      ## y el agujero por el que resopla el mar: lo mismo, y son tres penachos uno dentro de otro
const CHORRO: Array[Vector2] = [Vector2(0.95, 0.36), Vector2(0.62, 0.70), Vector2(0.38, 1.0)]      ## lo ancho, en metros, y la parte del alto

var encendido := false
var luz := 0.0                                ## 0 dormido, 1 encendido del todo
var giro := 0.0                               ## 0 mira al sur, al muelle

var _reloj := 0.0
var _linterna := MeshInstance3D.new()
var _haz := MeshInstance3D.new()
var _rompe := MultiMesh.new()
var _ojos: Array[Mesh] = []                   ## dormido, a medias y abierto
var _q := ShaderMaterial.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mallas: Node = load("res://islas/faro_tuerto/linterna.glb").instantiate()
	for n: String in ["dormido", "medio", "abierto"]:
		_ojos.append((mallas.find_child(n, true, false) as MeshInstance3D).mesh)
	var mat := _pintura()
	_linterna.position = EJE
	_linterna.mesh = _ojos[1]
	_cuelga(_linterna, mat, self)
	_q.shader = load("res://sombreadores/aro.gdshader")
	_q.set_shader_parameter("color", AMARILLO)
	_q.set_shader_parameter("grosor", 1.0)
	_q.set_shader_parameter("t", 1.0)
	_haz.mesh = _abanico()
	_haz.position = OJO
	_haz.visible = false
	_cuelga(_haz, _q, _linterna)
	_rompe.transform_format = MultiMesh.TRANSFORM_3D
	_rompe.mesh = (mallas.find_child("rompe", true, false) as MeshInstance3D).mesh
	_rompe.instance_count = OLAS.size() + CHORRO.size()
	var olas := MultiMeshInstance3D.new()
	olas.multimesh = _rompe
	olas.custom_aabb = AABB(Vector3(-55.0, -1.0, -60.0), Vector3(110.0, 9.0, 110.0))
	_cuelga(olas, mat, self)
	mallas.free()
	_olas()


## Enciende o apaga el faro. `ya`: de golpe, sin verlo despertar
func enciende(si := true, ya := false) -> void:
	encendido = si
	if ya:
		luz = 1.0 if si else 0.0
		_pon()


func _cuelga(n: GeometryInstance3D, mat: Material, de: Node3D) -> void:
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	de.add_child(n)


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


## El haz, tumbado en el plano xz y hacia +z, con la punta redonda. La UV cae siempre en la banda del aro, y cambia de punta a punta porque el sombreador divide por lo que cambia
func _abanico() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var n := PackedVector3Array()
	for i in CAPAS:
		var parte := 1.0 - 0.13 * i               # de lo ancho
		var largo := LARGO * (1.0 - 0.085 * i)
		for k in 14:
			var p: Array[Vector3] = []
			for q: float in [k / 14.0, (k + 1) / 14.0]:
				var w := (0.62 * (0.4 + 0.6 * parte) + largo * q * ABRE * parte) * sqrt(1.0 - pow(maxf(q - 0.72, 0.0) / 0.28, 2.0))
				p.append(Vector3(-w, 0.0, largo * q))
				p.append(Vector3(w, 0.0, largo * q))
			for c: int in [0, 1, 3, 0, 3, 2]:
				v.append(p[c])
				uv.append(Vector2(0.900 + 0.045 * p[c].z / LARGO, 0.47 + 0.05 * (c % 2)))
				n.append(Vector3.UP)
	var cara := []
	cara.resize(Mesh.ARRAY_MAX)
	cara[Mesh.ARRAY_VERTEX] = v
	cara[Mesh.ARRAY_NORMAL] = n
	cara[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cara)
	return m


## Lo pone de cara a quien mira: girado sobre su eje, que es el del haz, nunca se ve de canto
func _encara(largo: float) -> void:
	var cae := Basis(Vector3.RIGHT, CAE)
	var lente := get_viewport().get_camera_3d()
	var c := Vector3.DOWN
	if lente != null:
		c = cae.inverse() * (_linterna.global_transform.affine_inverse() * lente.global_position - OJO)
	_haz.basis = cae * Basis(Vector3.BACK, atan2(c.y, c.x) + PI * 0.5) * Basis.from_scale(Vector3(1.0, 1.0, largo))


func _process(dt: float) -> void:
	_reloj += dt
	luz = move_toward(luz, 1.0 if encendido else 0.0, dt / DESPIERTA)
	if encendido:
		giro = wrapf(giro + TAU * dt / VUELTA * smoothstep(0.6, 1.0, luz), -PI, PI)
	elif luz < 0.5:
		giro = lerp_angle(giro, 0.0, 1.0 - exp(-0.8 * dt))      # se vuelve hacia el muelle
	_pon()
	_olas()


func _pon() -> void:
	_linterna.rotation.y = giro
	var cual := 1
	if luz > 0.42:
		cual = 2
	elif luz < 0.12 and (fmod(_reloj, CABEZADA) < 1.1 or fmod(_reloj, CABEZADA) > 1.5 and fmod(_reloj, CABEZADA) < 1.7):
		cual = 0
	if _linterna.mesh != _ojos[cual]:
		_linterna.mesh = _ojos[cual]
	var sale := smoothstep(0.42, 1.0, luz)
	_haz.visible = sale > 0.0
	if _haz.visible:
		_encara(0.05 + 0.95 * sale)
		_q.set_shader_parameter("t", lerpf(1.0, TENUE, sqrt(sale)))


## Cada penacho sube de golpe, se abre y cae; el resto del rato no esta
func _olas() -> void:
	for i in OLAS.size() + CHORRO.size():
		var c := i - OLAS.size()
		var o := BUFADERO if c >= 0 else OLAS[i]
		var u := fposmod(_reloj / ROMPE + o.w, 1.0) / 0.30
		if u >= 1.0:
			_rompe.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(o.x, -2.0, o.y)))
			continue
		var h := o.z * sin(PI * pow(u, 0.62)) * (CHORRO[c].y if c >= 0 else 1.0)
		var r := CHORRO[c].x * (0.75 + 0.55 * u) if c >= 0 else o.z * (0.34 + 0.40 * u)
		_rompe.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.9 + floorf(_reloj / ROMPE + o.w) * 2.4).scaled_local(Vector3(r, maxf(h, 0.01), r)), Vector3(o.x, -0.35, o.y)))
