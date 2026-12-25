class_name Heridas
extends Node3D
## Lo que les pasa a las paredes y al suelo del pueblo cuando les pegan: grietas, boquetes y crateres. Todo se cura solo.
##   casa.heridas.pared(punto, normal, radio, hacia)     punto y normal, los de Escenario.corta(); radio en metros
##   casa.heridas.suelo(punto, radio)
##   casa.heridas.limpia()                               todo como nuevo, al instante
##   casa.heridas.cascotes.suelta(...)                   los trozos que saltan, de quien los necesite
## Se dibujan en el sombreador de lo herido (villa_heridas.gdshaderinc y villa_crateres.gdshaderinc), sin mallas nuevas. El trozo de malla en el que cae
## una herida cambia de material mientras dura (aparta_trozo / devuelve_trozo): los demas no pagan nada, y sin heridas no se hace ninguna cuenta.

const POR_BARRIO := 14        ## boquetes a la vez en cada barrio: HERIDAS_MAX en villa_heridas.gdshaderinc
const CRATERES := 8           ## crateres a la vez en cada barrio: CRATERES_MAX en villa_crateres.gdshaderinc
const SOLO_GRIETAS := 0.45    ## hasta este radio no se abre la pared: grietas y un desconchon
const MAYOR_PARED := 4.2      ## radio de media fachada abierta
const MAYOR_SUELO := 7.5
const MENOR := 0.16
const CRECE := 0.42           ## lo que suma cada golpe que cae dentro de una herida, en parte de su superficie
const DE_MAS := 1.6           ## y lo mas que llega a medir asi, en veces el mayor de los golpes
const ABRE := 0.10            ## segundos que tarda en abrirse
const DURA := 45.0            ## segundos hasta que se cura, si no la mira la camara
const PACIENCIA := 20.0       ## si la mira, lo que se espera de mas antes de cerrarla a la vista
const CIERRA := 4.0           ## lo que tarda en cerrarse a la vista
const LEJOS := 70.0           ## desde aqui no se nota que se cure de golpe
const HONDO := 3.4            ## metros de habitacion que se ven por el boquete
const MURO := 0.35            ## grueso de la pared, como en el sombreador
const POR_CUADRO := 1500      ## microsegundos por cuadro para buscar la pared y los trozos de cada herida. Lo caro es preparar un trozo la primera vez: uno por cuadro
const DESAJUSTE := 0.32       ## lo que puede estar la pared que se ve delante o detras de la de los choques
const DESAJUSTE_TORRE := 1.1  ## y en los faros y molinos, que se estrechan hacia arriba, detras
const SIN_CASA := 40.0        ## los cilindros mas altos son los troncos gigantes: ahi no se abre nada
const TABLAS := 6
const AFUERA := 1.28          ## hasta donde llegan las losas levantadas de un crater, en radios
const TENDIDO := 0.07         ## metros: lo que esta tendido en el suelo y no levanta mas (tarimas, cesped, rosas de los vientos) se abre con el crater que tiene debajo
const DE_TIERRA := ["hierba", "tierra", "arena"]

const LADRILLO := Color(0.82, 0.52, 0.40)
const YESO := Color(0.95, 0.90, 0.84)
const PIEDRA := Color(0.80, 0.81, 0.88)
const TIERRA := Color(0.64, 0.50, 0.40)


## Una herida de la pared o un crater. Se guarda lo que mide ahora, lo que medira y de donde viene
class Herida:
	var suelo := false
	var punto := Vector3.ZERO
	var normal := Vector3.UP
	var curva := 0.0              ## radio de la torre; 0, pared plana
	var tope := Vector4.ZERO      ## izquierda, derecha, abajo y arriba de su cara, desde el centro
	var hondo := 0.0              ## de la habitacion; en un muro macizo, la del mordisco y en negativo
	var cara := -1                ## numero del obstaculo * 4 + lado
	var azar := 0.0
	var radio := 0.0              ## el que tendra
	var antes := 0.0              ## el que tenia al recibir el ultimo golpe
	var mayor := 0.0              ## el del golpe mas fuerte
	var limite := INF             ## lo mas que cabe en esa pared
	var edad := 0.0               ## desde el ultimo golpe
	var cierra := 0.0             ## de 0 a 1, mientras se cierra a la vista
	var quieta := false           ## ya no cambia: no hay que mandarla otra vez
	var asentada := true          ## ya se sabe por donde va la pared que se ve
	var candidatos := PackedInt32Array()      ## mientras no: trozos en los que falta buscarla
	var puntos: Array[Vector3] = []           ## y lo que se ha encontrado hasta ahora
	var normales: Array[Vector3] = []
	var hallados := PackedInt32Array()
	var caras := PackedInt32Array()           ## trozo y triangulo de cada uno
	var sale := Vector3.UP        ## hacia donde saltan los trozos
	var obra := 0                 ## de que es la pared: 0 ladrillo con revoque, 1 sillares, 2 madera
	var color := Color(0.95, 0.90, 0.84)
	var trozos := PackedInt32Array()
	var barrios: Array[String] = []
	# solo de los crateres, lo que tienen encima
	var altos := PackedFloat32Array()         ## a que alturas hay algo tendido en el suelo
	var tablas := 0               ## 1, tarima con las tablas a lo largo de x; 2, de z
	var blando := false           ## madera, cesped o arena: debajo se ve tierra, sin losas
	var encima: Array[String] = []            ## barrios de los trozos que lo llevan
	var debe := 0.0               ## radio del golpe cuyos trozos aun no han saltado: falta saber de que color

	func ahora() -> float:
		var a := clampf(edad / ABRE, 0.0, 1.0)
		return lerpf(antes, radio, 1.0 - (1.0 - a) * (1.0 - a)) * (1.0 - smoothstep(0.0, 1.0, cierra))


var casa: Escenario
var cascotes := Cascotes.new()
var paredes: Array[Herida] = []
var crateres: Array[Herida] = []

var _rotos := {}              ## barrio -> material herido de sus casas
var _suelos := {}             ## barrio -> material herido de su suelo
var _sanos := {}              ## trozo -> el material que tenia
var _motivos := {}            ## trozo -> {motivo: true}, los que lo tienen apartado
var _cajones := {}            ## trozo -> AABB en el mundo
var _suelo_de := {}           ## barrio -> numero del trozo de su suelo
var _firme := {}              ## barrio -> imagen pequena de su suelo: que textura toca en cada sitio
var _por_mirar: Array[Array] = []      ## [herida, trozo]: falta saber si le llega
var _listos := {}             ## trozos que ya tienen hecho el arbol de triangulos con el que se buscan los rayos
var _tablas := {}             ## trozo -> [indices, CUSTOM0, colores, vertices, UV] de los ultimos en los que se ha mirado de que es la pared
var _sucios := {}             ## barrios que hay que volver a mandar a la tarjeta
var _polvo := 0.0             ## segundos hasta que se pueda soltar otra nube


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cascotes)
	set_process(false)


func _exit_tree() -> void:
	limpia()


# ---------------------------------------------------------------- golpes

## hacia: por donde iba el ataque (sirve para echar los cascotes); si no se sabe, Vector3.ZERO
func pared(punto: Vector3, normal: Vector3, radio: float, hacia := Vector3.ZERO) -> void:
	if absf(normal.y) > 0.75:
		return
	if casa.destrozos and casa.destrozos.derrumbes and casa.destrozos.derrumbes.en_ruina(punto):
		return
	var c := _cara(punto, normal)
	if c.is_empty():
		return
	radio = clampf(minf(radio, c["limite"]), MENOR, MAYOR_PARED)
	for h in paredes:
		if h.cara == c["cara"] and h.cierra < 0.5 and _hasta(h, punto) < maxf(h.radio * 0.92, 0.22):
			_agranda(h, radio, MAYOR_PARED)
			if _polvo <= 0.0:      # con una rafaga o un rayo mantenido, los trozos se reutilizarian antes de llegar al suelo
				_efectos_pared(h, punto, radio * 0.6, hacia)
			return
	var h := Herida.new()
	h.cara = c["cara"]
	h.normal = c["normal"]
	h.curva = c["curva"]
	h.tope = c["tope"]
	h.hondo = c["hondo"]
	h.limite = c["limite"]
	h.radio = radio
	h.mayor = radio
	h.azar = fposmod(punto.x * 1.37 + punto.y * 2.11 + punto.z * 0.73, 6.28)
	h.punto = c["punto"]
	h.asentada = false
	h.candidatos = _candidatos(h)
	paredes.append(h)
	_efectos_pared(h, punto, radio, hacia)
	set_process(true)


func suelo(punto: Vector3, radio: float) -> void:
	var p := Vector3(punto.x, 0.0, punto.z)
	radio = clampf(radio, 0.35, MAYOR_SUELO)
	var b := Escenario.barrio(p)
	if b == "" or not _hay_suelo(b, p) or casa.destrozos and casa.destrozos.derrumbes and casa.destrozos.derrumbes.en_ruina(p):
		return
	for h in crateres:
		if h.cierra < 0.5 and h.punto.distance_to(p) < h.radio * 0.8:
			_agranda(h, radio, MAYOR_SUELO)
			if _polvo <= 0.0:
				_nube_suelo(p, radio * 0.6, b)
				_saltan_suelo(h, p, radio * 0.6)
			return
	var h := Herida.new()
	h.suelo = true
	h.punto = p
	h.radio = radio
	h.mayor = radio
	h.azar = fposmod(p.x * 1.7 + p.z * 2.3, 6.28)
	for otro: String in casa.datos.barrios:
		var d: Array = casa.datos.barrios[otro]
		var cerca := Vector3(clampf(p.x, d[1], d[3]), 0.0, clampf(p.z, d[2], d[4]))
		if cerca.distance_to(p) < radio * 1.8 and _trozo_suelo(otro) >= 0:
			h.barrios.append(otro)
			_hueco(crateres, otro, CRATERES)
			h.trozos.append(_trozo_suelo(otro))
	crateres.append(h)
	for i in h.trozos:
		aparta_trozo(i, h)
	_ensucia(h)
	h.obra = int(_de_piedra(b, p))
	h.color = PIEDRA if h.obra else TIERRA
	h.debe = radio
	for i in _encima(h):
		_por_mirar.append([h, i])
	_nube_suelo(p, radio, b)
	_ya_se_sabe(h)
	set_process(true)
	_manda()


func limpia() -> void:
	_por_mirar.clear()
	for h: Herida in paredes + crateres:
		_suelta_trozos(h)
	paredes.clear()
	crateres.clear()
	_sucios.clear()
	for m: ShaderMaterial in _rotos.values():
		m.set_shader_parameter("heridas", 0)
	for m: ShaderMaterial in _suelos.values():
		m.set_shader_parameter("crateres", 0)
	if is_instance_valid(cascotes):
		cascotes.limpia()
	set_process(false)


# ---------------------------------------------------------------- trozos de malla

## Pone al trozo `i` (numero en IslaDatos.trozos) el material herido de su barrio. motivo: lo que se quiera, para devolverlo despues; con que quede uno sigue apartado
func aparta_trozo(i: int, motivo: Variant) -> void:
	var m := casa._trozos[i]
	if m == null:
		return
	if not _motivos.has(i):
		_motivos[i] = {}
		_sanos[i] = m.material_override
		var b := _barrio_de(i)
		m.material_override = material_suelo(b) if (casa.datos.trozos[i] as String).ends_with("_suelo") else material_herido(b)
	_motivos[i][motivo] = true


func devuelve_trozo(i: int, motivo: Variant) -> void:
	if not _motivos.has(i):
		return
	_motivos[i].erase(motivo)
	if _motivos[i].is_empty():
		_motivos.erase(i)
		if is_instance_valid(casa._trozos[i]):
			casa._trozos[i].material_override = _sanos[i]
		_sanos.erase(i)


## El de villa_rota.gdshader de ese barrio: uno para todos sus trozos heridos
func material_herido(b: String) -> ShaderMaterial:
	if not _rotos.has(b):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://sombreadores/villa_rota.gdshader")
		mat.set_shader_parameter("grietas", load("res://sombreadores/heridas_grietas.png"))
		mat.set_shader_parameter("capas", casa._capas() if casa else load(IslaDatos.COMUN + "capas.png"))
		for m: MeshInstance3D in casa._trozos if casa else []:      # el mapa de luz es el del material sano de su barrio
			if m and String(m.name).begins_with(b + "_") and m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial) in casa._mats:
				mat.set_shader_parameter("luz", (m.material_override as ShaderMaterial).get_shader_parameter("luz"))
				break
		mat.set_shader_parameter("heridas", 0)
		if casa:
			mat.set_shader_parameter("pared", casa._pared)
			mat.set_shader_parameter("pegado", casa._pegado)
			casa._de_isla(mat)          # la luz de su mar
			casa._mats.append(mat)      # para que Escenario.aplasta() tambien le llegue
			if casa.destrozos:          # las piezas de lo que se rompe van en el mismo material
				casa.destrozos.prepara(mat)
		_rotos[b] = mat
	return _rotos[b]


## El de villa_suelo_roto.gdshader
func material_suelo(b: String) -> ShaderMaterial:
	if not _suelos.has(b):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://sombreadores/villa_suelo_roto.gdshader")
		mat.set_shader_parameter("laminas", load("res://sombreadores/heridas_crater.png"))
		mat.set_shader_parameter("tierra", load(IslaDatos.COMUN + "tierra.png"))
		var i := _trozo_suelo(b)
		var sano: ShaderMaterial = _sanos.get(i, casa._trozos[i].material_override) if i >= 0 else casa._mat_suelo(b)
		for q: String in ["suelo_a", "suelo_b", "metros", "luz", "zona", "mojada", "aire_calle", "aire_bosque", "solea", "tinte", "sombra", "hueco"]:
			mat.set_shader_parameter(q, sano.get_shader_parameter(q))
		var d: Array = casa.datos.barrios.get(b, ["", 0.0, 0.0, 1.0, 1.0, "adoquin", "adoquin"])
		mat.set_shader_parameter("firme", Vector2(0.0 if d[5] in DE_TIERRA else 1.0, 0.0 if d[6] in DE_TIERRA else 1.0))
		mat.set_shader_parameter("crateres", 0)
		_suelos[b] = mat
	return _suelos[b]


## El trozo se llama <barrio>_<lo que sea>, y el barrio puede llevar guiones bajos (faro_tuerto)
func _barrio_de(i: int) -> String:
	var n: String = casa.datos.trozos[i]
	for b: String in casa.datos.barrios:
		if n.begins_with(b + "_"):
			return b
	return n.get_slice("_", 0)


func _trozo_suelo(b: String) -> int:
	if not _suelo_de.has(b):
		_suelo_de[b] = casa.datos.trozos.find(b + "_suelo")
	var i: int = _suelo_de[b]
	return i if i >= 0 and casa._trozos[i] else -1


func _suelta_trozos(h: Herida) -> void:
	for i in h.trozos:
		devuelve_trozo(i, h)
	h.trozos.clear()


# ---------------------------------------------------------------- donde ha dado

## La cara del obstaculo en la que ha caido el golpe: {} o cara, punto, normal, curva, tope, hondo y limite
func _cara(punto: Vector3, normal: Vector3) -> Dictionary:
	var n := Vector3(normal.x, 0.0, normal.z).normalized()
	var mejor := -1
	var lejos := 0.7
	var lado := 0
	var cerca := casa._cercanos(punto.x - 0.8, punto.z - 0.8, punto.x + 0.8, punto.z + 0.8)
	for i in cerca:
		if i < casa._cajas.size():
			var c := casa._cajas[i]
			var p := _en_caja(c, punto.x - c[0], punto.z - c[1])
			var m := _en_caja(c, n.x, n.z)
			var e := 0 if absf(m.x) > absf(m.y) else 1
			var s := signf(m[e])
			var medio: float = c[2 + e]
			var ancho: float = c[3 - e]
			var d := absf(p[e] * s - medio) + maxf(absf(p[1 - e]) - ancho, 0.0) + maxf(punto.y - c[6], 0.0)
			if d < lejos:
				lejos = d
				mejor = i
				lado = e * 2 + int(s > 0.0)
		else:
			var c := casa._cilindros[i - casa._cajas.size()]
			var d := absf(Vector2(punto.x - c[0], punto.z - c[1]).length() - c[2]) + maxf(punto.y - c[3], 0.0)
			if d < lejos:
				lejos = d
				mejor = i
				lado = 0
	if mejor < 0:
		return {}
	var y := maxf(punto.y, 0.15)
	if mejor >= casa._cajas.size():
		var c := casa._cilindros[mejor - casa._cajas.size()]
		if c[2] < 0.5 or c[3] < 1.5 or c[3] > SIN_CASA:      # farolas, troncos y barriles
			return {}
		n = Vector3(punto.x - c[0], 0.0, punto.z - c[1]).normalized()
		var medio_giro: float = PI * 0.92 * c[2]
		return {"cara": mejor * 4, "normal": n, "curva": c[2], "punto": Vector3(c[0] + n.x * c[2], y, c[1] + n.z * c[2]), "tope": Vector4(-medio_giro, medio_giro, -y, c[3] - 0.35 - y),
				"hondo": minf(HONDO, c[2] * 1.5) if c[2] > 0.9 else -0.2, "limite": c[2] * 0.95 if c[2] > 0.9 else SOLO_GRIETAS}
	var c := casa._cajas[mejor]
	var eje := lado >> 1
	var s := 1.0 if lado & 1 else -1.0
	var p := _en_caja(c, punto.x - c[0], punto.z - c[1])
	p[eje] = s * c[2 + eje]
	p[1 - eje] = clampf(p[1 - eje], -c[3 - eje] + 0.06, c[3 - eje] - 0.06)
	n = Vector3(s * (c[4] if eje == 0 else c[5]), 0.0, s * (-c[5] if eje == 0 else c[4]))
	var u := Vector3(n.z, 0.0, -n.x)
	var en := Vector3(c[0] + p.x * c[4] + p.y * c[5], y, c[1] + p.y * c[4] - p.x * c[5])
	var centro := (Vector3(c[0], y, c[1]) - en).dot(u)
	var tope := Vector4(centro - c[3 - eje], centro + c[3 - eje], -y, c[6] - 0.35 - y)
	# otra casa que sale hacia la calle justo al lado: la herida no pasa de ella
	for i in casa._cercanos(en.x - 6.0, en.z - 6.0, en.x + 6.0, en.z + 6.0):
		if i == mejor or i >= casa._cajas.size() or casa._cajas[i][6] < 1.3:
			continue
		var q := casa._cajas[i]
		var a := INF
		var b := -INF
		var fuera := -INF
		var dentro := INF
		for k in 4:
			var x: float = q[2] * (1.0 if k & 1 else -1.0)
			var z: float = q[3] * (1.0 if k & 2 else -1.0)
			var r := Vector3(q[0] + x * q[4] + z * q[5], 0.0, q[1] + z * q[4] - x * q[5]) - en
			var d := r.dot(n)
			fuera = maxf(fuera, d)
			dentro = minf(dentro, d)
			a = minf(a, r.dot(u))
			b = maxf(b, r.dot(u))
		if fuera < 0.12 or dentro > 1.7:
			continue
		if a > 0.05:
			tope.y = minf(tope.y, a)
		elif b < -0.05:
			tope.x = maxf(tope.x, b)
	var grueso: float = c[2 + eje] * 2.0
	var alto: float = c[6]
	var limite := MAYOR_PARED
	if grueso < 0.55 or alto < 1.6 or tope.y - tope.x < 1.3:
		limite = SOLO_GRIETAS
	return {"cara": mejor * 4 + lado, "normal": n, "curva": 0.0, "punto": en, "tope": tope, "hondo": clampf(grueso - 2.0 * MURO, 0.0, HONDO) if grueso > 1.8 else -clampf(grueso * 0.27, 0.12, 0.45), "limite": limite}


func _en_caja(c: PackedFloat32Array, x: float, z: float) -> Vector2:
	return Vector2(x * c[4] - z * c[5], x * c[5] + z * c[4])


## Metros sobre la pared desde el centro de la herida
func _hasta(h: Herida, p: Vector3) -> float:
	var d := p - h.punto
	return Vector2(d.dot(Vector3(h.normal.z, 0.0, -h.normal.x)), d.y).length() if h.curva == 0.0 else d.length()


## Las casas se dibujan algo torcidas: busca con rayos la pared que se ve, pone en ella el centro y su normal, y apunta a que trozos les toca.
## Un trozo por llamada; devuelve true cuando ha acabado, la haya encontrado o no
func _asienta(h: Herida) -> bool:
	while not h.candidatos.is_empty() and (casa.datos.trozos[h.candidatos[0]] as String).ends_with("_d"):
		h.candidatos.remove_at(0)
	if not h.candidatos.is_empty():
		var i := h.candidatos[0]
		h.candidatos.remove_at(0)
		_tantea(h, i)
		if not h.candidatos.is_empty() and not _elige(h, false):
			return false
	h.asentada = true
	if h.puntos.is_empty() or not _elige(h, true):
		_cura(h)
		return true
	h.puntos.clear()
	h.normales.clear()
	h.caras.clear()
	h.edad = 0.0
	_saltan(h, h.punto, h.radio)
	for i in _candidatos(h):
		if h.hallados.has(i):
			_alcanza(h, i)
		else:
			_por_mirar.append([h, i])
	return true


## Rayos contra un trozo alrededor del golpe, cerca del plano de los choques
func _tantea(h: Herida, i: int) -> void:
	var u := Vector3(h.normal.z, 0.0, -h.normal.x)
	var paso := clampf(h.radio, 0.5, 1.5) * 0.5
	var malla := _triangulos(i)
	var de := casa._trozos[i].position
	for a in range(-2, 3):
		for b in range(-2, 3):
			var x := a * paso
			var y := h.punto.y + b * paso
			if y < 0.05 or x < h.tope.x or x > h.tope.y or y - h.punto.y > h.tope.w:
				continue
			var n := h.normal
			var p := h.punto + u * x
			if h.curva > 0.0:
				n = h.normal.rotated(Vector3.UP, x / h.curva)
				p = h.punto - h.normal * h.curva + n * h.curva
			p.y = y
			var c := malla.intersect_segment(p + n * DESAJUSTE - de, p - n * (DESAJUSTE if h.curva == 0.0 else minf(DESAJUSTE_TORRE, h.curva * 0.6)) - de)
			if c.is_empty():
				continue
			var m: Vector3 = c["normal"]
			if m.dot(n) < 0.0:
				m = -m
			if m.dot(n) < (0.97 if h.curva == 0.0 else 0.92):
				continue
			h.caras.append_array([i, c["face_index"]])
			h.puntos.append((c["position"] as Vector3) + de)
			h.normales.append(m)
			if not h.hallados.has(i):
				h.hallados.append(i)


## De todos los planos con los que han dado los rayos, el de la pared: el que mas repiten y el que pasa por el pie de la caja de los choques.
## Sin `ya`, solo si esta claro
func _elige(h: Herida, ya: bool) -> bool:
	var mejor := -1
	var votos := 0.0
	for k in h.puntos.size():
		var v := 0.0
		if h.curva > 0.0:      # en la torre se vota la distancia al eje
			var r := _al_eje(h, h.puntos[k])
			var cae := h.normales[k].y / sqrt(1.0 - h.normales[k].y * h.normales[k].y)
			for q in h.puntos:
				v += float(absf(_al_eje(h, q) - r + (q.y - h.puntos[k].y) * cae) < 0.03)
			v += 5.0 * float(absf(r - h.curva + 0.10) < 0.06)
		else:
			for q in h.puntos:
				v += float(absf((q - h.puntos[k]).dot(h.normales[k])) < 0.014)
			# a ras de suelo nada esta torcido: el plano de la pared pasa por la caja de los choques
			var pie := (h.puntos[k] - h.punto).dot(h.normal) + h.puntos[k].y * h.normales[k].y / h.normales[k].dot(h.normal)
			v += 5.0 * float(absf(pie) < 0.035)
		if v > votos:
			votos = v
			mejor = k
	if votos < (3.0 if ya else 14.0):
		return false
	if h.curva > 0.0:
		var y := h.normales[mejor].y
		var r := _al_eje(h, h.puntos[mejor]) + (h.puntos[mejor].y - h.punto.y) * y / sqrt(1.0 - y * y)
		h.punto += h.normal * (r - h.curva)
		h.curva = r + 0.012      # los costados son planos: en medio de cada uno la pared queda algo mas adentro
		h.normal = Vector3(h.normal.x * sqrt(1.0 - y * y), y, h.normal.z * sqrt(1.0 - y * y))
	else:
		var n := h.normales[mejor]
		h.punto += h.normal * ((h.puntos[mejor] - h.punto).dot(n) / h.normal.dot(n))
		h.normal = n
	_de_que(h, h.caras[mejor * 2], h.caras[mejor * 2 + 1])
	return true


func _triangulos(i: int) -> TriangleMesh:
	_listos[i] = true
	return casa._trozos[i].mesh.generate_triangle_mesh()      # la malla lo guarda: solo cuesta la primera vez


## De que esta hecha y de que color es, segun el triangulo con el que ha dado el rayo
func _de_que(h: Herida, i: int, cara: int) -> void:
	if not _tablas.has(i):
		if _tablas.size() >= TABLAS:
			_tablas.clear()
		var a := casa._trozos[i].mesh.surface_get_arrays(0)
		_tablas[i] = [a[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_CUSTOM0], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_TEX_UV]]
	var v: int = _tablas[i][0][cara * 3]
	var capa := int(fposmod(_tablas[i][1][v * 4 + 2], 64.0))
	h.obra = 1 if capa == 7 else (2 if capa in [5, 8] else 0)
	h.color = _tablas[i][2][v]


func _al_eje(h: Herida, p: Vector3) -> float:
	var e := h.punto - Vector3(h.normal.x, 0.0, h.normal.z).normalized() * h.curva
	return Vector2(p.x - e.x, p.z - e.z).length()


## Hasta donde llega lo que pinta o quita, desde su centro
func _alcance(h: Herida) -> float:
	return h.radio * 1.55 + 0.75


## Trozos en cuya caja cae la herida
func _candidatos(h: Herida) -> PackedInt32Array:
	var l := _alcance(h) if h.curva == 0.0 else minf(_alcance(h), h.curva * 1.2)
	var u := Vector3(h.normal.z, 0.0, -h.normal.x).abs() * l
	var caja := AABB(h.punto, Vector3.ZERO)
	for q in [u, -u, h.normal * 1.7, -h.normal * 0.4, Vector3.UP * l, Vector3.DOWN * l]:
		caja = caja.expand(h.punto + q)
	return _en_cajon(caja)


## Trozos de casas con algo dentro de esa caja
func _en_cajon(caja: AABB) -> PackedInt32Array:
	var r := PackedInt32Array()
	for i in casa._trozos.size():
		if casa._trozos[i] == null:
			continue
		if not _cajones.has(i):
			var nombre: String = casa.datos.trozos[i]
			_cajones[i] = AABB() if nombre.ends_with("_suelo") or nombre.ends_with("_agua") or nombre.contains("_movil") else AABB(casa._trozos[i].mesh.get_aabb().position + casa._trozos[i].position, casa._trozos[i].mesh.get_aabb().size)
		if (_cajones[i] as AABB).has_volume() and (_cajones[i] as AABB).intersects(caja):
			r.append(i)
	return r


## Los que pueden tener algo tendido en el suelo encima de ese crater
func _encima(h: Herida) -> PackedInt32Array:
	var l := h.radio * AFUERA
	var r := PackedInt32Array()
	for i in _en_cajon(AABB(h.punto + Vector3(-l, 0.006, -l), Vector3(l * 2.0, TENDIDO, l * 2.0))):
		if not (casa.datos.trozos[i] as String).ends_with("_d"):
			r.append(i)
	return r


## Tiene ese trozo algo tendido encima del crater? Rayos hacia abajo, del centro hacia fuera; puede haber varias capas (una alfombra y su dibujo)
func _tendido(h: Herida, i: int) -> bool:
	var malla := _triangulos(i)
	var de := casa._trozos[i].position
	var hay := false
	for a: Array in [[0.0, 1], [0.4, 6], [0.8, 9], [1.15, 12]]:
		for k: int in a[1]:
			var p: Vector3 = h.punto + Vector3(cos(TAU * k / a[1]), 0.0, sin(TAU * k / a[1])) * a[0] * h.radio - de
			var y := TENDIDO - de.y
			for capa in 3:
				var c := malla.intersect_segment(Vector3(p.x, y, p.z), Vector3(p.x, 0.006 - de.y, p.z))
				if c.is_empty():
					break
				y = (c["position"] as Vector3).y - 0.003
				if absf((c["normal"] as Vector3).y) < 0.99:
					continue
				var alto := y + 0.003 + de.y
				if h.altos.size() < 3 and not Array(h.altos).any(func(q: float) -> bool: return absf(q - alto) < 0.003):
					h.altos.append(alto)
				if a[0] < 0.5 and not h.blando or h.tablas == 0 and not hay:
					_de_que_es(h, i, c["face_index"], a[0] < 0.5)
				hay = true
	return hay


## Lo que hay tendido: de tablas (y hacia donde van), de piedra o blando
func _de_que_es(h: Herida, i: int, cara: int, en_medio: bool) -> void:
	var q := Herida.new()
	_de_que(q, i, cara)
	if q.obra == 2 and h.tablas == 0:
		var t: Array = _tablas[i]
		var v := [t[0][cara * 3], t[0][cara * 3 + 1], t[0][cara * 3 + 2]]
		var e: Vector3 = t[3][v[1]] - t[3][v[0]]
		var f: Vector3 = t[3][v[2]] - t[3][v[0]]
		var du: float = t[4][v[1]].x - t[4][v[0]].x
		var dw: float = t[4][v[2]].x - t[4][v[0]].x
		h.tablas = 1 if absf(du * f.z - dw * e.z) > absf(dw * e.x - du * f.x) else 2
	if en_medio:
		h.blando = q.obra == 2 or q.obra == 0 and q.color.b < maxf(q.color.r, q.color.g) - 0.15
		h.obra = q.obra
		h.color = q.color if q.obra else (TIERRA if h.blando else PIEDRA)


## Mirado todo lo que tiene encima, ya pueden saltar los trozos
func _ya_se_sabe(h: Herida) -> void:
	if h.debe > 0.0 and not _por_mirar.any(func(q: Array) -> bool: return q[0] == h):
		_saltan_suelo(h, h.punto, h.debe)
		h.debe = 0.0


## Le llega la herida a ese trozo? Rayos hacia dentro y a lo largo de la pared, que son los que dan en marcos, jambas y barrotes
func _le_llega(h: Herida, i: int) -> bool:
	var malla := _triangulos(i)
	var p := h.punto - casa._trozos[i].position
	var u := Vector3(h.normal.z, 0.0, -h.normal.x).normalized()
	var v := h.normal.cross(u)
	var n := h.normal
	var l := _alcance(h) * 0.9
	for a in range(-3, 4):
		for b in range(-3, 4):
			if a * a + b * b > 11:
				continue
			var q := p + (u * a + v * b) * l / 3.0
			if not malla.intersect_segment(q + n * 1.7, q - n * 0.4).is_empty():
				return true
	l = minf(l, h.radio * 1.15)
	for d: float in [-0.07, 0.03, 0.09, 0.30]:
		for a in range(-3, 4):
			var x := l * a / 3.0
			var m := sqrt(maxf(l * l - x * x, 0.04))
			if not malla.intersect_segment(p + n * d + u * x - v * m, p + n * d + u * x + v * m).is_empty() \
					or not malla.intersect_segment(p + n * d + v * x - u * m, p + n * d + v * x + u * m).is_empty():
				return true
	return false


func _alcanza(h: Herida, i: int) -> void:
	if h.trozos.has(i):
		return
	var b := _barrio_de(i)
	if h.suelo:
		if not h.encima.has(b):
			h.encima.append(b)
	elif not h.barrios.has(b):
		_hueco(paredes, b, POR_BARRIO)
		h.barrios.append(b)
	h.trozos.append(i)
	aparta_trozo(i, h)
	_ensucia(h)


## Si no caben mas en ese barrio, se cura una: la mas vieja de las que no se ven o, si se ven todas, la mas vieja
func _hueco(cuales: Array[Herida], b: String, caben: int) -> void:
	var suyas := cuales.filter(func(h: Herida) -> bool: return h.barrios.has(b))
	if suyas.size() < caben:
		return
	var peor: Herida = suyas[0]
	var nota := -INF
	for h: Herida in suyas:
		var k := h.edad - h.radio * 4.0 + (0.0 if _se_ve(h) else 1000.0)
		if k > nota:
			nota = k
			peor = h
	_cura(peor)


# ---------------------------------------------------------------- crecer y curarse

func _agranda(h: Herida, radio: float, mayor: float) -> void:
	var antes := h.ahora()
	var era := h.radio
	h.mayor = maxf(h.mayor, radio)
	var r := minf(sqrt(h.radio * h.radio + CRECE * radio * radio), minf(h.mayor * DE_MAS, mayor))
	h.radio = minf(maxf(h.radio, r), h.limite)
	h.cierra = 0.0
	h.antes = antes
	h.edad = 0.0
	h.quieta = false
	if h.asentada and h.radio > era + 0.01:
		for i in _encima(h) if h.suelo else _candidatos(h):      # al crecer puede llegar a otros
			if not h.trozos.has(i) and not _por_mirar.has([h, i]):
				_por_mirar.append([h, i])
	_ensucia(h)
	set_process(true)


func _cura(h: Herida) -> void:
	_ensucia(h)
	_suelta_trozos(h)
	(crateres if h.suelo else paredes).erase(h)
	_por_mirar = _por_mirar.filter(func(q: Array) -> bool: return q[0] != h)


## Las de ese choque, ya: su casa se cae
func cura_de(choque: int) -> void:
	for h: Herida in paredes.duplicate():
		if h.cara / 4 == choque:
			_cura(h)
	_manda()


func _ensucia(h: Herida) -> void:
	for b in h.barrios:
		_sucios[("s" if h.suelo else "p") + b] = true
	for b in h.encima:
		_sucios["p" + b] = true


## La camara la tiene delante
func _se_ve(h: Herida) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(h.punto) > LEJOS:
		return false
	if not h.suelo:
		if (cam.global_position - h.punto).dot(h.normal) < 0.0 and h.curva == 0.0:
			return false
		var alguno := false
		for i in h.trozos:
			alguno = alguno or casa._visto[i] == 1
		if not alguno:
			return false
	var u := Vector3(h.normal.z, 0.0, -h.normal.x) if not h.suelo else Vector3.RIGHT
	var v := Vector3.UP if not h.suelo else Vector3.BACK
	for q: Vector3 in [Vector3.ZERO, u, -u, v, -v]:
		if cam.is_position_in_frustum(h.punto + q * h.radio * 1.3):
			return true
	return false


func _process(dt: float) -> void:
	_polvo = maxf(0.0, _polvo - dt)
	_busca()
	for h: Herida in paredes + crateres:
		if not h.asentada:
			continue
		h.edad += dt
		if h.edad > DURA and h.cierra == 0.0:
			if not _se_ve(h):
				_cura(h)
				continue
			if h.edad > DURA + PACIENCIA:
				h.cierra = 0.001
		if h.cierra > 0.0:
			h.cierra += dt / CIERRA
			if h.cierra >= 1.0:
				_cura(h)
				continue
			_ensucia(h)
		elif not h.quieta:
			h.quieta = h.edad > ABRE
			_ensucia(h)
	_manda()
	if paredes.is_empty() and crateres.is_empty():
		set_process(false)


## Lo que haga falta saber de las heridas nuevas, sin pasarse del tiempo de un cuadro y preparando un solo trozo como mucho
func _busca() -> void:
	var hasta := Time.get_ticks_usec() + POR_CUADRO
	var nuevos := 0
	for h: Herida in paredes.duplicate():
		while not h.asentada:
			if not h.candidatos.is_empty() and not _listos.has(h.candidatos[0]):
				nuevos += 1
			if nuevos > 1 or Time.get_ticks_usec() > hasta:
				return
			_asienta(h)
	while not _por_mirar.is_empty() and Time.get_ticks_usec() < hasta:
		var q: Array = _por_mirar[0]
		nuevos += int(not _listos.has(q[1]))
		if nuevos > 1:
			return
		_por_mirar.pop_front()
		if casa._trozos[q[1]] and (_tendido(q[0], q[1]) if q[0].suelo else _le_llega(q[0], q[1])):
			_alcanza(q[0], q[1])
		_ya_se_sabe(q[0])


## Pasa a los materiales lo que haya cambiado
func _manda() -> void:
	for clave: String in _sucios:
		var b := clave.substr(1)
		if clave[0] == "p":
			_manda_paredes(b)
		else:
			_manda_crateres(b)
	_sucios.clear()


func _manda_paredes(b: String) -> void:
	var sitio := PackedVector4Array()
	var cara := PackedVector4Array()
	var tope := PackedVector4Array()
	var que := PackedVector4Array()
	var color := PackedVector4Array()
	for h in paredes:
		if not h.asentada or not h.barrios.has(b):
			continue
		var k := h.ahora() / maxf(h.radio, 0.01)
		var abre := h.radio > SOLO_GRIETAS
		sitio.append(Vector4(h.punto.x, h.punto.y, h.punto.z, maxf(h.radio * 0.86, 0.38) * k if abre else 0.0))
		cara.append(Vector4(h.normal.x, h.normal.y, h.normal.z, h.curva))
		tope.append(h.tope)
		color.append(Vector4(h.color.r, h.color.g, h.color.b, h.obra))
		que.append(Vector4(h.azar, maxf((h.radio * 1.04 + 0.12 if abre else h.radio * 0.66) * k, 0.02), maxf((h.radio * 1.5 + 0.75 if abre else h.radio * 2.1 + 0.35) * k, 0.05), h.hondo))
	for h in crateres:      # lo tendido en el suelo, encima de un crater: tres alturas, y a lo largo de que van las tablas
		if h.altos.is_empty() or not h.encima.has(b) or sitio.size() >= POR_BARRIO:
			continue
		var r := h.ahora() * (0.92 if h.blando else AFUERA)
		sitio.append(Vector4(h.punto.x, h.altos[0], h.punto.z, r))
		cara.append(Vector4(0.0, 1.0, 0.0, h.altos[-1]))
		tope.append(Vector4(h.altos[h.altos.size() >> 1], 0.0, 0.0, 0.0))
		que.append(Vector4(h.azar, r * 1.2, r * 1.5, h.tablas - 1.0))
		color.append(Vector4(1.0, 1.0, 1.0, 2.0 if h.tablas else 0.0))
	var m := material_herido(b)
	m.set_shader_parameter("heridas", sitio.size())
	sitio.resize(POR_BARRIO)
	cara.resize(POR_BARRIO)
	tope.resize(POR_BARRIO)
	que.resize(POR_BARRIO)
	color.resize(POR_BARRIO)
	m.set_shader_parameter("herida_sitio", sitio)
	m.set_shader_parameter("herida_cara", cara)
	m.set_shader_parameter("herida_tope", tope)
	m.set_shader_parameter("herida_que", que)
	m.set_shader_parameter("herida_color", color)


func _manda_crateres(b: String) -> void:
	var sitio := PackedVector4Array()
	var que := PackedVector4Array()
	for h in crateres:
		if not h.barrios.has(b):
			continue
		var r := h.ahora()
		sitio.append(Vector4(h.punto.x, h.punto.z, maxf(r, 0.05), 3.0 if h.blando else (0.0 if h.radio < 0.85 else (1.0 if h.radio < 2.4 else 2.0))))
		que.append(Vector4(clampf(0.10 + r * 0.075, 0.06, 0.55), clampf(0.05 + r * 0.045, 0.05, 0.30), cos(h.azar), sin(h.azar)))
	var m := material_suelo(b)
	m.set_shader_parameter("crateres", sitio.size())
	sitio.resize(CRATERES)
	que.resize(CRATERES)
	m.set_shader_parameter("crater", sitio)
	m.set_shader_parameter("crater_que", que)


# ---------------------------------------------------------------- lo que salta

func _efectos_pared(h: Herida, punto: Vector3, radio: float, hacia: Vector3) -> void:
	var n := Vector3(h.normal.x, 0.0, h.normal.z).normalized()
	h.sale = n if hacia == Vector3.ZERO else (n * 1.4 + hacia.normalized().bounce(n) * 0.6).normalized()      # rebota: por donde venia, pero de vuelta
	_nube(punto + n * 0.15, h.sale, radio, Color(0.93, 0.89, 0.86), Color(0.76, 0.71, 0.76))
	if h.asentada:
		_saltan(h, punto, radio)


## Los trozos de pared, del color que tenga
func _saltan(h: Herida, punto: Vector3, radio: float) -> void:
	var p := punto + h.sale * 0.10
	var suyo := h.color.lerp(YESO, 0.35) if h.obra == 0 else h.color * Color(0.92, 0.90, 0.92)
	var abre := h.radio > SOLO_GRIETAS and h.obra == 0
	cascotes.suelta(p, h.sale, clampi(roundi(3.0 + radio * 9.0), 3, 36), clampf(0.05 + radio * 0.045, 0.05, 0.15), LADRILLO if abre else suyo, 2.2 + radio * 1.2)
	if abre:
		cascotes.suelta(p, h.sale, clampi(roundi(2.0 + radio * 6.0), 3, 22), clampf(0.05 + radio * 0.035, 0.05, 0.13), suyo, 2.6 + radio * 1.3)


func _nube_suelo(p: Vector3, radio: float, b: String) -> void:
	var dura := _de_piedra(b, p)
	_nube(p + Vector3.UP * 0.15, Vector3.UP, radio, Color(0.89, 0.85, 0.82) if dura else Color(0.80, 0.70, 0.58), Color(0.72, 0.67, 0.72) if dura else Color(0.60, 0.49, 0.45))


func _saltan_suelo(h: Herida, p: Vector3, radio: float) -> void:
	cascotes.suelta(p + Vector3.UP * 0.12, Vector3.UP, clampi(roundi(4.0 + radio * 6.0), 4, 40), clampf(0.05 + radio * 0.040, 0.05, 0.26), h.color, 3.0 + radio * 0.9)
	if radio > 0.8:
		cascotes.suelta(p + Vector3.UP * 0.12, Vector3.UP, clampi(roundi(2.0 + radio * 3.0), 3, 20), clampf(0.05 + radio * 0.035, 0.05, 0.22), TIERRA, 3.0 + radio * 0.8)


## Polvo, con las bocanadas de los canones y otros colores
func _nube(p: Vector3, n: Vector3, radio: float, claro: Color, oscuro: Color) -> void:
	if _polvo > 0.0:
		return
	_polvo = 0.12
	var cuantas := clampi(roundi(3.0 + radio * 3.0), 3, 14)
	var humo := Explosion.Nube.crea(self, p, cuantas, 4.5, 0.35)
	humo._pintura.set_shader_parameter("humo", claro)
	humo._pintura.set_shader_parameter("humo_sombra", oscuro)
	humo._pintura.set_shader_parameter("tinta", Color(0.42, 0.36, 0.46))
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(n)
	for i in cuantas:
		var a := TAU * (i + randf()) / cuantas
		var d := (x * cos(a) + y * sin(a)) * randf_range(0.35, 1.0)
		humo.bocanada(p + d * radio * 0.55, (d * 1.5 + n * randf_range(0.6, 1.6)) * (1.0 + radio * 0.8), clampf(0.16 + radio * 0.16, 0.14, 0.72) * randf_range(0.7, 1.2), randf_range(0.55, 1.15), 0.0, randf_range(0.0, 0.06))
	humo.acaba()


# ---------------------------------------------------------------- el suelo

func _hay_suelo(b: String, p: Vector3) -> bool:
	var i := _trozo_suelo(b)
	if i < 0:
		return false
	var q := p - casa._trozos[i].position
	return not casa._trozos[i].mesh.generate_triangle_mesh().intersect_segment(q + Vector3.UP, q - Vector3.UP * 0.5).is_empty()


## De piedra o de tierra, segun la mascara del suelo del barrio
func _de_piedra(b: String, p: Vector3) -> bool:
	var d: Array = casa.datos.barrios[b]
	if (d[5] in DE_TIERRA) == (d[6] in DE_TIERRA):      # las dos texturas del barrio son de lo mismo: no hay que mirar cual toca
		return not (d[5] in DE_TIERRA)
	if not _firme.has(b):      # traerla de la tarjeta para el juego un momento: la de la villa, la unica que hace falta, se pide en la carga
		var i: Image = (load(casa.datos.carpeta + b + "_suelo.png") as Texture2D).get_image()
		if i.is_compressed():
			i.decompress()
		i.resize(maxi(1, int(d[3] - d[1])), maxi(1, int(d[4] - d[2])), Image.INTERPOLATE_BILINEAR)
		_firme[b] = i
	var im: Image = _firme[b]
	var c := im.get_pixel(clampi(int(p.x - d[1]), 0, im.get_width() - 1), clampi(int(p.z - d[2]), 0, im.get_height() - 1))
	return not (d[6 if c.b > 0.5 else 5] in DE_TIERRA)


# ---------------------------------------------------------------- carga

## Un poco de todo, con una herida y un crater puestos, para que los sombreadores se compilen durante la carga y no con el primer golpe
func muestra(padre: Node3D) -> void:
	_de_piedra(casa.datos.primer_barrio(), Vector3.ZERO)
	for k in 2:
		var m := MeshInstance3D.new()
		m.mesh = PlaneMesh.new()
		m.rotation.x = PI * 0.5
		var mat: ShaderMaterial = (material_herido(casa.datos.primer_barrio()) if k == 0 else material_suelo(casa.datos.primer_barrio())).duplicate()
		m.material_override = mat
		m.tree_exiting.connect(func() -> void: m.material_override = null)
		padre.add_child(m)
		var p := m.global_position
		var n := m.global_basis.y.normalized()
		if k == 0:
			mat.set_shader_parameter("heridas", 1)
			for q: Array in [["herida_sitio", Vector4(p.x, p.y, p.z, 1.0)], ["herida_cara", Vector4(n.x, n.y, n.z, 0.0)], ["herida_tope", Vector4(-9.0, 9.0, -9.0, 9.0)], ["herida_que", Vector4(0.0, 1.2, 2.0, 2.0)], ["herida_color", Vector4(1.0, 1.0, 1.0, 0.0)]]:
				mat.set_shader_parameter(q[0], _lista(q[1], POR_BARRIO))
		else:
			mat.set_shader_parameter("crateres", 1)
			mat.set_shader_parameter("crater", _lista(Vector4(p.x, p.z, 1.0, 1.0), CRATERES))
			mat.set_shader_parameter("crater_que", _lista(Vector4(0.2, 0.1, 1.0, 0.0), CRATERES))
	Derrumbes.muestra(padre)
	var c := Cascotes.new()
	c.top_level = true      # su sombreador trabaja en metros del mundo: no puede heredar la talla de la caja
	padre.add_child(c)
	c.global_transform = Transform3D.IDENTITY
	c.suelta(padre.global_position, Vector3.UP, 3, 0.05, YESO, 0.1)
	c.set_process(false)
	var humo := Explosion.Nube.crea(padre, Vector3.ZERO, 1)
	humo.bocanada(Vector3.ZERO, Vector3.ZERO, 0.5, 9.0)
	humo.set_process(false)


func _lista(v: Vector4, cuantos: int) -> PackedVector4Array:
	var l := PackedVector4Array()
	l.resize(cuantos)
	l[0] = v
	return l
