class_name IslaDatos
extends RefCounted
## Lo que junta.py escribe de una isla, con sus tipos. Albada, el pueblo, son VillaDatos, VillaVistas y VillaRompible, con las mallas en escenario/; las demas,
## islas/<id>/datos.gd, vistas.gd y rompible.gd con las mismas constantes, y sus mallas al lado. Las texturas del suelo son de todas: escenario/<nombre>.png.
##   var d := IslaDatos.de("socaire")

const COMUN := "res://escenario/"
const DE_ALBADA := ["res://guiones/escenario/villa_datos.gd", "res://guiones/escenario/villa_vistas.gd", "res://guiones/escenario/villa_rompible.gd"]

static var _leidas := {}

var id := ""
var carpeta := ""                  ## donde estan sus mallas, mapas de luz y mapa
# datos.gd
var suelo := Rect2()               ## la cuadricula por la que se anda: esquina y medida, en metros
var celda := 0.5
var barrios := {}                  ## barrio -> [nombre, x0, z0, x1, z1, primera textura del suelo, segunda]
var fuera: Array = []              ## campo que se pierde alrededor y mar abierto: x0, z0, x1, z1
var mar: Array = []
var nivel_del_mar := -1.1
var moviles := {}
var cajas: Array = []
var cilindros: Array = []
var vuelos: Array = []
var anda := ""
var dentro := ""
# vistas.gd
var lado := 4.0
var ancho := 0                     ## casillas de la tabla de vistas
var fondo := 0
var alturas: Array = []
var trozos: Array = []
var octetos := 0
var ve := ""
var edificios := 0                 ## los que se parten solos y se caen (Derrumbes). Detras de los trozos, la tabla lleva un bit por cada uno
var a_traves := ""                 ## una fila por edificio, como las de `ve`: lo que se ve por su sitio cuando falta
var llenos: Array = []             ## por trozo, de cuantos edificios es si no lleva nada mas; 0, si lleva
var cupo: Array = []               ## por altura y por lo que abarca la camara (Escenario.ABRE), dibujos y triangulos de la peor vista con todo en pie
# rompible.gd
var cuantos := 0
var campos := 0
var objetos := ""
var nombres: Array = []
var n_choques := 0
var choques := ""
var n_encima := 0
var encima := ""
var ancho_piezas := 0
var filas_piezas := 0
var piezas := ""
var casas: Array = []              ## las que se caen enteras (Derrumbes)


static func hay(cual: String) -> bool:
	return cual == Islas.PRIMERA or ResourceLoader.exists("res://islas/%s/datos.gd" % cual)


## Se lee una vez: lo demas del juego guarda referencias a ella
static func de(cual: String) -> IslaDatos:
	if not _leidas.has(cual):
		var d := IslaDatos.new()
		d.id = cual
		d.carpeta = COMUN if cual == Islas.PRIMERA else "res://islas/%s/" % cual
		var archivos: Array = DE_ALBADA if cual == Islas.PRIMERA else ["datos", "vistas", "rompible"].map(func(f: String) -> String: return d.carpeta + f + ".gd")
		d._datos(_constantes(archivos[0]))
		d._vistas(_constantes(archivos[1]))
		d._rompible(_constantes(archivos[2]))
		_leidas[cual] = d
	return _leidas[cual]


static func _constantes(archivo: String) -> Dictionary:
	return (load(archivo) as GDScript).get_script_constant_map()


func _datos(c: Dictionary) -> void:
	suelo = Rect2(c["SUELO"][0], c["SUELO"][1], c["SUELO"][2], c["SUELO"][3])
	celda = c["CELDA"]
	barrios = c["BARRIOS"]
	fuera = c["FUERA"]
	mar = c["MAR"]
	nivel_del_mar = c.get("NIVEL_DEL_MAR", nivel_del_mar)
	moviles = c["MOVILES"]
	cajas = c["CAJAS"]
	cilindros = c["CILINDROS"]
	vuelos = c["VUELOS"]
	anda = c["ANDA"]
	dentro = c["DENTRO"]


func _vistas(c: Dictionary) -> void:
	lado = c["LADO"]
	ancho = c["ANCHO"]
	fondo = c["FONDO"]
	alturas = c["ALTURAS"]
	trozos = c["TROZOS"]
	octetos = c["OCTETOS"]
	ve = c["VE"]
	edificios = c.get("EDIFICIOS", 0)
	a_traves = c.get("A_TRAVES", "")
	llenos = c.get("LLENOS", [])
	cupo = c.get("CUPO", [[[60, 90000], [90, 120000], [120, 160000]]])


func _rompible(c: Dictionary) -> void:
	cuantos = c["CUANTOS"]
	campos = c["CAMPOS"]
	objetos = c["OBJETOS"]
	nombres = c["NOMBRES"]
	n_choques = c["N_CHOQUES"]
	choques = c["CHOQUES"]
	n_encima = c["N_ENCIMA"]
	encima = c["ENCIMA"]
	ancho_piezas = c["ANCHO"]
	filas_piezas = c["FILAS"]
	piezas = c["PIEZAS"]
	casas = c.get("CASAS", [])


## El primero, por el que se empieza a cargar
func primer_barrio() -> String:
	return "villa" if barrios.has("villa") else str(barrios.keys()[0])


func barrio(p: Vector3) -> String:
	for b: String in barrios:
		var d: Array = barrios[b]
		if p.x >= d[1] and p.x < d[3] and p.z >= d[2] and p.z < d[4]:
			return b
	return ""


## Lo que hay en el suelo de ese barrio; "", lo de fuera de todos
func ficha(b: String) -> Array:
	return barrios.get(b, ["", 0.0, 0.0, 1.0, 1.0, "hierba", "hierba"])


## Donde cae ese sitio en la cuadricula, de 0 a 1
func parte(p: Vector2) -> Vector2:
	return (p - suelo.position) / suelo.size
