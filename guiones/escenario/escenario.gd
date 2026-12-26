class_name Escenario
extends Node3D
## La isla en la que se esta: casas, suelo, agua, cielo y pompas de sus barrios, y lo que el resto del juego necesita saber de sus paredes.
## Se pide siempre con `Escenario.actual`, que es null en el plano vacio de las pruebas:
##   var e := Escenario.actual
##   var c := e.corta(a, b, radio) if e else {}
## Las mallas, los mapas de luz y los datos (IslaDatos) los escribe /root/punk-escenario/junta.py. Otra isla: Escenario.new("socaire").

static var actual: Escenario = null

const CASILLA := 4.0          ## lado de las casillas en las que se buscan los choques
const HOLGURA := 0.42         ## hueco que se deja con las paredes al andar: el cuerpo mide 0.32
const HUECO := 0.5            ## el que dejan los caminos. El mismo que en /root/punk-escenario/datos.py
const POMPAS := 26
const DETALLE := 38.0         ## metros a los que se dejan de dibujar los adornos
const DETALLE_ALTO := 24.0    ## lo mismo cuando alguien vuela y la camara ve media villa a la vez
const OJO := 0.20             ## radio de la camara
const OJO_ANCHO := 0.55       ## con este nota las esquinas antes de llegar, y se acerca sin tirones
const TODO := -1              ## lo que da _ve_desde donde no se ha calculado: se dibuja todo
const SIEMPRE_CABE := Vector2i(46, 62000)      ## dibujos y triangulos que la isla puede gastar con algo caido, aunque desde ahi en pie se vea menos
const DE_MAS := 8.0           ## con algo caido se dibuja lo que entra en la camara y estos grados de mas por cada lado...
const GIRO := 0.13            ## ...y se vuelve a mirar cuando gira esto, en radianes
const DE_SIEMPRE := 0.6       ## lo que ya se veia con todo en pie tiene preferencia: como si estuviera a esta parte de donde esta
const HUECOS := -10           ## y de aqui para abajo, desde el sitio de un edificio que falta: HUECOS menos su numero
const METROS := {"adoquin": 12.0, "hierba": 8.0, "losa": 8.0, "tierra": 8.0, "arena": 8.0, "cubierta": 6.0}      ## lo que mide cada textura del suelo antes de repetirse
const CAPA_PAREDES := 1       ## capa de fisica: la misma que el suelo
const ABARCA := 10.0          ## en las islas, metros de mar en los que el agua pasa de baja a honda: ABARCA en costa.py, del generador
## La luz de las islas de cada mar (`zona` en CartaDatos): el cielo, y lo que cambia en los sombreadores de las casas, el suelo y el agua. Lo que no se dice se queda como esta en ellos, que es lo de Albada.
## Nácar: hacia el sol, en vez de la arboleda verde de Albada, luz de tarde. Cobre: otoño perpetuo, sol bajo y naranja; casa con lo que se ve desde el barco (AguaMar.CIELOS y el agua de CartaDatos.ZONAS)
const MARES: Array[Dictionary] = [
	{"cielo": {"claro": Color(1.0, 0.95, 0.84), "tronco": Color(1.0, 0.95, 0.84), "copa": Color(0.50, 0.78, 0.98)}, "fondo": "cielo", "tierra": {"aire_bosque": Vector3(1.0, 0.95, 0.84)}, "agua": {}},
	{"cielo": {"arriba": Color(0.40, 0.66, 0.78), "abajo": Color(0.99, 0.87, 0.70), "nube": Color(1.0, 0.95, 0.86), "nube_sombra": Color(0.96, 0.75, 0.60), "claro": Color(1.0, 0.83, 0.58), "tronco": Color(1.0, 0.78, 0.54), "copa": Color(0.58, 0.72, 0.76)}, "fondo": "cielo_cobre",
		"tierra": {"solea": Vector3(1.0, 0.90, 0.74), "contraluz": Vector3(0.89, 0.76, 0.79), "sombra": Vector3(0.74, 0.63, 0.78), "hueco": Vector3(0.70, 0.58, 0.72), "tinta": Vector3(0.52, 0.36, 0.44), "aire_calle": Vector3(0.93, 0.78, 0.62), "aire_bosque": Vector3(1.0, 0.78, 0.50)},
		"agua": {"hondo": Vector3(0.19, 0.50, 0.49), "bajo": Vector3(0.45, 0.72, 0.58), "sombra": Vector3(0.74, 0.68, 0.74), "aire": Vector3(0.95, 0.86, 0.745), "orilla": Vector3(0.90, 0.84, 0.58), "veta": Vector3(0.94, 0.627, 0.40), "fuerza": 0.62}},
]
## Y la de una isla que tiene la suya: lo que diga va por encima de lo de su mar. `sol`: los grados que baja, que mueven la sombra de la gente; los mismos que SOL en su plano del generador, que alargan la horneada.
## Modorra: un atardecer que no acaba, lila y melocotón
const SUYAS := {
	"modorra": {"sol": -38.0, "cielo": {"arriba": Color(0.60, 0.60, 0.89), "abajo": Color(0.99, 0.83, 0.82), "nube": Color(1.0, 0.94, 0.90), "nube_sombra": Color(0.93, 0.76, 0.87), "claro": Color(1.0, 0.81, 0.68), "tronco": Color(1.0, 0.77, 0.71), "copa": Color(0.78, 0.70, 0.91)},
		"tierra": {"solea": Vector3(1.0, 0.905, 0.85), "contraluz": Vector3(0.87, 0.80, 0.95), "sombra": Vector3(0.77, 0.71, 0.93), "hueco": Vector3(0.68, 0.62, 0.95), "tinta": Vector3(0.52, 0.42, 0.66), "aire_calle": Vector3(0.90, 0.81, 0.93), "aire_bosque": Vector3(1.0, 0.84, 0.76), "tinte": Vector3(1.18, 0.88, 1.34)},
		"agua": {"hondo": Vector3(0.44, 0.54, 0.80), "bajo": Vector3(0.68, 0.76, 0.89), "sombra": Vector3(0.78, 0.72, 0.92), "aire": Vector3(0.95, 0.83, 0.87), "orilla": Vector3(0.98, 0.87, 0.82), "veta": Vector3(1.0, 0.78, 0.70), "fuerza": 0.45}},
}
const SOL := -58.0            ## grados que baja el sol donde no se dice otra cosa

var datos: IslaDatos
var _cajas: Array[PackedFloat32Array] = []       ## x, z, media anchura, medio fondo, coseno, seno, alto
var _cilindros: Array[PackedFloat32Array] = []   ## x, z, radio, alto
var _vuelos: Array[AABB] = []
var _formas: Array[CollisionShape3D] = []        ## las de fisica, con el mismo numero que en _indice
var _zonas: Array[Rect2] = []                    ## lo que ocupa cada choque en el suelo
var _sobran := PackedByteArray()                 ## 1 los choques de lo que se ha roto en este paso: se van al acabarlo
var _hay_sobras := false
var cual := -1                                   ## numero del choque con que ha dado el ultimo `corta`
var _nadie := PackedInt32Array()
var _indice := {}                                ## casilla -> numeros de caja; los cilindros, a partir de _cajas.size()
var _ruta := AStarGrid2D.new()
var _dentro := PackedByteArray()                 ## 1 si desde esa celda se llega andando a la plaza
var _dentro0 := PackedByteArray()                ## como era con todo entero
var _anda0 := PackedByteArray()
var destrozos: Destrozos
var muralla: Muralla
var _rutas := {}
var _trozos: Array[MeshInstance3D] = []          ## en el orden de datos.trozos; null mientras no se carga su barrio
var _visto := PackedByteArray()                  ## 1 los que se dibujan ahora
var _ve := PackedInt64Array()                    ## la tabla de vistas, a _palabras por casilla
var _por := PackedInt64Array()                   ## y la de lo que se ve por el sitio de cada edificio cuando falta
var _palabras := 0
var _izq := Vector2.ZERO                         ## los dos lados de lo que abarca la camara, hacia dentro, con los grados de mas...
var _der := Vector2.ZERO
var _izq0 := Vector2.ZERO                        ## ...y sin ellos
var _der0 := Vector2.ZERO
var _todo := false                               ## lo ultimo que se conto (`_cuenta`): si no se sabe que se ve desde ahi...
var _de_siempre := PackedInt64Array()            ## ...lo que se veria con todo en pie...
var _se_veria := PackedInt64Array()              ## ...lo que se ve, por los huecos tambien, mirando a todas partes...
var _huecos := PackedInt32Array()                ## ...y los edificios que faltan de esos
var _no_caben := 0                               ## trozos que no han cabido en `_cupo`
var _rumbo_ojo := INF                            ## hacia donde miraba la ultima vez que se conto
var _ojo2 := Vector2.ZERO
var _cupo := Vector2i(120, 160000)               ## dibujos y triangulos que caben ahora en lo que abarca
var _faltan := {}                                ## edificios que ahora no estan
var _idos := PackedInt32Array()                  ## por trozo, cuantos de los suyos ya no tienen nada que dibujar
# lo mismo que los trozos y edificios de la tabla, un bit por cada uno
var _vistos := PackedInt64Array()                ## encendidos
var _cambian := PackedInt64Array()
var _que_faltan := PackedInt64Array()            ## edificios en el suelo
var _sin_nada := PackedInt64Array()              ## trozos en los que no queda nada que dibujar
var _de_hueco := PackedInt64Array()              ## y los que solo se ven si falta algo
var _de_abajo := PackedByteArray()               ## 1, el suelo y el agua de un barrio
var _talla := PackedInt32Array()                 ## por trozo, sus triangulos...
var _bultos: Array[AABB] = []                    ## ...y lo que ocupa
var mirilla := PackedVector3Array()              ## por donde se ve la villa con la camara metida en una pared (lo pone CamaraTercera); vacio, desde ella
var _desde := PackedInt32Array([-2])             ## casillas de las que salen los trozos que se dibujan ahora
var _mats: Array[ShaderMaterial] = []            ## los de casas, torres y arboles, uno por barrio: solo cambia el mapa de luz
var _moviles: Array[Array] = []                  ## [nodo, eje, radianes por segundo, metros que se mece, altura]
var _reloj := 0.0
var _pared := Vector4.ZERO
var _pegado := Vector4.ZERO
var _piso := 0                                   ## altura de la camara, segun datos.alturas
var _celdas := Vector2i.ZERO
var heridas := Heridas.new()                     ## grietas, boquetes y crateres, y los cascotes que saltan


func _init(isla := Islas.PRIMERA) -> void:
	datos = IslaDatos.de(isla)
	_celdas = Vector2i(roundi(datos.suelo.size.x / datos.celda), roundi(datos.suelo.size.y / datos.celda))


func _enter_tree() -> void:
	actual = self


func _exit_tree() -> void:
	if actual == self:
		actual = null


func _ready() -> void:
	process_physics_priority = 100   # despues de que todos se hayan movido
	_levanta()
	_choques()
	_caminos()
	_suelta_pompas()
	heridas.casa = self
	add_child(heridas)
	destrozos = Destrozos.new()
	destrozos.casa = self
	add_child(destrozos)


# ---------------------------------------------------------------- lo que se ve

func _levanta() -> void:
	_trozos.resize(datos.trozos.size())
	_visto.resize(_trozos.size())
	_idos.resize(_trozos.size())
	_talla.resize(_trozos.size())
	_bultos.resize(_trozos.size())
	for n: String in datos.trozos:
		_de_abajo.append(int(n.ends_with("_suelo") or n.ends_with("_agua")))
	_palabras = ceili(datos.octetos / 8.0)
	for l: PackedInt64Array in [_vistos, _cambian, _que_faltan, _sin_nada, _de_hueco]:
		l.resize(_palabras)
	for i in datos.llenos.size():
		if int(datos.llenos[i]) < 0:
			_de_hueco[i >> 6] |= 1 << (i & 63)
	_ve = _de_ocho_en_ocho(datos.ve, datos.ancho * datos.fondo * datos.alturas.size())
	if datos.edificios > 0:
		_por = _de_ocho_en_ocho(datos.a_traves, datos.edificios)
	_pon_barrio(datos.primer_barrio())
	_pon_alrededor()
	if OS.has_feature("web"):
		_pon_los_demas()
	else:
		for b: String in datos.barrios:
			if b != datos.primer_barrio():
				_pon_barrio(b)


## Una tabla de IslaDatos en numeros de 64 bits. Las de antes de que se cayeran las casas llevan los octetos justos: se rellenan
func _de_ocho_en_ocho(que: String, filas: int) -> PackedInt64Array:
	var b := Marshalls.base64_to_raw(que).decompress(filas * datos.octetos, FileAccess.COMPRESSION_DEFLATE)
	if datos.octetos % 8 != 0:
		var q := PackedByteArray()
		var hasta := PackedByteArray()
		hasta.resize(_palabras * 8 - datos.octetos)
		for i in filas:
			q.append_array(b.slice(i * datos.octetos, (i + 1) * datos.octetos))
			q.append_array(hasta)
		b = q
	return b.to_int64_array()


## Uno cada pocos cuadros, para que el juego empiece antes y no se note un paron largo
func _pon_los_demas() -> void:
	for b: String in datos.barrios:
		if b == datos.primer_barrio():
			continue
		for i in 6:
			await get_tree().process_frame
		if not is_inside_tree():
			return
		_pon_barrio(b)


## Ya estan puestos todos sus barrios
func entera() -> bool:
	return not _trozos.has(null)


func _pon_barrio(b: String) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa.gdshader")
	mat.set_shader_parameter("capas", _capas())
	_de_isla(mat)
	mat.set_shader_parameter("luz", _luz(b))
	mat.set_shader_parameter("pared", _pared)
	mat.set_shader_parameter("pegado", _pegado)
	_mats.append(mat)
	var barrio: Node3D = load(datos.carpeta + b + ".glb").instantiate()
	for i in datos.trozos.size():
		var nombre: String = datos.trozos[i]
		if not nombre.begins_with(b + "_"):
			continue
		var m := barrio.find_child(nombre, true, false) as MeshInstance3D
		if nombre.ends_with("_suelo"):
			m.material_override = _mat_suelo(b)
		elif nombre.ends_with("_agua"):
			m.material_override = _mat_agua(b)
		else:
			m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if nombre.ends_with("_d"):
			m.visibility_range_end = DETALLE_ALTO if _piso > 1 else DETALLE
		if datos.moviles.has(nombre):
			var q: Array = datos.moviles[nombre]
			_moviles.append([m, Vector3(q[0][0], q[0][1], q[0][2]).normalized(), q[1], q[2], m.position.y])
		m.visible = false
		_trozos[i] = m
		_visto[i] = 0
		_vistos[i >> 6] &= ~(1 << (i & 63))
		_talla[i] = m.mesh.surface_get_array_index_len(0) / 3
		_bultos[i] = AABB(m.position + m.mesh.get_aabb().position, m.mesh.get_aabb().size)
		if destrozos:      # se ha roto algo suyo antes de que cargara
			destrozos.al_cargar(i)
	_desde = PackedInt32Array([-2])      # que se vuelva a mirar que se ve
	add_child(barrio)


## Lo pintado: la isla que no lleva hoja propia usa la de Albada, y no pesa nada
func _capas() -> TextureLayered:
	var suya := datos.carpeta + "capas.png"
	return load(suya if ResourceLoader.exists(suya) else IslaDatos.COMUN + "capas.png")


## En que mar esta: por su numero en MARES
func mar() -> int:
	return mini(CartaDatos.ISLAS[datos.id]["zona"] if CartaDatos.ISLAS.has(datos.id) else Islas.ficha(datos.id).get("zona", 0), MARES.size() - 1)      # un barco, en el que se le haya encontrado


## La luz de esta isla: la de su mar y, encima, la suya si la tiene
func luz_suya() -> Dictionary:
	var l: Dictionary = MARES[mar()].duplicate(true)
	var suya: Dictionary = SUYAS.get(datos.id, {})
	for q: String in suya:
		if suya[q] is Dictionary:
			(l[q] as Dictionary).merge(suya[q], true)
		else:
			l[q] = suya[q]
	return l


## Los grados que baja el sol en la isla en la que se esta. Se pide como el cielo, al cambiar de isla
static func sol() -> float:
	return SUYAS.get(actual.datos.id, {}).get("sol", SOL) if actual != null else SOL


## Lo que cambia en los materiales fuera de Albada
func _de_isla(mat: ShaderMaterial) -> void:
	if datos.id != Islas.PRIMERA:
		var luz: Dictionary = luz_suya()["tierra"]
		for q: String in luz:
			mat.set_shader_parameter(q, luz[q])
		mat.set_shader_parameter("mojada", 1.0)
		mat.set_shader_parameter("playa", ABARCA)


## El mapa de luz solo usa dos canales (sol y oclusion): con dos ocupa la mitad en la tarjeta, que entre los cinco barrios son 30 MB
func _luz(b: String) -> ImageTexture:
	var i: Image = load(datos.carpeta + b + "_luz.png")
	i.convert(Image.FORMAT_RG8)
	return ImageTexture.create_from_image(i)


## Apaga los trozos que tapan otras casas desde donde esta la camara, y mueve lo que se mueve
func _process(dt: float) -> void:
	_reloj += dt
	for q in _moviles:
		var m: MeshInstance3D = q[0]
		if m.visible:
			if q[2] != 0.0:
				m.rotate(q[1], q[2] * dt)
			if q[3] != 0.0:
				m.position.y = q[4] + sin(_reloj * 1.3 + m.position.x) * q[3]
				m.rotation = Vector3(sin(_reloj * 0.9 + m.position.z) * 0.03, 0.0, cos(_reloj * 1.1 + m.position.x) * 0.04)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	var piso := 0
	while piso < datos.alturas.size() and p.y >= datos.alturas[piso]:
		piso += 1
	var desde := PackedInt32Array()
	if piso < datos.alturas.size():
		if mirilla.is_empty():
			desde.append(_ve_desde(p, piso))
		else:
			# metida en una pared: lo que se ve por los sitios de la calle a los que da. Los que caen dentro de otra casa no saben nada
			for q in mirilla:
				var suyo := _ve_desde(q, piso)
				if suyo != TODO and not desde.has(suyo):
					desde.append(suyo)
	if desde.is_empty():
		desde.append(TODO)
	var delante := -cam.global_basis.z
	var rumbo := atan2(delante.x, -delante.z) if Vector2(delante.x, delante.z).length() > 0.3 else INF
	var gira := desde == _desde and piso == _piso      # desde el mismo sitio y con lo mismo caido
	if gira and (_faltan.is_empty() or is_finite(rumbo) == is_finite(_rumbo_ojo) and (not is_finite(rumbo) or absf(angle_difference(rumbo, _rumbo_ojo)) < GIRO)):
		return
	_encuadra(cam, rumbo)
	_desde = desde
	if (piso > 1) != (_piso > 1):
		for m in _trozos:
			if m and m.visibility_range_end > 0.0:
				m.visibility_range_end = DETALLE_ALTO if piso > 1 else DETALLE
	_piso = piso
	_mira(p, gira)


## Lo que se ve desde `_desde`, mirando a todas partes, y los edificios que faltan de los que se verian
func _cuenta() -> void:
	var m := PackedInt64Array()
	m.resize(_palabras)
	_todo = false
	for d in _desde:
		if d == TODO:
			_todo = true
			continue
		var fila := _por if d <= HUECOS else _ve
		var desde := (HUECOS - d) * _palabras if d <= HUECOS else d
		for w in _palabras:
			m[w] |= fila[desde + w]
		if d <= HUECOS:
			var b := _trozos.size() + HUECOS - d
			m[b >> 6] |= 1 << (b & 63)
	_todo = _todo or datos.edificios > 0 and m[_palabras - 1] < 0      # el ultimo bit: esa casilla no se ha calculado
	if _todo:
		m.fill(-1)
	_de_siempre = m.duplicate()
	_huecos = _por_los_huecos(m) if not _faltan.is_empty() else PackedInt32Array()
	for w in ceili(_trozos.size() / 64.0):
		m[w] &= ~(_sin_nada[w] | (_de_hueco[w] if _huecos.is_empty() else 0))
	_se_veria = m


## Enciende lo que se ve. Si falta algun edificio de los que se verian, tambien lo que hay detras, lo mas cercano primero y hasta donde llega la peor vista con todo en pie: con la isla
## entera por el suelo no se dibuja mas que un dia cualquiera. `gira`: desde donde se conto por ultima vez, pero mirando a otro lado
func _mira(ojo: Vector3, gira := false) -> void:
	if not gira or _se_veria.is_empty():
		_cuenta()
	var m := _se_veria.duplicate()
	var hasta := ceili(_trozos.size() / 64.0)
	_no_caben = 0
	var der := destrozos.derrumbes if destrozos else null
	if _huecos.is_empty():
		if der:
			der.pinta(_huecos, ojo, 0)
			der.pon_casas([])
	else:
		# lo que se gastaria aqui, mirando ahi, con todo en pie
		_cupo = Vector2i.ZERO
		for i in _bits(_de_siempre, 0, _trozos.size()) if not _todo else PackedInt32Array():
			if entra(_bultos[i], true) and not _de_lejos(i, ojo, 0.0):
				_cupo += Vector2i(1, _talla[i])
		_cupo = _cupo.max(SIEMPRE_CABE)
		var orden := PackedInt64Array()
		for i in _bits(m, 0, _trozos.size()):
			var suyo := not _todo and (_de_siempre[i >> 6] >> (i & 63)) & 1 == 1
			if not entra(_bultos[i]) or _de_lejos(i, ojo, datos.lado):
				if not suyo:
					m[i >> 6] &= ~(1 << (i & 63))
			else:
				orden.append((0 if _de_abajo[i] == 1 else roundi(ojo.distance_to(ojo.clamp(_bultos[i].position, _bultos[i].end)) * 100.0 * (DE_SIEMPRE if suyo else 1.0))) << 16 | i)
		orden.sort()
		var dibujos := 3      # los escombros, de cerca y de lejos, y las casas sencillas
		var gasto: int = der.pinta(_huecos, ojo, _cupo.y / 4) if der else 0
		for q in orden:
			var i := q & 0xffff
			if dibujos < _cupo.x and gasto + _talla[i] <= _cupo.y:
				dibujos += 1
				gasto += _talla[i]
			else:
				_no_caben += 1
				m[i >> 6] &= ~(1 << (i & 63))
		# de las que se verian y no han cabido, un bulto con sus colores
		if der:
			var sin: Array[Derrumbes.Casa] = []
			for e in _bits(_se_veria, _trozos.size(), _trozos.size() + datos.edificios) if _no_caben > 0 else PackedInt32Array():
				var c := der.la_de(e)
				if not _faltan.has(e) and c.parece_casa and entra(c.cajon):
					for k: int in c.trozos:
						if (m[k >> 6] >> (k & 63)) & 1 == 0 and (_trozos[k] == null or _trozos[k].visibility_range_end == 0.0):
							sin.append(c)
							break
			der.pon_casas(sin)
	# solo los que cambian
	for w in hasta:
		_cambian[w] = m[w] ^ _vistos[w]
		_vistos[w] = m[w]
	for i in _bits(_cambian, 0, _trozos.size()):
		if _trozos[i]:
			_visto[i] = (m[i >> 6] >> (i & 63)) & 1
			_trozos[i].visible = _visto[i] == 1


## Lo que abarca la camara de lado a lado. Mirando a plomo, todo alrededor
func _encuadra(cam: Camera3D, rumbo: float) -> void:
	_rumbo_ojo = rumbo
	var t := get_viewport().get_visible_rect().size
	var medio := atan(tan(deg_to_rad(cam.fov) * 0.5) * t.x / maxf(t.y, 1.0))
	var lados := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	if is_finite(rumbo):
		for k in 2:
			var a := PI * 0.5 - minf(medio + (deg_to_rad(DE_MAS) if k == 0 else 0.0), PI * 0.5)
			lados[k * 2] = Vector2(sin(rumbo + a), -cos(rumbo + a))
			lados[k * 2 + 1] = Vector2(sin(rumbo - a), -cos(rumbo - a))
	_izq = lados[0]
	_der = lados[1]
	_izq0 = lados[2]
	_der0 = lados[3]
	_ojo2 = Vector2(cam.global_position.x, cam.global_position.z)


## Algo de esa caja cae en lo que abarca la camara, o (si no es `justo`) poco mas alla
func entra(caja: AABB, justo := false) -> bool:
	var e := caja.size * 0.5
	var c := Vector2(caja.position.x + e.x, caja.position.z + e.z) - _ojo2
	var a := _izq0 if justo else _izq
	var b := _der0 if justo else _der
	return c.dot(a) + absf(a.x) * e.x + absf(a.y) * e.z >= 0.0 and c.dot(b) + absf(b.x) * e.x + absf(b.y) * e.z >= 0.0


## Es de lo menudo, y desde ahi no se dibuja
func _de_lejos(i: int, ojo: Vector3, de_mas: float) -> bool:
	return _trozos[i] != null and _trozos[i].visibility_range_end > 0.0 and ojo.distance_to(_bultos[i].get_center()) > _trozos[i].visibility_range_end + de_mas


## Los numeros de los bits puestos, contando desde `de` y sin llegar a `hasta`
static func _bits(m: PackedInt64Array, de: int, hasta: int) -> PackedInt32Array:
	var l := PackedInt32Array()
	for w in range(de >> 6, ceili(hasta / 64.0)):
		var x := m[w]
		if x == 0:
			continue
		for b in 8:
			var o := (x >> (b * 8)) & 255
			if o == 0:
				continue
			for k in 8:
				if (o >> k) & 1 == 1:
					var i := w * 64 + b * 8 + k
					if i >= de and i < hasta:
						l.append(i - de)
	return l


## Los edificios que faltan y se verian: los de `m` y, por el hueco que dejan, otros. Suma a `m` lo que hay detras
func _por_los_huecos(m: PackedInt64Array) -> PackedInt32Array:
	var n := _trozos.size()
	var l := PackedInt32Array()
	var nuevos := PackedInt64Array()
	var hechos := PackedInt64Array()
	nuevos.resize(_palabras)
	hechos.resize(_palabras)
	var k := -1
	while k < l.size():
		if k >= 0:
			var fila := l[k] * _palabras
			for w in _palabras:
				m[w] |= _por[fila + w]
		var alguno := false
		for w in range(n >> 6, _palabras):
			nuevos[w] = m[w] & _que_faltan[w] & ~hechos[w]
			hechos[w] |= nuevos[w]
			alguno = alguno or nuevos[w] != 0
		if alguno:
			l.append_array(_bits(nuevos, n, n + datos.edificios))
		k += 1
	return l


## Un edificio (su numero en la tabla de vistas) ya no tapa, o vuelve a tapar. Lo llama Derrumbes
func falta(e: int, si: bool) -> void:
	var b := _trozos.size() + e
	if si:
		_faltan[e] = true
		_que_faltan[b >> 6] |= 1 << (b & 63)
	else:
		_faltan.erase(e)
		_que_faltan[b >> 6] &= ~(1 << (b & 63))
	_desde = PackedInt32Array([-2])


## De esos trozos hay un edificio mas (o, con -1, uno menos) que no tiene nada que dibujar
func va(trozos: PackedInt32Array, n: int) -> void:
	for i in trozos:
		_idos[i] += n
		var llenan: int = datos.llenos[i]
		if llenan > 0 and _idos[i] >= llenan:
			_sin_nada[i >> 6] |= 1 << (i & 63)
		else:
			_sin_nada[i >> 6] &= ~(1 << (i & 63))
	_desde = PackedInt32Array([-2])


## Aplasta contra esa pared los marcos y zocalos que la camara, metida en ella, veria por detras. `c` como lo da `corta`; cuanto, de 0 a 1
func aplasta(c: Dictionary, cuanto: float) -> void:
	if c.is_empty() or cuanto <= 0.0:
		if _pegado.w > 0.0:
			_pegado.w = 0.0
			_a_todos("pegado", _pegado)
		return
	var p: Vector3 = c["punto"]
	var n: Vector3 = c["normal"]
	var plano := Vector4(n.x, n.y, n.z, n.dot(p))
	if plano.distance_to(_pared) > 0.002:
		_pared = plano
		_a_todos("pared", plano)
	if absf(_pegado.w - cuanto) > 0.02 or p.distance_to(Vector3(_pegado.x, _pegado.y, _pegado.z)) > 0.5:
		_pegado = Vector4(p.x, p.y, p.z, cuanto)
		_a_todos("pegado", _pegado)


## En que barrio cae ese sitio, o "" si queda fuera de todos
static func barrio(p: Vector3) -> String:
	return actual.datos.barrio(p) if actual else ""


func _a_todos(que: String, cuanto: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(que, cuanto)


## Donde empieza en _ve la casilla de ese sitio, con un bit por trozo; TODO si cae fuera
func _ve_desde(p: Vector3, piso: int) -> int:
	if not _faltan.is_empty():
		var e := destrozos.derrumbes.hueco_en(p)
		if e >= 0:
			return HUECOS - e
	var x := floori((p.x - datos.suelo.position.x) / datos.lado)
	var z := floori((p.z - datos.suelo.position.y) / datos.lado)
	if x < 0 or z < 0 or x >= datos.ancho or z >= datos.fondo:
		return TODO
	return ((piso * datos.fondo + z) * datos.ancho + x) * _palabras


func _mat_suelo(b: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa_suelo.gdshader")
	var d := datos.ficha(b)
	mat.set_shader_parameter("suelo_a", _suelo(d[5]))
	mat.set_shader_parameter("suelo_b", _suelo(d[6]))
	mat.set_shader_parameter("metros", Vector2(METROS[d[5]], METROS[d[6]]))
	_de_isla(mat)
	if b != "":
		mat.set_shader_parameter("luz", load(datos.carpeta + b + "_suelo.png"))
	mat.set_shader_parameter("zona", Vector4(d[1], d[2], d[3] - d[1], d[4] - d[2]))
	return mat


func _mat_agua(b: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa_agua.gdshader")
	_de_isla(mat)
	var agua: Dictionary = luz_suya()["agua"]
	for q: String in agua:
		mat.set_shader_parameter(q, agua[q])
	var d := datos.ficha(b)
	if b != "":
		mat.set_shader_parameter("luz", load(datos.carpeta + b + "_suelo.png"))
	mat.set_shader_parameter("zona", Vector4(d[1], d[2], d[3] - d[1], d[4] - d[2]))
	return mat


## Las texturas del suelo son de todas las islas; las tablas de un barco, solo suyas
func _suelo(cual: String) -> Texture2D:
	var suya := datos.carpeta + cual + ".png"
	return load(suya if ResourceLoader.exists(suya) else IslaDatos.COMUN + cual + ".png")


## El campo y el mar que se pierden alrededor de los barrios
func _pon_alrededor() -> void:
	for que: Array in [[datos.fuera, 0.0, _mat_suelo("")], [datos.mar, datos.nivel_del_mar, _mat_agua("")]]:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		for r: Array in que[0]:
			for p: Vector2 in [Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])]:
				v.append(Vector3(p.x, que[1], p.y))
				n.append(Vector3.UP)
		if v.is_empty():
			continue
		var cara := []
		cara.resize(Mesh.ARRAY_MAX)
		cara[Mesh.ARRAY_VERTEX] = v
		cara[Mesh.ARRAY_NORMAL] = n
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cara)
		var m := MeshInstance3D.new()
		m.mesh = malla
		m.material_override = que[2]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(m)


## Pompas de jabon por la arboleda y alguna que se escapa a la plaza. Las mueve el sombreador
func _suelta_pompas() -> void:
	if datos.id != Islas.PRIMERA:
		return
	var azar := RandomNumberGenerator.new()
	azar.seed = 12
	var sitios: Array[Vector3] = []
	while sitios.size() < POMPAS:
		var p := Vector3(azar.randf_range(-16.0, 16.0), -0.6, azar.randf_range(21.0, 54.0) if sitios.size() < POMPAS - 4 else azar.randf_range(6.0, 18.0))
		if libre(p, 1.2):
			sitios.append(p)
	if sitios.is_empty():
		return
	var pompas := _pompas(sitios, azar)
	pompas.custom_aabb = AABB(Vector3(-18.0, -1.0, 4.0), Vector3(36.0, 11.0, 52.0))
	add_child(pompas)


func _pompas(sitios: Array[Vector3], azar: RandomNumberGenerator) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = sitios.size()
	for i in sitios.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * azar.randf_range(0.28, 0.95)), sitios[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa_pompa.gdshader")
	n.material_override = mat
	return n


## Lo que no se ve al empezar, dibujado una vez en la carga para que no de un tiron al llegar
func muestra(padre: Node3D) -> void:
	var p := _pompas([Vector3.ZERO] as Array[Vector3], RandomNumberGenerator.new())
	padre.add_child(p)
	var agua := MeshInstance3D.new()
	agua.mesh = PlaneMesh.new()
	agua.material_override = _mat_agua("")
	agua.rotation.x = PI * 0.5
	padre.add_child(agua)
	heridas.muestra(padre)


## Material del cielo de la isla en la que se esta, para el entorno de la escena: hay que volver a pedirlo al cambiar de isla
static func cielo() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa_cielo.gdshader")
	if actual == null or actual.datos.id == Islas.PRIMERA:
		mat.set_shader_parameter("fondo", load(IslaDatos.COMUN + "fondo.png"))
		return mat
	# en las islas no hay arboleda al sur: con troncos y copas lisos, ese lado es luz de tarde sobre el mar
	var m := actual.luz_suya()
	mat.set_shader_parameter("fondo", load("res://islas/%s.png" % m["fondo"]))
	for q: String in m["cielo"]:
		mat.set_shader_parameter(q, m["cielo"][q])
	return mat


# ---------------------------------------------------------------- choques

func _choques() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = CAPA_PAREDES
	cuerpo.collision_mask = 0
	add_child(cuerpo)
	for c: Array in datos.cajas:
		_cajas.append(PackedFloat32Array([c[0], c[1], c[2], c[3], cos(c[4]), sin(c[4]), c[5]]))
		var f := BoxShape3D.new()
		f.size = Vector3(c[2] * 2.0, c[5] + 1.0, c[3] * 2.0)
		_forma(cuerpo, f, Transform3D(Basis(Vector3.UP, c[4]), Vector3(c[0], (c[5] - 1.0) * 0.5, c[1])))
		var ancho := absf(c[2] * cos(c[4])) + absf(c[3] * sin(c[4]))
		var fondo := absf(c[2] * sin(c[4])) + absf(c[3] * cos(c[4]))
		_apunta(_cajas.size() - 1, Rect2(c[0] - ancho, c[1] - fondo, ancho * 2.0, fondo * 2.0))
	for c: Array in datos.cilindros:
		_cilindros.append(PackedFloat32Array(c))
		var f := CylinderShape3D.new()
		f.radius = c[2]
		f.height = c[3] + 1.0
		_forma(cuerpo, f, Transform3D(Basis.IDENTITY, Vector3(c[0], (c[3] - 1.0) * 0.5, c[1])))
		_apunta(_cajas.size() + _cilindros.size() - 1, Rect2(c[0] - c[2], c[1] - c[2], c[2] * 2.0, c[2] * 2.0))
	var m := Muralla.new()
	m.name = "Muralla"
	m.casa = self
	add_child(m)
	muralla = m
	for v: Array in datos.vuelos:
		_vuelos.append(AABB(Vector3(v[0] - v[2], v[4], v[1] - v[3]), Vector3(v[2] * 2.0, v[5] - v[4], v[3] * 2.0)).grow(OJO * 0.7))


func _forma(cuerpo: StaticBody3D, f: Shape3D, donde: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = f
	c.transform = donde
	cuerpo.add_child(c)
	_formas.append(c)


func _apunta(i: int, r: Rect2) -> void:
	if i >= _zonas.size():
		_zonas.append(r)
		_sobran.append(0)
	for x in range(floori(r.position.x / CASILLA), floori(r.end.x / CASILLA) + 1):
		for z in range(floori(r.position.y / CASILLA), floori(r.end.y / CASILLA) + 1):
			var k := Vector2i(x, z)
			if not _indice.has(k):
				_indice[k] = PackedInt32Array()
			_indice[k].append(i)


## Lo han roto en este paso: los ataques que atraviesan ya no cuentan con el. Para lo demas sigue ahi hasta que acabe
func sobra(i: int) -> void:
	_sobran[i] = 1
	_hay_sobras = true


## Ese choque desaparece: ni para, ni tapa, ni se rodea
func quita_choque(i: int) -> void:
	_sobran[i] = 0
	_formas[i].disabled = true
	var r := _zonas[i]
	for x in range(floori(r.position.x / CASILLA), floori(r.end.x / CASILLA) + 1):
		for z in range(floori(r.position.y / CASILLA), floori(r.end.y / CASILLA) + 1):
			var l: PackedInt32Array = _indice[Vector2i(x, z)]
			var k := l.find(i)
			if k >= 0:
				l.remove_at(k)
				_indice[Vector2i(x, z)] = l


func pon_choque(i: int) -> void:
	_formas[i].disabled = false
	_apunta(i, _zonas[i])


## Ese choque baja a esa altura, o vuelve a la suya: unos escombros por los que no se pasa, pero que ya no tapan ni paran un tiro alto. A quien anda lo sigue parando entero:
## ni saltando se sale de la isla por encima
func rebaja(i: int, alto := INF) -> void:
	if i < _cajas.size():
		_cajas[i][6] = minf(datos.cajas[i][5], alto)
	else:
		_cilindros[i - _cajas.size()][3] = minf(datos.cilindros[i - _cajas.size()][3], alto)


## Numeros de los obstaculos que hay en ese rectangulo, sin repetir
func _cercanos(x0: float, z0: float, x1: float, z1: float) -> PackedInt32Array:
	var c0 := floori(x0 / CASILLA)
	var c1 := floori(x1 / CASILLA)
	var f0 := floori(z0 / CASILLA)
	var f1 := floori(z1 / CASILLA)
	if c0 == c1 and f0 == f1:   # lo normal en un disparo: lo que avanza en un paso cabe en una casilla
		return _indice.get(Vector2i(c0, f0), _nadie)
	var vistos := PackedInt32Array()
	for x in range(c0, c1 + 1):
		for z in range(f0, f1 + 1):
			for i: int in _indice.get(Vector2i(x, z), _nadie):
				if not vistos.has(i):
					vistos.append(i)
	return vistos


## Primer punto en que algo de ese radio que va de `a` a `b` toca una pared: {} o {"punto", "normal"}, como en Barrera.corta.
## `punto` esta en la pared; el centro de lo que choca queda en punto + normal * radio. Lo que sale de pegado a una pared no choca con ella
func corta(a: Vector3, b: Vector3, radio: float, sin_sobras := false) -> Dictionary:
	var c := _choque(a, b, radio, sin_sobras)
	if c.w > 1.0:
		return {}
	var n := Vector3(c.x, c.y, c.z)
	return {"punto": a.lerp(b, c.w) - n * radio, "normal": n}


## Hay una pared entre esos dos puntos
func tapa(a: Vector3, b: Vector3, radio := 0.1) -> bool:
	return _choque(a, b, radio).w <= 1.0


## Normal en xyz y, en w, la parte del tramo recorrida hasta tocar (2 si no toca nada)
func _choque(a: Vector3, b: Vector3, radio: float, sin_sobras := false) -> Vector4:
	var mejor := Vector4(0.0, 0.0, 0.0, 2.0)
	sin_sobras = sin_sobras and _hay_sobras
	for i: int in _cercanos(minf(a.x, b.x) - radio, minf(a.z, b.z) - radio, maxf(a.x, b.x) + radio, maxf(a.z, b.z) + radio):
		if sin_sobras and _sobran[i] == 1:
			continue
		var c := _con_caja(_cajas[i], a, b, radio) if i < _cajas.size() else _con_cilindro(_cilindros[i - _cajas.size()], a, b, radio)
		if c.w < mejor.w:
			mejor = c
			cual = i
	return mejor


func _con_caja(c: PackedFloat32Array, a: Vector3, b: Vector3, radio: float) -> Vector4:
	var nada := Vector4(0.0, 0.0, 0.0, 2.0)
	# en los ejes de la caja: x a lo ancho, z a lo hondo
	var dx := a.x - c[0]
	var dz := a.z - c[1]
	var p := Vector3(dx * c[4] - dz * c[5], a.y, dx * c[5] + dz * c[4])
	dx = b.x - a.x
	dz = b.z - a.z
	var d := Vector3(dx * c[4] - dz * c[5], b.y - a.y, dx * c[5] + dz * c[4])
	var fuera := Vector3(signf(p.x) * maxf(absf(p.x) - c[2], 0.0), maxf(p.y - c[6], 0.0), signf(p.z) * maxf(absf(p.z) - c[3], 0.0))
	var n := Vector3.ZERO
	var t := 0.0
	if fuera == Vector3.ZERO:   # el centro ya esta dentro: por la cara mas cercana
		n = Vector3(signf(p.x), 0.0, 0.0) if c[2] - absf(p.x) < c[3] - absf(p.z) else Vector3(0.0, 0.0, signf(p.z))
		if d.dot(n) > 0.0:      # lo que estalla en la pared tambien da a los de fuera
			return nada
	elif fuera.length_squared() < radio * radio:
		n = fuera.normalized()
		if d.dot(n) >= 0.0:
			return nada
	else:
		var sale := 1.0
		for e in 3:
			var tope: float = [c[2], c[6], c[3]][e] + radio
			var bajo := -INF if e == 1 else -tope
			if absf(d[e]) < 1e-7:
				if p[e] > tope or p[e] < bajo:
					return nada
				continue
			var t0 := ((bajo if d[e] > 0.0 else tope) - p[e]) / d[e]
			var t1 := ((tope if d[e] > 0.0 else bajo) - p[e]) / d[e]
			if t0 > t:
				t = t0
				n = Vector3.ZERO
				n[e] = -signf(d[e])
			sale = minf(sale, t1)
			if t > sale:
				return nada
		# en los cantos lo que choca es redondo: avanza a saltos de lo que falta para tocar
		var q := p + d * t
		if int(absf(q.x) > c[2] + 0.001) + int(absf(q.z) > c[3] + 0.001) + int(q.y > c[6] + 0.001) > 1:
			var largo := d.length()
			var s := t * largo
			n = Vector3.ZERO
			while s <= sale * largo:
				q = p + d * (s / largo)
				fuera = Vector3(signf(q.x) * maxf(absf(q.x) - c[2], 0.0), maxf(q.y - c[6], 0.0), signf(q.z) * maxf(absf(q.z) - c[3], 0.0))
				var falta := fuera.length() - radio
				if falta < 0.004:
					n = fuera.normalized()
					t = s / largo
					break
				s += maxf(falta, 0.01)
			if n == Vector3.ZERO:
				return nada
	return Vector4(n.x * c[4] + n.z * c[5], n.y, n.z * c[4] - n.x * c[5], t)


## Normal en xy y parte del tramo en z (2 si no lo toca) contra un circulo en el origen
func _con_circulo(p: Vector2, d: Vector2, r: float) -> Vector3:
	var aa := d.length_squared()
	var bb := p.dot(d)
	var cc := p.length_squared() - r * r
	if cc <= 0.0:
		return Vector3(2.0, 0.0, 2.0) if bb >= 0.0 else Vector3(p.normalized().x, p.normalized().y, 0.0)
	var k := bb * bb - aa * cc
	if aa < 1e-12 or k < 0.0 or bb >= 0.0:
		return Vector3(0.0, 0.0, 2.0)
	var t := (-bb - sqrt(k)) / aa
	var n := (p + d * t).normalized()
	return Vector3(n.x, n.y, t)


func _con_cilindro(c: PackedFloat32Array, a: Vector3, b: Vector3, radio: float) -> Vector4:
	var nada := Vector4(0.0, 0.0, 0.0, 2.0)
	var p := Vector2(a.x - c[0], a.z - c[1])
	var d := Vector2(b.x - a.x, b.z - a.z)
	if p.length() < c[2] and a.y < c[3]:
		var m := p.normalized() if p.length() > 0.001 else Vector2.RIGHT
		return nada if d.dot(m) > 0.0 else Vector4(m.x, 0.0, m.y, 0.0)
	var r := _con_circulo(p, d, c[2] + radio)
	if r.z <= 1.0:
		var largo := a.distance_to(b)
		var s := r.z * largo
		while s <= largo:   # el canto de arriba tambien es redondo
			var q := p + d * (s / largo)
			var y := a.y + (b.y - a.y) * s / largo
			var fuera := Vector2(q.length() - c[2], maxf(y - c[3], 0.0))
			if fuera.y == 0.0 or fuera.max(Vector2.ZERO).length() < radio + 0.004:
				var m := q.normalized() * maxf(fuera.x, 0.0)
				var n := Vector3(m.x, fuera.y, m.y).normalized() if m != Vector2.ZERO or fuera.y > 0.0 else Vector3(q.x, 0.0, q.y).normalized()
				return Vector4(n.x, n.y, n.z, s / largo)
			if q.dot(d) > 0.0 and q.length() > c[2] + radio:
				break
			s += maxf(fuera.max(Vector2.ZERO).length() - radio, 0.01)
		return nada
	# por arriba: cae sobre la tapa
	if a.y > c[3] + radio and b.y < c[3] + radio:
		var t := (c[3] + radio - a.y) / (b.y - a.y)
		if (p + d * t).length() < c[2] + radio:
			return Vector4(0.0, 1.0, 0.0, t)
	return nada


## Distancia en el suelo hasta el obstaculo mas cercano, negativa dentro. Mira solo a `hasta` metros
func _despejado(p: Vector3, hasta: float) -> float:
	var falta := hasta
	for i: int in _cercanos(p.x - hasta, p.z - hasta, p.x + hasta, p.z + hasta):
		if i < _cajas.size():
			var c := _cajas[i]
			var dx := p.x - c[0]
			var dz := p.z - c[1]
			var q := Vector2(absf(dx * c[4] - dz * c[5]) - c[2], absf(dx * c[5] + dz * c[4]) - c[3])
			falta = minf(falta, q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0))
		else:
			var c := _cilindros[i - _cajas.size()]
			falta = minf(falta, Vector2(p.x - c[0], p.z - c[1]).length() - c[2])
	return falta


## Metros cuadrados por los que se anda
func pisable() -> float:
	return _dentro.count(1) * datos.celda * datos.celda


## Ahi cabe alguien de ese radio: ni toca una pared ni esta fuera de la villa
func libre(p: Vector3, radio: float) -> bool:
	var k := _celda(p)
	if k.x < 0 or k.y < 0 or k.x >= _celdas.x or k.y >= _celdas.y or _dentro[k.y * _celdas.x + k.x] == 0:
		return false
	return _despejado(p, radio + 0.01) >= radio


## El sitio libre mas cercano a ese punto, a su misma altura
func sitio_libre(p: Vector3, radio: float) -> Vector3:
	if libre(p, radio):
		return p
	var r := 0.0
	while r < 60.0:
		r += 0.12 if r < 3.0 else 0.4
		var n := clampi(int(TAU * r / 0.25), 12, 90)
		var mejor := p
		var hueco := -1.0
		for i in n:
			var a := TAU * i / n
			var q := p + Vector3(sin(a), 0.0, cos(a)) * r
			if libre(q, radio):
				var h := _despejado(q, radio + 0.6)
				if h > hueco:
					hueco = h
					mejor = q
		if hueco >= 0.0:
			return mejor
	return Vector3(0.0, p.y, 0.0)


## Alguien puede acabar dentro de una casa (lo arrastran, lo empuja una barrera, vuelve atras en el tiempo): sale por donde este mas cerca
func _physics_process(_dt: float) -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var l := n as Luchador
		if l is Bot and (l as Bot)._dormido:
			continue
		var cabe := l.radio * 0.8   # algo menos que el cuerpo: rozar una pared no cuenta
		if not libre(l.global_position, cabe):
			l.global_position = sitio_libre(l.global_position, l.radio)


# ---------------------------------------------------------------- caminos

func _celda(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - datos.suelo.position.x) / datos.celda), floori((p.z - datos.suelo.position.y) / datos.celda))


func _caminos() -> void:
	_dentro0 = Marshalls.base64_to_raw(datos.dentro).decompress(_celdas.x * _celdas.y, FileAccess.COMPRESSION_DEFLATE)
	_dentro = _dentro0.duplicate()
	var anda := Marshalls.base64_to_raw(datos.anda).decompress(_celdas.x * _celdas.y, FileAccess.COMPRESSION_DEFLATE)
	_anda0 = anda
	_ruta.region = Rect2i(Vector2i.ZERO, _celdas)
	_ruta.cell_size = Vector2.ONE * datos.celda
	_ruta.offset = datos.suelo.position + Vector2.ONE * datos.celda * 0.5
	_ruta.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_ruta.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_ruta.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_ruta.update()
	for z in _celdas.y:      # por tiras: de una en una serian doscientas mil llamadas
		var fila := z * _celdas.x
		var x := 0
		while x < _celdas.x:
			var sigue := anda.find(1 - anda[fila + x], fila + x)
			var fin := _celdas.x if sigue < 0 else mini(sigue - fila, _celdas.x)
			if anda[fila + x] == 0:
				_ruta.fill_solid_region(Rect2i(x, z, fin - x, 1))
			x = fin


## Falta un choque: ya se puede pisar donde estaba (o, con `si` a false, vuelve a ser como era). Los caminos se abren luego, celda a celda (abre_celda)
func pisa(i: int, si := true) -> void:
	var r := _zonas[i].grow(0.75)
	var a := _celda(Vector3(r.position.x, 0.0, r.position.y)).clamp(Vector2i.ZERO, _celdas - Vector2i.ONE)
	var b := _celda(Vector3(r.end.x, 0.0, r.end.y)).clamp(Vector2i.ZERO, _celdas - Vector2i.ONE)
	if si and _en_la_orilla(r):
		_pisa_desde_tierra(a, b)
		return
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			_dentro[z * _celdas.x + x] = 1 if si else _dentro0[z * _celdas.x + x]


## Hay cerca un choque de los que cierran la orilla de una isla: los reconoce por su medida, que es la de costa.py en el generador
func _en_la_orilla(r: Rect2) -> bool:
	for i in _cercanos(r.position.x, r.position.y, r.end.x, r.end.y):
		if i < _cajas.size() and absf(_cajas[i][6] - 0.9) < 0.001 and absf(_cajas[i][3] - 0.35) < 0.001:
			return true
	return false


## Junto a la orilla no vale todo el rectangulo, que cae en parte en el agua: solo aquello a lo que se llega desde lo que ya se pisaba, sin cruzar ningun choque
func _pisa_desde_tierra(a: Vector2i, b: Vector2i) -> void:
	var cola: Array[Vector2i] = []
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _dentro[z * _celdas.x + x] == 1:
				cola.append(Vector2i(x, z))
	while not cola.is_empty():
		var q: Vector2i = cola.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var p := q + d
			if p.x < a.x or p.x > b.x or p.y < a.y or p.y > b.y or _dentro[p.y * _celdas.x + p.x] == 1:
				continue
			var c := _ruta.get_point_position(p)
			if _despejado(Vector3(c.x, 0.0, c.y), 0.1) > 0.0:
				_dentro[p.y * _celdas.x + p.x] = 1
				cola.append(p)


## Celdas que ocupaba ese choque con su holgura y por las que antes no se andaba
func celdas_de(i: int) -> PackedInt32Array:
	var l := PackedInt32Array()
	var r := _zonas[i].grow(HUECO)
	var a := _celda(Vector3(r.position.x, 0.0, r.position.y)).clamp(Vector2i.ZERO, _celdas - Vector2i.ONE)
	var b := _celda(Vector3(r.end.x, 0.0, r.end.y)).clamp(Vector2i.ZERO, _celdas - Vector2i.ONE)
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _anda0[z * _celdas.x + x] == 0:
				l.append(z * _celdas.x + x)
	return l


## Si ahora cabe alguien ahi y se llega desde al lado, los caminos pueden pasar. Devuelve si la ha abierto. Lo segundo es por el mar: lo que se rompe junto a la
## orilla tiene celdas al otro lado del choque que la cierra, y sin mirarlo se abria el agua entera
func abre_celda(k: int) -> bool:
	if k < 0 or k >= _anda0.size() or _anda0[k] == 1:
		return false
	var q := Vector2i(k % _celdas.x, k / _celdas.x)
	if not _ruta.is_point_solid(q):
		return false
	if not ((q.x > 0 and _dentro[k - 1] == 1) or (q.x < _celdas.x - 1 and _dentro[k + 1] == 1) or (q.y > 0 and _dentro[k - _celdas.x] == 1) or (q.y < _celdas.y - 1 and _dentro[k + _celdas.x] == 1)):
		return false
	var p := _ruta.get_point_position(q)
	if _despejado(Vector3(p.x, 0.0, p.y), HUECO + 0.01) < HUECO:
		return false
	_ruta.set_point_solid(q, false)
	for z in range(maxi(q.y - 1, 0), mini(q.y + 2, _celdas.y)):
		for x in range(maxi(q.x - 1, 0), mini(q.x + 2, _celdas.x)):
			_dentro[z * _celdas.x + x] = 1
	_rutas.clear()
	return true


func vecinas(k: int) -> PackedInt32Array:
	return PackedInt32Array([k - 1, k + 1, k - _celdas.x, k + _celdas.x])


## Esas celdas, como el primer dia
func cierra_celdas(l: PackedInt32Array) -> void:
	for k in l:
		_ruta.set_point_solid(Vector2i(k % _celdas.x, k / _celdas.x), _anda0[k] == 0)
		for z in range(maxi(k / _celdas.x - 1, 0), mini(k / _celdas.x + 2, _celdas.y)):
			for x in range(maxi(k % _celdas.x - 1, 0), mini(k % _celdas.x + 2, _celdas.x)):
				_dentro[z * _celdas.x + x] = _dentro0[z * _celdas.x + x]
	_rutas.clear()


## Celda por la que se puede andar mas cercana a ese punto
func _celda_libre(p: Vector3) -> Vector2i:
	var k := _celda(p).clamp(Vector2i.ZERO, _celdas - Vector2i.ONE)
	for r in 12:
		var mejor := Vector2i(-1, -1)
		var lejos := INF
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r:
					continue
				var q := k + Vector2i(x, z)
				if _ruta.is_in_boundsv(q) and not _ruta.is_point_solid(q):
					var d := _ruta.get_point_position(q).distance_squared_to(Vector2(p.x, p.z))
					if d < lejos:
						lejos = d
						mejor = q
		if mejor.x >= 0:
			return mejor
	return Vector2i(-1, -1)


## Punto hacia el que hay que andar en linea recta para llegar de `desde` a `hasta` rodeando las paredes.
## Es `hasta` si no hay nada en medio; si no, la siguiente esquina
func camino(desde: Vector3, hasta: Vector3) -> Vector3:
	var alto := Vector3.UP * 0.5
	if not tapa(desde + alto, hasta + alto, HOLGURA):
		return hasta
	var a := _celda_libre(desde)
	var b := _celda_libre(hasta)
	if a.x < 0 or b.x < 0:
		return hasta
	var clave := Vector4i(a.x, a.y, b.x, b.y)
	if not _rutas.has(clave):
		if _rutas.size() > 400:
			_rutas.clear()
		_rutas[clave] = _ruta.get_point_path(a, b)
	var r: PackedVector2Array = _rutas[clave]
	if r.size() < 2:
		return hasta
	# la mas lejana a la que se llega en linea recta
	for i in range(mini(r.size() - 1, 26), 1, -1):
		var p := Vector3(r[i].x, desde.y, r[i].y)
		if not tapa(desde + alto, p + alto, HOLGURA):
			return p
	return Vector3(r[1].x, desde.y, r[1].y)


# ---------------------------------------------------------------- camara

## Metros que puede alejarse la camara desde `foco` hacia `pos` sin meterse en una pared ni en un toldo.
## x: lo que cabe de verdad; y: lo que conviene, que empieza a acortarse antes de que una esquina se cruce
func vista(foco: Vector3, pos: Vector3) -> Vector2:
	var largo := foco.distance_to(pos)
	var duro := minf(1.0, _choque(foco, pos, OJO).w)
	for v in _vuelos:
		if v.has_point(foco):
			continue
		var q: Variant = v.intersects_segment(foco, pos)
		if q != null:
			duro = minf(duro, foco.distance_to(q) / maxf(largo, 0.001))
	var ancho := minf(duro, _choque(foco, pos, OJO_ANCHO).w)
	return Vector2(duro, maxf(ancho, minf(duro, 0.35))) * largo
