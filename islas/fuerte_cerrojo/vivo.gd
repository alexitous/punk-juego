extends Node3D
## Lo que se mueve en Fuerte Cerrojo: la rueda del cabrestante, la cadena que cierra La Bisagra, las boyas que la aguantan a flote y las banderas. No choca nada.
## Es un solo dibujo: una malla (cabrestante.glb) con un hueso por pieza. La hace islas/fuerte_cerrojo/cabrestante.py del generador con los mismos vertices que los de la isla,
## y se pinta con el mismo sombreador, como la noria de Cascabel.
## baja(si) la llama Llave: al llegar a la isla, con lo que haya (y entonces se pone sin mas), y con true cuando alguien suelta el cabrestante: la rueda gira y la cadena se
## afloja, cae y se hunde en DURA segundos; mientras tanto se arrian las banderas. Con la cadena quieta solo se mecen las boyas y ondean las telas.
## Las banderas van en tres juegos de huesos (`tela0c0`, el del mastil, `tela0c1`...): un hueso mueve la misma columna de todas las de su juego.

const CENTRO := Vector3(0.0, 0.0, 8.0)                    ## el del fuerte, que es el del patio
const HACIA := Vector3(0.587785, 0.0, 0.809017)           ## por donde sale la cadena: la punta del sureste
const RUEDA := 19.6            ## metros del centro al eje del cabrestante...
const AL_LADO := 1.05          ## ...y lo que se aparta de ese eje la cadena al salir del tambor, que es tambien el radio al que se enrolla
const ALTO := 0.86             ## a que altura sale
const PASO := 1.56             ## lo que avanza cada eslabon
const CABALLETE := 122.3       ## metros del centro a la ultima roldana...
const ROLDANA := 4.9           ## ...y su altura
const MAR := -0.25
const DURA := 4.0
const VUELTAS := 2.75          ## las que da la rueda al soltarla
const COMBA := 10.6            ## metros desde la roldana a los que la cadena toca el agua
const BOYA := [12.4, 25.0, 37.6, 50.2, 62.8]              ## y a los que va cada boya
const VIENTO := Vector3(0.913089, 0.0, -0.407760)         ## hacia donde se extienden las banderas...
const CRUZA := Vector3(0.407760, 0.0, 0.913089)           ## ...y hacia donde ondean
const TELA := 5.4              ## metros del mastil a la ultima columna
const COLUMNAS := 7

var bajada := false

var _hecha := false            ## ya se ha puesto una vez
var _t := 0.0                  ## 0, la cadena echada, que es como esta si nadie dice nada; 1, en el fondo
var _reloj := 0.0
var _huesos: Skeleton3D
var _rueda := -1
var _patio := PackedInt32Array()
var _mar := PackedInt32Array()
var _boyas := PackedInt32Array()
var _telas: Array[PackedInt32Array] = []
var _echada := PackedVector3Array()      ## donde esta cada junta de la cadena del mar cuando cierra el paso (x, metros desde la roldana; y, alto)...
var _hundida := PackedVector3Array()     ## ...y cuando se ha soltado


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var viva: Node = load("res://islas/fuerte_cerrojo/cabrestante.glb").instantiate()
	add_child(viva)
	var malla: MeshInstance3D = viva.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-90.0, -8.0, -85.0), Vector3(215.0, 48.0, 268.0))
	_huesos = viva.find_children("*", "Skeleton3D", true, false)[0]
	_rueda = _huesos.find_bone("rueda")
	for lista: Array in [["patio", _patio], ["mar", _mar], ["boya", _boyas]]:
		while _huesos.find_bone("%s%d" % [lista[0], lista[1].size()]) >= 0:
			lista[1].append(_huesos.find_bone("%s%d" % [lista[0], lista[1].size()]))
	while _huesos.find_bone("tela%dc0" % _telas.size()) >= 0:
		var juego := PackedInt32Array()
		for k in COLUMNAS:
			juego.append(_huesos.find_bone("tela%dc%d" % [_telas.size(), k]))
		_telas.append(juego)
	_echada = _tiende(_mar.size() + 1, func(d: float) -> float:
		if d < COMBA:
			return MAR + 0.28 + (ROLDANA - MAR - 0.28) * pow(1.0 - d / COMBA, 1.7)
		return MAR - 0.02 + 0.30 * cos(TAU * (d - float(BOYA[0])) / 12.6))
	_hundida = _tiende(_mar.size() + 1, func(d: float) -> float:
		if d < 1.0:
			return ROLDANA - 6.2 * d
		return maxf(-7.0, -1.3 - (d - 1.0) * 0.34))
	_coloca()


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


## n juntas a un eslabon una de otra por la curva alto(d)
func _tiende(n: int, alto: Callable) -> PackedVector3Array:
	var r := PackedVector3Array()
	var d := 0.0
	var p := Vector3(0.0, alto.call(0.0), 0.0)
	r.append(p)
	while r.size() < n:
		d += 0.02
		var q := Vector3(d, alto.call(d), 0.0)
		if q.distance_to(r[-1]) >= PASO:
			r.append(q)
	return r


func baja(si: bool) -> void:
	if not _hecha:
		_t = 1.0 if si else 0.0
	elif not si:
		_t = 0.0
	_hecha = true
	bajada = si
	_coloca()


func _process(dt: float) -> void:
	_reloj += dt
	if bajada and _t < 1.0:
		_t = minf(1.0, _t + dt / DURA)
		_coloca()
	else:
		_mece()
		if not bajada:
			_ondea()


## De metros desde la roldana y alto, a la isla
func _en(p: Vector3) -> Vector3:
	return CENTRO + HACIA * (CABALLETE + p.x) + Vector3.UP * p.y + HACIA.cross(Vector3.UP) * p.z


## Un eslabon entre dos juntas
func _eslabon(h: int, a: Vector3, b: Vector3) -> void:
	var u := (b - a).normalized()
	var w := HACIA.cross(Vector3.UP)
	_huesos.set_bone_pose_position(h, (a + b) * 0.5)
	_huesos.set_bone_pose_rotation(h, Basis(u, w.cross(u), w).orthonormalized().get_rotation_quaternion())


func _coloca() -> void:
	# la rueda arranca de golpe y se va parando; la cadena del patio corre con ella hacia la boca de la torre
	var v := 1.0 - pow(1.0 - _t, 2.2)
	var giro := v * VUELTAS * TAU
	var eje := CENTRO + HACIA * RUEDA
	_huesos.set_bone_pose_position(_rueda, eje)
	_huesos.set_bone_pose_rotation(_rueda, Quaternion(Vector3.UP, giro))
	var corre := fposmod(giro * AL_LADO, PASO * 2.0)
	for i in _patio.size():
		var s := (i - 2) * PASO + corre
		_eslabon(_patio[i], _del_tambor(eje, s - PASO * 0.5), _del_tambor(eje, s + PASO * 0.5))
	# la del mar: la caida empieza en la roldana y corre hacia fuera; con el tiron, da un latigazo antes de hundirse
	var a := _en(_junta(0))
	for i in _mar.size():
		var b := _en(_junta(i + 1))
		_eslabon(_mar[i], a, b)
		a = b
	_mece()
	_ondea()


## La cadena del patio: enrollada en el tambor si s < 0 y recta hacia la boca si no
func _del_tambor(eje: Vector3, s: float) -> Vector3:
	var lado := HACIA.cross(Vector3.UP)      # a la derecha de quien mira la torre desde el patio
	if s >= 0.0:
		return eje + lado * AL_LADO + HACIA * s + Vector3.UP * ALTO
	var f := s / AL_LADO
	return eje + (lado * cos(f) + HACIA * sin(f)) * AL_LADO + Vector3.UP * ALTO


func _junta(j: int) -> Vector3:
	var lejos := float(j) / _mar.size()
	var t := clampf((_t - 0.34 * lejos) / 0.62, 0.0, 1.0)
	var cae := t * t * (3.0 - 2.0 * t)
	var p := _echada[j].lerp(_hundida[j], cae)
	if t > 0.0 and t < 1.0:
		var onda := sin(t * PI)
		p.y += onda * (0.85 * sin(j * 0.75 - _t * 21.0) * (1.0 - 0.5 * lejos) + 0.5 * (1.0 - t))
		p.z += onda * 0.7 * sin(j * 0.52 + _t * 13.0)
	return p


## Las boyas: con la cadena echada, en su fila; al soltarse saltan y se quedan sueltas, cada una por su lado
func _mece() -> void:
	for i in _boyas.size():
		var lejos := float(BOYA[i]) / 72.0
		var t := clampf((_t - 0.34 * lejos) / 0.62, 0.0, 1.0)
		var p := Vector3(float(BOYA[i]), MAR + 0.12 + 0.07 * sin(_reloj * 1.3 + i * 1.7), 0.0)
		p.y += 1.1 * sin(t * PI) * (1.0 - t) + 0.06 * t * sin(_reloj * 0.9 + i)
		p.x += t * (1.6 if i % 2 == 0 else -1.2)
		p.z += t * (3.4 if i % 2 == 0 else -2.8)
		_huesos.set_bone_pose_position(_boyas[i], _en(p))
		_huesos.set_bone_pose_rotation(_boyas[i], Quaternion(Vector3.UP, 0.63 + t * (0.9 + 0.4 * i)) * Quaternion(Vector3(0.8, 0.0, 0.6), (0.06 + 0.10 * t) * sin(_reloj * 1.1 + i * 2.3) + 0.22 * t))


## Las telas: una onda que corre del mastil a la punta. Al soltar la cadena bajan un poco y se recogen contra el mastil hasta no verse
func _ondea() -> void:
	var recoge := smoothstep(0.12, 0.80, _t)
	for i in _telas.size():
		for k in COLUMNAS:
			var x := float(k) / (COLUMNAS - 1)
			var a := _reloj * 4.6 - k * 1.1 + i * 1.9
			var onda := TELA * sqrt(x) * (0.055 * sin(a) + 0.020 * sin(a * 0.57 + 1.3)) * minf(1.0, x * 3.0) * (1.0 - recoge)
			_huesos.set_bone_pose_position(_telas[i][k], CRUZA * onda - VIENTO * (TELA * x * recoge) - Vector3.UP * (2.2 * recoge + 0.10 * x * (1.0 - recoge) * (1.0 + sin(a * 0.5))))
