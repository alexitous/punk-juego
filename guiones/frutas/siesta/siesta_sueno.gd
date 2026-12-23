class_name SiestaSueno
extends Node3D
## El sueno que lleva encima un personaje: gorro de dormir, zetas y paso lento. Si se lo ha pegado un bostezo, al rato bosteza el y se lo pega a otro.
## Cuelga de quien lo sufre y se quita solo; si a este lo borran o vuelve a nacer, se va con el.

const FRENO := 0.45
const DURA := 2.5              ## segundos que anda despacio
const BOSTEZA := 0.8           ## desde que le toca hasta que sale su aro
const ABRE := 0.45             ## de ellos, los ultimos con la boca abierta y los brazos al cielo
const TALLA := 0.66            ## la del aro que contagia
const BUSCA := 8.0             ## metros a los que encuentra a otro
const RAPIDEZ := 6.4
const CALA := 0.16             ## segundos en ponerse el gorro

var quien: Luchador

var _de: Luchador
var _cadena := {}
var _quedan := 0
var _lento := 0.0
var _duerme := 0.0
var _bosteza := -1.0           ## segundos que faltan para que salga el aro
var _aro: SiestaAro
var _posa := 0.0               ## segundos que le quedan en la postura que le hemos puesto
var _t := 0.0
var _fin := -1.0
var _gorro: MeshInstance3D
var _zetas: SiestaZetas
var _modelo: Node3D
var _esq: Skeleton3D
var _cabeza := -1


## El que ya lleve, o uno nuevo
static func de_quien(e: Luchador) -> SiestaSueno:
	for n in e.get_children():
		if n is SiestaSueno and not n.is_queued_for_deletion() and n._fin < 0.0:
			return n
	var s := SiestaSueno.new()
	s.quien = e
	s.top_level = true
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s._modelo = e.get("_modelo")
	if s._modelo:
		var l := s._modelo.find_children("*", "Skeleton3D", true, false)
		if not l.is_empty():
			s._esq = l[0]
			s._cabeza = s._esq.find_bone("Head")
	s._gorro = SiestaMalla.nodo(SiestaPiezas.gorro())
	s._gorro.top_level = true
	s.add_child(s._gorro)
	e.add_child(s)
	s._zetas = SiestaZetas.crea(e.get_parent(), s._coronilla().origin)
	s._coloca()
	return s


## Lo ha tocado un bostezo de `de`. quedan: veces que todavia se puede contagiar
func contagia(de: Luchador, quedan: int, cadena: Dictionary) -> void:
	_lento = DURA
	if quedan > 0:
		_de = de
		_quedan = quedan
		_cadena = cadena
		_bosteza = BOSTEZA


## Se queda dormido esos segundos
func duerme(dura: float) -> void:
	_duerme = maxf(_duerme, dura)
	quien.aturde(dura)
	_pon_postura("agacha", dura)


func dormido() -> bool:
	return _duerme > 0.0


func lento() -> bool:
	return _lento > 0.0


## Solo los que tienen cuerpo de jugador saben posar, y solo mientras no pueden hacer otra cosa: asi no se pisa lo de una habilidad suya
func _pon_postura(toma: String, dura: float) -> void:
	var j := quien as Jugador
	if j == null or j.preso or j._aturdido <= 0.0:
		return
	j.deja_gesto("dano")
	j.en_aire(true, toma)
	_posa = minf(dura, j._aturdido)


func _quita_postura() -> void:
	if _posa > 0.0:
		_posa = 0.0
		if is_instance_valid(quien) and quien is Jugador:
			(quien as Jugador).en_aire(false)


func _physics_process(dt: float) -> void:
	_t += dt
	if _fin >= 0.0:
		_fin += dt
		if _fin > CALA:
			queue_free()
		return
	if not quien.en_pie():
		_acaba()
		return
	_lento = maxf(0.0, _lento - dt)
	_duerme = maxf(0.0, _duerme - dt)
	if _lento > 0.0:
		quien.frena(FRENO, 0.1)
	if _posa > 0.0:
		_posa -= dt
		if _posa <= 0.0 or quien.preso:
			_posa = 1.0
			_quita_postura()
	if _bosteza >= 0.0:
		_bosteza -= dt
		if _aro == null and _bosteza <= ABRE:
			quien.aturde(ABRE)
			_pon_postura("invoca", ABRE)
			_aro = SiestaAro.abre(quien.get_parent(), _de if is_instance_valid(_de) else quien, quien, TALLA, ABRE)
		if _bosteza < 0.0:
			_contagia_a_otro()
	if _lento <= 0.0 and _duerme <= 0.0 and _bosteza < 0.0:
		_acaba()


func _contagia_a_otro() -> void:
	if not is_instance_valid(_aro) or not is_instance_valid(_de):
		_aro = null
		return
	var mejor: Luchador = null
	var cerca := BUSCA
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == _de.bando or _cadena.has(e) or not e.en_pie() or e.oculto or e.intocable:
			continue
		var d := e.global_position.distance_to(quien.global_position)
		if d < cerca:
			cerca = d
			mejor = e
	_aro.cadena = _cadena
	_aro.quedan = _quedan - 1
	_aro.contagio = true
	if mejor != null:
		_aro.suelta(mejor.global_position - quien.global_position, mejor, BUSCA + 2.0, RAPIDEZ)
	else:
		_aro.suelta(quien.global_basis.z, null, 4.0, RAPIDEZ)
	_aro = null


func _acaba() -> void:
	if _fin >= 0.0:
		return
	_fin = 0.0
	_quita_postura()
	if is_instance_valid(_aro) and not _aro.suelto:
		_aro.deshaz()
	_aro = null
	if is_instance_valid(_zetas):
		_zetas.sale = false


func _exit_tree() -> void:
	_acaba()


## Encima de la cabeza, con su inclinacion
func _coronilla() -> Transform3D:
	if _esq and _cabeza >= 0 and _esq.is_inside_tree():
		var g := _esq.global_transform * _esq.get_bone_global_pose(_cabeza)
		var b := g.basis.orthonormalized()
		return Transform3D(b, g.origin + b.y * 0.17)
	return Transform3D(quien.global_basis, quien.global_position + Vector3.UP * quien.alto * 0.97)


func _coloca() -> void:
	var c := _coronilla()
	var k := 1.20 * (smoothstep(0.0, 1.0, _t / CALA) + 0.35 * sin(clampf(_t / (CALA * 1.7), 0.0, 1.0) * PI))
	if _fin >= 0.0:
		k = 1.20 * (1.0 - _fin / CALA)
	# la punta cae hacia un lado de la espalda y se balancea
	var cae := Basis(c.basis.y, -2.2 + 0.25 * sin(_t * 3.1)) * c.basis * Basis(Vector3.BACK, 0.10 * sin(_t * 4.3))
	_gorro.global_transform = Transform3D(cae * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), c.origin)
	var ve := _modelo == null or _modelo.visible
	_gorro.visible = ve
	if is_instance_valid(_zetas):
		_zetas.donde = c.origin + Vector3.UP * 0.22
		_zetas.visible = ve


func _process(_dt: float) -> void:
	if is_instance_valid(quien):
		_coloca()
