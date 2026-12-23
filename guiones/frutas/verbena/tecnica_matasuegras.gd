class_name TecnicaMatasuegras
extends Tecnica
## Matasuegras: se lo lleva a la boca, coge aire y se desenrolla de golpe. Cada toque es un soplido; el tercero seguido saca tres a la vez, en abanico.
## No choca con los ataques del enemigo: con el nivel de la fruta su poder seria 0, que en Choque es el de un golpe corriente.

const DANO := 2.0
const EMPUJE := 4.0              ## m/s: medio metro
const EMPUJE_TRES := 7.5         ## el de los tres a la vez: metro y pico
const BUSCA := 4.0               ## se vuelve hacia el enemigo que tenga a esta distancia
const COGE := 0.12               ## segundos cogiendo aire
const SALE := 0.085              ## en desenrollarse
const AGUANTA := 0.085
const VUELVE := 0.15             ## y en recogerse
const ENCADENA := 0.31           ## desde aqui ya vale el siguiente toque
const SIGUE := 0.55              ## segundos que se queda con el en la boca, y cuenta para el tercero
const DESCANSA := 0.30           ## recarga despues del tercero
const ABRE := 27.0               ## grados entre los tres
const GRUESO := 0.26
const PINATA := 7.0              ## a su propia pinata le hace esto: tres soplidos y se rompe

var tubos: Array[VerbenaTubo] = []
var soplidos := 0

var _t := 0.0
var _paso := -1
var _otro := false
var _pausa := 0.0
var _tocados := {}
var _tope: Array[float] = []
var _cuerpo: VerbenaCuerpo
var _quien: Jugador


func _init() -> void:
	super("matasuegras", "Matasuegras")
	espera = DESCANSA


func puede() -> bool:
	return lista and recarga <= 0.0   # pulsar durante un soplido encadena el siguiente


func pulsa(quien: Luchador) -> void:
	if activa:
		_otro = true
	else:
		_empieza(quien as Jugador, _paso + 1 if _pausa > 0.0 else 0)


func _empieza(j: Jugador, i: int) -> void:
	_quien = j
	_paso = i % 3
	_t = 0.0
	_otro = false
	_tocados.clear()
	activa = true
	soplidos += 1
	j.encara(BUSCA)
	var b := j.blanco(BUSCA)
	if b != null:
		var d := b.global_position - j.global_position
		j._encarar = atan2(d.x, d.z)
	_cuerpo = VerbenaCuerpo.de(j)
	_cuerpo.pon(VerbenaCuerpo.SOPLA, INF, 0.08)
	if not _cuerpo.colocado.is_connected(_coloca):
		_cuerpo.colocado.connect(_coloca)
	var hacen := 3 if _paso == 2 else 1
	while tubos.size() < hacen:
		var t := VerbenaTubo.crea()
		t.position = j.global_position + Vector3.UP * 1.6
		t.scale = Vector3.ONE * 0.01
		j.get_parent().add_child(t)
		tubos.append(t)
	_tope.resize(3)
	_tope.fill(INF)
	for k in tubos.size():
		tubos[k].largo = _hasta(j, k)


## Lo que mide este tubo: hasta la cara del primero que tenga delante, o entero
func _hasta(j: Jugador, i: int) -> float:
	var hacia := Vector3(sin(j._encarar), 0.0, cos(j._encarar)).rotated(Vector3.UP, _angulo(i))
	var l := VerbenaTubo.LARGO
	for n in j.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if (e.bando == j.bando and not e is VerbenaPinata) or not e.en_pie():
			continue
		var d := e.global_position - j.global_position
		if d.dot(hacia) > 0.0 and absf(d.dot(hacia.cross(Vector3.UP))) < GRUESO + e.radio:
			l = minf(l, d.dot(hacia) - e.radio - 0.05)
	return maxf(l, 0.9)


## Parte del largo que lleva fuera a los t segundos
func _fuera(t: float) -> float:
	if t < COGE:
		return 0.0
	t -= COGE
	if t < SALE:
		var u := t / SALE
		return 1.0 - (1.0 - u) * (1.0 - u)
	t -= SALE + AGUANTA
	if t < 0.0:
		return 1.0
	var v := clampf(t / VUELVE, 0.0, 1.0)
	return 1.0 - v * v * (3.0 - 2.0 * v)


func _angulo(i: int) -> float:
	return deg_to_rad(ABRE) * [0.0, 1.0, -1.0][i]


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if not activa:
		if _paso < 0:
			return
		_pausa -= dt
		if _pausa <= 0.0 or j.repertorio.en_marcha() != null:
			_guarda()
		return
	_t += dt
	if is_instance_valid(_cuerpo):
		_cuerpo.sopla = -smoothstep(0.0, COGE, _t) if _t < COGE else 1.0 - smoothstep(COGE + SALE + AGUANTA, COGE + SALE + AGUANTA + VUELVE, _t)
	if _t >= COGE and _t < COGE + SALE + AGUANTA:
		_llega(j, _fuera(_t))
	if _otro and _t >= ENCADENA:
		_empieza(j, _paso + 1)
	elif _t >= COGE + SALE + AGUANTA + VUELVE:
		activa = false
		_pausa = SIGUE
		if _paso == 2:
			recarga = DESCANSA


## A cada uno le llega cuando la punta pasa por donde esta
func _llega(j: Jugador, fuera: float) -> void:
	var boca := j.global_position + Vector3.UP * 1.45
	for i in 3 if _paso == 2 else 1:
		var hacia := j.global_basis.z.rotated(Vector3.UP, _angulo(i))
		var largo := minf(fuera * VerbenaTubo.LARGO, _tope[i])
		if largo < _tope[i]:
			var q := Barrera.detiene(j.get_tree(), boca, boca + hacia * largo, 0.05, j)
			if q != null:
				_tope[i] = maxf(0.3, boca.distance_to(q.corta(boca, boca + hacia * largo, 0.05).get("punto", boca)))
				largo = _tope[i]
				j.camara.sacude(0.012, 0.15)
		for n in j.get_tree().get_nodes_in_group(Luchador.GRUPO):
			var e := n as Luchador
			var suya := e is VerbenaPinata and e.bando == j.bando
			if (e.bando == j.bando and not suya) or not e.en_pie() or _tocados.has(e) or absf(e.global_position.y - j.global_position.y) > 1.5:
				continue
			var d := e.global_position - j.global_position
			d.y = 0.0
			var lejos := d.dot(hacia)
			if lejos < 0.0 or lejos - e.radio > largo or absf(d.dot(hacia.cross(Vector3.UP))) > GRUESO + e.radio:
				continue
			_tocados[e] = true
			e.recibe(PINATA if suya else DANO, hacia, EMPUJE_TRES if _paso == 2 else EMPUJE)
			Efectos.chispas(j.get_parent(), e.pecho() - hacia * 0.3, -hacia + Vector3.UP * 0.6, VerbenaPiezas.TRES[(soplidos + i) % 3], 7)
			j.camara.sacude(0.022 if _paso == 2 else 0.012, 0.18)


## Los tubos salen de la boca: se colocan cuando el cuerpo ya esta en su postura
func _coloca() -> void:
	if not is_instance_valid(_cuerpo) or not is_instance_valid(_quien):
		return
	var saca := _fuera(_t) if activa else 0.0
	var crece := smoothstep(0.0, 0.10, _t) if _paso != 2 and _pausa <= 0.0 else 1.0
	for i in tubos.size():
		var t := tubos[i]
		if not is_instance_valid(t):
			continue
		var usa := i == 0 or (_paso == 2 and activa)
		t.visible = usa
		var f := minf(saca, _tope[i] / t.largo)
		t.fuera = f
		t.tiembla = 1.0 if saca > 0.9 else 0.3
		var coge := clampf(-_cuerpo.sopla, 0.0, 1.0)
		var b := Basis(Vector3.UP, _quien.get_global_transform_interpolated().basis.get_euler().y + (_angulo(i) if saca > 0.0 or i > 0 else 0.0)) * Basis(Vector3.RIGHT, -0.08 - 0.10 * coge)
		t.global_transform = Transform3D(b * Basis.from_scale(Vector3.ONE * maxf(0.01, crece * (1.0 + 0.10 * coge))), _cuerpo.boca + b.z * lerpf(0.17, 0.10, clampf(saca * 3.0, 0.0, 1.0)))


func _guarda() -> void:
	_paso = -1
	_pausa = 0.0
	for t in tubos:
		if is_instance_valid(t):
			t.queue_free()
	tubos.clear()
	if is_instance_valid(_cuerpo):
		if _cuerpo.colocado.is_connected(_coloca):
			_cuerpo.colocado.disconnect(_coloca)
		_cuerpo.quita(VerbenaCuerpo.SOPLA)
	_cuerpo = null


func deja() -> void:
	activa = false
	_guarda()


func paso() -> float:
	return 0.45


func muestra(padre: Node3D) -> void:
	VerbenaTubo.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# boquilla, tubo a rayas y la espiral de la punta
	var d := Vector2(0.90, -0.44).normalized()
	var o := d.orthogonal()
	var a := c + r * Vector2(-0.98, 0.66)
	l.draw_line(a, a + d * r * 0.30, col, r * 0.15, true)
	for i in 4:
		var p := a + d * r * (0.34 + 0.30 * i)
		var q := p + d * r * 0.20
		l.draw_colored_polygon(PackedVector2Array([p + o * r * 0.19, q + o * r * 0.19, q - o * r * 0.19, p - o * r * 0.19]), col)
	var s := PackedVector2Array()
	var centro := c + r * Vector2(0.60, -0.42)
	for i in 34:
		var u := i / 33.0
		s.append(centro + Vector2.from_angle(1.25 - u * 11.5) * r * lerpf(0.50, 0.06, u))
	l.draw_polyline(s, col, r * 0.13, true)
	return true
