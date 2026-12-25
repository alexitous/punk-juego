class_name TecnicaAbanico
extends Tecnica
## Abanico: se abre de golpe, de derecha a izquierda, y barre la media vuelta de delante. Hiere poco, aparta mucho y devuelve los disparos sueltos.

const ESPERA := 4.0
const SALE := 0.12             ## segundos hasta que empieza a abrirse: antes se ve cerrado, a un lado
const ABRE := 0.17             ## lo que tarda en cruzar
const AGUANTA := 0.12          ## abierto del todo
const CIERRA := 0.15
const DANO := 7.0
const EMPUJE := 11.3           ## m/s: el roce lo para a los cuatro metros
const ALCANCE := PliegoFiguras.ABANICO + 0.15
const BUSCA := 4.5
const ALEJA := 1.0             ## metros que se retira la camara, para que quepa

var _t := 0.0
var _dir := Vector3.BACK
var _abanico: PliegoAbanico
var _ficha: Choque.Ataque
var _dados: Array[Luchador] = []
var _abierto := false
var _j: Jugador


func _init() -> void:
	super("abanico", "Abanico")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_j = j
	activa = true
	recarga = ESPERA
	_t = 0.0
	_abierto = false
	_dados.clear()
	_dir = _hacia(j)
	j.apunta = atan2(_dir.x, _dir.z)
	j.gesto("tajo1")
	j.camara.aleja = ALEJA
	_abanico = PliegoAbanico.saca(j, j.apunta)
	_abanico.largo = 0.25
	_ficha = Choque.nuevo(j, "abanico", _anula.bind(j), Choque.GOLPE)
	_ficha.vence = _devuelve.bind(j)


## Hacia el elegido o el que tenga delante; si no, el mas cercano; si no hay nadie, hacia el joystick o el frente de la camara
func _hacia(j: Jugador) -> Vector3:
	var mejor := j.blanco(BUSCA)
	var cerca := BUSCA
	if mejor == null:
		for e in PliegoPapel.rivales(j):
			var d := PliegoPapel.en_plano(e.global_position, j.global_position)
			if d < cerca and not e.oculto:
				cerca = d
				mejor = e
	if mejor != null and PliegoPapel.en_plano(mejor.global_position, j.global_position) > 0.05:
		return PliegoPapel.llano(mejor.global_position - j.global_position).normalized()
	var v := PliegoPapel.joystick(j)
	return v if v != Vector3.ZERO else PliegoPapel.frente(j, 12.0)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	var ahora := _borde(_t)
	if is_instance_valid(_abanico):
		_abanico.largo = lerpf(0.25, 1.0, PliegoPapel.a_golpes(_t / SALE, 2)) if _t < SALE else 1.0 - 0.8 * smoothstep(0.0, 1.0, (_t - SALE - ABRE - AGUANTA - CIERRA * 0.7) / 0.08)
		_abanico.ultima = ahora
		_abanico.primera = lerpf(-PI * 0.5, PI * 0.5, smoothstep(0.0, 1.0, (_t - SALE - ABRE - AGUANTA) / CIERRA))
	if _t < SALE + ABRE + AGUANTA and _ficha.vivo:
		_ficha.arco(j.global_position, _dir, ALCANCE + 0.25, 0.0, 2.6)
		if not Choque.activo:
			_devuelve_todos(j)
		_barre(j, ahora)
		if not _abierto and _t >= SALE + ABRE:
			_abierto = true
			if _dados.is_empty():
				_ficha.ahora()      # sin nadie delante, se lleva lo que haya
	if _t >= SALE + ABRE + AGUANTA + CIERRA + 0.04:
		_acaba()


## Angulo del borde que va por delante a los t segundos
func _borde(t: float) -> float:
	var u := clampf((t - SALE) / ABRE, 0.0, 1.0)
	return lerpf(-PI * 0.5, PI * 0.5, 1.0 - (1.0 - u) * (1.0 - u))


## Da a los que acaba de pasar por encima
func _barre(j: Jugador, ahora: float) -> void:
	if _t < SALE:
		return
	for e in PliegoPapel.rivales(j):
		if e in _dados or e.intocable:
			continue
		var d := PliegoPapel.llano(e.global_position - j.global_position)
		if d.length() > ALCANCE + e.radio * 0.5 or absf(e.global_position.y - j.global_position.y) > 2.2:
			continue
		var a := wrapf(atan2(d.x, d.z) - atan2(_dir.x, _dir.z), -PI, PI) if d.length() > 0.15 else 0.0
		if absf(a) > PI * 0.5 + 0.25 or a > ahora + 0.12:
			continue
		if PliegoPapel.hasta_la_pared(j, j.pecho(), e.pecho(), 0.0).distance_to(e.pecho()) > 0.05:   # al otro lado de una casa
			continue
		if Barrera.detiene(j.get_tree(), j.pecho(), e.pecho(), 0.0, j, 1.0, _ficha) != null:
			_dados.append(e)
			continue
		if not _ficha.ahora():
			return
		_dados.append(e)
		# sale hacia fuera y un poco hacia donde va el abanico
		var sale := (d.normalized() if d.length() > 0.05 else _dir) + Vector3.UP.cross(d.normalized()) * 0.22
		e.recibe(DANO, sale, EMPUJE)
		e.eleva(1.6)
		Efectos.chispas(j.get_parent(), e.pecho() - d.normalized() * 0.3, sale + Vector3.UP * 0.4, PliegoPapel.BERMELLON, 9)
		Efectos.chispas(j.get_parent(), e.pecho() - d.normalized() * 0.3, sale + Vector3.UP * 0.4, PliegoPapel.AZUL, 6)
		j.camara.sacude(0.035, 0.25)


## Un disparo suelto que choca con el abanico vuelve a quien lo tiro
func _devuelve(otro: Choque.Ataque, _punto: Vector3, j: Jugador) -> bool:
	var p := otro.pierde.get_object() as Proyectil if otro.pierde.is_valid() else null
	if p == null or p.is_queued_for_deletion():
		return false
	_manda(p, j)
	return true


func _manda(p: Proyectil, j: Jugador) -> void:
	var hacia := p.de.pecho() - p.global_position if is_instance_valid(p.de) else -p.velocidad
	Efectos.chispas(j.get_parent(), p.global_position, hacia.normalized(), PliegoPapel.CREMA, 8)
	p.devuelve(j, hacia + Vector3.UP * hacia.length() * 0.06)
	j.camara.sacude(0.02, 0.2)


func _devuelve_todos(j: Jugador) -> void:
	for n in j.get_tree().get_nodes_in_group(Proyectil.GRUPO):
		var p := n as Proyectil
		if p == null or p.is_queued_for_deletion() or not is_instance_valid(p.de) or p.de.bando == j.bando:
			continue
		var d := PliegoPapel.llano(p.global_position - j.global_position)
		if d.length() < ALCANCE + 0.3 and d.normalized().dot(_dir) > -0.1 and not PliegoPapel.tapado(j, j.pecho(), p.global_position):
			_manda(p, j)


func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	if not activa:
		return
	if is_instance_valid(_abanico):
		_abanico.rompe()
	_abanico = null
	Choque.recula(j, punto)
	_acaba()


func _acaba() -> void:
	activa = false
	if is_instance_valid(_abanico):   # ya cerrado, lo hace una bola y lo tira
		if is_instance_valid(_j):
			var lado := Vector3.UP.cross(_dir)
			PliegoRestos.lanza(_j.get_parent(), [[_j.global_position + Vector3.UP * PliegoAbanico.ALTURA + lado * 0.6, lado * 2.4 + Vector3.UP * 2.0 - _dir * 0.6, 0.17, PliegoPapel.BERMELLON]], 0.9)
		_abanico.queue_free()
	_abanico = null
	if is_instance_valid(_j):
		_j.apunta = NAN
		_j.camara.aleja = 0.0
		_j.deja_gesto("tajo1")


func deja() -> void:
	if activa:
		_acaba()


func paso() -> float:
	return 0.35


func muestra(padre: Node3D) -> void:
	PliegoAbanico.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# abanico abierto: gajos con hueco entre ellos y las cañas juntas abajo
	var o := c + Vector2(0.0, 0.66) * r
	for i in 7:
		var a := lerpf(-PI * 0.96, -PI * 0.04, i / 7.0) + 0.035
		var b := lerpf(-PI * 0.96, -PI * 0.04, (i + 1) / 7.0) - 0.035
		var alto := 1.0 if i % 2 == 0 else 0.93
		l.draw_colored_polygon(PackedVector2Array([o + Vector2.from_angle(a) * r * 0.52, o + Vector2.from_angle(a) * r * 1.40 * alto, o + Vector2.from_angle(b) * r * 1.40 * alto, o + Vector2.from_angle(b) * r * 0.52]), Color(col, col.a * (1.0 if i % 2 == 0 else 0.68)))
		l.draw_line(o, o + Vector2.from_angle((a + b) * 0.5) * r * 0.50, col, maxf(2.0, r * 0.07), true)
	l.draw_circle(o, r * 0.12, col)
	return true
