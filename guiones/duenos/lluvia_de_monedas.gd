class_name LluviaDeMonedas
extends Node3D
## Lo que cae si el dado del crupier sale en seis: seis monedas de oro del tamano de una mesa. Cada una se anuncia en el suelo, donde este entonces quien juega, y tarda un
## segundo en llegar: con no quedarse quieto basta.

const CUANTAS := 6
const AVISA := 1.0             ## segundos de la marca a la moneda
const CADA := 0.30             ## y entre una y otra
const CAE := 0.17
const DESDE := 9.0             ## metros de alto
const QUEDA := 0.75
const RADIO := 1.25
const QUITA := 9.0
const TINTA := 0.012
const SE_ADELANTA := 0.45      ## segundos de carrera que le calcula
const ABRE := 1.2              ## metros que se desvian las que no van derechas a el
const MARCA := Color(0.46, 0.25, 0.10)

var de: Crupier
var dadas := 0                 ## las que han dado (pruebas)

var _t := 0.0
var _sitios: Array[Vector3] = []
var _caidas := 0
var _antes := Vector3.INF
var _corre := Vector3.ZERO
var _piezas: MultiMeshInstance3D      ## las primeras son las marcas; las otras, las monedas


static func cae(de_: Crupier) -> LluviaDeMonedas:
	var l := LluviaDeMonedas.new()
	l.de = de_
	de_.get_parent().add_child(l)
	return l


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_piezas = AzarPiezas.copias(AzarPiezas.moneda(), CUANTAS * 2, TINTA)
	add_child(_piezas)
	for k in CUANTAS * 2:
		_piezas.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _physics_process(dt: float) -> void:
	if not is_instance_valid(de) or not de.en_pie():
		queue_free()
		return
	_t += dt
	var a: Luchador = de.presa if de.presa != null else de.humano
	if a != null:
		if _antes.is_finite():
			_corre = _corre.lerp((a.global_position - _antes) / maxf(dt, 0.001), 0.2)
		_antes = a.global_position
	while _sitios.size() < CUANTAS and _t >= _sitios.size() * CADA:
		_marca(a)
	while _caidas < _sitios.size() and _t >= _caidas * CADA + AVISA:
		_da(_sitios[_caidas])
		_caidas += 1
	if _t >= CUANTAS * CADA + AVISA + QUEDA:
		queue_free()


## La primera y la cuarta, a donde va a estar; las demas, a su alrededor
func _marca(a: Luchador) -> void:
	var k := _sitios.size()
	var p := Vector3(a.global_position.x, 0.0, a.global_position.z) if a != null else Vector3(de.global_position.x, 0.0, de.global_position.z) + Vector3.BACK * 3.0
	p += Vector3(_corre.x, 0.0, _corre.z).limit_length(9.0) * SE_ADELANTA
	if k % 3 != 0:
		p += Vector3.BACK.rotated(Vector3.UP, randf() * TAU) * randf_range(0.5, 1.0) * ABRE
	_sitios.append(p)
	Sonido.toca("azar_naipe", p)


func _da(p: Vector3) -> void:
	Sonido.toca("azar_da", p)
	Efectos.chispas(get_parent(), p + Vector3.UP * 0.2, Vector3.UP, AzarPiezas.ORO, 10)
	Efectos.aro(get_parent(), p + Vector3.UP * 0.03, RADIO * 1.5, AzarPiezas.ORO, 0.35)
	for e: Luchador in PliegoPapel.rivales(de):
		var d := e.global_position - p
		var alto_ := d.y
		d.y = 0.0
		if d.length() < RADIO + e.radio * 0.4 and alto_ < 2.0:
			dadas += 1
			Autoria.pon(de, Autoria.FRUTA, "monedas")
			e.recibe(QUITA, d if d.length() > 0.05 else Vector3.BACK, 3.0)
			Autoria.quita()


func _process(_dt: float) -> void:
	var mm := _piezas.multimesh
	for k in _sitios.size():
		var t := _t - k * CADA
		var p := _sitios[k]
		var talla := RADIO / AzarPiezas.MONEDA
		var crece := smoothstep(0.0, 0.25, t)
		var ya := t >= AVISA
		var sale := clampf((t - AVISA - QUEDA * 0.6) / (QUEDA * 0.4), 0.0, 1.0)
		var plana := talla * crece * (0.0 if ya else 1.0)
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(plana, 0.12 * crece * (0.0 if ya else 1.0), plana)), p + Vector3.UP * 0.02))
		mm.set_instance_color(k, MARCA.lerp(AzarPiezas.ROJO, smoothstep(0.55, 1.0, t / AVISA)))
		var u := clampf((t - AVISA + CAE) / CAE, 0.0, 1.0)
		var grande := talla * (1.0 - sale) if u > 0.0 else 0.0
		mm.set_instance_transform(CUANTAS + k, Transform3D(Basis(Vector3.RIGHT, (1.0 - u) * 0.5).scaled(Vector3.ONE * grande), p + Vector3.UP * (0.16 + DESDE * (1.0 - u))))
