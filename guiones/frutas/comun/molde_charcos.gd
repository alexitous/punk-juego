class_name MoldeCharcos
extends Node3D
## Charcos en el suelo: baba, barro, caldo. Todos los de una habilidad y un duenno van en un solo nodo y una sola llamada de dibujo, y los que se tocan se ven como
## uno. Cada uno tiene su radio y lo que dura; al final se seca. A los rivales que pisan, `_moja` en cada paso.
## var c := MiCharco.de(quien, "baba", MiCharco.new)   c.vierte(donde, 1.1, 12.0)   if c.pisa(quien.global_position): ...

const CABEN := 56
const ABRE := 0.22
const SECA := 0.9

var quien: Luchador
var color := Color(0.72, 0.86, 0.44)
var oscuro := Color(-1, 0, 0)
var claro := Color(-1, 0, 0)
var frena := 1.0                ## parte de lo que anda quien lo pisa; 1, nada
var aire := 0.35                ## quien tenga los pies mas altos no lo pisa

var _p: Array[Vector3] = []
var _r := PackedFloat32Array()
var _nace := PackedFloat32Array()
var _dura := PackedFloat32Array()
var _semilla := PackedFloat32Array()
var _t := 0.0
var _grupo: MultiMeshInstance3D


## Los de ese duenno, o unos nuevos
static func de(quien_: Luchador, grupo: String, hazlo: Callable) -> MoldeCharcos:
	for n in quien_.get_tree().get_nodes_in_group("charcos_" + grupo):
		var c := n as MoldeCharcos
		if c != null and c.quien == quien_ and not c.is_queued_for_deletion():
			return c
	var c: MoldeCharcos = hazlo.call()
	c.quien = quien_
	c.add_to_group("charcos_" + grupo)
	c.prepara()
	quien_.get_parent().add_child(c)
	return c


## Los que haya, sin hacer otros
static func busca(quien_: Luchador, grupo: String) -> MoldeCharcos:
	for n in quien_.get_tree().get_nodes_in_group("charcos_" + grupo):
		var c := n as MoldeCharcos
		if c != null and c.quien == quien_ and not c.is_queued_for_deletion():
			return c
	return null


func prepara() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_grupo = MultiMeshInstance3D.new()
	_grupo.multimesh = MultiMesh.new()
	_grupo.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_grupo.multimesh.use_colors = true
	_grupo.multimesh.use_custom_data = true
	_grupo.multimesh.mesh = ComunSuelo.plano()
	_grupo.multimesh.instance_count = CABEN * 2
	_grupo.multimesh.visible_instance_count = 0
	_grupo.multimesh.custom_aabb = ComunMalla.AQUI_Y_ALLI
	for i in CABEN * 2:
		_grupo.multimesh.set_instance_color(i, Color.WHITE)
	_grupo.material_override = ComunSuelo.pinta(ComunSuelo.CHARCO, color, color.darkened(0.16) if oscuro.r < 0.0 else oscuro, color.lightened(0.5) if claro.r < 0.0 else claro)
	_grupo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grupo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_grupo)


func vierte(donde: Vector3, radio: float, dura: float) -> void:
	if _p.size() >= CABEN:      # el mas viejo deja sitio
		_quita(0)
	_p.append(Vector3(donde.x, 0.0, donde.z))
	_r.append(radio)
	_nace.append(_t)
	_dura.append(dura)
	_semilla.append(randf() * 6.0)


func _quita(i: int) -> void:
	_p.remove_at(i)
	_r.remove_at(i)
	_nace.remove_at(i)
	_dura.remove_at(i)
	_semilla.remove_at(i)


func cuantos() -> int:
	return _p.size()


## Ese punto esta encima de alguno que no se haya secado. holgura: metros de mas
func pisa(p: Vector3, holgura := 0.0) -> bool:
	if p.y > aire:
		return false
	for i in _p.size():
		if _t < _nace[i] + _dura[i] and Vector2(p.x - _p[i].x, p.z - _p[i].z).length() < _r[i] * 0.9 + holgura:
			return true
	return false


## Un rival lo pisa, en cada paso
func _moja(e: Luchador, _dt: float) -> void:
	if frena < 1.0:
		e.frena(frena, 0.12)


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien):
		queue_free()
		return
	for i in range(_p.size() - 1, -1, -1):
		if _t > _nace[i] + _dura[i] + SECA:
			_quita(i)
	if _p.is_empty():
		if _t > 1.0:
			queue_free()
		return
	for e in Comun.rivales(quien):
		if not e.intocable and pisa(e.global_position):
			_moja(e, dt)


func _process(_dt: float) -> void:
	var n := _p.size()
	_grupo.multimesh.visible_instance_count = n * 2
	for i in n:
		var u := clampf((_t - _nace[i]) / ABRE, 0.0, 1.0)
		var abre := maxf(0.02, Comun.brinca(u, 0.16))
		var seca := smoothstep(0.0, 1.0, (_t - _nace[i] - _dura[i]) / SECA)
		for capa in 2:
			var k := i + n * capa      # toda la tinta antes que todo el liquido
			_grupo.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(_r[i] * 2.0 / 0.86, 1.0, _r[i] * 2.0 / 0.86)), _p[i] + Vector3.UP * (0.012 + 0.003 * capa)))
			_grupo.multimesh.set_instance_custom_data(k, Color(abre, seca, _semilla[i], float(capa)))
