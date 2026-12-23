class_name TecnicaAlfil
extends Tecnica
## Alfil: se vuelve la pieza, cruza la diagonal hasta pasar al rival, gira en la esquina y vuelve por la otra diagonal, hiriendo las dos veces.

const ESPERA := 5.0
const LADO := 5.0              ## metros de cada lado de la uve; el primero se acorta para que la esquina caiga justo detras del rival
const CORTO := 1.5
const PASA := 0.8              ## metros que deja atras al rival antes de girar
const CIERRA := 0.14           ## segundos en que la pieza se cierra sobre el
const DURA := 0.27             ## segundos por lado
const GIRA := 0.10             ## lo que tarda en girar en la esquina
const ABRE := 0.16
const DANO := 12.0
const EMPUJE := 1.2
const EMPUJE_VUELTA := 5.0
const ANCHO := 0.78            ## a cuanto del camino alcanza, mas el cuerpo del rival
const CUERPO := 0.55
const ALEJA := 1.6
const DIAGONAL := 1.45         ## medida de una casilla de punta a punta

var _t := 0.0
var _tiempos := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _nudos := PackedVector3Array()
var _antes := Vector3.ZERO
var _vuelve := false
var _heridos: Array[Luchador] = []
var _pieza: GambitoPieza
var _casillas: Array[GambitoCasillas] = []
var _ficha: Choque.Ataque
var _lado := 1.0
var _j: Jugador


func _init() -> void:
	super("alfil", "Alfil")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_j = j
	activa = true
	recarga = ESPERA
	_t = 0.0
	_vuelve = false
	_heridos.clear()
	_casillas.clear()
	_antes = j.global_position
	_ficha = Choque.nuevo(j, "alfil", _anula.bind(j))
	# primer lado: por encima del rival, o al frente
	var d := GambitoMano.frente(j)
	var largo := LADO
	var e := j.blanco(LADO + 2.5)
	if e != null:
		var v := GambitoMano.llano(e.global_position + e.velocity * CIERRA - j.global_position)
		if v.length() > 0.05:
			d = v.normalized()
		largo = clampf(v.length() + PASA, CORTO, LADO + PASA)
	elif j.entrada.vector.length() > 0.2:
		d = Vector3(j.entrada.vector.x, 0.0, j.entrada.vector.y).normalized().rotated(Vector3.UP, j.camara.guinada)
	_nudos = PackedVector3Array([j.global_position, _hasta(j, j.global_position, d, largo)])
	_tiempos = PackedFloat32Array([CIERRA, CIERRA + DURA, CIERRA + DURA + GIRA, CIERRA + DURA * 2.0 + GIRA, CIERRA + DURA * 2.0 + GIRA + ABRE])
	_enciende(j, _nudos[0], _nudos[1], CIERRA)
	j.rumbo = atan2(d.x, d.z)
	j.apunta = j.rumbo
	j.intocable = true
	_pieza = GambitoPieza.crea("alfil", 0.0)
	_pieza.position = j.global_position - Vector3.UP * _pieza.alto()
	_pieza.rotation.y = j.rumbo
	j.get_parent().add_child(_pieza)
	Efectos.aro(j.get_parent(), j.global_position + Vector3.UP * GambitoCasillas.ENCIMA, 1.3, GambitoPieza.COLOR_GRANATE, 0.3, 0.2)
	j.camara.aleja = ALEJA


## Hasta donde llega por ahi: lo cortan una pared y las barreras de otros
func _hasta(j: Jugador, desde: Vector3, d: Vector3, largo: float) -> Vector3:
	var tope := GambitoMano.libre(j, desde, d, largo)
	for n in j.get_tree().get_nodes_in_group(Barrera.GRUPO):
		var b := n as Barrera
		if b.duenno == j or not b.bloquea() or b.es_ataque():
			continue
		var c := b.corta(desde + Vector3.UP, desde + Vector3.UP + d * tope, CUERPO)
		if not c.is_empty():
			tope = minf(tope, maxf(0.0, GambitoMano.llano(c["punto"] - desde).dot(d) - CUERPO))
			b.impacto(c["punto"], 1.0)
	return desde + d * tope


## La diagonal del tablero: casillas negras que se tocan por las esquinas y las blancas que las separan
func _enciende(j: Jugador, a: Vector3, b: Vector3, cuando: float) -> void:
	var largo := a.distance_to(b)
	if largo < 0.4:
		return
	var d := (b - a) / largo
	var cuantas := maxi(1, roundi(largo / DIAGONAL))
	var diag := largo / cuantas
	var lado := Vector3(d.z, 0.0, -d.x)
	var giro := atan2(d.x, d.z) + PI * 0.25
	var lista := []
	for i in cuantas + 1:
		var sale := maxf(0.0, cuando + DURA * (float(i) / cuantas) * 0.85 - 0.06)
		lista.append([a + d * diag * i, diag * 0.7071, giro, GambitoCasillas.EBANO, sale, sale + 0.60])
	for i in cuantas:
		var sale := cuando + DURA * ((i + 0.5) / cuantas) * 0.85
		for s: float in [-0.5, 0.5]:
			lista.append([a + d * diag * (i + 0.5) + lado * diag * s, diag * 0.7071, giro, GambitoCasillas.MARFIL, sale, sale + 0.42])
	_casillas.append(GambitoCasillas.crea(j.get_parent(), lista, 0.004 * _casillas.size()))


func _donde(t: float) -> Vector3:
	if _nudos.size() < 3 or t < _tiempos[2]:
		return _nudos[0].lerp(_nudos[1], smoothstep(_tiempos[0], _tiempos[1], t))
	return _nudos[1].lerp(_nudos[2], smoothstep(_tiempos[2], _tiempos[3], t))


func mueve(_quien: Luchador, v: Vector3, dt: float) -> Vector3:
	if dt <= 0.0:   # con su tiempo parado
		return Vector3.ZERO
	var p := (_donde(_t + dt) - _donde(_t)) / dt
	return Vector3(p.x, minf(v.y, 0.0), p.z)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	if dt <= 0.0:
		return
	_t += dt
	if j.preso:
		_termina(j)
		return
	if _t >= CIERRA * 0.7 and _t < _tiempos[3]:
		j.esconde(true)
	if not _vuelve and _t >= _tiempos[1]:
		_esquina(j)
	_mueve_pieza(j)
	if _t > _tiempos[0] and _t < _tiempos[3] + dt and (not _vuelve or _t > _tiempos[2]):   # mientras gira en la esquina no hiere
		_ficha.tramo(_antes + Vector3.UP, j.global_position + Vector3.UP, CUERPO)
		_hiere(j, _antes, j.global_position)
		if not activa:
			return
	_antes = j.global_position
	if _t >= _tiempos[3]:
		j.esconde(false)
		j.intocable = false
	if _t >= _tiempos[4]:
		_termina(j)


## En la esquina decide por que lado vuelve: el que diga el joystick, el que tenga a otro rival, o alternando
func _esquina(j: Jugador) -> void:
	_vuelve = true
	var a := j.global_position
	var d := (_nudos[1] - _nudos[0]).normalized() if _nudos[1].distance_to(_nudos[0]) > 0.1 else j.global_basis.z
	var derecha := d.cross(Vector3.UP).normalized()
	_lado = -_lado
	var mejor := 9.0
	for e in GambitoMano.rivales(j):
		var w := GambitoMano.llano(e.global_position - a)
		var x := w.dot(derecha)
		if absf(x) > 0.15 and absf(x) < LADO and absf(w.dot(d)) < ANCHO + e.radio and absf(w.dot(d)) < mejor:
			mejor = absf(w.dot(d))
			_lado = signf(x)
	var v := j.entrada.vector
	if v.length() > 0.4:
		var w := Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, j.camara.guinada).dot(derecha)
		if absf(w) > 0.3:
			_lado = signf(w)
	var va := derecha * _lado
	_nudos[1] = a
	_nudos = PackedVector3Array([_nudos[0], a, _hasta(j, a, va, LADO)])
	_heridos.clear()
	_enciende(j, a, _nudos[2], GIRA)
	j.rumbo = atan2(va.x, va.z)
	j.apunta = j.rumbo
	Efectos.aro(j.get_parent(), a + Vector3.UP * GambitoCasillas.ENCIMA, 1.5, GambitoPieza.COLOR_GRANATE, 0.3, 0.2)
	Efectos.humo(j.get_parent(), a + Vector3.UP * 0.1, Color(0.86, 0.80, 0.70), 5, 0.20, 2.6, 0.45, 0.4)


func _mueve_pieza(j: Jugador) -> void:
	if not is_instance_valid(_pieza):
		return
	var p := j.global_position
	var u := clampf(_t / CIERRA, 0.0, 1.0)
	var baja := (1.0 - u) * (1.0 - u)
	var fin := clampf((_t - _tiempos[3]) / ABRE, 0.0, 1.0)
	baja = maxf(baja, fin * fin)
	_pieza.position = p - Vector3.UP * _pieza.alto() * baja
	var rapidez := clampf(_antes.distance_to(p) / 0.4, 0.0, 1.0)
	# gira sobre si en la esquina y cambia de color
	var g := clampf((_t - _tiempos[1]) / GIRA, 0.0, 1.0) if _vuelve else 0.0
	_pieza.pinta(smoothstep(0.35, 0.65, g))
	var va := j.rumbo + (1.0 - g) * TAU * _lado if _vuelve else j.rumbo
	_pieza.basis = Basis(Vector3.UP, va) * Basis(Vector3.RIGHT, 0.34 * rapidez)


func _hiere(j: Jugador, a: Vector3, b: Vector3) -> void:
	for e in GambitoMano.rivales(j):
		if e in _heridos or e.global_position.y > 2.0 or GambitoMano.lejos(e, a, b) > ANCHO + e.radio:
			continue
		if GambitoMano.tapado(j, b + Vector3.UP, e.pecho()):
			continue
		if not _ficha.ahora():
			return
		_heridos.append(e)
		var d := (b - a).normalized() if a.distance_to(b) > 0.01 else j.global_basis.z
		e.recibe(DANO, d, EMPUJE_VUELTA if _vuelve else EMPUJE)
		Efectos.chispas(j.get_parent(), e.pecho() - d * 0.2, Vector3.UP - d, GambitoPieza.COLOR_GRANATE, 11)
		j.camara.sacude(0.045, 0.25)


func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	if activa:
		if is_instance_valid(_pieza):
			_pieza.astilla(10, 3.2)
			_pieza.queue_free()
		_termina(j)
		Choque.recula(j, punto)


func _termina(j: Jugador) -> void:
	activa = false
	_ficha.vivo = false
	j.esconde(false)
	j.intocable = false
	j.apunta = NAN
	j.camara.aleja = 0.0
	if is_instance_valid(_pieza):
		_pieza.queue_free()
	_pieza = null
	for c in _casillas:
		if is_instance_valid(c) and _t < _tiempos[3]:
			c.recoge()
	_casillas.clear()


func deja() -> void:
	if activa and is_instance_valid(_j):
		_termina(_j)


func paso() -> float:
	return 0.0


func muestra(padre: Node3D) -> void:
	padre.add_child(GambitoPieza.crea("alfil"))


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	GambitoTalla.dibuja(lienzo, "alfil", c + Vector2(0.0, -r * 0.14), r * 0.98, col, GambitoMano.calado(activa))
	# la uve de su camino
	var g := maxf(3.0, r * 0.13)
	for s: float in [-1.0, 1.0]:
		lienzo.draw_line(c + Vector2(s * r * 0.42, r * 0.98), c + Vector2(s * r * 1.04, r * 0.30), col, g, true)
	return true
