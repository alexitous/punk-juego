class_name AzarBote
extends Node3D
## La tragaperras: cae del cielo a un lado, de cara a quien mira la pantalla, le bajan la palanca y sus tres rodillos se paran uno a
## uno. Tres iguales, lluvia de monedas gigantes en cinco metros: 48. Dos: 24. Ninguna: 8, y una moneda le cae en la cabeza a el.

const CAE := 0.26            ## segundos que tarda en caer
const PARA := [0.90, 1.22, 1.62]       ## cuando se para cada rodillo
const SUSPENSE := 0.40       ## lo que se hace de rogar el ultimo si los dos primeros son iguales
const VELOZ := 21.0          ## radianes por segundo
const LENTO := 5.0
const PAGA := 0.20           ## de que se para el ultimo a que escupe las monedas
const LLUEVE := 0.46         ## y de ahi a que cae la primera oleada
const CADA := 0.17
const GOLPE := 8.0           ## dano de una oleada
const OLEADAS := [1, 3, 6]   ## segun cuantos iguales: 8, 24 y 48
const RADIO := [1.7, 3.6, 5.0]
const POR_OLEADA := 4        ## monedas
const COSCORRON := 4.0       ## lo que le quita a el la que le cae en la cabeza
const AVISA := 0.15          ## segundos antes de la primera en que ya cuenta como ataque
const QUEDA := 0.55          ## clavada en el suelo
const HUNDE := 0.25
const DESDE := 8.0           ## altura de la que caen
const BAJA := 0.26           ## y lo que tardan
const ALCANCE := 15.0
const SE_VA := 0.40
const MONEDAS := 26

var quien: Luchador
var principal: Luchador
var salio := 0               ## 0 ninguna igual, 1 dos, 2 tres
var dibujos := [0, 1, 2]     ## el que ensenna cada rodillo
var ficha: Choque.Ataque
var centro := Vector3.ZERO   ## donde llueve
var _t := 0.0
var _para := PackedFloat32Array(PARA)
var _paga := 0.0             ## segundo en que escupe
var _acaba := 0.0            ## y en que ya no queda ninguna
var _dadas := 0
var _parados := 0
var _anulada := -1.0
var _caen: Array[Dictionary] = []
var _coscorron := false
var _mueble: MultiMeshInstance3D
var _rodillos: MultiMeshInstance3D
var _palanca: MultiMeshInstance3D
var _monedas: MultiMeshInstance3D
var _cuerpo := Node3D.new()


static func lanza(j: Jugador, a_quien: Luchador, delante: Vector3) -> AzarBote:
	var b := AzarBote.new()
	b.quien = j
	b.principal = a_quien
	b.salio = AzarSuerte.saca("bote")
	b.dibujos = reparte(b.salio)
	b.centro = a_quien.global_position if a_quien != null else j.global_position + delante * 5.0
	# a su lado y un poco mas alla, vista desde la camara; en el lado contrario al del rival
	var ojo := AzarPiezas.ojo(j)
	var fuera := j.global_position - ojo
	fuera.y = 0.0
	fuera = fuera.normalized() if fuera.length() > 0.1 else delante
	var der := fuera.cross(Vector3.UP)
	var lado := 1.0 if a_quien != null and (a_quien.global_position - j.global_position).dot(der) < -0.6 else -1.0
	var v := j.get_viewport().get_visible_rect().size
	b.position = j.global_position + (fuera * 2.3 + der * lado * 2.5 if v.x >= v.y else fuera * 3.7 + der * lado * 1.7)   # en vertical, mas al fondo y mas al centro: que quepan los tres rodillos
	b.position.y = maxf(0.0, j.global_position.y)
	var d := ojo - b.position
	b.rotation.y = atan2(d.x, d.z)
	b.ficha = Choque.nuevo(j, "bote", b._anula)
	j.get_parent().add_child(b)
	return b


## Que ensenna cada rodillo para que salgan esos iguales
static func reparte(iguales: int) -> Array:
	var l := range(6)
	l.shuffle()
	match iguales:
		2:
			return [l[0], l[0], l[0]]
		1:
			var r := [l[0], l[0], l[0]]
			r[randi() % 3] = l[1]
			return r
	return [l[0], l[1], l[2]]


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if dibujos[0] == dibujos[1]:
		_para[2] += SUSPENSE
	_paga = _para[2] + PAGA
	_acaba = _paga + LLUEVE + CADA * OLEADAS[salio] + QUEDA + HUNDE
	add_child(_cuerpo)
	_mueble = AzarPiezas.copias(AzarPiezas.mueble(), 1, 0.012)
	_rodillos = AzarPiezas.copias(AzarPiezas.rodillo(), 3, 0.004)
	_palanca = AzarPiezas.copias(AzarPiezas.palanca(), 1, 0.010)
	_monedas = AzarPiezas.copias(AzarPiezas.moneda(), MONEDAS * 2, 0.010)
	_monedas.multimesh.visible_instance_count = 0
	_monedas.top_level = true
	for n in [_mueble, _rodillos, _palanca]:
		_cuerpo.add_child(n)
	add_child(_monedas)
	_monedas.global_transform = Transform3D()
	_monedas.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	_pinta(0.0)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	var antes := _t
	_t += dt
	if antes < CAE and _t >= CAE:
		(quien as Jugador).camara.sacude(0.05, 0.3)
		Efectos.aro(get_parent(), global_position + Vector3.UP * 0.02, 2.6, AzarPiezas.TAPETE, 0.45, 0.25)
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.15, Color(0.86, 0.83, 0.77), 8, 0.34, 3.4, 0.6)
	while _parados < 3 and _t >= _para[_parados]:
		_parados += 1
		(quien as Jugador).camara.sacude(0.010 + 0.004 * _parados, 0.15)
	if _anulada < 0.0:
		if antes < _paga and _t >= _paga:
			_escupe()
		var empieza := _paga + LLUEVE
		if _t >= empieza - AVISA and _dadas < OLEADAS[salio]:
			ficha.disco(centro, RADIO[salio], 3.0)
		while _dadas < OLEADAS[salio] and _t >= empieza + CADA * _dadas and _anulada < 0.0:
			_dadas += 1
			_golpea()
		if salio == 0 and not _coscorron and _t >= empieza + 0.22:
			_coscorron = true
			_a_la_cabeza()
	if _t >= _acaba + SE_VA:
		queue_free()


# ---------------------------------------------------------------- paga

## Reparte donde y cuando cae cada moneda. La primera de cada oleada, encima de alguien
func _escupe() -> void:
	if is_instance_valid(principal) and principal.en_pie() and principal.global_position.distance_to(quien.global_position) < ALCANCE + 4.0:
		centro = principal.global_position
	centro.y = maxf(0.0, centro.y) if centro.y < 1.0 else 0.0
	(quien as Jugador).camara.sacude(0.03 + 0.02 * salio, 0.3)
	Efectos.chispas(get_parent(), global_position + Vector3.UP * 3.0, Vector3.UP, AzarPiezas.ORO, 8 + 8 * salio)
	for o in int(OLEADAS[salio]):
		var cuando := _paga + LLUEVE + CADA * o
		var debajo := AzarPiezas.rivales(quien, centro, RADIO[salio])
		for i in POR_OLEADA if salio > 0 else 2:
			var lejos: float = RADIO[salio] * sqrt(randf_range(0.10, 0.92))
			var p := centro + Vector3(sin(o * 2.4 + i * 1.7), 0.0, cos(o * 2.4 + i * 1.7)) * lejos
			if i == 0 and not debajo.is_empty():
				p = (debajo[o % debajo.size()] as Luchador).global_position + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
			_suelta(p, cuando + (0.0 if i == 0 else randf_range(0.0, CADA)))
	if salio == 0:
		_suelta(Vector3.INF, _paga + LLUEVE + 0.22)


func _suelta(donde: Vector3, cuando: float) -> void:
	if _caen.size() < MONEDAS:
		_caen.append({"donde": donde, "cae": cuando, "azar": randf(), "gira": randf_range(8.0, 15.0) * (1.0 if randf() < 0.5 else -1.0), "sale": _paga + 0.012 * _caen.size()})


func _golpea() -> void:
	for e in AzarPiezas.rivales(quien, centro, RADIO[salio]):
		if Barrera.detiene(get_tree(), e.pecho() + Vector3.UP * 5.0, e.pecho(), 0.0, quien, 0.7, ficha) != null:
			continue
		if not ficha.ahora():
			return
		var d := e.global_position - centro
		e.recibe(GOLPE, d if d.length() > 0.1 else e.global_position - quien.global_position, 1.1)
		Efectos.chispas(get_parent(), e.pecho() + Vector3.UP * 0.4, Vector3.UP, AzarPiezas.ORO, 8)
	(quien as Jugador).camara.sacude(0.022 + 0.012 * salio, 0.2)


func _a_la_cabeza() -> void:
	quien.recibe(COSCORRON, Vector3.BACK, 0.0)
	Efectos.chispas(get_parent(), quien.global_position + Vector3.UP * quien.alto, Vector3.UP, AzarPiezas.ORO, 9)


## Otro ataque ha parado la lluvia: las que faltan se rompen en el aire
func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	_anulada = _t
	_acaba = minf(_acaba, _t + 0.4)
	for i in 3:
		Efectos.chispas(get_parent(), punto + Vector3(randf_range(-1.5, 1.5), 2.0 + i * 0.6, randf_range(-1.5, 1.5)), Vector3.UP, AzarPiezas.ORO, 9)


# ---------------------------------------------------------------- dibujo

func _process(_dt: float) -> void:
	if not is_instance_valid(quien):
		return
	_pinta((Engine.get_physics_interpolation_fraction() - 1.0) * get_physics_process_delta_time())


## Giro de un rodillo en el segundo `t`
func _vuelta(i: int, t: float) -> float:
	var fin: float = -PI / 3.0 * dibujos[i]
	var falta := _para[i] - t
	if falta <= 0.0:   # se clava y tiembla
		return fin + 0.16 * exp(falta * 11.0) * sin(falta * 38.0)
	if i == 2 and dibujos[0] == dibujos[1]:
		return fin - LENTO * minf(falta, SUSPENSE + 0.10) - VELOZ * maxf(0.0, falta - SUSPENSE - 0.10)
	return fin - VELOZ * falta


func _pinta(adelanto: float) -> void:
	var t := _t + adelanto
	# cae, se aplasta y se recupera; al pagar da un bote por cada oleada
	var k := clampf(t / CAE, 0.0, 1.0)
	var tras := t - CAE
	var chafa := 0.16 * exp(-tras * 9.0) * cos(tras * 26.0) if tras > 0.0 else -0.12
	var salta := 0.0
	if t > _paga and t < _paga + LLUEVE + CADA * OLEADAS[salio] and _anulada < 0.0 and salio > 0:
		salta = absf(sin((t - _paga) * PI / CADA)) * 0.13 * salio
	var se_va := clampf((t - _acaba) / SE_VA, 0.0, 1.0)
	_cuerpo.position.y = DESDE * (1.0 - k * k) + salta - 3.6 * se_va * se_va
	_cuerpo.scale = Vector3(1.0 + chafa * 0.6, 1.0 - chafa, 1.0 + chafa * 0.6)
	var gana := salio > 0 and _parados == 3
	var brilla := (0.5 + 0.5 * sin(t * 24.0)) * 0.55 if gana and t < _acaba else 0.0
	for i in 3:
		var x := (AzarPiezas.ANCHO_RODILLO + 0.045) * (i - 1)
		_rodillos.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, _vuelta(i, t)), AzarPiezas.EJE + Vector3(x, 0.0, 0.0)))
		var clac := 1.0 - smoothstep(0.0, 0.16, t - _para[i]) if t >= _para[i] else 0.0
		var igual: bool = dibujos.count(dibujos[i]) > 1
		# los iguales brillan; los que no, se apagan
		_rodillos.multimesh.set_instance_custom_data(i, Color(0.0, 0.0, maxf(clac * 0.7, brilla * 0.7 if igual else 0.0), 0.75 if _parados == 3 and not igual and salio > 0 else 0.0))
	var tira := smoothstep(CAE + 0.06, CAE + 0.22, t) * (1.0 - smoothstep(CAE + 0.36, CAE + 0.75, t))
	_palanca.multimesh.set_instance_transform(0, Transform3D(Basis(Vector3.RIGHT, 0.15 + 1.75 * tira), Vector3(1.40, 1.25, -0.10)))
	_mueble.multimesh.set_instance_custom_data(0, Color(0.0, 0.0, brilla * 0.35 if salio == 2 else 0.0, 0.0))
	_pinta_monedas(t)


func _pinta_monedas(t: float) -> void:
	var mm := _monedas.multimesh
	var n := 0
	var boca := global_position + Vector3.UP * 2.9
	var fuera := AzarPiezas.ojo(self)
	if t < CAE:   # antes de caer la maquina, su sombra
		var k := clampf(t / CAE, 0.0, 1.0)
		n = _copia(0, Transform3D(global_basis * Basis.from_scale(Vector3(3.3, 0.02, 2.4) * lerpf(0.35, 1.0, k)), global_position + Vector3(0.0, 0.016, 0.0)), true)
	for m in _caen:
		var falta: float = m["cae"] - t
		var sale: float = t - m["sale"]
		var azar: float = m["azar"]
		if sale < 0.0 or (_anulada >= 0.0 and falta > 0.0):
			continue
		var tuya: bool = m["donde"] == Vector3.INF      # la del coscorron
		var donde: Vector3 = quien.global_position if tuya else m["donde"]
		var suelo := maxf(donde.y, 0.0)
		var b: Basis
		var p: Vector3
		var talla := 1.0
		if falta > BAJA:   # sube disparada por arriba de la maquina
			var u := sale / 0.34
			if u > 1.0:
				continue
			p = boca + Vector3((azar - 0.5) * 3.4 * u, 7.5 * u, (fposmod(azar * 7.0, 1.0) - 0.5) * 1.2 * u)
			b = Basis(Vector3(1.0, azar, 0.3).normalized(), t * m["gira"] * 1.4)
			talla = 0.7 + 0.3 * u
		elif falta > 0.0:   # baja dando vueltas; en el suelo, su sombra
			var u := 1.0 - falta / BAJA
			var hasta := suelo + (quien.alto + 0.1 if tuya else 0.40)
			p = Vector3(donde.x, lerpf(suelo + DESDE, hasta, u * u), donde.z)
			b = Basis(Vector3(0.8, azar * 0.5, 0.6).normalized(), t * m["gira"])
			if not tuya:
				n = _copia(n, Transform3D(Basis.from_scale(Vector3(1.0, 0.02, 1.0) * lerpf(0.3, 1.05, u)), Vector3(donde.x, suelo + 0.016, donde.z)), true)
		else:
			var q := -falta
			var se_hunde := clampf((q - QUEDA) / HUNDE, 0.0, 1.0)
			if se_hunde >= 1.0:
				continue
			if tuya:   # rebota en la cabeza y rueda
				p = Vector3(donde.x, suelo, donde.z) + Vector3(q * 1.6, maxf(0.46, quien.alto + 0.1 + 3.4 * q - 11.0 * q * q), q * 0.7)
				b = Basis(Vector3.BACK, -q * 9.0) * Basis(Vector3.RIGHT, PI * 0.5)
				talla = 1.0 - se_hunde
			else:   # clavada de canto, con la cara hacia la pantalla
				p = Vector3(donde.x, suelo + 0.30 - 0.9 * se_hunde * se_hunde, donde.z)
				var d := fuera - p
				b = Basis(Vector3.UP, atan2(d.x, d.z) + (azar - 0.5) * 1.3) * Basis(Vector3.RIGHT, PI * 0.5 - 0.30 + 0.12 * exp(-q * 8.0) * sin(q * 40.0))
		n = _copia(n, Transform3D(b.scaled_local(Vector3.ONE * maxf(talla, 0.01)), p), false)
	mm.visible_instance_count = n


## Pone la moneda numero `n` y devuelve la siguiente. Una sombra es una moneda aplastada contra el suelo y de un solo color
func _copia(n: int, donde: Transform3D, sombra: bool) -> int:
	_monedas.multimesh.set_instance_transform(n, donde)
	_monedas.multimesh.set_instance_custom_data(n, Color(0.0, 0.0, 0.0, 2.0 if sombra else 0.0))
	return n + 1


static func muestra(padre: Node3D) -> void:
	for x: Array in [[AzarPiezas.mueble(), 0.012], [AzarPiezas.rodillo(), 0.004], [AzarPiezas.palanca(), 0.010], [AzarPiezas.moneda(), 0.010]]:
		padre.add_child(AzarPiezas.copias(x[0], 1, x[1]))
