class_name GambitoJaque
extends Node3D
## Jaque mate: un tablero de 8 por 8 bajo el rival, que se mueve despacio, y tres piezas gigantes que caen una tras otra sobre la casilla donde esta:
## el alfil por su diagonal, la torre por su fila y la dama a plomo. Las dos primeras se apartan por donde han venido y se quedan dando jaque.
## Vive por su cuenta y se borra solo.

const LADO := 1.25             ## metros de cada casilla: diez en total
const FILAS := 8
const FRENA := 0.4
const ABRE := 0.30             ## segundos en que se despliega el tablero
const GOLPES := [
	# pieza, segundo en que elige casilla, segundo en que cae, dano, radio, empuje, casillas desde las que viene, metros de alto, talla, si es de marfil
	["alfil", 0.42, 0.78, 10.0, 1.15, 2.6, 4.0, 5.0, 1.10, 0.0],
	["torre", 1.02, 1.38, 10.0, 1.25, 2.6, 4.5, 5.0, 0.76, 1.0],
	["dama", 1.66, 2.20, 36.0, 2.1, 7.0, 0.0, 13.0, 1.28, 0.0],
]
const APARTA := 0.26           ## lo que tardan alfil y torre en echarse atras
const DEJA := 2.1              ## casillas que se retiran
const FIN := 3.05              ## segundo en que todo se hunde
const HUNDE := 0.40
const ASOMA := 0.15            ## segundos antes de caer en que cada pieza ya choca con otros ataques

var quien: Luchador
var blanco: Luchador
var _t := 0.0
var _giro := 0.0
var _filas := Vector3.ZERO     ## ejes del tablero
var _columnas := Vector3.ZERO
var _casillas: GambitoCasillas
var _golpes: Array[Dictionary] = []


static func lanza(quien_: Luchador, blanco_: Luchador, donde: Vector3) -> GambitoJaque:
	var g := GambitoJaque.new()
	g.quien = quien_
	g.blanco = blanco_
	var d := GambitoMano.llano(donde - quien_.global_position)
	g._giro = atan2(d.x, d.z) if d.length() > 0.1 else quien_.rotation.y
	g._filas = Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, g._giro)
	g._columnas = Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, g._giro)
	# el rival queda en el centro de una de las cuatro casillas de en medio
	g.position = GambitoMano.llano(donde) - (g._filas + g._columnas) * LADO * 0.5
	quien_.get_parent().add_child(g)
	var lista := []
	for z in FILAS:
		for x in FILAS:
			var p := g._centro(x, z)
			var lejos := p.distance_to(GambitoMano.llano(donde))
			lista.append([p, LADO, g._giro, (x + z) % 2, 0.022 * lejos, FIN + 0.10 + 0.022 * lejos])
	g._casillas = GambitoCasillas.crea(quien_.get_parent(), lista)
	for v: Array in GOLPES:
		g._golpes.append({"que": v, "pieza": null, "ficha": null, "meta": Vector3.ZERO, "viene": Vector3.ZERO, "fase": 0})
	return g


## Centro de esa casilla: columna x (de izquierda a derecha) y fila z (hacia el fondo)
func _centro(x: int, z: int) -> Vector3:
	return global_position + _columnas * (x - 3.5) * LADO + _filas * (z - 3.5) * LADO


## Casilla en la que esta un punto, o la mas cercana del tablero
func _casilla(p: Vector3) -> Vector2i:
	var d := p - global_position
	return Vector2i(clampi(floori(d.dot(_columnas) / LADO + 4.0), 0, FILAS - 1), clampi(floori(d.dot(_filas) / LADO + 4.0), 0, FILAS - 1))


func _dentro(e: Luchador) -> bool:
	var d := e.global_position - global_position
	return maxf(absf(d.dot(_columnas)), absf(d.dot(_filas))) < LADO * FILAS * 0.5 + 0.2 and e.global_position.y < 2.5


func _physics_process(dt: float) -> void:
	_t += dt
	if _t > FIN + HUNDE + 0.1 or not is_instance_valid(quien):
		_borra()
		return
	if _t > ABRE * 0.5 and _t < FIN:
		for e in GambitoMano.rivales(quien):
			if _dentro(e):
				e.frena(FRENA, 0.2)
	for g in _golpes:
		_mueve(g)
		if is_instance_valid(g["pieza"]):
			g["pieza"].despeja(dt)


func _borra() -> void:
	for g in _golpes:
		if is_instance_valid(g["pieza"]):
			g["pieza"].queue_free()
	if _t < FIN and is_instance_valid(_casillas):
		_casillas.recoge()
	queue_free()


## fase: 0 espera, 1 cae, 2 clavada, 3 rota
func _mueve(g: Dictionary) -> void:
	var q: Array = g["que"]
	match int(g["fase"]):
		0:
			if _t >= q[1]:
				_elige(g)
		1:
			var pieza: GambitoPieza = g["pieza"]
			var u := clampf((_t - q[1]) / (q[2] - q[1]), 0.0, 1.0)
			var antes := pieza.position
			var k := u * u
			pieza.position = g["meta"] + g["viene"] * (1.0 - k)
			var ficha: Choque.Ataque = g["ficha"]
			if Barrera.detiene(get_tree(), antes + Vector3.UP * 0.8, pieza.position + Vector3.UP * 0.5, 0.4, quien, 1.0, ficha) != null:
				_pierde(pieza.position, null, g)
				return
			if _t > q[2] - ASOMA:
				ficha.disco(g["meta"], q[4], 2.6)
			if u >= 1.0 and ficha.ahora():
				ficha.vivo = false
				_da(g)
		2:
			var pieza: GambitoPieza = g["pieza"]
			if not is_instance_valid(pieza):
				return
			var pasa: float = _t - q[2]
			var bota := exp(-pasa * 13.0) * cos(pasa * 34.0) * 0.16
			pieza.scale = Vector3(1.0 + bota * 0.7, 1.0 - bota, 1.0 + bota * 0.7) * float(q[8])
			# el alfil y la torre se retiran por su linea y se quedan amenazando
			var p: Vector3 = g["meta"]
			if q[6] > 0.0:
				p += GambitoMano.llano(g["viene"]).normalized() * float(g["deja"]) * smoothstep(0.16, 0.16 + APARTA, pasa)
			var baja := clampf((_t - FIN) / HUNDE, 0.0, 1.0)
			pieza.position = p - Vector3.UP * (pieza.alto() * float(q[8]) + 0.1) * baja * baja


## Elige la casilla donde esta el rival y enciende la linea por la que viene la pieza
func _elige(g: Dictionary) -> void:
	var q: Array = g["que"]
	if not is_instance_valid(blanco) or not blanco.en_pie() or not _dentro(blanco):
		blanco = _otro()
	var c := _casilla(blanco.global_position if blanco != null else global_position + (_filas + _columnas) * 0.1)
	g["fase"] = 1
	g["meta"] = _centro(c.x, c.y)
	# de que lado viene: el que mas tablero tenga por detras
	var sx := -1 if c.x >= 4 else 1
	var sz := 1 if c.y <= 4 else -1
	var va := Vector2i.ZERO
	match q[0]:
		"alfil":
			va = Vector2i(sx, sz)
		"torre":
			va = Vector2i(-sx, 0)
	var viene := (_columnas * va.x + _filas * va.y) * LADO
	g["viene"] = viene * float(q[6]) + Vector3.UP * float(q[7])
	g["deja"] = viene.length() * minf(DEJA, _cabe(c, va))
	var pieza := GambitoPieza.crea(q[0], q[9], true)
	pieza.scale = Vector3.ONE * float(q[8])
	pieza.position = g["meta"] + g["viene"]
	pieza.rotation.y = atan2(-viene.x, -viene.z) if va != Vector2i.ZERO else _giro + PI
	get_parent().add_child(pieza)
	g["pieza"] = pieza
	g["ficha"] = Choque.nuevo(quien, "jaque", func(p: Vector3, por: Choque.Ataque) -> void: _pierde(p, por, g))
	# la casilla amenazada y las de su linea, en granate
	var salen: Array[Vector2i] = [c]
	var rayos: Array[Vector2i] = [va, -va]
	if q[0] == "dama":
		rayos = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]
	for r in rayos:
		for k in range(1, FILAS):
			var p := c + r * k
			if p.x < 0 or p.y < 0 or p.x >= FILAS or p.y >= FILAS:
				break
			salen.append(p)
	_vuelve_al_color()
	for p in salen:
		var lejos := Vector2(p - c).length()
		_casillas.cambia(p.y * FILAS + p.x, GambitoCasillas.GRANATE, _casillas.reloj + 0.012 * lejos)
	g["linea"] = salen


## Casillas que quedan en el tablero hacia ese lado
func _cabe(c: Vector2i, va: Vector2i) -> float:
	var n := 0
	for k in range(1, FILAS):
		var p := c + va * k
		if p.x < 0 or p.y < 0 or p.x >= FILAS or p.y >= FILAS:
			break
		n = k
	return maxf(1.0, n)


func _vuelve_al_color() -> void:
	for g in _golpes:
		for p: Vector2i in g.get("linea", []):
			_casillas.cambia(p.y * FILAS + p.x, (p.x + p.y) % 2, -1.0)
		g["linea"] = []


func _otro() -> Luchador:
	var mejor: Luchador = null
	var cerca := INF
	for e in GambitoMano.rivales(quien):
		if _dentro(e) and e.global_position.distance_to(global_position) < cerca:
			cerca = e.global_position.distance_to(global_position)
			mejor = e
	return mejor


func _da(g: Dictionary) -> void:
	var q: Array = g["que"]
	g["fase"] = 2
	var meta: Vector3 = g["meta"]
	var pieza: GambitoPieza = g["pieza"]
	pieza.position = meta
	var viene := GambitoMano.llano(g["viene"])
	for e in GambitoMano.rivales(quien):
		var d := GambitoMano.llano(e.global_position - meta)
		if d.length() > q[4] + e.radio * 0.5 or e.global_position.y > 2.6 or Barrera.detiene(get_tree(), meta + Vector3.UP, e.pecho(), 0.0, quien) != null:
			continue
		# sale de la casilla hacia el lado contrario al que vino la pieza
		var fuera := d.normalized() if d.length() > 0.25 else (-viene.normalized() if viene.length() > 0.1 else (_columnas - _filas * 0.4).normalized())
		e.recibe(q[3], fuera, q[5])
	var mundo: Node3D = get_parent()
	var dama: bool = q[0] == "dama"
	if dama:
		GambitoTrozos.salpica(mundo, meta, 1.15, 14, 5.6, 0.40)
	Efectos.aro(mundo, meta + Vector3.UP * GambitoCasillas.ENCIMA, q[4] + (0.9 if dama else 0.3), GambitoPieza.COLOR_GRANATE, 0.5 if dama else 0.34, 0.24)
	Efectos.humo(mundo, meta + Vector3.UP * 0.15, Color(0.86, 0.80, 0.70), 12 if dama else 7, 0.34 if dama else 0.24, 5.4 if dama else 3.4, 0.7, 0.6)
	if quien is Jugador:
		(quien as Jugador).camara.sacude(0.13 if dama else 0.05, 0.5 if dama else 0.28)


## Un ataque mas fuerte o una barrera se come esa pieza; las demas siguen
func _pierde(_punto: Vector3, _por: Choque.Ataque, g: Dictionary) -> void:
	g["fase"] = 3
	(g["ficha"] as Choque.Ataque).vivo = false
	var pieza: GambitoPieza = g["pieza"]
	if is_instance_valid(pieza):
		pieza.position.y = minf(pieza.position.y, 2.2)
		pieza.astilla(15, 4.4)
		pieza.queue_free()
