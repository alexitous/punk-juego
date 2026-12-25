class_name Destrozos
extends Node3D
## Lo que se rompe del pueblo. Cada barril, puesto, farola o valla es un objeto de rompible.gd (IslaDatos), con su aguante. Si a un ataque le llega la fuerza, el objeto
## salta en sus piezas y deja el paso libre; al rato, cuando nadie lo mira, vuelve a estar como nuevo. Las paredes y el suelo no se rompen de verdad:
## quedan heridos (Heridas), y siguen parando lo mismo.
## Los objetos no son nodos: estan en la malla del pueblo, y sus piezas las mueve el sombreador (villa_piezas.gdshaderinc) con dos imagenes, una fija con
## las piezas y otra pequena con lo que le ha pasado a cada objeto. Romper algo no cuesta ni una llamada de dibujo.
## Avisan Choque (lo que vuela, en cada paso, y lo que hiere de golpe), Muralla (lo que da en una pared) y Explosion.

signal roto(objeto: int)
## Por donde pasa cada ataque, rompa algo o no: en planta, con su alcance y de quien es (identificador). Para lo que se mueve al darle y no se rompe: la campana de Modorra
signal alcanza(a: Vector2, b: Vector2, radio: float, de: int)

enum De { BARRO, MADERA, TELA, HIERRO, PIEDRA, PLANTA, SACO, HUYE }
enum { ENTERO, ROTO, REHACIENDO }
enum { X, Z, EX, EZ, RADIO, BASE, ALTO, AGUANTE, DE, TROZO, PIEZA, PIEZAS, SECO, NOMBRE, COLOR }     ## los campos de IslaDatos.objetos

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
const CELDAS := 40            ## las que se miran en cada paso para abrir caminos...
const CELDAS_CASA := 110      ## ...y si se ha caido algo grande
const BOLSA := 400            ## celdas que se pueden abrir, como mucho, al romper algo
const BOLSA_CASA := 2600      ## y al caerse un edificio: los que darian afuera no abren nada (Derrumbes.Casa.cierra)
const ANCHO := 512
const POLVO := 40
const ARROLLA := 13.0         ## metros por segundo a los que quien corre empieza a llevarse por delante lo que le estorba: el doble de lo que corre al empezar
const EMBISTE := 0.11         ## con esta fuerza por cada metro por segundo
const NIVEL_ALTO := 40.0      ## desde este nivel, una habilidad, un golpe con Temple, un tajo o un disparo tiran una casa a la primera...
const CRECE := 9.4            ## ...porque contra lo construido valen todas estas veces mas que al empezar (crece)
const PUNTOS_NIVEL := 8.0     ## la puntuacion de poder que tiene por cada nivel quien reparte bien los puntos
const ANIMALES := ["gallina", "gato", "gaviota"]     ## de estos, ninguno
const SUELO := 0.32           ## metros de crater por punto de fuerza
const SOBRE_SUELO := 1.0      ## por encima de esta altura lo que cae no hunde el suelo
const RAYOS := 12             ## direcciones en las que se busca una pared alrededor de lo que cae
const PAREDES := 3            ## paredes que se agrietan, como mucho, por cada cosa que cae
const MOTIVO := &"roto"       ## por que tiene Heridas apartado un trozo: que hay objetos rotos en el

## Lo que cae o revienta en el suelo lo hunde: cuanto, en veces lo que le toca por su fuerza. Lo que no esta aqui no lo toca (cortes, viento, luz, sonido)
const HUNDE := {
	"menhir": 1.0, "fauces": 0.9, "buceo": 0.6, "palma": 1.15, "plegaria": 0.8, "manotazo": 0.7, "despertar": 1.0, "ballena": 1.1, "tentaculos": 0.6,
	"dados": 0.6, "ruleta": 0.6, "bote": 1.0, "peon": 0.6, "caballo": 0.9, "jaque": 1.0, "ingravidez": 0.8, "colapso": 1.1, "mediodia": 1.1, "campanada": 0.5, "tijera": 0.4, "pisoton": 0.7,
}

static var actual: Destrozos
static var forzado := 0               ## pruebas: todos atacan con esta puntuacion (0, cada uno con la suya)

var casa: Escenario
var derrumbes: Derrumbes              ## las casas que se caen enteras; null si en la isla no hay ninguna
var rotos: Array[int] = []            ## los que ahora no estan enteros
var cuenta := 0                       ## rotos desde el principio
var de_quien := 0                     ## identificador del que esta rompiendo ahora; al avisar `roto`, el que lo ha roto. 0, nadie
var sabe := false                     ## y si lo hace con una fruta, Temple, una espada o un arma de fuego, sin ser un pirata corriente (_pega)
var veces := 1.0                      ## y por cuanto se multiplica entonces su golpe contra lo construido
var sin_polvo := false                ## lo que se rompe ahora no levanta el suyo: se lo lleva una casa que se cae

var _d := PackedFloat32Array()
var _n := 0
var _estado := PackedByteArray()
var _lleva := PackedFloat32Array()    ## lo encajado hasta ahora
var _golpe := PackedInt32Array()      ## paso del ultimo golpe
var _clave := PackedInt64Array()      ## y de que ataque era
var _cuando := PackedFloat32Array()
var _choques: Array[PackedInt32Array] = []
var _duenos := {}                     ## choque -> los objetos de los que es
var _encima := {}                     ## objeto -> los que se apoyan en el
var _debajo := {}                     ## y al reves
var _mapa := {}                       ## casilla -> objetos
var _abiertas := {}                   ## objeto -> celdas que se han abierto al romperlo
var _por_mirar: Array[Vector2i] = []  ## (objeto, celda) por abrir
var _por_quitar: Array[int] = []      ## choques que se van al acabar el paso
var _heridos := {}                    ## trozo -> cuantos objetos rotos tiene
var _materiales: Array[ShaderMaterial] = []      ## los de Heridas que ya saben de piezas: uno por barrio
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
	var r := casa.datos
	_n = r.campos
	_lee(r)
	_piezas = ImageTexture.create_from_image(Image.create_from_data(r.ancho_piezas, maxi(1, r.filas_piezas), false, Image.FORMAT_RGBAH,
		_crudo(r.piezas, r.ancho_piezas * maxi(1, r.filas_piezas) * 8)))
	_imagen = Image.create_empty(ANCHO, maxi(1, ceili(r.cuantos * 2.0 / ANCHO)), false, Image.FORMAT_RGBAF)
	_textura = ImageTexture.create_from_image(_imagen)
	_polvo = Explosion.Nube.crea(self, Vector3.ZERO, POLVO, 3.4, 0.7)
	_polvo.custom_aabb = AABB(Vector3(-500.0, -20.0, -500.0), Vector3(1000.0, 90.0, 1000.0))
	_polvo._pintura.set_shader_parameter("humo", Color(0.86, 0.83, 0.79))
	_polvo._pintura.set_shader_parameter("humo_sombra", Color(0.70, 0.67, 0.70))
	_polvo._pintura.set_shader_parameter("tinta", Color(0.46, 0.44, 0.56))
	_polvo.visible = false
	if not r.casas.is_empty():
		derrumbes = Derrumbes.new()
		derrumbes.d = self
		add_child(derrumbes)


static func _crudo(s: String, n: int) -> PackedByteArray:
	return Marshalls.base64_to_raw(s).decompress(n, FileAccess.COMPRESSION_DEFLATE) if n > 0 else PackedByteArray()      # una isla puede no tener nada apoyado en nada


func _lee(r: IslaDatos) -> void:
	var n := r.cuantos
	_d = _crudo(r.objetos, n * _n * 4).to_float32_array()
	_estado.resize(n)
	_lleva.resize(n)
	_golpe.resize(n)
	_golpe.fill(-99999)
	_clave.resize(n)
	_cuando.resize(n)
	_choques.resize(n)
	for i in n:
		_choques[i] = PackedInt32Array()
	var c := _crudo(r.choques, r.n_choques * 8).to_int32_array()
	for i in r.n_choques:
		_choques[c[i * 2]].append(c[i * 2 + 1])
		if not _duenos.has(c[i * 2 + 1]):
			_duenos[c[i * 2 + 1]] = PackedInt32Array()
		_duenos[c[i * 2 + 1]].append(c[i * 2])
	c = _crudo(r.encima, r.n_encima * 8).to_int32_array()
	for i in r.n_encima:
		if not _encima.has(c[i * 2]):
			_encima[c[i * 2]] = PackedInt32Array()
		_encima[c[i * 2]].append(c[i * 2 + 1])
		if not _debajo.has(c[i * 2 + 1]):
			_debajo[c[i * 2 + 1]] = PackedInt32Array()
		_debajo[c[i * 2 + 1]].append(c[i * 2])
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
	poderio = forzado if forzado > 0 else poderio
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


## Por cuanto se multiplica esa fuerza contra lo construido, segun el nivel de quien pega. `fuerza` va con el logaritmo y a nivel 100 no llega al doble que a
## nivel 1: sirve para lo que se hunde el suelo, pero con ella nadie tiraba una casa de un golpe, por mucho que hubiera subido
static func crece(nivel: float) -> float:
	return 1.0 + CRECE * pow(nivel / NIVEL_ALTO, 2.0)


## Quien esta rompiendo ahora y cuanto puede. con_que: con algo de lo que se aprende, y no con los punos de raso ni al pasar corriendo. poderio: el que tenia al
## lanzarlo; 0, el de ahora. A los piratas corrientes no se les cuenta: cada pelea arrasaria la isla sin que quien juega hiciera nada
func _pega(de: Variant, con_que: bool, poderio := 0) -> void:
	de_quien = 0
	sabe = false
	veces = 1.0
	if not is_instance_valid(de):
		return
	var l: Luchador = de
	var j := l as Jugador
	de_quien = l.get_instance_id()
	sabe = con_que and (j != null or l is Marine and (l as Marine).mando)
	if sabe:
		var puntos := forzado if forzado > 0 else poderio if poderio > 0 else l.poderio()
		veces = crece(maxf(j.talentos.nivel if j != null and j.talentos != null else 1, puntos / PUNTOS_NIVEL))


## Metros de crater, y de boquete en una pared, que abre esa fuerza. grosor: el del ataque; una bala deja un agujero mas pequeno que un puno con lo mismo
static func crater(f: float) -> float:
	return SUELO * f


static func boquete(f: float, grosor := 1.0) -> float:
	return 0.135 * pow(maxf(f, 0.0), 1.1) * lerpf(0.5, 1.0, clampf(grosor / 0.3, 0.0, 1.0))


## Un golpe que no lleva ficha: lo que haya a ese alcance lo nota. id: la habilidad, si esta en Frutas.ATAQUES; hunde: como en HUNDE
static func sacude(punto: Vector3, radio: float, de: Luchador, id := "", hunde := 0.0) -> void:
	if actual:
		actual.estalla(punto, radio, de, hunde, fuerza(Frutas.poder(id), de.poderio()) if Frutas.ATAQUES.has(id) else fuerza_de(de))


## Lo que lleva ficha y mira por su cuenta donde esta la pared: lo que haya de `a` a `b` encaja el ataque
static func topa(a: Vector3, b: Vector3, de: Luchador, ficha: Choque.Ataque) -> void:
	if actual and is_instance_valid(de):
		actual.casa.muralla.alcanza(a, b, de, ficha)


func nombre(o: int) -> String:
	return casa.datos.nombres[int(_d[o * _n + NOMBRE])]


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
				if _es_casa(o):
					if derrumbes.pasa(o, a, b) < r:
						l.append(o)
					continue
				var c := Vector2(_d[q], _d[q + Z])
				var e := Vector2(_d[q + EX], _d[q + EZ])
				var par := Geometry2D.get_closest_points_between_segments(a, b, c - e, c + e)
				var suma := r + _d[q + RADIO]
				if par[0].distance_squared_to(par[1]) < suma * suma:
					l.append(o)
	return l


## Ese choque es una pared: lo que se rompe de un golpe no cuenta, y una casa que se puede caer si
func _es_pared(i: int) -> bool:
	return not _duenos.has(i) or derrumbes != null and derrumbes.de_choque(i) != null


## Hay una pared de verdad entre ese punto y el objeto
func _tapado(o: int, desde: Vector3) -> bool:
	var c := casa.corta(desde, centro(o), 0.0)
	return not c.is_empty() and _es_pared(casa.cual) and not _choques[o].has(casa.cual)


func _es_casa(o: int) -> bool:
	return derrumbes != null and derrumbes.es(o)


## Lo que ha volado en este paso. Lo llama Choque
func pasan(ataques: Array[Choque.Ataque]) -> void:
	for x in ataques:
		if x.vivo and x.clase == Choque.VUELA:
			hiere(x)


## Un ataque pasa por ahi o, si `cae`, hiere en este instante
func hiere(x: Choque.Ataque, cae := false) -> void:
	var paso := Engine.get_physics_frames()
	if x.rompio == paso:
		return
	x.rompio = paso
	_pega(x.quien, x.poder > 0, x.poderio)
	var f := fuerza(x.poder, x.poderio)
	var clave := x.get_instance_id()
	var disco := x.forma == Choque.ARCO or x.a.distance_squared_to(x.b) < 0.0004
	if x.forma == Choque.ARCO:
		alcanza.emit(x.a, x.a + x.b * x.radio, 0.3, de_quien)
	else:
		alcanza.emit(x.a, x.a if disco else x.b, x.radio, de_quien)
	var hunde: float = HUNDE.get(x.id, 0.0) if cae and disco and x.bajo < SOBRE_SUELO else 0.0
	var radio := maxf(x.radio, _hoyo(f * hunde, x.radio))
	for o in _cerca(x.a, x.a if disco else x.b, radio, x.bajo - 0.2, x.alto + 0.2):
		var c := centro(o)
		var fuera := Vector2(c.x, c.z) - x.a
		if x.forma == Choque.ARCO and fuera.dot(x.b) < fuera.length() * x.coseno - _d[o * _n + RADIO] - 0.25:
			continue
		if x.radio > 1.0 and _tapado(o, Vector3(x.a.x, clampf(x.bajo + 0.9, 0.6, 2.5), x.a.y)):
			continue
		var va := fuera if disco else x.b - x.a
		var lejos := fuera.length() if not _es_casa(o) else derrumbes.hasta(o, x.a if disco else x.b)
		golpea(o, f if lejos < x.radio + 0.5 else f * 0.6, Vector3(va.x, 0.0, va.y).normalized(), clave)
	if not cae:
		return
	if hunde > 0.0:
		_retumba(Vector3(x.a.x, maxf(x.bajo, 0.0), x.a.y), x.radio, f * hunde)
	elif x.forma == Choque.ARCO:      # el tajo o el puno que llega a la pared la marca
		var a := Vector3(x.a.x, x.bajo + 1.05, x.a.y)
		var va := Vector3(x.b.x, 0.0, x.b.y)
		var c := casa.corta(a, a + va * x.radio, 0.0, true)
		if not c.is_empty() and _es_pared(casa.cual):
			_marca(c, f, va, clave, 0.3)


## Explosion suelta. La fuerza baja hacia el borde
func estalla(punto: Vector3, radio: float, de: Luchador, hunde := 1.0, f := -1.0) -> void:
	_pega(de, true)
	if f < 0.0:
		f = fuerza_de(de) * 1.15
	var p := Vector2(punto.x, punto.z)
	alcanza.emit(p, p, radio, de_quien)
	var r := maxf(radio, _hoyo(f * hunde, radio))
	for o in _cerca(p, p, r, punto.y - r, punto.y + r):
		if _tapado(o, punto + Vector3.UP * 0.6):
			continue
		var c := centro(o)
		var fuera := Vector3(c.x - punto.x, 0.0, c.z - punto.z)
		golpea(o, f * (1.0 - 0.5 * clampf((fuera.length() if not _es_casa(o) else derrumbes.hasta(o, p)) / r, 0.0, 1.0)), fuera.normalized())
	if hunde > 0.0:
		_retumba(punto, radio, f * hunde)


## Alguien pasa corriendo a `va`: lo que haya en su camino en los tres pasos siguientes y no aguante el golpe se rompe antes de que llegue, y no lo para.
## Devuelve cuantas cosas
func arrolla(l: Luchador, va: Vector3, dt: float) -> int:
	var p := l.global_position
	var a := Vector2(p.x, p.z)
	var n := 0
	_pega(l, false)
	for o in _cerca(a, a + Vector2(va.x, va.z) * dt * 3.0, l.radio + 0.08, p.y + 0.12, p.y + l.alto):
		if not nombre(o) in ANIMALES and golpea(o, va.length() * EMBISTE, va, l.get_instance_id()):
			n += 1
	return n


## Quien vaya a `v` metros por segundo se lleva por delante ese choque del pueblo (Escenario.cual) y no hace falta que lo rodee
func cede(cual: int, v: float) -> bool:
	if v <= ARROLLA or not _duenos.has(cual):
		return false
	for o: int in _duenos[cual]:
		if _estado[o] == ENTERO and (_d[o * _n + AGUANTE] > v * EMBISTE or nombre(o) in ANIMALES):
			return false
	return true


## Un ataque ha dado en ese choque del pueblo. Devuelve si lo ha roto y le sobra fuerza para seguir. Lo llama Muralla
func da_en(cual: int, c: Dictionary, hacia: Vector3, de: Luchador, ficha: Choque.Ataque) -> bool:
	var f := fuerza_de(de, ficha)
	_pega(de, ficha.poder > 0, ficha.poderio)
	var ahi := Vector2(c["punto"].x, c["punto"].z)
	alcanza.emit(ahi, ahi, 0.3, de_quien)
	if _es_pared(cual):
		if derrumbes != null and derrumbes.es_ruina(cual):
			return false
		_marca(c, f, hacia, ficha.get_instance_id(), ficha.radio if ficha.forma == Choque.TRAMO else 0.3)
		if _duenos.has(cual):
			golpea(derrumbes.de_choque(cual).o, f, hacia, ficha.get_instance_id())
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
	golpea(mejor, f, hacia, ficha.get_instance_id())
	return casa._sobran[cual] == 1 and f * veces >= _d[mejor * _n + AGUANTE] * SIGUE


## A ese objeto le llega un golpe de esa fuerza. `clave`: de que ataque es, para no contar dos veces el mismo. Devuelve si se ha roto
func golpea(o: int, f: float, hacia: Vector3, clave := 0) -> bool:
	if _es_casa(o):
		return derrumbes.golpea(o, f, hacia)
	f *= veces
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
	if _es_casa(o):
		derrumbes.tira(derrumbes._por_objeto[o], hacia, de_quien)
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
	if not sin_polvo:
		Sonido.rompe(int(_d[b + DE]), nombre(o), centro(o), _d[b + ALTO] - _d[b + BASE] + _d[b + RADIO])
	roto.emit(o)
	for q: int in _encima.get(o, PackedInt32Array()):
		rompe(q, hacia, sobra * 0.7)


## Lo que lo recompone: de golpe si nadie mira, o volviendo cada pieza por donde se fue
func rehace(o: int, a_la_vista := false) -> void:
	if _es_casa(o):
		derrumbes.levanta(derrumbes._por_objeto[o])
		return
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
	if not vuelven.is_empty():
		_al_lado(casa._zonas[vuelven[0]].grow(3.0))
	_devuelve(int(_d[o * _n + TROZO]))


## Al cerrar ese sitio, lo que sigue roto al lado tenia parte de el abierto: que se vuelva a mirar
func _al_lado(z: Rect2) -> void:
	for q in rotos:
		var sola := false
		if _es_casa(q):
			var k: Derrumbes.Casa = derrumbes._por_objeto[q]
			sola = k.sola
			if k.fase == Derrumbes.Fase.TIEMBLA or k.cierra or not k.sitio.grow(1.0).intersects(z):
				continue
		for i in _choques[q]:
			if casa._formas[i].disabled and casa._zonas[i].intersects(z):
				if not sola:
					casa.pisa(i)
				for k in casa.celdas_de(i):
					_por_mirar.append(Vector2i(q, k))


func _escribe(i: int, c: Color) -> void:
	_imagen.set_pixel(i % ANCHO, i / ANCHO, c)
	_sucia = true


## Todo como el primer dia
func limpia() -> void:
	casa.heridas.limpia()
	for o: int in rotos.duplicate():
		rehace(o)
	if derrumbes != null:
		derrumbes.limpia()
	_por_mirar.clear()


func _physics_process(_dt: float) -> void:
	if not _por_quitar.is_empty():
		for i in _por_quitar:
			casa.quita_choque(i)
			casa.pisa(i)
		_por_quitar.clear()
		casa._hay_sobras = false
		casa._rutas.clear()
	var faena := CELDAS if _por_mirar.size() < 400 else CELDAS_CASA
	while faena > 0 and not _por_mirar.is_empty():
		faena -= 1
		var q: Vector2i = _por_mirar.pop_back()
		if _estado[q.x] == ENTERO or not casa.abre_celda(q.y):
			continue
		if not _abiertas.has(q.x):
			_abiertas[q.x] = PackedInt32Array()
		_abiertas[q.x].append(q.y)
		if _abiertas[q.x].size() < (BOLSA_CASA if _es_casa(q.x) else BOLSA):      # si detras habia un hueco cerrado, tambien
			for k in casa.vecinas(q.y):
				_por_mirar.append(Vector2i(q.x, k))
	_repara()


## Uno de cada veinte en cada paso
func _repara() -> void:
	if rotos.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var turno := Engine.get_physics_frames() % 20
	for o: int in rotos.duplicate() if rotos.size() < 20 else rotos.filter(func(q: int) -> bool: return q % 20 == turno):
		if o % 20 != turno or _es_casa(o):
			continue
		var hace := _reloj - _cuando[o]
		if _estado[o] == REHACIENDO:
			if hace > REHACE + 0.1:
				rehace(o)
			continue
		if hace < VUELVE or _sin_apoyo(o) or _hay_alguien(o):
			continue
		var c := centro(o)
		var visto := cam != null and cam.global_position.distance_to(c) < LEJOS and (cam.is_position_in_frustum(c) or cam.global_position.distance_to(c) < 4.0)
		if not visto:
			rehace(o)
		elif hace > VUELVE + HARTO:
			rehace(o, true)


## Colgaba o estaba pegado a algo que sigue en el suelo
func _sin_apoyo(o: int) -> bool:
	for q: int in _debajo.get(o, PackedInt32Array()):
		if _estado[q] != ENTERO and _es_casa(q):
			return true
	return false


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
		for m in _materiales:
			m.set_shader_parameter("reloj", _reloj)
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
		casa.heridas.devuelve_trozo(t, MOTIVO)
		if casa._trozos[t]:
			casa._trozos[t].extra_cull_margin = 0.0


## Tambien lo llama Escenario al cargar un barrio en el que ya se habia roto algo
func al_cargar(t: int) -> void:
	var m := casa._trozos[t]
	if m != null and derrumbes != null:
		derrumbes.al_cargar(t)
	if m == null or not _heridos.has(t):
		return
	casa.heridas.aparta_trozo(t, MOTIVO)
	m.extra_cull_margin = 4.0      # las piezas salen de la caja del trozo


## Lo llama Heridas al hacer el material de un barrio
func prepara(m: ShaderMaterial) -> void:
	m.set_shader_parameter("piezas", _piezas)
	m.set_shader_parameter("rotos", _textura)
	m.set_shader_parameter("reloj", _reloj)
	_materiales.append(m)


func _polvareda(o: int, v: float) -> void:
	if sin_polvo:
		return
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


# ---------------------------------------------------------------- suelo y paredes

## Lo que mide el crater que deja algo de ese alcance
func _hoyo(f: float, radio: float) -> float:
	return minf(crater(f), radio * 1.7 + 0.4)


## Algo cae o revienta ahi: hunde el suelo y agrieta las paredes que tenga alrededor
func _retumba(punto: Vector3, radio: float, f: float) -> void:
	var r := _hoyo(f, radio)
	Sonido.crater(punto, r)
	if punto.y < SOBRE_SUELO:
		casa.heridas.suelo(punto, r)
	var llega := maxf(radio, r)
	var de := Vector3(punto.x, clampf(punto.y, 0.0, 3.0) + 1.1, punto.z)
	var hay := {}
	for k in RAYOS:
		var d := Vector3(cos(TAU * k / RAYOS), 0.0, sin(TAU * k / RAYOS))
		var c := casa.corta(de, de + d * llega, 0.0, true)
		if c.is_empty() or not _es_pared(casa.cual):
			continue
		var lejos := de.distance_to(c["punto"])
		if not hay.has(casa.cual) or lejos < hay[casa.cual][0]:
			hay[casa.cual] = [lejos, c, d]
	var l := hay.values()
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, PAREDES):
		var ancho: float = boquete(f) * (1.0 - 0.65 * q[0] / llega)
		if ancho > 0.2:
			casa.heridas.pared(q[1]["punto"], q[1]["normal"], ancho, q[2])


## Marca en una pared que sigue en pie. Lo que se mantiene contra ella (un chorro, un rayo) la abre poco a poco
func _marca(c: Dictionary, f: float, hacia: Vector3, clave: int, grosor: float) -> void:
	var p: Vector3 = c["punto"]
	var r := boquete(f, grosor)
	var paso := Engine.get_physics_frames()
	var antes: Array = _pared_antes.get(clave, [])
	if not antes.is_empty() and paso - int(antes[0]) < CADA and p.distance_to(antes[1]) < maxf(r, 0.5):
		return
	if _pared_antes.size() > 64:
		_pared_antes.clear()
	_pared_antes[clave] = [paso, p]
	casa.heridas.pared(p, c["normal"], r, hacia)
