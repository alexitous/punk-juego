class_name ZarzaLatigo
extends Tecnica
## Latigo: una liana de espinas que sale de la mano derecha. Cada toque encadena un golpe, hasta tres: dos barridos y uno que cae recto y empuja.

const ARCO := 120.0              ## grados que barren los dos primeros
const ANCHO := 0.55              ## metros a cada lado del que cae
const BUSCA := 5.6               ## se vuelve hacia el enemigo que tenga a esta distancia
const ENCADENA := 0.35           ## segundos para seguir la cadena despues de un golpe
const ESPERA := 0.7              ## recarga al completar la cadena
const PASO := 0.35

## Segundos medidos en las animaciones: la mano cruza por delante en 0,233 (tajo1), 0,240 (tajo2) y 0,42 (mazazo).
## de, a: grados que recorre la liana (0 al frente, positivo hacia su izquierda; en el que cae, hacia arriba). sale y dura: cuando arranca la mano
## y lo que tarda; la punta va `retraso` segundos detras. recogido: parte del largo con la que espera.
const GOLPES: Array[Dictionary] = [
	{"toma": "tajo1", "de": -112.0, "a": 84.0, "sale": 0.135, "dura": 0.16, "retraso": 0.095, "encadena": 0.41, "acaba": 0.44, "alcance": 4.2, "dano": 10.0, "empuje": 1.6, "sube": 0.16, "recogido": 0.5, "cae": false, "sacude": 0.014},
	{"toma": "tajo2", "de": 112.0, "a": -84.0, "sale": 0.140, "dura": 0.16, "retraso": 0.095, "encadena": 0.42, "acaba": 0.46, "alcance": 4.2, "dano": 10.0, "empuje": 1.6, "sube": -0.16, "recogido": 0.5, "cae": false, "sacude": 0.014},
	{"toma": "mazazo", "de": 160.0, "a": -2.0, "sale": 0.265, "dura": 0.17, "retraso": 0.085, "encadena": 9.0, "acaba": 0.82, "alcance": 5.0, "dano": 18.0, "empuje": 9.0, "sube": 0.0, "recogido": 0.42, "cae": true, "sacude": 0.05},
]

static var _reguero: ArrayMesh

var liana: ZarzaLiana

var _paso := -1
var _t := 0.0
var _cola := 0                    ## toques guardados: tres seguidos dan los tres golpes
var _pausa := 0.0
var _tocados := {}
var _parado := false
var _ficha: Choque.Ataque


func _init() -> void:
	super("latigo", "Látigo")
	espera = ESPERA


func puede() -> bool:
	return lista and recarga <= 0.0   # pulsar durante un golpe encadena el siguiente


func pulsa(quien: Luchador) -> void:
	if activa:
		_cola = mini(_cola + 1, GOLPES.size() - 1 - _paso)
	else:
		_cola = 0
		_empieza(quien as Jugador, _paso + 1 if _pausa > 0.0 else 0)


func _empieza(j: Jugador, i: int) -> void:
	if activa:
		ZarzaGesto.deja(j, GOLPES[_paso]["toma"])
	_paso = i
	_t = 0.0
	_parado = false
	_tocados.clear()
	activa = true
	if not is_instance_valid(liana) or not liana.viva():
		liana = ZarzaLiana.new()
		liana.quien = j
		liana.position = j.global_position
		j.get_parent().add_child(liana)
	j.encara(BUSCA)
	var b := j.blanco(BUSCA)
	if b != null:
		var d := b.global_position - j.global_position
		j._encarar = atan2(d.x, d.z)
	liana.golpea(GOLPES[i])
	_ficha = Choque.nuevo(j, "latigo", _anula.bind(j), Choque.GOLPE)
	ZarzaGesto.lanza(j, GOLPES[i]["toma"])


## Otro ataque ha parado la liana: ya no da a nadie mas
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	_parado = true
	_tocados["suelo"] = true
	if is_instance_valid(liana):
		liana.tope = maxf(0.4, Vector2(punto.x - j.global_position.x, punto.z - j.global_position.z).length() - 0.3)
	Choque.recula(j, punto)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		_pausa = maxf(0.0, _pausa - dt)
		if _pausa <= 0.0 and _paso >= 0:
			_paso = -1
			if is_instance_valid(liana):
				liana.recoge()
		return
	var j := quien as Jugador
	var g := GOLPES[_paso]
	_t += dt
	if _t >= float(g["sale"]) - 0.03 and _t <= float(g["sale"]) + float(g["dura"]) + float(g["retraso"]) and not _parado:
		if g["cae"]:
			_ficha.tramo(j.global_position + j.global_basis.z * 0.6, j.global_position + j.global_basis.z * float(g["alcance"]), ANCHO)
			_ficha.alto = j.global_position.y + 2.2
		else:
			_ficha.arco(j.global_position, j.global_basis.z, g["alcance"], cos(deg_to_rad(ARCO * 0.5)))
	if g["cae"]:
		_cae(j, g)
	else:
		_barre(j, g)
	if _cola > 0 and _t >= g["encadena"]:
		_cola -= 1
		_empieza(j, _paso + 1)
	elif _t >= g["acaba"]:
		activa = false
		ZarzaGesto.deja(j, g["toma"])
		_pausa = ENCADENA
		if _paso == GOLPES.size() - 1:
			_pausa = 0.0
			recarga = espera


## A cada uno le llega cuando la liana pasa por el, no todos a la vez
func _barre(j: Jugador, g: Dictionary) -> void:
	if _parado:
		return
	var sentido := signf(float(g["a"]) - float(g["de"]))
	var medio := deg_to_rad(ARCO * 0.5)
	var alcance: float = g["alcance"]
	for n in j.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == j.bando or not e.en_pie() or _tocados.has(e) or absf(e.global_position.y - j.global_position.y) > 1.7:
			continue
		var d := e.global_position - j.global_position
		d.y = 0.0
		var lejos := d.length()
		if lejos - e.radio > alcance:
			continue
		var donde := atan2(d.dot(j.global_basis.x), d.dot(j.global_basis.z))
		var margen := asin(clampf(e.radio / maxf(lejos, 0.1), 0.0, 1.0))
		if absf(donde) - margen > medio or (ZarzaLiana.angulo(g, _t - float(g["retraso"]) * minf(lejos / alcance, 1.0)) - donde) * sentido < 0.0:
			continue
		_tocados[e] = true
		_hiere(j, e, g, d.normalized() + j.global_basis.x * sentido * 0.8)
	# una barrera en el camino la para en seco
	var a := ZarzaLiana.angulo(g, _t - float(g["retraso"]))
	if absf(a) <= medio:
		_tropieza(j, (j.global_basis.z * cos(a) + j.global_basis.x * sin(a)), alcance)


func _cae(j: Jugador, g: Dictionary) -> void:
	if _tocados.has("suelo") or _t < float(g["sale"]) + float(g["dura"]) + float(g["retraso"]) * 0.7:
		return
	_tocados["suelo"] = true
	var alcance: float = g["alcance"]
	var frente := j.global_basis.z
	_tropieza(j, frente, alcance)
	for n in j.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == j.bando or not e.en_pie() or absf(e.global_position.y - j.global_position.y) > 1.7:
			continue
		var d := e.global_position - j.global_position
		d.y = 0.0
		if d.dot(frente) > 0.0 and d.dot(frente) - e.radio < alcance and absf(d.dot(j.global_basis.x)) < ANCHO + e.radio:
			_hiere(j, e, g, frente)
	j.camara.sacude(g["sacude"], 0.35)
	if not _parado:
		var mundo := j.get_parent()
		var suelo := j.global_position + Vector3.UP * 0.05
		var r := ZarzaBrote.crea(reguero(), 0.10, 0.22, 0.42, 0.7)
		r.position = Vector3(j.global_position.x, 0.0, j.global_position.z)
		r.rotation.y = atan2(frente.x, frente.z)
		mundo.add_child(r)
		Efectos.humo(mundo, suelo + frente * alcance * 0.62, Color(0.80, 0.74, 0.64), 8, 0.24, 3.0, 0.55)


## Espinas que revientan el suelo a los dos lados de donde cae la liana, a lo largo de +Z
static func reguero() -> ArrayMesh:
	if _reguero == null:
		var m := ZarzaMalla.new(11)
		for i in 15:
			var z := 1.15 + i * 0.265
			var s := 1.0 if i % 2 == 0 else -1.0
			var o := Vector3(s * m.azar.randf_range(0.22, 0.52), -0.06, z)
			m.espina(o, Vector3(s * m.azar.randf_range(0.6, 1.1), 1.0, m.azar.randf_range(0.1, 0.5)), m.azar.randf_range(0.60, 1.0), o, z / 5.2, ZarzaMalla.ESPINA, 0.16)
		for i in 5:
			var z := 1.3 + i * 0.78
			var s := 1.0 if i % 2 == 0 else -1.0
			m.tallo(ZarzaMalla.curva([Vector3(-s * 0.62, -0.10, z), Vector3(-s * 0.22, 0.36, z + 0.16), Vector3(s * 0.38, 0.34, z + 0.36), Vector3(s * 0.85, -0.10, z + 0.52)], 9), 0.07, 0.055, 3, 0.20, Vector2.ONE * z / 5.2, 5)
		_reguero = m.malla()
	return _reguero


func _hiere(j: Jugador, e: Luchador, g: Dictionary, hacia: Vector3) -> void:
	if tapado(j.get_tree(), j.pecho(), e.pecho(), j) or not _ficha.ahora():
		return
	e.recibe(g["dano"], hacia, g["empuje"])
	var d := (e.global_position - j.global_position).normalized()
	Efectos.chispas(j.get_parent(), e.pecho() - d * 0.3, (hacia.normalized() - d).normalized(), ZarzaMalla.FLOR.lerp(ZarzaMalla.ESPINA, 0.3), 9)
	j.camara.sacude(g["sacude"], 0.18)


func _tropieza(j: Jugador, hacia: Vector3, alcance: float) -> void:
	var a := j.global_position + Vector3.UP * 1.05
	var b := a + hacia * alcance
	var q := Barrera.detiene(j.get_tree(), a, b, 0.05, j, 1.0, _ficha)
	if q == null:
		return
	_parado = true
	var c := q.corta(a, b, 0.05)
	if is_instance_valid(liana):
		liana.tope = maxf(0.4, a.distance_to(c["punto"]) - 0.5)
	j.camara.sacude(0.03, 0.2)


## Hay una barrera ajena entre `a` y `b`? Solo mira: no cuenta como ataque parado. Las que tambien son ataques no tapan: choca con ellas
static func tapado(arbol: SceneTree, a: Vector3, b: Vector3, de: Luchador) -> bool:
	for n in arbol.get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno != de and q.bloquea() and not q.es_ataque() and not q.corta(a, b, 0.0).is_empty():
			return true
	return false


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	ZarzaLiana.muestra(padre)
	padre.add_child(ZarzaPlanta.crea(reguero()))
	padre.add_child(ZarzaSuelo.crea(1.0))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var p := PackedVector2Array()
	var nudos: Array[Vector2] = [Vector2(-0.95, 0.95), Vector2(-0.62, 0.35), Vector2(-0.52, -0.38), Vector2(0.02, -0.86), Vector2(0.66, -0.62), Vector2(0.80, 0.05), Vector2(0.36, 0.45), Vector2(-0.02, 0.16), Vector2(0.24, -0.16)]
	for i in 33:
		var s := i / 32.0 * (nudos.size() - 1)
		var k := mini(int(s), nudos.size() - 2)
		p.append(c + r * nudos[k].cubic_interpolate(nudos[k + 1], nudos[maxi(k - 1, 0)], nudos[mini(k + 2, nudos.size() - 1)], s - k))
	l.draw_polyline(p.slice(0, 18), col, r * 0.20, true)
	l.draw_polyline(p.slice(17), col, r * 0.14, true)
	l.draw_line(p[0], p[3], col, r * 0.36, true)
	for i in range(6, 28, 4):
		var d := (p[i + 1] - p[i - 1]).normalized()
		var f := Vector2(d.y, -d.x)
		l.draw_colored_polygon(PackedVector2Array([p[i] - d * r * 0.13, p[i] + f * r * 0.36 + d * r * 0.10, p[i] + d * r * 0.13]), col)
	return true
