class_name AzarDado
extends Node3D
## El dado: rueda por el suelo, rebota en el primero que toca (o al llegar al final), se para en el aire ensennando la cara que ha
## salido y cae con ella encima del rival: ese es su dano. Bota a un lado y se queda clavado un momento, para que se lea, y se hunde.

const DANO := [1.0, 3.0, 5.0, 8.0, 12.0, 18.0]   ## por cara, del uno al seis
const RAPIDEZ := 15.0
const ALCANCE := 7.0
const ANCHO := 0.48          ## radio con el que toca
const CERCA := 1.15          ## y a quien alcanza al caer
const SALTA := 0.24          ## segundos: del rebote a pararse en el aire, parado, y cayendo
const ENSENA := 0.20
const CAE := 0.09
const REBOTA := 0.20         ## del golpe al sitio donde se clava
const APARTA := 1.45         ## y lo que se aparta hacia un lado de la pantalla: delante de el lo taparia su propia espalda
const QUEDA := 0.80          ## clavado en el suelo con la cara a la vista
const HUNDE := 0.22
const HINCADO := 0.42        ## altura del centro cuando esta clavado
const ALTO := 2.85           ## a que altura se para: por encima de la barra de vida
const LADEADO := Vector2(1.35, 1.85)   ## o, si ahi no cabe en la pantalla, cuanto hacia la izquierda y a que altura

enum { RUEDA, SUBE, PARADO, BAJA, BOTA, CLAVADO }

var quien: Luchador
var salio := 0               ## la cara, de 0 (un punto) a 5 (seis)
var dir := Vector3.FORWARD
var ficha: Choque.Ataque
var _hace := RUEDA
var _t := 0.0
var _hecho := 0.0
var _suelo := Vector3.ZERO   ## por donde va, a ras de suelo
var _desde := Vector3.ZERO   ## de donde sale cada salto
var _giro := Quaternion.IDENTITY
var _base := Basis()         ## como salio de la mano
var _victima: Luchador
var _parada := Vector2(0.0, ALTO)   ## donde se para: metros hacia la izquierda de la pantalla, y altura
var _pieza: MultiMeshInstance3D


static func lanza(quien_: Luchador, desde: Vector3, dir_: Vector3) -> AzarDado:
	var d := AzarDado.new()
	d.quien = quien_
	d.dir = dir_
	d.salio = AzarSuerte.saca("dados")
	d._suelo = Vector3(desde.x, maxf(quien_.global_position.y, 0.0), desde.z)
	d._base = Basis.from_euler(Vector3(randi() % 4, randi() % 4, randi() % 4) * PI * 0.5)
	d.ficha = Choque.nuevo(quien_, "dados", d._anula)
	quien_.get_parent().add_child(d)
	d._rueda(0.0)
	d.reset_physics_interpolation()
	return d


func _ready() -> void:
	_pieza = AzarPiezas.copias(AzarPiezas.dado(), 1, 0.009)
	add_child(_pieza)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	_t += dt
	match _hace:
		RUEDA:
			_rueda(dt)
		SUBE:
			_sube()
		PARADO, BAJA:
			_baja()
		BOTA:
			_se_clava()
		CLAVADO:
			var k := clampf((_t - QUEDA) / HUNDE, 0.0, 1.0)
			position = _suelo + Vector3.UP * (HINCADO - 1.3 * k * k)
			_luz(maxf(0.0, 0.5 - _t * 4.0))
			if k >= 1.0:
				queue_free()


func _luz(cuanto: float) -> void:
	_pieza.multimesh.set_instance_custom_data(0, Color(0.0, 0.0, cuanto, 0.0))


# ---------------------------------------------------------------- rueda

func _rueda(dt: float) -> void:
	var a := _suelo
	var b := a + dir * RAPIDEZ * (1.0 - 0.35 * _hecho / ALCANCE) * dt
	if dt > 0.0:
		var alto := Vector3.UP * 0.5
		var hasta := b + alto + dir * ANCHO
		if Barrera.detiene(get_tree(), a + alto, b + alto, ANCHO, quien, 1.0, ficha) != null or not AzarPiezas.pared(self, a + alto, hasta).is_empty():
			Destrozos.topa(a + alto, hasta, quien, ficha)
			_bota(null, a - dir * 0.7)
			return
		ficha.tramo(a + alto, b + alto, ANCHO)
		var e := _toca(a, b)
		if e != null:
			if ficha.ahora():
				_bota(e, b)
			return
	_hecho += a.distance_to(b)
	_suelo = b
	# rueda sobre sus aristas: un cuarto de vuelta por cada lado recorrido, y el centro sube al pasar por cada canto
	var vuelta := PI * 0.5 * _hecho / AzarPiezas.LADO_DADO
	var canto := fposmod(vuelta, PI * 0.5) - PI * 0.25
	transform = Transform3D(Basis(Vector3.UP.cross(dir).normalized(), vuelta) * _a_escuadra() * _base, _suelo + Vector3.UP * AzarPiezas.LADO_DADO * 0.7071 * cos(canto))
	if _hecho >= ALCANCE:
		_bota(null, b)


## Alineado con la direccion en que rueda, para que apoye las caras
func _a_escuadra() -> Basis:
	return Basis(Vector3.UP, atan2(dir.x, dir.z))


func _toca(a: Vector3, b: Vector3) -> Luchador:
	var cerca := INF
	var tocado: Luchador = null
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	for e in AzarPiezas.rivales(quien, b, 3.0):
		var p := Vector2(e.global_position.x, e.global_position.z)
		var q := Geometry2D.get_closest_point_to_segment(p, a2, b2)
		if q.distance_to(p) < e.radio + ANCHO and absf(e.global_position.y - a.y) < 1.1 and a2.distance_to(q) < cerca:
			cerca = a2.distance_to(q)
			tocado = e
	return tocado


# ---------------------------------------------------------------- bota, se ensenna y cae

func _bota(e: Luchador, donde: Vector3) -> void:
	_hace = SUBE
	_t = 0.0
	_victima = e
	_desde = position
	_suelo = donde
	_giro = transform.basis.get_rotation_quaternion()
	_parada = _cabe()
	Efectos.chispas(get_parent(), position + dir * 0.3, -dir + Vector3.UP, AzarPiezas.ORO, 7)
	if e != null:
		e.empuje += dir * 1.6 * e.aplomo
		(quien as Jugador).camara.sacude(0.012, 0.2)


## Sobre quien va a caer; si se mueve, lo sigue
func _meta() -> Vector3:
	if is_instance_valid(_victima) and _victima.en_pie() and not _victima.intocable:
		_suelo = Vector3(_victima.global_position.x, maxf(_victima.global_position.y, 0.0), _victima.global_position.z)
	return _suelo


## Hacia el ojo de quien mira la pantalla, levantado `cuanto`
func _al_ojo(cuanto: float) -> Vector3:
	var d := AzarPiezas.ojo(self) - position
	d.y = 0.0
	return (d.normalized() + Vector3.UP * cuanto).normalized()


## Se para sobre la barra de vida de la victima; si ahi se saldria por arriba (le cae a quien mira, que esta pegado a su camara), a un
## lado y a la altura de su cabeza. Se decide una vez, al rebotar
func _cabe() -> Vector2:
	var c := get_viewport().get_camera_3d()
	var p := _meta() + Vector3.UP * (ALTO + AzarPiezas.LADO_DADO * 0.75) + _al_ojo(0.0) * 0.35
	if c == null or c.is_position_behind(p) or c.unproject_position(p).y > 0.0:
		return Vector2(0.0, ALTO)
	var lejos := Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length()
	var v := get_viewport().get_visible_rect().size
	return Vector2(clampf(tan(deg_to_rad(c.fov * 0.5)) * v.x / v.y * lejos - AzarPiezas.LADO_DADO * 0.7, 0.0, LADEADO.x), LADEADO.y)


func _arriba(abajo: Vector3) -> Vector3:
	var o := AzarPiezas.ojo(self) - abajo
	o = Vector3(o.x, 0.0, o.z).normalized()
	return abajo + Vector3.UP * _parada.y + o * 0.35 + o.cross(Vector3.UP) * _parada.x


func _cara_a(hacia: Vector3) -> Basis:
	var b := AzarPiezas.cara(salio)
	return AzarPiezas.vuelve(b.z, b.y, hacia)


func _sube() -> void:
	var k := minf(_t / SALTA, 1.0)
	var arriba := _arriba(_meta())
	var u := 1.0 - (1.0 - k) * (1.0 - k)
	position = _desde.lerp(arriba, u)
	# da dos vueltas de mas y llega derecho
	var fin := _cara_a(_al_ojo(0.12)).get_rotation_quaternion()
	basis = Basis(Vector3.UP.cross(dir).normalized(), (1.0 - u) * TAU * 1.5) * Basis(_giro.slerp(fin, u))
	if k >= 1.0:
		_hace = PARADO
		_t = 0.0


func _baja() -> void:
	var abajo := _meta()
	var arriba := _arriba(abajo)
	if _hace == PARADO:
		var h := 1.0 + 0.22 * sin(minf(_t / ENSENA, 1.0) * PI)
		transform = Transform3D(_cara_a(_al_ojo(0.12)).scaled(Vector3.ONE * h), arriba + Vector3.UP * 0.12 * sin(minf(_t / ENSENA, 1.0) * PI))
		_luz(maxf(0.0, 0.75 - _t * 6.0))
		if _t >= ENSENA:
			_hace = BAJA
			_t = 0.0
	else:
		var k := minf(_t / CAE, 1.0)
		transform = Transform3D(_cara_a(_al_ojo(lerpf(0.12, 0.40, k))), arriba.lerp(abajo + _al_ojo(0.0) * 0.30 + Vector3.UP * 1.35, k * k))
		if k >= 1.0:
			_pega(abajo)
			return
	ficha.disco(abajo, CERCA * 0.8, 2.2)


## Del golpe sale botado hacia la derecha de la pantalla y se clava de esquina en el suelo, con la cara vuelta hacia quien mira
func _se_clava() -> void:
	var k := minf(_t / REBOTA, 1.0)
	var fin := _cara_a(_al_ojo(0.50)).rotated(_al_ojo(0.50), -0.20)
	position = _desde.lerp(_suelo + Vector3.UP * HINCADO, k) + Vector3.UP * 0.55 * sin(k * PI)
	basis = Basis(_al_ojo(0.0), (1.0 - k) * -1.2) * fin
	if k >= 1.0:
		_hace = CLAVADO
		_t = 0.0
		Efectos.chispas(get_parent(), _suelo + Vector3.UP * 0.1, Vector3.UP, AzarPiezas.TAPETE, 6)


func _pega(centro: Vector3) -> void:
	_hace = BOTA
	_t = 0.0
	_desde = position
	_suelo = centro + _al_ojo(0.0) * 0.55 + Vector3.UP.cross(_al_ojo(0.0)).normalized() * APARTA
	var dano: float = DANO[salio]
	var hiere := false
	for e in AzarPiezas.rivales(quien, centro, CERCA):
		if absf(e.global_position.y - centro.y) > 1.4 or Barrera.detiene(get_tree(), centro + Vector3.UP * 2.6, e.pecho(), 0.0, quien, 1.0, ficha) != null:
			continue
		if not ficha.ahora():
			return
		var d := e.global_position - quien.global_position
		e.recibe(dano, d, 1.0 + dano * 0.42)
		if salio == 5:
			e.eleva(4.5)
		hiere = true
	ficha.vivo = false
	(quien as Jugador).camara.sacude(0.012 + 0.0032 * dano, 0.3)
	Efectos.aro(get_parent(), centro + Vector3.UP * 0.02, 0.9 + 0.085 * dano, AzarPiezas.ORO if salio >= 3 else AzarPiezas.TAPETE, 0.42, 0.26)
	Efectos.chispas(get_parent(), centro + Vector3.UP * 1.3, Vector3.UP, AzarPiezas.ROJO if hiere else AzarPiezas.ORO, 5 + salio * 2)


## Otro ataque lo ha roto: se deshace donde esta y no hace dano
func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	set_physics_process(false)
	Efectos.chispas(get_parent(), punto, Vector3.UP, AzarPiezas.MARFIL, 14)
	Efectos.humo(get_parent(), position, AzarPiezas.MARFIL, 6, 0.24, 2.6, 0.5)
	queue_free()


## Copia quieta, para compilar el sombreador durante la carga
static func muestra(padre: Node3D) -> void:
	padre.add_child(AzarPiezas.copias(AzarPiezas.dado(), 1, 0.009))
