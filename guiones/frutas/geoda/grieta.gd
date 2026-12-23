class_name GeodaGrieta
extends Node3D
## Linea de puas que corre por el suelo: hiere y levanta una vez a cada enemigo que pilla. Una barrera la corta. Se borra sola.

const LARGO := 12.0
const VELOCIDAD := 17.0
const ANCHO := 1.6
const ALTO := 1.6              ## la pua mas larga
const DANO := 20.0
const EMPUJE := 2.0
const ELEVA := 6.5
const AGUANTA := 0.8           ## segundos que cada pua sigue en pie
const COLA := 0.22             ## segundos que una pua recien salida todavia hiere

var quien: Luchador
var hacia := Vector3.FORWARD
var avance := 0.0
var cortada := false
var _dados := {}
var _puas: GeodaPuas
var _raja: GeodaRaja
var _ficha: Choque.Ataque


static func lanza(quien_: Luchador, origen: Vector3, hacia_: Vector3) -> GeodaGrieta:
	var g := GeodaGrieta.new()
	g.quien = quien_
	g.hacia = hacia_
	g.position = Vector3(origen.x, 0.0, origen.z)
	g._ficha = Choque.nuevo(quien_, "grieta", g._anula)
	quien_.get_parent().add_child(g)
	g._siembra()
	return g


func _siembra() -> void:
	var lado := hacia.cross(Vector3.UP).normalized()
	var lista := []
	var u := 0.25
	while u < LARGO:
		var crece := smoothstep(-0.8, 3.2, u)
		var sale := u / VELOCIDAD
		var s := 1.0 if lista.size() % 8 < 4 else -1.0
		var alto := ALTO * crece * (1.0 if lista.size() % 12 == 8 else randf_range(0.62, 0.92))
		var x := randf_range(0.02, 0.26) * s
		_pua(lista, u, x, alto, alto * randf_range(0.125, 0.155), randf_range(20.0, 34.0), lado * x * 0.9, sale, GeodaCristal.AMATISTA)
		for q: float in [-1.0, 1.0]:
			var a := ALTO * crece * randf_range(0.26, 0.52)
			_pua(lista, u + randf_range(0.0, 0.3), q * randf_range(0.42, 0.68) + x * 0.4, a, a * randf_range(0.15, 0.20), randf_range(24.0, 42.0), lado * q * 0.9, sale + 0.02, GeodaCristal.MAGENTA if randf() < 0.42 else GeodaCristal.AMATISTA)
		var r := randf_range(0.16, 0.30)
		_pua(lista, u + 0.2, -s * randf_range(0.55, 0.85), r, r * 0.55, randf_range(5.0, 40.0), lado * -s * 2.0, sale + 0.01, GeodaCristal.ROCA)
		u += 0.56
	_puas = GeodaPuas.crea(self, lista)
	_raja = GeodaRaja.linea(self, global_position, hacia, VELOCIDAD, LARGO / VELOCIDAD + AGUANTA)


func _pua(lista: Array, u: float, x: float, alto: float, radio: float, grados: float, ladea: Vector3, sale: float, tinte: Color) -> void:
	var lado := hacia.cross(Vector3.UP).normalized()
	lista.append([GeodaPuas.pua(hacia * u + lado * x, hacia + ladea, grados, radio, alto, randf() * TAU), sale, sale + AGUANTA, tinte])


func _corta(donde: Vector3) -> void:
	cortada = true
	_puas.corta()
	_raja.corta()
	GeodaTrozos.revienta(get_parent(), donde, 7, 0.3, 3.2, 0.34, -hacia * 1.5)


## Ha perdido contra otro ataque: no pasa de ahi
func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	if not cortada:
		_corta(Vector3(punto.x, 0.55, punto.z) - hacia * 0.2)


func _physics_process(dt: float) -> void:
	if avance >= LARGO or cortada:
		if not is_instance_valid(_puas) and not is_instance_valid(_raja):
			queue_free()
		return
	var antes := avance
	avance = minf(LARGO, avance + VELOCIDAD * dt)
	var a := global_position + hacia * (antes - (0.6 if antes == 0.0 else 0.0)) + Vector3.UP * 0.55
	var b := global_position + hacia * (avance + 0.25) + Vector3.UP * 0.55
	if Barrera.detiene(get_tree(), a, b, 0.30, quien, 1.0, _ficha) != null:
		_corta(a + hacia * 0.2)
		return
	var lado := hacia.cross(Vector3.UP).normalized()
	_ficha.frente(a, b, lado * ANCHO * 0.35, 0.2, ALTO)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or _dados.has(e) or e.global_position.y > 1.3:
			continue
		var d := e.global_position - global_position
		var u := d.dot(hacia)
		if u > avance + 0.2 or u < avance - VELOCIDAD * COLA or u < -0.4 or absf(d.dot(lado)) > ANCHO * 0.5 + e.radio * 0.7:
			continue
		if not _ficha.ahora():
			return
		_dados[e] = true
		e.recibe(DANO, hacia, EMPUJE)
		e.eleva(ELEVA)
		Efectos.chispas(get_parent(), e.global_position + Vector3.UP * 0.7, Vector3.UP, GeodaCristal.COLOR_MAGENTA, 12)
		if quien is Jugador:
			(quien as Jugador).camara.sacude(0.035, 0.25)
