class_name Destrozos
extends Node3D
## Lo que se rompe del pueblo. Cada barril, puesto, farola o valla es un objeto de VillaRompible, con su aguante. Si a un ataque le llega la fuerza, el objeto
## salta en sus piezas y deja el paso libre; al rato, cuando nadie lo mira, vuelve a estar como nuevo. Las paredes y el suelo no se rompen de verdad:
## quedan heridos (Heridas), y siguen parando lo mismo.
## Los objetos no son nodos: estan en la malla del pueblo, y sus piezas las mueve el sombreador (villa_piezas.gdshaderinc) con dos imagenes, una fija con
## las piezas y otra pequena con lo que le ha pasado a cada objeto. Romper algo no cuesta ni una llamada de dibujo.
## Avisan Choque (lo que vuela, en cada paso, y lo que hiere de golpe), Muralla (lo que da en una pared) y Explosion.

signal roto(objeto: int)

enum De { BARRO, MADERA, TELA, HIERRO, PIEDRA, PLANTA, SACO, HUYE }
enum { ENTERO, ROTO, REHACIENDO }
enum { X, Z, EX, EZ, RADIO, BASE, ALTO, AGUANTE, DE, TROZO, PIEZA, PIEZAS, SECO, NOMBRE, COLOR }     ## los campos de VillaRompible.OBJETOS

const CASILLA := 4.0
const NI_CASO := 0.28         ## un golpe de menos que esta parte del aguante no le hace nada
const OLVIDA := 480           ## pasos sin golpes tras los que lo encajado deja de contar
const CADA := 15              ## pasos entre dos golpes del mismo ataque a la misma cosa: lo que se mantiene no rompe todo al instante
const SIGUE := 1.6            ## con tantas veces la fuerza que hace falta, el ataque rompe lo que tiene delante y no se para
const VUELVE := 40.0          ## segundos hasta recomponerse, si nadie lo mira
const HARTO := 22.0           ## segundos de mas que espera a que no lo miren. Despues se recompone a la vista
const REHACE := 0.9           ## lo que tarda en hacerlo. El mismo que en villa_piezas.gdshaderinc
const QUIETAS := 4.0          ## segundos tras los que ya no se mueve ninguna pieza
const LEJOS := 45.0           ## a partir de aqui da igual que lo miren
const CELDAS := 40            ## las que se miran en cada paso para abrir caminos
const BOLSA := 400            ## celdas que se pueden abrir, como mucho, al romper algo
const ANCHO := 512
const POLVO := 40

static var actual: Destrozos

var casa: Escenario
var rotos: Array[int] = []            ## los que ahora no estan enteros
var cuenta := 0                       ## rotos desde el principio

var _d := PackedFloat32Array()
var _n := VillaRompible.CAMPOS
var _estado := PackedByteArray()
var _lleva := PackedFloat32Array()    ## lo encajado hasta ahora
var _golpe := PackedInt32Array()      ## paso del ultimo golpe
var _clave := PackedInt64Array()      ## y de que ataque era
var _cuando := PackedFloat32Array()
var _choques: Array[PackedInt32Array] = []
var _duenos := {}                     ## choque -> los objetos de los que es
var _encima := {}                     ## objeto -> los que se apoyan en el
var _mapa := {}                       ## casilla -> objetos
var _abiertas := {}                   ## objeto -> celdas que se han abierto al romperlo
var _por_mirar: Array[Vector2i] = []  ## (objeto, celda) por abrir
var _por_quitar: Array[int] = []      ## choques que se van al acabar el paso
var _heridos := {}                    ## trozo -> cuantos objetos rotos tiene
var _de_serie := {}                   ## trozo -> su material de siempre
var _materiales := {}                 ## barrio -> material de los trozos con algo roto
var _reloj := 1.0
var _mueve_hasta := 0.0
var _imagen: Image
var _textura: ImageTexture
var _piezas: ImageTexture
var _sucia := false
var _polvo: Explosion.Nube
var _pared_antes := {}                ## ataque -> [paso, punto] de su ultima marca en una pared


func _enter_tree() -> void:
	actual = self


func _exit_tree() -> void:
	if actual == self:
		actual = null


func _ready() -> void:
	process_physics_priority = 101      # despues de Choque y de Escenario
	_lee()
	_piezas = ImageTexture.create_from_image(Image.create_from_data(VillaRompible.ANCHO, VillaRompible.FILAS, false, Image.FORMAT_RGBAH,
		_crudo(VillaRompible.PIEZAS, VillaRompible.ANCHO * VillaRompible.FILAS * 8)))
	_imagen = Image.create_empty(ANCHO, ceili(VillaRompible.CUANTOS * 2.0 / ANCHO), false, Image.FORMAT_RGBAF)
	_textura = ImageTexture.create_from_image(_imagen)
	_polvo = Explosion.Nube.crea(self, Vector3.ZERO, POLVO, 3.4, 0.7)
	_polvo.custom_aabb = AABB(Vector3(-500.0, -20.0, -500.0), Vector3(1000.0, 90.0, 1000.0))
	_polvo._pintura.set_shader_parameter("humo", Color(0.86, 0.83, 0.79))
	_polvo._pintura.set_shader_parameter("humo_sombra", Color(0.70, 0.67, 0.70))
	_polvo._pintura.set_shader_parameter("tinta", Color(0.46, 0.44, 0.56))
	_polvo.visible = false


static func _crudo(s: String, n: int) -> PackedByteArray:
	return Marshalls.base64_to_raw(s).decompress(n, FileAccess.COMPRESSION_DEFLATE)


func _lee() -> void:
	var n := VillaRompible.CUANTOS
	_d = _crudo(VillaRompible.OBJETOS, n * _n * 4).to_float32_array()
	_estado.resize(n)
	_lleva.resize(n)
	_golpe.resize(n)
	_golpe.fill(-99999)
	_clave.resize(n)
	_cuando.resize(n)
	_choques.resize(n)
	for i in n:
		_choques[i] = PackedInt32Array()
	var c := _crudo(VillaRompible.CHOQUES, VillaRompible.N_CHOQUES * 8).to_int32_array()
	for i in VillaRompible.N_CHOQUES:
		_choques[c[i * 2]].append(c[i * 2 + 1])
		if not _duenos.has(c[i * 2 + 1]):
			_duenos[c[i * 2 + 1]] = PackedInt32Array()
		_duenos[c[i * 2 + 1]].append(c[i * 2])
	c = _crudo(VillaRompible.ENCIMA, VillaRompible.N_ENCIMA * 8).to_int32_array()
	for i in VillaRompible.N_ENCIMA:
		if not _encima.has(c[i * 2]):
			_encima[c[i * 2]] = PackedInt32Array()
		_encima[c[i * 2]].append(c[i * 2 + 1])
	for o in n:
		var b := o * _n
		var ax := absf(_d[b + EX]) + _d[b + RADIO]
		var az := absf(_d[b + EZ]) + _d[b + RADIO]
		for x in range(floori((_d[b] - ax) / CASILLA), floori((_d[b] + ax) / CASILLA) + 1):
			for z in range(floori((_d[b + Z] - az) / CASILLA), floori((_d[b + Z] + az) / CASILLA) + 1):
				var k := Vector2i(x, z)
				if not _mapa.has(k):
					_mapa[k] = PackedInt32Array()
				_mapa[k].append(o)


# ---------------------------------------------------------------- cuanto rompe cada ataque

## Cuanto rompe un ataque segun su poder (0 un golpe corriente, 12 lo mejor de la mejor fruta) y la puntuacion de quien lo lanza (1 a 1000).
## Un punetazo de raso, 1; lo mas fuerte de una fruta 10 recien comida, 12; en manos de un almirante, 22; de un dios, 23
static func fuerza(poder: int, poderio: int) -> float:
	return (1.5 + maxi(poder, 0)) * (0.35 + 0.45 * log(maxf(poderio, 1.0)) / log(10.0))


## La de algo que no lleva ficha: lo que da de si quien lo lanza, con su fruta o con sus manos
static func fuerza_de(de: Luchador, ficha: Choque.Ataque = null) -> float:
	if ficha != null:
		return fuerza(ficha.poder, ficha.poderio)
	if de == null or not is_instance_valid(de):
		return 0.0
	var nivel := de.temple
	var j := de as Jugador
	if j != null and j.repertorio.modo == Repertorio.Modo.FRUTA and j.repertorio.id_fruta != "":
		nivel = maxi(nivel, int(Frutas.PODER[j.repertorio.id_fruta]) - 1)
	return fuerza(nivel, de.poderio())


func nombre(o: int) -> String:
	return VillaRompible.NOMBRES[int(_d[o * _n + NOMBRE])]


func centro(o: int) -> Vector3:
	var b := o * _n
	return Vector3(_d[b], (_d[b + BASE] + _d[b + ALTO]) * 0.5, _d[b + Z])


func entero(o: int) -> bool:
	return _estado[o] == ENTERO


# ---------------------------------------------------------------- quien da a que

## Los enteros que toca algo de ese radio que va de `a` a `b`, en planta, entre esas alturas
func _cerca(a: Vector2, b: Vector2, r: float, bajo: float, alto: float) -> Array[int]:
	var l: Array[int] = []
	for x in range(floori((minf(a.x, b.x) - r) / CASILLA), floori((maxf(a.x, b.x) + r) / CASILLA) + 1):
		for z in range(floori((minf(a.y, b.y) - r) / CASILLA), floori((maxf(a.y, b.y) + r) / CASILLA) + 1):
			for o: int in _mapa.get(Vector2i(x, z), PackedInt32Array()):
				var q := o * _n
				if _estado[o] != ENTERO or _d[q + BASE] > alto or _d[q + ALTO] < bajo or o in l:
					continue
				var c := Vector2(_d[q], _d[q + Z])
				var e := Vector2(_d[q + EX], _d[q + EZ])
				var par := Geometry2D.get_closest_points_between_segments(a, b, c - e, c + e)
				var suma := r + _d[q + RADIO]
				if par[0].distance_squared_to(par[1]) < suma * suma:
					l.append(o)
	return l


## Hay una pared de verdad entre ese punto y el objeto. Lo que tambien se rompe no cuenta
func _tapado(o: int, desde: Vector3) -> bool:
	var c := casa.corta(desde, centro(o), 0.0)
	return not c.is_empty() and not _duenos.has(casa.cual)


## Lo que ha volado en este paso. Lo llama Choque
func pasan(ataques: Array[Choque.Ataque]) -> void:
	for x in ataques:
		if x.vivo and x.clase == Choque.VUELA:
			hiere(x)


## Un ataque pasa por ahi, o hiere en este instante
func hiere(x: Choque.Ataque) -> void:
	var paso := Engine.get_physics_frames()
	if x.rompio == paso:
		return
	x.rompio = paso
	var f := fuerza(x.poder, x.poderio)
	var disco := x.forma == Choque.ARCO or x.a.distance_squared_to(x.b) < 0.0004
	var ancho := x.radio > 1.0
	for o in _cerca(x.a, x.a if x.forma == Choque.ARCO else x.b, x.radio, x.bajo - 0.2, x.alto + 0.2):
		var c := centro(o)
		var fuera := Vector2(c.x, c.z) - x.a
		if x.forma == Choque.ARCO and fuera.dot(x.b) < fuera.length() * x.coseno - _d[o * _n + RADIO] - 0.25:
			continue
		if ancho and _tapado(o, Vector3(x.a.x, clampf(x.bajo + 0.9, 0.6, 2.5), x.a.y)):
			continue
		var va := fuera if disco else x.b - x.a
		golpea(o, f, Vector3(va.x, 0.0, va.y).normalized(), x.get_instance_id())
	if disco and x.forma == Choque.TRAMO and x.bajo < 0.5 and x.radio >= 1.2:
		_retumba(Vector3(x.a.x, 0.0, x.a.y), x.radio, f, x.get_instance_id())


## Explosion suelta. La fuerza baja hacia el borde
func estalla(punto: Vector3, radio: float, de: Luchador) -> void:
	var f := fuerza_de(de) * 1.15
	var p := Vector2(punto.x, punto.z)
	for o in _cerca(p, p, radio, punto.y - radio, punto.y + radio):
		if _tapado(o, punto + Vector3.UP * 0.6):
			continue
		var c := centro(o)
		var fuera := Vector3(c.x - punto.x, 0.0, c.z - punto.z)
		golpea(o, f * (1.0 - 0.5 * clampf(fuera.length() / radio, 0.0, 1.0)), fuera.normalized())
	if punto.y < radio * 0.5:
		_retumba(punto, radio, f, 0)


## Un ataque ha dado en ese choque del pueblo. Devuelve si lo ha roto y le sobra fuerza para seguir. Lo llama Muralla
func da_en(cual: int, c: Dictionary, hacia: Vector3, de: Luchador, ficha: Choque.Ataque) -> bool:
	var f := fuerza_de(de, ficha)
	if not _duenos.has(cual):
		_marca(c, f, hacia, ficha)
		return false
	var p: Vector3 = c["punto"]
	var mejor := -1
	var lejos := INF
	for o: int in _duenos[cual]:
		if _estado[o] == ENTERO:
			var d := centro(o).distance_squared_to(p)
			if d < lejos:
				lejos = d
				mejor = o
	if mejor < 0:
		return true      # es de algo que acaba de romperse
	golpea(mejor, f, hacia, ficha.get_instance_id() if ficha else 0)
	return casa._sobran[cual] == 1 and f >= _d[mejor * _n + AGUANTE] * SIGUE


## A ese objeto le llega un golpe de esa fuerza. `clave`: de que ataque es, para no contar dos veces el mismo. Devuelve si se ha roto
func golpea(o: int, f: float, hacia: Vector3, clave := 0) -> bool:
	var aguanta := _d[o * _n + AGUANTE]
	if _estado[o] != ENTERO or f < aguanta * NI_CASO:
		return false
	var paso := Engine.get_physics_frames()
	if clave != 0 and _clave[o] == clave and paso - _golpe[o] < CADA:
		return false
	if paso - _golpe[o] > OLVIDA:
		_lleva[o] = 0.0
	_golpe[o] = paso
	_clave[o] = clave
	_lleva[o] += f
	if _lleva[o] < aguanta:
		return false
	rompe(o, hacia, f / aguanta)
	return true


# ---------------------------------------------------------------- romper y recomponer

func rompe(o: int, hacia: Vector3, sobra := 1.0) -> void:
	if _estado[o] != ENTERO:
		return
	var b := o * _n
	_estado[o] = ROTO
	_cuando[o] = _reloj
	_lleva[o] = 0.0
	rotos.append(o)
	cuenta += 1
	var v := clampf(1.3 + 1.5 * pow(sobra, 0.6), 1.8, 8.0)
	var d := Vector3(hacia.x, 0.0, hacia.z)
	d = d.normalized() * v if d.length() > 0.01 else Vector3.ZERO
	_escribe(o * 2, Color(_reloj, d.x, v * 0.35, d.z))
	_escribe(o * 2 + 1, Color(_d[b], _d[b + Z], _d[b + DE] + (0.0 if _d[b + SECO] > 0.5 else 16.0), 0.0))
	_mueve_hasta = _reloj + QUIETAS
	for i in _choques[o]:
		var queda := false
		for q: int in _duenos[i]:
			queda = queda or _estado[q] == ENTERO
		if not queda and not i in _por_quitar:
			casa.sobra(i)
			_por_quitar.append(i)
			for k in casa.celdas_de(i):
				_por_mirar.append(Vector2i(o, k))
	_aparta(int(_d[b + TROZO]))
	_polvareda(o, v)
	roto.emit(o)
	for q: int in _encima.get(o, PackedInt32Array()):
		rompe(q, hacia, sobra * 0.7)


## Lo que lo recompone: de golpe si nadie mira, o volviendo cada pieza por donde se fue
func rehace(o: int, a_la_vista := false) -> void:
	if a_la_vista:
		_estado[o] = REHACIENDO
		_cuando[o] = _reloj
		var c := _imagen.get_pixel((o * 2 + 1) % ANCHO, (o * 2 + 1) / ANCHO)
		_escribe(o * 2 + 1, Color(c.r, c.g, c.b, _reloj))
		_mueve_hasta = _reloj + REHACE + 0.2
		return
	_estado[o] = ENTERO
	rotos.erase(o)
	_escribe(o * 2, Color(0.0, 0.0, 0.0, 0.0))
	var vuelven: Array[int] = []
	for i in _choques[o]:
		if casa._formas[i].disabled:
			casa.pon_choque(i)
			casa.pisa(i, false)
			vuelven.append(i)
	if _abiertas.has(o):
		casa.cierra_celdas(_abiertas[o])
		_abiertas.erase(o)
	if not vuelven.is_empty():      # lo que sigue roto al lado tenia parte de ese sitio abierto
		var z := casa._zonas[vuelven[0]].grow(3.0)
		for q in rotos:
			for i in _choques[q]:
				if casa._formas[i].disabled and casa._zonas[i].intersects(z):
					casa.pisa(i)
					for k in casa.celdas_de(i):
						_por_mirar.append(Vector2i(q, k))
	_devuelve(int(_d[o * _n + TROZO]))


func _escribe(i: int, c: Color) -> void:
	_imagen.set_pixel(i % ANCHO, i / ANCHO, c)
	_sucia = true


## Todo como el primer dia
func limpia() -> void:
	for o: int in rotos.duplicate():
		rehace(o)
	_por_mirar.clear()


func _physics_process(_dt: float) -> void:
	if not _por_quitar.is_empty():
		for i in _por_quitar:
			casa.quita_choque(i)
			casa.pisa(i)
		_por_quitar.clear()
		casa._hay_sobras = false
		casa._rutas.clear()
	var faena := CELDAS
	while faena > 0 and not _por_mirar.is_empty():
		faena -= 1
		var q: Vector2i = _por_mirar.pop_back()
		if _estado[q.x] == ENTERO or not casa.abre_celda(q.y):
			continue
		if not _abiertas.has(q.x):
			_abiertas[q.x] = PackedInt32Array()
		_abiertas[q.x].append(q.y)
		if _abiertas[q.x].size() < BOLSA:      # si detras habia un hueco cerrado, tambien
			for k in casa.vecinas(q.y):
				_por_mirar.append(Vector2i(q.x, k))
	if Engine.get_physics_frames() % 20 == 0:
		_repara()


func _repara() -> void:
	var cam := get_viewport().get_camera_3d()
	for o: int in rotos.duplicate():
		var hace := _reloj - _cuando[o]
		if _estado[o] == REHACIENDO:
			if hace > REHACE + 0.1:
				rehace(o)
			continue
		if hace < VUELVE or _hay_alguien(o):
			continue
		var c := centro(o)
		var visto := cam != null and cam.global_position.distance_to(c) < LEJOS and (cam.is_position_in_frustum(c) or cam.global_position.distance_to(c) < 4.0)
		if not visto:
			rehace(o)
		elif hace > VUELVE + HARTO:
			rehace(o, true)


## Alguien esta encima, o en el sitio que se abrio al romperlo
func _hay_alguien(o: int) -> bool:
	var b := o * _n
	var c := Vector2(_d[b], _d[b + Z])
	var e := Vector2(_d[b + EX], _d[b + EZ])
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var l := n as Luchador
		var p := Vector2(l.global_position.x, l.global_position.z)
		if Geometry2D.get_closest_point_to_segment(p, c - e, c + e).distance_to(p) < _d[b + RADIO] + l.radio + 0.35:
			return true
		for i in _choques[o]:
			if casa._zonas[i].grow(l.radio + 0.3).has_point(p):
				return true
		if _abiertas.has(o) and _abiertas[o].size() > 40:
			var k := casa._celda(l.global_position)
			if (k.y * casa._celdas.x + k.x) in _abiertas[o]:
				return true
	return false


# ---------------------------------------------------------------- lo que se ve

func _process(dt: float) -> void:
	_reloj += dt
	if _sucia:
		_sucia = false
		_textura.update(_imagen)
	if _reloj < _mueve_hasta + 0.1:
		for b: String in _materiales:
			(_materiales[b] as ShaderMaterial).set_shader_parameter("reloj", _reloj)
	if _polvo.visible and _polvo._reloj > _polvo._hasta:
		_polvo.visible = false


## El trozo pasa a dibujarse con sus piezas sueltas
func _aparta(t: int) -> void:
	if t < 0:
		return
	_heridos[t] = int(_heridos.get(t, 0)) + 1
	if _heridos[t] == 1:
		al_cargar(t)


func _devuelve(t: int) -> void:
	if t < 0:
		return
	_heridos[t] -= 1
	if _heridos[t] == 0:
		_heridos.erase(t)
		var m := casa._trozos[t]
		if m and _de_serie.has(t):
			m.material_override = _de_serie[t]
			m.extra_cull_margin = 0.0


## Tambien lo llama Escenario al cargar un barrio en el que ya se habia roto algo
func al_cargar(t: int) -> void:
	var m := casa._trozos[t]
	if m == null or not _heridos.has(t):
		return
	_de_serie[t] = m.material_override
	m.material_override = material(VillaVistas.TROZOS[t].get_slice("_", 0), m.material_override)
	m.extra_cull_margin = 4.0      # las piezas salen de la caja del trozo


func material(barrio: String, de: ShaderMaterial) -> ShaderMaterial:
	if not _materiales.has(barrio):
		var q := ShaderMaterial.new()
		q.shader = load("res://sombreadores/villa_rota.gdshader")
		for p: String in ["capas", "luz", "pared", "pegado"]:
			q.set_shader_parameter(p, de.get_shader_parameter(p))
		q.set_shader_parameter("piezas", _piezas)
		q.set_shader_parameter("rotos", _textura)
		q.set_shader_parameter("reloj", _reloj)
		casa._mats.append(q)
		_materiales[barrio] = q
	return _materiales[barrio]


func _polvareda(o: int, v: float) -> void:
	if not _polvo.visible:
		_polvo.visible = true
	var b := o * _n
	var c := centro(o)
	var r := _d[b + RADIO]
	var talla := clampf(r * 0.9, 0.16, 0.7)
	for i in 2 + int(r > 0.35) + int(_d[b + ALTO] > 1.5):
		var a := randf() * TAU
		var fuera := Vector3(cos(a), 0.0, sin(a))
		_polvo.bocanada(Vector3(c.x, lerpf(_d[b + BASE], _d[b + ALTO], randf_range(0.1, 0.7)), c.z) + fuera * r * 0.5, fuera * randf_range(0.6, 1.3) * (1.0 + v * 0.18) + Vector3.UP * randf_range(0.2, 1.0),
			talla * randf_range(0.7, 1.2), randf_range(0.45, 0.8))


## El golpe llega al suelo y a las paredes de alrededor
func _retumba(_punto: Vector3, _radio: float, _f: float, _clave_: int) -> void:
	pass


## Marca en una pared que sigue en pie
func _marca(_c: Dictionary, _f: float, _hacia: Vector3, _ficha: Choque.Ataque) -> void:
	pass
