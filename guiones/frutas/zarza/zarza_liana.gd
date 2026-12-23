class_name ZarzaLiana
extends Node3D
## La liana del Latigo. Nace en la mano derecha y sigue el golpe con retraso: cada punto pasa por donde paso la mano un poco antes,
## y la punta la ultima. Se coloca cuando el esqueleto ya tiene la pose del fotograma, asi que nunca se separa de la mano.

const NACE := 0.13               ## segundos en salir
const RECOGE := 0.24             ## y en volver a la mano
const ESPERA := 0.40             ## sin golpes, se recoge sola
const ANTEBRAZO := "lowerarm_r"
const PUNTOS := ZarzaPlanta.PUNTOS
const ESTELA := 72.0             ## grados a cada lado que cubre la estela

static var _malla: ArrayMesh
static var _pulsera: ArrayMesh
static var _arco: ArrayMesh

var quien: Jugador
var golpe := {}                  ## el de ZarzaLatigo.GOLPES que esta dando
var tope := INF                  ## metros a los que la para una barrera

var _planta: ZarzaPlanta
var _brazo: MeshInstance3D
var _estela: MeshInstance3D
var _esq: Skeleton3D
var _mano := -1
var _t := 0.0
var _edad := 0.0
var _ocio := 0.0
var _fin := -1.0
var _forma := PackedVector3Array()    ## la curva, respecto a la mano
var _antes := PackedVector3Array()    ## la que tenia al empezar el golpe


static func malla() -> ArrayMesh:
	if _malla == null:
		var m := ZarzaMalla.new(5).recto(46, 0.066, 0.026, 25, 0.21, 6)
		for i in 4:
			var g := 1.3 + i * 2.1
			var d := Vector3(cos(g), 0.0, sin(g))
			m.hoja(d * 0.03, d + Vector3.UP * 0.9, 0.30, 0.17, 0.16 + 0.22 * i, ZarzaMalla.HOJA, Vector3.ZERO, d)
		m.espina(Vector3.ZERO, Vector3.UP, 0.34, Vector3.ZERO, 1.0, ZarzaMalla.ESPINA, 0.17)
		_malla = m.malla()
	return _malla


## Tallo enroscado en el antebrazo, del codo a la muneca
static func pulsera() -> ArrayMesh:
	if _pulsera == null:
		var p := []
		for i in 13:
			var a := i * 1.25
			p.append(Vector3(cos(a) * 0.066, 0.02 + 0.022 * i, sin(a) * 0.066))
		_pulsera = ZarzaMalla.new(8).tallo(ZarzaMalla.curva(p, 34), 0.012, 0.024, 9, 0.075, Vector2.ZERO, 5).malla()
	return _pulsera


## Arco plano de la estela, centrado en +Z y con el borde de fuera a un metro
static func estela() -> MeshInstance3D:
	if _arco == null:
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var ind := PackedInt32Array()
		for i in 29:
			var u := i / 28.0
			var a := deg_to_rad(lerpf(-ESTELA, ESTELA, u))
			for k in 2:
				v.append(Vector3(sin(a), 0.0, cos(a)) * (0.62 if k == 0 else 1.0))
				uv.append(Vector2(u, k))
			if i < 28:
				ind.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 2, i * 2 + 1, i * 2 + 3])
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = v
		d[Mesh.ARRAY_TEX_UV] = uv
		d[Mesh.ARRAY_INDEX] = ind
		_arco = ArrayMesh.new()
		_arco.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	var m := MeshInstance3D.new()
	m.mesh = _arco
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/zarza_estela.gdshader")
	m.material_override = q
	return m


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_planta = ZarzaPlanta.crea(malla(), 0.0, true, 0.0034, true)
	_planta.estira()
	add_child(_planta)
	_estela = estela()
	_estela.visible = false
	add_child(_estela)
	if quien == null:
		return
	_esq = quien.transforma.get_skeleton()
	_mano = _esq.find_bone("hand_r")
	_forma.resize(PUNTOS)
	_antes.resize(PUNTOS)
	_esq.skeleton_updated.connect(_coloca)
	_brazo = MeshInstance3D.new()
	_brazo.mesh = pulsera()
	_brazo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quien.transforma.pon(ANTEBRAZO, _brazo, false)
	ZarzaPlanta.viste(_brazo, 0.0022)   # despues de pon(), que la pinta de metal


func golpea(g: Dictionary) -> void:
	golpe = g
	_antes = _forma.duplicate()
	_t = 0.0
	_ocio = 0.0
	_fin = -1.0
	tope = INF


func recoge() -> void:
	if _fin < 0.0:
		_fin = 0.0


func viva() -> bool:
	return _fin < 0.0


## Metros que hay de la mano al principio de la liana (para las pruebas)
func suelta() -> float:
	return _forma[0].length()


func mano() -> Vector3:
	return _esq.get_global_transform_interpolated() * _esq.get_bone_global_pose(_mano).origin


func _process(dt: float) -> void:
	_t += dt
	_edad += dt
	_ocio += dt
	if _fin < 0.0 and not golpe.is_empty() and _ocio > float(golpe["acaba"]) + ESPERA:
		recoge()
	if _fin >= 0.0:
		_fin += dt
		if _fin >= RECOGE:
			queue_free()


func _exit_tree() -> void:
	if _esq and _esq.skeleton_updated.is_connected(_coloca):
		_esq.skeleton_updated.disconnect(_coloca)
	if is_instance_valid(quien) and is_instance_valid(_brazo):
		quien.transforma.quita(ANTEBRAZO, _brazo)


## Angulo del golpe, en radianes, en el segundo t: 0 al frente. En los barridos crece hacia su izquierda; en el que cae, hacia arriba
static func angulo(g: Dictionary, t: float) -> float:
	return deg_to_rad(lerpf(g["de"], g["a"], smoothstep(0.0, 1.0, (t - float(g["sale"])) / float(g["dura"]))))


func _coloca() -> void:
	if golpe.is_empty():
		return
	var tr := quien.get_global_transform_interpolated()
	var h := mano()
	var frente := tr.basis.z.normalized()
	var izquierda := tr.basis.x.normalized()
	var cae: bool = golpe["cae"]
	var lado := Vector3.UP if cae else (izquierda + Vector3.UP * float(golpe["sube"])).normalized()
	var retraso: float = golpe["retraso"]
	var sale: float = golpe["sale"]
	var dura: float = golpe["dura"]
	var largo: float = float(golpe["alcance"]) - (h - tr.origin).dot(frente) - 0.25
	var mezcla := smoothstep(0.0, sale * 0.85, _t)
	var p := PackedVector3Array()
	for i in PUNTOS:
		var u := float(i) / (PUNTOS - 1)
		var t := _t - retraso * u
		var a := angulo(golpe, t)
		var suelta_ := lerpf(float(golpe["recogido"]), 1.0, smoothstep(sale - 0.03, sale + dura * 0.75, t + retraso * 0.35))
		var r := largo * u * suelta_
		var q := (frente * cos(a) + lado * sin(a)) * r
		# la onda que corre de la mano a la punta
		var onda := (t - sale) / dura - 0.25
		if cae:
			var baja := maxf(0.0, cos(a)) * smoothstep(0.0, 0.42, u)
			q.y += (tr.origin.y + 0.05 - h.y) * baja + 0.45 * exp(-pow((u - 0.55 - onda * 0.9) / 0.17, 2.0)) * smoothstep(0.4, 1.0, onda) * u
			q += izquierda * 0.10 * sin(u * 9.0) * u * (1.0 - u * 0.6)
			q.y = maxf(q.y, tr.origin.y + 0.05 - h.y)
		else:
			q.y += (tr.origin.y + 1.02 - h.y) * smoothstep(0.0, 0.55, u) * smoothstep(sale - 0.05, sale + 0.08, _t)
			q.y += 0.16 * sin(u * 8.0 - _t * 26.0) * u * (1.0 - 0.5 * u)
			q.y = maxf(q.y, tr.origin.y + 0.06 - h.y)
		if r > tope:
			q *= tope / r
		p.append(_antes[i].lerp(q, mezcla))
	_forma = p
	var e := _planta
	global_position = tr.origin
	var c := PackedVector3Array()
	for q in p:
		c.append(h - tr.origin + q)
	e.dobla(c, Vector3.UP if not cae else izquierda)
	e.crece = smoothstep(0.0, 1.0, _edad / NACE) * (1.0 - smoothstep(0.0, 1.0, _fin / RECOGE))
	# la estela va detras de la punta y sigue un poco cuando la liana ya ha parado
	var sentido := signf(float(golpe["a"]) - float(golpe["de"]))
	var pasa := (rad_to_deg(angulo(golpe, _t - retraso)) * sentido + ESTELA) / (ESTELA * 2.0) + maxf(0.0, _t - sale - dura - retraso) * 6.0
	_estela.visible = not cae and is_inf(tope) and pasa > 0.02 and pasa < 1.6
	if _estela.visible:
		_estela.material_override.set_shader_parameter("pasa", pasa)
		_estela.position = Vector3.UP * 1.02
		var r := float(golpe["alcance"]) + 0.12
		_estela.basis = Basis(Vector3.UP, atan2(frente.x, frente.z)) * Basis(Vector3.BACK, atan(float(golpe["sube"]) * 0.8)) * Basis.from_scale(Vector3(r * sentido, r, r))


static func muestra(padre: Node3D) -> void:
	var l := ZarzaLiana.new()
	padre.add_child(l)
	l.set_process(false)
	l._planta.crece = 1.0
	padre.add_child(ZarzaPlanta.crea(pulsera(), 1.0))
	padre.add_child(estela())
