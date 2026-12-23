class_name VerbenaCaramelos
extends Node3D
## Seis caramelos envueltos que saltan de la pinata, botan y se quedan girando en el suelo. Curan a quien pase por encima, sea de quien sea la pinata.
## Solo los coge quien tenga alguna herida.

const CUANTOS := 6
const CURA := 6.0
const VIVE := 11.0
const COGE := 0.75               ## metros a los que se coge...
const LLAMA := 1.5               ## ...y a los que se van hacia quien los necesita
const TALLA := 0.80

var quedan := CUANTOS

var _t := 0.0
var _p: Array[Vector3] = []
var _v: Array[Vector3] = []
var _talla: Array[float] = []
var _m: MultiMeshInstance3D


static func lanza(padre: Node, donde: Vector3) -> VerbenaCaramelos:
	var n := VerbenaCaramelos.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n._m = VerbenaPiezas.varias("caramelo", CUANTOS)
	n.add_child(n._m)
	var giro := randf() * TAU
	for i in CUANTOS:
		var a := giro + TAU * i / CUANTOS
		var f := 1.7 if i % 2 == 0 else 2.7
		n._p.append(donde)
		n._v.append(Vector3(cos(a) * f, 5.2, sin(a) * f))
		n._talla.append(1.0)
	n._pinta()
	padre.add_child(n)
	return n


func donde(i: int) -> Vector3:
	return _p[i]


func hay(i: int) -> bool:
	return _talla[i] >= 1.0


func _physics_process(dt: float) -> void:
	_t += dt
	if _t >= VIVE or quedan <= 0 and _talla.max() <= 0.0:
		queue_free()
		return
	var gente: Array[Luchador] = []
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.en_pie() and e.vida < e.vida_maxima and not e.intocable and not e is VerbenaPinata:
			gente.append(e)
	for i in CUANTOS:
		if _talla[i] < 1.0:
			_talla[i] = maxf(0.0, _talla[i] - dt * 7.0)
			continue
		_v[i].y -= 15.0 * dt
		_p[i] += _v[i] * dt
		if _p[i].y < 0.20 and _v[i].y < 0.0:
			_p[i].y = 0.20
			_v[i] = Vector3(_v[i].x * 0.45, -_v[i].y * 0.42 if _v[i].y < -1.2 else 0.0, _v[i].z * 0.45)
		if _t < 0.55:
			continue
		for e in gente:
			var d := e.global_position - _p[i]
			var lejos := Vector2(d.x, d.z).length()
			if d.y > 0.6 or lejos > LLAMA:
				continue
			if lejos < COGE:
				_coge(i, e)
				break
			_p[i] += Vector3(d.x, 0.0, d.z).normalized() * minf(5.0 * dt, lejos)
			break


func _coge(i: int, e: Luchador) -> void:
	_talla[i] = 0.99
	quedan -= 1
	e.cura(CURA)
	Efectos.chispas(get_parent(), _p[i] + Vector3.UP * 0.3, Vector3.UP, VerbenaPiezas.TRES[i % 3], 8)


func _process(_dt: float) -> void:
	_pinta()


func _pinta() -> void:
	# al final parpadean antes de irse
	var fin := VIVE - _t
	var pulso := 1.0 if fin > 2.0 else (0.75 + 0.25 * signf(sin(_t * 18.0))) * smoothstep(0.0, 0.3, fin)
	for i in CUANTOS:
		var quieto := _v[i].length() < 0.4
		var y := (0.16 + 0.09 * sin(_t * 4.0 + i)) if quieto else 0.0
		var t := TALLA * _talla[i] * pulso
		var b := Basis(Vector3.UP, _t * 2.2 + i * 1.3) * Basis(Vector3.BACK, 0.45 if quieto else _t * 9.0 + i)
		_m.multimesh.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3.ONE * maxf(t, 0.001)), _p[i] + Vector3.UP * y))
