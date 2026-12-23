class_name HilvanLanzada
extends Node3D
## La aguja enhebrada, de la mano al primer rival: vuela con el hilo detras, lo atraviesa y deja la costura hecha (HilvanCostura). Si falla
## o rebota, cae y el hilo se recoge. La tecnica la crea y mira `libre`; se borra sola.

enum Fase { SALE, VUELA, RECOGE }

const ALCANCE := 11.0
const RAPIDEZ := 26.0
const RADIO := 0.14            ## grosor con el que toca
const GUIA := 1.0              ## radianes por segundo que corrige hacia el blanco
const DESVIO := 0.6            ## si queda mas ladeado que esto, ya no lo sigue
const DANO := 8.0
const OTRO := 6.0              ## metros a los que busca un segundo rival para coserlos juntos
const SALE := 0.12             ## segundos del toque a que la suelta la mano
const RECOGE := 0.26
const ALTO := 1.35             ## altura a la que sale
const MANO := "hand_l"         ## el gesto de lanzar extiende el brazo izquierdo

var quien: Jugador
var blanco: Luchador
var fase := Fase.SALE
var libre := false
var acierto := false
var ficha: Choque.Ataque

var _t := 0.0
var _antes := Vector3.ZERO     ## la punta
var _ahora := Vector3.ZERO
var _dir := Vector3.BACK
var _aguja: MeshInstance3D
var _hilo: HilvanHilo
var _esq: Skeleton3D
var _cabo := Vector3.ZERO      ## al acabar: el otro extremo del hilo, y de quien es
var _suyo: Luchador
var _esq_suyo: Skeleton3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_esq = quien.transforma.get_skeleton()
	_aguja = HilvanPiezas.pieza(HilvanPiezas.aguja(), 0.0040)
	add_child(_aguja)
	_hilo = HilvanHilo.nuevo(self, 0.050)
	_apunta()


func _mano() -> Vector3:
	return HilvanPiezas.hueso(_esq, MANO, quien.pecho()) if is_instance_valid(quien) else _cabo


func _apunta() -> void:
	var o := quien.global_position + Vector3.UP * ALTO
	var meta := o + Vector3(-sin(quien.camara.guinada), 0.0, -cos(quien.camara.guinada)) * ALCANCE
	if HilvanPiezas.vale(blanco):
		meta = blanco.global_position + Vector3.UP * 1.05 + Vector3(blanco.velocity.x, 0.0, blanco.velocity.z) * (o.distance_to(blanco.global_position) / RAPIDEZ)
	_dir = (meta - o).normalized()
	quien.apunta = atan2(_dir.x, _dir.z)


func _physics_process(dt: float) -> void:
	_t += dt
	match fase:
		Fase.SALE:
			_apunta()
			if _t >= SALE:
				_lanza()
		Fase.VUELA:
			_vuela(dt)
		Fase.RECOGE:
			if _t >= RECOGE:
				queue_free()


func _lanza() -> void:
	fase = Fase.VUELA
	_t = 0.0
	ficha = Choque.nuevo(quien, "enhebra", _anula)
	_ahora = quien.global_position + Vector3.UP * ALTO + HilvanPiezas.llano(_dir) * 0.9
	_antes = _ahora
	quien.camara.sacude(0.014, 0.15)
	# quien este pegado a el tambien se la lleva
	_choca(quien.global_position + Vector3.UP * 1.2, _ahora)


func _vuela(dt: float) -> void:
	if HilvanPiezas.vale(blanco):
		var quiere := (blanco.global_position + Vector3.UP * 1.05 - _ahora).normalized()
		var falta := _dir.angle_to(quiere)
		if falta > 0.001 and falta < DESVIO:
			_dir = _dir.slerp(quiere, minf(1.0, GUIA * dt / falta)).normalized()
	_antes = _ahora
	var paso := minf(RAPIDEZ * dt, ALCANCE - _ahora.distance_to(quien.global_position + Vector3.UP * ALTO))
	if paso <= 0.001:
		_cae(_dir * 5.0 + Vector3.UP * 1.5)
	elif not _choca(_ahora, _ahora + _dir * paso):
		_ahora += _dir * paso


## Lo primero que encuentra la punta de `p` a `q`: una barrera, el escenario o un rival
func _choca(p: Vector3, q: Vector3) -> bool:
	var hasta := q
	var dado: Luchador = null
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == quien.bando or not e.en_pie() or e.intocable:
			continue
		var pie := e.global_position
		var c := Geometry3D.get_closest_points_between_segments(p, hasta, pie + Vector3.UP * 0.15, pie + Vector3.UP * (e.alto - 0.1))
		if c[0].distance_to(c[1]) < e.radio + RADIO:
			hasta = c[0]
			dado = e
	if Barrera.detiene(get_tree(), p, hasta, RADIO, quien, 1.0, ficha) != null:
		_rebota(hasta)
		return true
	var pared := HilvanPiezas.pared(quien, p, hasta)
	if not pared.is_empty():
		_rebota(pared["position"])
		return true
	ficha.tramo(p, hasta, RADIO + 0.06)
	if dado == null:
		return false
	if ficha.ahora():
		ficha.vivo = false
		_ahora = hasta
		_acierta(dado)
	return true


func _acierta(e: Luchador) -> void:
	acierto = true
	var mundo: Node3D = get_parent()
	Efectos.chispas(mundo, _ahora, -_dir, HilvanPiezas.ROJO, 14)
	Efectos.chispas(mundo, _ahora, _dir, HilvanPiezas.FILO, 6)
	quien.camara.sacude(0.035, 0.22)
	e.recibe(DANO, _dir, 0.0)
	_cabo = _ahora
	if e.en_pie():
		_suyo = e
		_esq_suyo = HilvanPiezas.esqueleto(e)
		HilvanCostura.cose(quien, e, _otro(e), _ahora, _dir)
	_aguja.visible = false
	_recoge()


## Otro rival cerca del primero al que se pueda llegar
func _otro(e: Luchador) -> Luchador:
	var mejor: Luchador = null
	var hasta := OTRO
	for q in HilvanPiezas.rivales(quien, e.global_position, OTRO):
		var d := q.global_position.distance_to(e.global_position)
		if q != e and d < hasta and HilvanCostura.hay_paso(quien, e, q):
			hasta = d
			mejor = q
	return mejor


func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	if fase == Fase.VUELA:
		_rebota(punto)


func _rebota(donde: Vector3) -> void:
	_ahora = donde
	Efectos.chispas(get_parent(), donde, -_dir, HilvanPiezas.FILO, 10)
	quien.camara.sacude(0.02, 0.18)
	_cae(-_dir * 4.0 + Vector3.UP * 4.0)


func _cae(va: Vector3) -> void:
	ficha.vivo = false
	HilvanSuelto.lanza(get_parent(), HilvanPiezas.aguja(), _colocada(_ahora), va, 0.7, 0.0, 0.0040)
	_aguja.visible = false
	_cabo = _ahora
	_recoge()


func _recoge() -> void:
	fase = Fase.RECOGE
	_t = 0.0
	libre = true


func _colocada(p: Vector3) -> Transform3D:
	var x := _dir.cross(Vector3.UP)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
	return Transform3D(Basis(x, _dir, x.cross(_dir)), p - _dir * HilvanPiezas.PUNTA)


func _process(_dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	var mano := _mano()
	match fase:
		Fase.SALE:
			# en la mano, apuntando ya hacia donde va
			var u := clampf(_t / SALE, 0.05, 1.0)
			_aguja.global_transform = Transform3D(_colocada(Vector3.ZERO).basis.scaled(Vector3.ONE * u), mano)
			_hilo.arrastra(_aguja.global_transform * Vector3(0.0, HilvanPiezas.OJO, 0.0), 1.2, get_process_delta_time())
		Fase.VUELA:
			_aguja.global_transform = _colocada(_antes.lerp(_ahora, Engine.get_physics_interpolation_fraction()))
			var ojo := _aguja.global_transform * Vector3(0.0, HilvanPiezas.OJO, 0.0)
			if (ojo - mano).dot(_dir) < 0.0:
				ojo = mano + _dir * 0.05
			_hilo.tiende(mano, ojo, 0.10, 0.16, _t * 26.0)
		Fase.RECOGE:
			var u := smoothstep(0.0, 1.0, _t / RECOGE)
			if is_instance_valid(_suyo) and _suyo.is_inside_tree():
				# el cabo de la mano corre hasta el rival: a partir de ahi manda la costura
				_cabo = HilvanPiezas.hueso(_esq_suyo, "spine_01", _suyo.global_position + Vector3.UP)
				_hilo.tiende(mano.lerp(_cabo, u), _cabo, 0.5 * u, 0.22 * (1.0 - u) + 0.05, _t * 30.0)
			else:
				_hilo.tiende(mano, _cabo.lerp(mano, u), 0.35, 0.25 * (1.0 - u), _t * 30.0)
			_hilo.gasta = smoothstep(0.75, 1.0, _t / RECOGE)
