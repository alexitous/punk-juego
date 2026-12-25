class_name Choque
extends Node3D
## Los ataques chocan con los del enemigo: el mas poderoso anula al otro y sigue adelante; si son parecidos, se anulan los dos.
##
## Cada ataque lleva una ficha (Choque.Ataque) con su poder, que se fija al lanzarlo y no cambia aunque su duenno muera o coma otra fruta.
## En cada paso de fisica dice por donde acaba de pasar (tramo, frente, disco o arco). Este nodo corre el ultimo, cuando ya se han movido todos,
## busca las fichas de distinto bando que se han encontrado y llama a `pierde` de las que pierden. En una habilidad bastan estas lineas:
##     ficha = Choque.nuevo(quien, "arpon", _anula)       al lanzar
##     ficha.tramo(antes, ahora, RADIO)                   en cada paso
##     func _anula(punto: Vector3, por: Choque.Ataque)    como se deshace
## Lo que hiere en un solo instante cuenta desde un poco antes y, al herir, pregunta `if ficha.ahora():`
##
## Las cuentas van en planta, con el alto aparte: casi todo pasa entre los pies y la cabeza, y asi una raiz del suelo tambien topa con una bala.

signal chocan(a: Ataque, b: Ataque, gana: Ataque, punto: Vector3)   ## gana: null si se anulan los dos

const PAREJO := 1             ## con esta diferencia de poder, o menos, se anulan los dos
const SUELTO := 2             ## poder de un disparo sin fruta ni temple
const HOLGURA := 0.35         ## metros de alto que se perdonan
const BRAZOS := 0.8           ## parte de los dos alcances a la que se encuentran dos golpes cara a cara
const RECULA := 4.6           ## m/s con que retrocede quien pierde un golpe: dos tercios de metro
const PESA := 3.0             ## niveles de fruta que vale doblar en puntuacion de poder al otro
const CORRIENTE := 70.0       ## hasta esta puntuacion no cuenta

## VUELA: esta en el aire. GOLPE: cuerpo a cuerpo, desde que el brazo sale. RAYO: todavia no ha salido; hasta entonces solo se cruza con golpes y otros rayos
enum { VUELA, GOLPE, RAYO }
enum { TRAMO, ARCO }

# lo que se ve
const CABEN := 6              ## estrellas a la vez
const DURA := 0.42
const CABE := 0.17            ## talla maxima por metro de distancia a la camara: de cerca no llena la pantalla
const SUBE := 0.45            ## metros que se dibuja por encima de donde chocan: delante del jugador lo tapa su propia espalda
const JUNTA := 24             ## pasos en que los choques de los mismos dos ataques cuentan como uno
const TINTA := Color(0.07, 0.05, 0.06)
const TEMPLE := Color(0.36, 0.10, 0.16)       ## color de un golpe con temple
const NEUTRO := Color(0.86, 0.36, 0.17)       ## y de la bola del muneco

static var activo := true     ## false: nada choca y el muro lanzado y la tenaza paran todo, como si esta regla no existiera (torneo)
static var _lista: Array[Ataque] = []      ## los que se han movido en este paso
static var _antes: Array[Ataque] = []      ## los del paso anterior: los usa quien pregunta a mitad de paso
static var _x := PackedFloat32Array()      ## circulo que encierra a cada uno: con esto se descartan casi todas las parejas
static var _z := PackedFloat32Array()
static var _r := PackedFloat32Array()
static var _b := PackedInt32Array()
static var _orden := PackedInt64Array()    ## de izquierda a derecha: donde empieza cada uno y, en las tres ultimas cifras, cual es
static var _punto := Vector3.ZERO          ## donde se han tocado los dos ultimos
static var _uno: Choque
static var _cuadro: QuadMesh
static var _pintura: ShaderMaterial

var jugador: Luchador         ## el que mira: sus choques se ven mas grandes y con texto
var _estrellas: Array[Dictionary] = []
var _vistos := {}             ## pareja de ataques -> paso en que se enseno su ultimo choque
var _dibujo: MultiMeshInstance3D


## La ficha de un ataque
class Ataque:
	extends RefCounted

	var quien: Luchador
	var bando := 0
	var id := ""
	var fruta := ""
	var poder := 0
	var poderio := 1           ## puntuacion de poder de quien lo lanza (Luchador.poderio), tambien la que tenia al lanzarlo
	var rama := &""            ## la de los talentos que lo mejoran (Autoria)
	var clase := VUELA
	var pierde: Callable       ## (punto, por): deshacer el ataque
	var vence: Callable        ## (el otro, punto) -> bool: true si ya se ha encargado el de lo que le pasa al otro
	var haz := 0               ## numero comun de los que van juntos (los carriles de una ola): lo ancho que los corta, los corta a la vez
	var vivo := true
	var corte := Vector3.ZERO  ## donde lo han anulado
	var rompio := -9           ## paso en que se miro por ultima vez que rompia del escenario (Destrozos)

	# por donde ha pasado en este paso, en planta
	var paso := -9
	var forma := TRAMO
	var a := Vector2.ZERO      ## en un arco, el centro
	var b := Vector2.ZERO      ## en un arco, hacia donde mira
	var radio := 0.0           ## en un arco, el alcance
	var coseno := -1.0
	var bajo := 0.0
	var alto := 0.0

	## Algo de ese grosor que ha ido de un punto a otro
	func tramo(de: Vector3, hasta: Vector3, grueso: float) -> void:
		forma = TRAMO
		a = Vector2(de.x, de.z)
		b = Vector2(hasta.x, hasta.z)
		radio = grueso
		var h := minf(grueso, 0.4)
		bajo = minf(de.y, hasta.y) - h
		alto = maxf(de.y, hasta.y) + h
		if vivo and poder > 0 and Choque.activo:
			_apunta((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, a.distance_to(b) * 0.5 + grueso)

	## Algo ancho que avanza de frente: `medio` va del centro a uno de sus lados
	func frente(de: Vector3, hasta: Vector3, medio: Vector3, grueso: float, alto_: float) -> void:
		var c := (de + hasta) * 0.5
		tramo(c - medio, c + medio, grueso + de.distance_to(hasta) * 0.5)
		alto = maxf(alto, de.y + alto_)

	## Todo alrededor de un punto del suelo
	func disco(centro: Vector3, radio_: float, alto_ := 2.0) -> void:
		tramo(centro, centro, radio_)
		bajo = centro.y
		alto = centro.y + alto_

	## Lo que barre por delante alguien plantado en `centro`. coseno_: el de medio arco
	func arco(centro: Vector3, mira: Vector3, alcance: float, coseno_: float, alto_ := 2.0) -> void:
		forma = ARCO
		a = Vector2(centro.x, centro.z)
		b = Vector2(mira.x, mira.z).normalized()
		radio = alcance
		coseno = coseno_
		bajo = centro.y
		alto = centro.y + alto_
		if vivo and poder > 0 and Choque.activo:
			_apunta(a.x, a.y, alcance)

	func _apunta(x: float, z: float, r: float) -> void:
		var ahora_ := Engine.get_physics_frames()
		if paso == ahora_:   # ya estaba en la lista de este paso: vale lo ultimo que diga
			var i: int = Choque._lista.find(self)
			if i >= 0:
				Choque._x[i] = x
				Choque._z[i] = z
				Choque._r[i] = r
				return
		paso = ahora_
		Choque._lista.append(self)
		Choque._x.append(x)
		Choque._z.append(z)
		Choque._r.append(r)
		Choque._b.append(bando)

	## Va a herir en este mismo instante: se mide ya con todo lo que tenga por medio, de cerca a lejos.
	## false: lo han anulado, ahora o antes, y se ha quedado en `corte`
	func ahora() -> bool:
		if is_instance_valid(quien):
			Autoria.pon(quien, rama, id)
		if vivo and poder > 0 and Choque.activo:
			Choque._al_instante(self)
		if vivo and Destrozos.actual:
			Destrozos.actual.hiere(self, true)
		if vivo:
			Sonido.cae(self)
		return vivo

	## Contra otro, seguiria intacto
	func puede_con(otro: Ataque) -> bool:
		return poder + Choque.ventaja(self, otro) - otro.poder > PAREJO

	func color() -> Color:
		if fruta != "":
			return Frutas.FICHAS[fruta][1]
		return TEMPLE if clase == GOLPE else NEUTRO


## Ficha de una habilidad de fruta: las que chocan estan en Frutas.ATAQUES
static func nuevo(quien: Luchador, id: String, pierde := Callable(), clase := VUELA) -> Ataque:
	var x := Ataque.new()
	x.quien = quien
	x.bando = quien.bando
	x.poderio = quien.poderio()
	x.id = id
	x.fruta = Frutas.ATAQUES[id][0]
	x.poder = Frutas.poder(id)
	x.pierde = pierde
	x.clase = clase
	x.rama = Autoria.FRUTA
	if quien.dotes != null:
		x.poder = quien.dotes.poder(x.rama, x.poder)
	Sonido.sale(x)
	return x


## De algo sin fruta. poder 0: ni para nada ni lo paran
static func suelto(quien: Luchador, id: String, poder: int, pierde := Callable(), clase := VUELA) -> Ataque:
	var x := Ataque.new()
	x.quien = quien
	x.bando = quien.bando
	x.poderio = quien.poderio()
	x.id = id
	x.poder = poder
	x.pierde = pierde
	x.clase = clase
	x.rama = Autoria.SUELTOS.get(id, &"")
	if quien.dotes != null:
		x.poder = quien.dotes.poder(x.rama, x.poder)
	Sonido.sale(x)
	return x


## Niveles de mas con que choca el primero por ser quien lo lanza mucho mas poderoso (menos, si es al reves): PESA por cada vez que lo dobla en
## puntuacion. Por debajo de CORRIENTE todos son gente corriente y manda solo el ataque, como siempre
static func ventaja(p: Ataque, q: Ataque) -> int:
	return int(PESA * log(maxf(p.poderio, CORRIENTE) / maxf(q.poderio, CORRIENTE)) / log(2.0))


## Quien pierde un golpe cuerpo a cuerpo retrocede un poco
static func recula(quien: Luchador, punto: Vector3) -> void:
	var d := quien.global_position - punto
	d.y = 0.0
	quien.empuje = (d.normalized() if d.length() > 0.05 else -quien.global_basis.z) * RECULA * quien.aplomo
	if quien is Jugador:
		(quien as Jugador).gesto("dano")


# ---------------------------------------------------------------- quien se encuentra con quien

func _enter_tree() -> void:
	_uno = self
	process_physics_priority = 100   # el ultimo: cuando todos se han movido


func _exit_tree() -> void:
	_lista.clear()
	_antes.clear()
	_vacia()


static func _vacia() -> void:
	_x.clear()
	_z.clear()
	_r.clear()
	_b.clear()


func _physics_process(_dt: float) -> void:
	if _lista.is_empty():
		if not _antes.is_empty():
			_antes.clear()
		return
	_cruza()
	if Destrozos.actual:      # lo que ha volado en este paso y no se ha anulado
		Destrozos.actual.pasan(_lista)
	var l := _antes
	_antes = _lista
	_lista = l
	_lista.clear()
	_vacia()


## Cada uno solo se mira con los que empiezan, de izquierda a derecha, antes de que el acabe
static func _cruza() -> void:
	var n := mini(_lista.size(), 1000)
	if n < 2:
		return
	_orden.resize(n)
	for i in n:
		_orden[i] = int((_x[i] - _r[i] + 100000.0) * 1000.0) * 1000 + i
	_orden.sort()
	for u in n - 1:
		var i := _orden[u] % 1000
		var acaba := int((_x[i] + _r[i] + 100000.0) * 1000.0 + 1.0) * 1000
		var bi := _b[i]
		var zi := _z[i]
		var ri := _r[i]
		for w in range(u + 1, n):
			if _orden[w] > acaba:
				break
			var k := _orden[w] % 1000
			if _b[k] == bi or absf(_z[k] - zi) > ri + _r[k]:
				continue
			var p := _lista[i]
			var q := _lista[k]
			if p.vivo and q.vivo and _toca(p, q):
				_decide(p, q, _punto)


static func _al_instante(x: Ataque) -> void:
	var minimo := Engine.get_physics_frames() - 1
	var hay := []
	for l: Array in [_lista, _antes]:
		for o: Ataque in l:
			if o.vivo and o.bando != x.bando and o.paso >= minimo and _toca(x, o, true):
				hay.append([x.a.distance_squared_to(Vector2(_punto.x, _punto.z)), o, _punto])
	if hay.size() > 1:
		hay.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for h: Array in hay:
		if x.vivo and h[1].vivo:
			_decide(x, h[1], h[2])


## Se han encontrado en este paso? Deja en _punto donde. `ya`: p sale en este instante, asi que si es un rayo tambien vale contra lo que vuela
static func _toca(p: Ataque, q: Ataque, ya := false) -> bool:
	if p.bajo > q.alto + HOLGURA or q.bajo > p.alto + HOLGURA:
		return false
	if (q.clase == RAYO and p.clase == VUELA) or (p.clase == RAYO and q.clase == VUELA and not ya):
		return false
	var c := Vector2.ZERO
	if p.forma == TRAMO and q.forma == TRAMO:
		var par := Geometry2D.get_closest_points_between_segments(p.a, p.b, q.a, q.b)
		var suma := p.radio + q.radio
		if par[0].distance_squared_to(par[1]) > suma * suma:
			return false
		c = par[0].lerp(par[1], p.radio / maxf(suma, 0.001))   # mas cerca del pequeno, que es donde se ve
	elif p.forma == ARCO and q.forma == ARCO:
		# dos golpes: se encuentran si van el uno hacia el otro
		var d := q.a - p.a
		var lejos := d.length()
		if lejos > (p.radio + q.radio) * BRAZOS:
			return false
		d = d / lejos if lejos > 0.05 else p.b
		if d.dot(p.b) < maxf(p.coseno, 0.2) or -d.dot(q.b) < maxf(q.coseno, 0.2):
			return false
		c = p.a + d * lejos * p.radio / (p.radio + q.radio)
	else:
		var arco := p if p.forma == ARCO else q
		var otro := q if p.forma == ARCO else p
		c = Geometry2D.get_closest_point_to_segment(arco.a, otro.a, otro.b)
		if not _en_arco(arco, c, otro.radio):
			c = Geometry2D.get_closest_point_to_segment(arco.a + arco.b * arco.radio * 0.6, otro.a, otro.b)
			if not _en_arco(arco, c, otro.radio):
				return false
		c = c.move_toward(arco.a, minf(otro.radio, c.distance_to(arco.a) * 0.5))
	# a la altura del mas fino de los dos
	var y := (p.bajo + p.alto) * 0.5 if p.alto - p.bajo < q.alto - q.bajo else (q.bajo + q.alto) * 0.5
	_punto = Vector3(c.x, clampf(y, maxf(0.25, maxf(p.bajo, q.bajo)), maxf(0.25, minf(p.alto, q.alto))), c.y)
	return not (_separados(p, _punto) or _separados(q, _punto))


static func _en_arco(arco: Ataque, c: Vector2, grueso: float) -> bool:
	var d := c - arco.a
	var lejos := d.length()
	return lejos < arco.radio + grueso and d.dot(arco.b) > minf(lejos * arco.coseno, lejos) - grueso and d.dot(arco.b) > -0.1


## A lo que vuela ya lo para la barrera; lo que barre alrededor de alguien no pasa al otro lado de una
static func _separados(x: Ataque, punto: Vector3) -> bool:
	if (x.forma == TRAMO and x.radio < 1.0) or not is_instance_valid(x.quien):
		return false
	for n in _uno.get_tree().get_nodes_in_group(Barrera.GRUPO) if is_instance_valid(_uno) else []:
		var q := n as Barrera
		if q.duenno != x.quien and q.bloquea() and not q.es_ataque() and not q.corta(Vector3(x.a.x, punto.y, x.a.y), punto, 0.0).is_empty():
			return true
	return false


## Se han encontrado: quien aguanta y quien no
static func _decide(p: Ataque, q: Ataque, punto: Vector3) -> void:
	var dif := p.poder - q.poder + ventaja(p, q)
	var gana: Ataque = null
	if dif > PAREJO:
		gana = p
	elif dif < -PAREJO:
		gana = q
	if is_instance_valid(_uno):   # antes de deshacerlos: todavia estan donde se han encontrado
		_uno._ensena(p, q, gana, punto)
	if gana != p:
		_anula(p, q, punto, gana)
	if gana != q:
		_anula(q, p, punto, gana)
	for x: Ataque in [p, q]:
		if is_instance_valid(x.quien) and x.quien is Jugador:
			(x.quien as Jugador).ha_chocado(x, q if x == p else p, gana)
	if is_instance_valid(_uno):
		_uno.chocan.emit(p, q, gana, punto)


static func _anula(x: Ataque, por: Ataque, punto: Vector3, gana: Ataque) -> void:
	x.vivo = false
	x.corte = punto
	if gana == por and por.vence.is_valid() and por.vence.call(x, punto):
		return
	if x.pierde.is_valid():
		x.pierde.call(punto, por)
	if x.haz != 0:   # los de al lado que tambien toca, a la vez
		for o in _lista:
			if o.haz == x.haz and o.vivo and _toca(o, por):
				o.vivo = false
				o.corte = _punto
				if o.pierde.is_valid():
					o.pierde.call(_punto, por)


# ---------------------------------------------------------------- lo que se ve

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_dibujo = _hazlo()
	add_child(_dibujo)


static func _hazlo() -> MultiMeshInstance3D:
	if _cuadro == null:
		_cuadro = QuadMesh.new()
		_cuadro.size = Vector2(2.0, 2.0)
		_pintura = ShaderMaterial.new()
		_pintura.shader = load("res://sombreadores/choque.gdshader")
		_pintura.render_priority = 4
		_pintura.set_shader_parameter("cabe", CABE)
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_colors = true
	m.multimesh.use_custom_data = true
	m.multimesh.mesh = _cuadro
	m.multimesh.instance_count = CABEN
	m.multimesh.visible_instance_count = 0
	m.material_override = _pintura
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)   # las coloca el sombreador
	return m


## Copia quieta y diminuta, para compilar el sombreador durante la carga
static func muestra(padre: Node3D) -> void:
	var m := _hazlo()
	m.multimesh.visible_instance_count = 1
	m.multimesh.set_instance_transform(0, Transform3D())
	m.multimesh.set_instance_color(0, Color.WHITE)
	m.multimesh.set_instance_custom_data(0, Color(0.3, 1.0, 0.5, 1.0))
	padre.add_child(m)


## Una estrella con los colores de los dos. La del que mira, grande, con texto y sacudida; las de los demas, pequenas.
## Lo que choca muchas veces seguidas (una rafaga contra una ola) ensena la primera y, despues, solo chispas
func _ensena(p: Ataque, q: Ataque, gana: Ataque, punto: Vector3) -> void:
	var fuerte := gana if gana != null else p
	var debil := q if fuerte == p else p
	var mio := p.quien == jugador or q.quien == jugador
	var ahora_ := Engine.get_physics_frames()
	var clave := hash([mini(p.quien.get_instance_id(), q.quien.get_instance_id()), maxi(p.quien.get_instance_id(), q.quien.get_instance_id()), p.id if p.id < q.id else q.id, q.id if p.id < q.id else p.id]) if is_instance_valid(p.quien) and is_instance_valid(q.quien) else 0
	var repetido: bool = ahora_ - int(_vistos.get(clave, -999)) < JUNTA
	if repetido:
		if mio or _estrellas.size() < CABEN / 2:
			Efectos.chispas(get_parent(), punto, Vector3.UP, debil.color().lightened(0.1), 5)
		return
	_vistos[clave] = ahora_
	if _vistos.size() > 60:
		_vistos.clear()
	var poder := maxi(p.poder, q.poder)
	# de donde viene el que gana: la estrella se abre hacia el otro lado
	var va := debil.quien.global_position - fuerte.quien.global_position if is_instance_valid(debil.quien) and is_instance_valid(fuerte.quien) else Vector3.RIGHT
	va.y = 0.0
	va = va.normalized() if va.length() > 0.05 else Vector3.RIGHT
	if _estrellas.size() >= CABEN:   # la que ya se esta apagando deja su sitio, y nunca una del jugador a otra ajena
		var sobra := 0
		for i in _estrellas.size():
			if not _estrellas[i]["mio"]:
				sobra = i
				break
		if _estrellas[sobra]["mio"] and not mio:
			return
		_estrellas.remove_at(sobra)
	var talla := (1.15 + 0.06 * poder) if mio else (0.62 + 0.03 * poder)
	_estrellas.append({"donde": punto + Vector3.UP * SUBE, "va": va, "a": fuerte.color(), "b": debil.color(), "edad": 0.0, "gana": gana != null, "talla": talla, "azar": randf(), "mio": mio})
	_dibuja()
	var j := (p.quien if p.quien == jugador or not q.quien is Jugador else q.quien) as Jugador
	if j != null:
		j.camara.sacude(0.022 + 0.006 * poder, 0.32)   # la de un bot llega a la pantalla solo si pasa cerca
	if not mio:
		return
	Efectos.chispas(get_parent(), punto, -va + Vector3.UP * 0.5, fuerte.color(), 9)
	Efectos.chispas(get_parent(), punto, va + Vector3.UP * 0.5, debil.color(), 9)
	if jugador.marcador:
		var suyo := p if p.quien == jugador else q
		var otro := q if suyo == p else p
		var que: String = "¡EMPATE!" if gana == null else ("¡GANAS!" if gana == suyo else "¡TE ANULA!")
		# por encima de la onda: mas abajo salen los numeros de dano
		var lejos := (jugador as Jugador).camara.lente.global_position.distance_to(punto)
		jugador.marcador.texto(punto + Vector3.UP * (SUBE + minf(talla, lejos * CABE) * 0.95), "%s  %d – %d" % [que, suyo.poder + maxi(0, ventaja(suyo, otro)), otro.poder + maxi(0, ventaja(otro, suyo))], TINTA if gana == null else gana.color().darkened(0.1))


func _process(dt: float) -> void:
	if _estrellas.is_empty():
		return
	for i in range(_estrellas.size() - 1, -1, -1):
		_estrellas[i]["edad"] += dt / DURA
		if _estrellas[i]["edad"] >= 1.0:
			_estrellas.remove_at(i)
	_dibuja()


## MODEL_MATRIX[0]: hacia donde empuja el que gana, con el tamanno. [1]: color del que pierde
func _dibuja() -> void:
	var m := _dibujo.multimesh
	m.visible_instance_count = _estrellas.size()
	for i in _estrellas.size():
		var e := _estrellas[i]
		var c: Color = e["b"]
		m.set_instance_transform(i, Transform3D(Basis((e["va"] as Vector3) * float(e["talla"]), Vector3(c.r, c.g, c.b), Vector3.BACK), e["donde"]))
		m.set_instance_color(i, e["a"])
		m.set_instance_custom_data(i, Color(e["edad"], float(e["gana"]), e["azar"], float(e["mio"])))
