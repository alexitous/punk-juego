class_name PliegoGrulla
extends Node3D
## La grulla de papel: se pliega bajo los pies, lleva encima a quien la llama y, cuando el baja, sigue sola hasta chocar.

const PLIEGA := 0.34           ## segundos en plegarse
const SOLA := 14.0             ## m/s cuando va sin nadie
const VUELA := 13.0            ## metros que recorre como mucho sin nadie
const GIRA := 2.2              ## radianes por segundo que tuerce hacia el rival
const BUSCA := 16.0
const DANO := 10.0
const EMPUJE := 6.5
const GRUESO := 0.75           ## radio con el que toca: el cuerpo y media ala
const TALLA := 1.12            ## la malla mide 3,1 m de punta a punta
const BAJO_LOS_PIES := 0.30    ## metros del centro de la grulla al lomo

var quien: Jugador
var ficha: Choque.Ataque
var montada := true
var choco := false             ## ya ha chocado, o la han deshecho
var dir := Vector3.BACK
var ladea := 0.0
var cabecea := 0.0
var _mira_a := 0.0             ## hacia donde vuelve la cabeza
var _t := 0.0
var _hecho := 0.0
var _q: ShaderMaterial
var _cuerpo: MeshInstance3D
var _antes := Vector3.ZERO
var _sombra: MeshInstance3D    ## para cuando va sola: lejos no llega la del sol


static func pliega(j: Jugador, dir_: Vector3) -> PliegoGrulla:
	var g := PliegoGrulla.new()
	g.quien = j
	g.dir = dir_
	g._monta()
	g.position = j.global_position + Vector3.UP * 0.06
	g.rotation.y = atan2(dir_.x, dir_.z)
	g._antes = g.position
	g.ficha = Choque.nuevo(j, "grulla", g._anula)
	j.get_parent().add_child(g)
	return g


func _monta() -> void:
	_q = PliegoPapel.pintura({"pliega": 0.0, "usa_reves": 1.0, "partes": 6, "ejes": PliegoFiguras.EJES_GRULLA, "giros": _giros(0.0, 0.0, 0.0, 0.0), "grosor": 0.0068})
	_cuerpo = PliegoPapel.pieza(PliegoFiguras.grulla(), _q)
	_cuerpo.scale = Vector3.ONE * TALLA
	_cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON   # su sombra dice a que altura va
	_cuerpo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # se ladea en cada fotograma
	add_child(_cuerpo)
	_sombra = PliegoPapel.sombra(Vector2(1.25, 0.95))
	_sombra.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sombra.top_level = true
	_sombra.visible = false
	add_child(_sombra)


static func muestra(padre: Node3D) -> void:
	var g := PliegoGrulla.new()
	g._monta()
	g._q.set_shader_parameter("pliega", 1.0)
	g._sombra.top_level = false
	g._sombra.visible = true
	padre.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)


## Alas arriba o abajo (en radianes) con las puntas un poco retrasadas; el cuello, arriba o abajo y a los lados
static func _giros(alas: float, puntas: float, cuello: float, mira: float) -> Array:
	var g := [Vector4(0, 0, 0, 1)]
	for q: Quaternion in [Quaternion(Vector3.BACK, alas), Quaternion(Vector3.BACK, -alas), Quaternion(Vector3.BACK, puntas), Quaternion(Vector3.BACK, -puntas), Quaternion(Vector3.UP, mira) * Quaternion(Vector3.RIGHT, cuello)]:
		g.append(Vector4(q.x, q.y, q.z, q.w))
	return g


## El se baja: la grulla sigue sola
func suelta() -> void:
	montada = false
	_hecho = 0.0
	_cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # desde aqui lleva la suya


func _physics_process(dt: float) -> void:
	if choco:
		return
	_t += dt
	_antes = global_position
	if montada:
		if not is_instance_valid(quien):
			queue_free()
			return
		# la lleva la tecnica: va debajo de sus pies
		var sube := smoothstep(0.0, 1.0, _t / PLIEGA)
		global_position = quien.global_position + Vector3.DOWN * BAJO_LOS_PIES * sube + Vector3.UP * 0.06 * (1.0 - sube)
	else:
		_vuela(dt)
		if choco:
			return
	rotation.y = atan2(dir.x, dir.z)
	if _t > PLIEGA * 0.8:
		ficha.tramo(_antes + Vector3.UP * 0.1, global_position + Vector3.UP * 0.1, GRUESO)
		ficha.bajo = minf(ficha.bajo, global_position.y - 0.7)
		_mira_con_quien(_antes, global_position)


func _vuela(dt: float) -> void:
	if not is_instance_valid(quien):
		_estrella(dir * 0.6)
		return
	var e := _rival()
	var alto := 1.0
	if e != null:
		var quiere := atan2(e.global_position.x - global_position.x, e.global_position.z - global_position.z)
		var falta := wrapf(quiere - atan2(dir.x, dir.z), -PI, PI)
		var gira := clampf(falta, -GIRA * dt, GIRA * dt)
		dir = dir.rotated(Vector3.UP, gira)
		ladea = lerpf(ladea, clampf(-falta * 1.4, -0.6, 0.6), 1.0 - exp(-7.0 * dt))
		alto = e.pecho().y - 0.15
	var a := global_position
	var b := a + dir * SOLA * dt
	b.y = move_toward(a.y, alto, 2.6 * dt)
	cabecea = lerpf(cabecea, 0.16 if a.y > alto + 0.1 else 0.0, 1.0 - exp(-8.0 * dt))
	if Barrera.detiene(get_tree(), a, b, 0.35, quien, 1.6, ficha) != null:
		_estrella(-dir)
		return
	var pared := PliegoPapel.hasta_la_pared(quien, a, b + dir * 0.7, 0.0)
	if pared.distance_to(b + dir * 0.7) > 0.05:
		_estrella(-dir)
		return
	global_position = b
	_hecho += SOLA * dt
	if _hecho > VUELA:
		_estrella(dir * 0.6)


func _rival() -> Luchador:
	var mejor: Luchador = null
	var nota := 0.25
	for e in PliegoPapel.rivales(quien):
		if e.oculto or e.intocable:
			continue
		var d := PliegoPapel.llano(e.global_position - global_position)
		var v := d.normalized().dot(dir) - d.length() * 0.02
		if d.length() < BUSCA and v > nota:
			nota = v
			mejor = e
	return mejor


## Choca con el primero que toca, lleve o no a alguien encima
func _mira_con_quien(a: Vector3, b: Vector3) -> void:
	for e in PliegoPapel.rivales(quien):
		if e.intocable:
			continue
		var pie := e.global_position
		var par := Geometry3D.get_closest_points_between_segments(a, b + dir * 0.3, pie + Vector3.UP * 0.2, pie + Vector3.UP * e.alto)
		if par[0].distance_to(par[1]) > e.radio + GRUESO or PliegoPapel.tapado(quien, b, e.pecho()):
			continue
		if not ficha.ahora():
			return
		ficha.vivo = false
		e.recibe(DANO, dir, EMPUJE)
		e.eleva(2.2)
		Efectos.chispas(get_parent(), par[1], -dir + Vector3.UP * 0.6, PliegoPapel.AZUL, 12)
		Efectos.chispas(get_parent(), par[1], Vector3.UP, PliegoPapel.BERMELLON, 6)
		if is_instance_valid(quien):
			quien.camara.sacude(0.05, 0.3)
		_estrella(-dir * 0.8)
		return


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_estrella(-dir)


## Se hace una bola: salta hacia ese lado y suelta pedazos
func _estrella(va: Vector3) -> void:
	if choco:
		return
	choco = true
	ficha.vivo = false
	_t = 0.0
	_antes = global_position
	dir = va
	PliegoRestos.revienta(get_parent(), global_position, 5, 2.6, 0.13, [PliegoPapel.AZUL, PliegoPapel.CREMA, PliegoPapel.AZUL], va * 1.5)


func _process(dt: float) -> void:
	if choco:
		_t += dt
		var u := clampf(_t / 0.20, 0.0, 1.0)
		_q.set_shader_parameter("arruga", u)
		_q.set_shader_parameter("bola", 0.36)
		var cae := maxf(0.0, _t - 0.05)
		var y := _antes.y + 1.8 * cae - 7.0 * cae * cae
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		global_position = Vector3(_antes.x, maxf(0.30, y), _antes.z) + PliegoPapel.llano(dir) * 1.6 * (1.0 - exp(-3.0 * _t))
		_cuerpo.rotation.x += dt * 7.0 * exp(-3.0 * _t)
		_sombra.visible = false
		scale = Vector3.ONE * maxf(0.001, 1.0 - smoothstep(0.95, 1.25, _t))
		if _t > 1.25:
			queue_free()
		return
	_q.set_shader_parameter("pliega", PliegoPapel.a_golpes(_t / PLIEGA, 3))
	var bate := sin(_t * (9.0 if montada else 15.0))
	# con el encima mira hacia el lado de la camara: si no, su cuerpo le tapa el cuello y el pico
	_mira_a = lerpf(_mira_a, -0.62 - ladea * 0.5 + 0.12 * sin(_t * 3.1) if montada else 0.0, 1.0 - exp(-7.0 * dt))
	_q.set_shader_parameter("giros", _giros(0.10 + 0.34 * bate, 0.10 - 0.42 * cos(_t * (9.0 if montada else 15.0)), 0.06 * bate - cabecea, _mira_a))
	_sombra.visible = not montada
	_sombra.global_transform = Transform3D(Basis(Vector3.UP, rotation.y).scaled_local(Vector3(1.25, 1.0, 0.95)), Vector3(global_position.x, 0.024, global_position.z))
	_cuerpo.rotation = Vector3(cabecea, 0.0, ladea)
