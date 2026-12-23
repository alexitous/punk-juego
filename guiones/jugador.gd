class_name Jugador
extends CharacterBody3D
## Personaje: se mueve segun el joystick, relativo a la camara, y mezcla reposo, paseo, trote y carrera sin patinar.

const CAMINA := 1.45
const TROTA := 4.6
const CORRE := 6.6
const ACELERA := 11.0
const FRENA := 17.0
const GIRO := 11.0
const GRAVEDAD := 18.0

## Metros que avanza cada ciclo de dos pasos, medidos en las animaciones (personaje/punk.json).
var ciclo := {"walk": 1.02, "jog": 4.4, "sprint": 4.5}

var entrada: EntradaTactil
var camara: CamaraTercera
var rapidez := 0.0
var rumbo := 0.0

var _modelo: Node3D
var _arbol: AnimationTree
var _muelles: SpringBoneSimulator3D
var _inclina := 0.0
var _tiempo := 0.0


func _ready() -> void:
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.32
	capsula.height = 1.8
	forma.shape = capsula
	forma.position.y = 0.9
	add_child(forma)
	floor_snap_length = 0.3
	_modelo = load("res://personaje/punk.glb").instantiate()
	add_child(_modelo)
	_lee_ciclos()
	Aspecto.aplica(_modelo)
	_prepara_animacion()
	_prepara_muelles()


func _lee_ciclos() -> void:
	var t := FileAccess.get_file_as_string("res://personaje/punk.json")
	var d: Variant = JSON.parse_string(t) if t != "" else null
	if d is Dictionary:
		for k: String in ciclo:
			if d.has(k) and float(d[k].get("avance_ciclo", 0.0)) > 0.3:
				ciclo[k] = float(d[k]["avance_ciclo"])


func _prepara_animacion() -> void:
	var repro: AnimationPlayer = _modelo.find_children("*", "AnimationPlayer", true, false)[0]
	for n in repro.get_animation_list():
		repro.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	# paseo, trote y carrera duran un segundo exacto y empiezan con el mismo pie: se mezclan en fase
	var marcha := AnimationNodeBlendSpace1D.new()
	marcha.min_space = 0.0
	marcha.max_space = CORRE
	marcha.sync_mode = AnimationNodeBlendSpace1D.SYNC_MODE_INDEPENDENT
	for par in [["walk", CAMINA], ["jog", TROTA], ["sprint", CORRE]]:
		var a := AnimationNodeAnimation.new()
		a.animation = par[0]
		marcha.add_blend_point(a, par[1], -1, par[0])
	var reposo := AnimationNodeAnimation.new()
	reposo.animation = "idle"
	var arbol := AnimationNodeBlendTree.new()
	arbol.add_node("reposo", reposo)
	arbol.add_node("marcha", marcha)
	arbol.add_node("ritmo", AnimationNodeTimeScale.new())
	arbol.add_node("mezcla", AnimationNodeBlend2.new())
	arbol.connect_node("ritmo", 0, "marcha")
	arbol.connect_node("mezcla", 0, "reposo")
	arbol.connect_node("mezcla", 1, "ritmo")
	arbol.connect_node("output", 0, "mezcla")
	_arbol = AnimationTree.new()
	_arbol.tree_root = arbol
	repro.get_parent().add_child(_arbol)
	_arbol.anim_player = _arbol.get_path_to(repro)
	_arbol.active = true


func _prepara_muelles() -> void:
	# las colas del panuelo cuelgan de cadenas de huesos con muelle
	var esq: Skeleton3D = _modelo.find_children("*", "Skeleton3D", true, false)[0]
	if esq.find_bone("cola_a_1") < 0:
		return
	_muelles = SpringBoneSimulator3D.new()
	esq.add_child(_muelles)
	_muelles.setting_count = 2
	for i in 2:
		var t: String = ["a", "b"][i]
		_muelles.set_root_bone_name(i, "cola_%s_1" % t)
		_muelles.set_end_bone_name(i, "cola_%s_4" % t)
		_muelles.set_extend_end_bone(i, true)
		_muelles.set_end_bone_length(i, 0.05)
		_muelles.set_stiffness(i, 1.1)
		_muelles.set_drag(i, 0.32)
		_muelles.set_gravity(i, 0.55)
		_muelles.set_radius(i, 0.02)


func _physics_process(dt: float) -> void:
	var v := entrada.vector if entrada else Vector2.ZERO
	var m := v.length()
	var meta := 0.0
	if m >= EntradaTactil.A_TOPE:
		meta = CORRE
	elif m >= 0.55:
		meta = remap(minf(m, 1.0), 0.55, 1.0, CAMINA, TROTA)
	elif m > 0.0:
		meta = remap(m, EntradaTactil.MUERTA, 0.55, 0.8, CAMINA)
	var giro := 0.0
	if m > 0.0:
		var dir := Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, camara.guinada)
		var quiere := atan2(dir.x, dir.z)
		var falta := wrapf(quiere - rumbo, -PI, PI)
		# en un giro brusco primero frena y luego sale
		meta *= clampf(0.55 + 0.6 * cos(falta), 0.12, 1.0)
		giro = clampf(falta * GIRO, -9.0, 9.0)
		rumbo = wrapf(rumbo + giro * dt, -PI, PI)
	rapidez = move_toward(rapidez, meta, (ACELERA if meta > rapidez else FRENA) * dt)
	velocity.x = sin(rumbo) * rapidez
	velocity.z = cos(rumbo) * rapidez
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVEDAD * dt
	move_and_slide()
	rotation.y = rumbo
	_inclina = lerpf(_inclina, clampf(-giro * rapidez * 0.012, -0.22, 0.22), 1.0 - exp(-8.0 * dt))
	_modelo.rotation.z = _inclina
	camara.acompana(clampf(v.x, -1.0, 1.0), rapidez / TROTA, dt)
	_anima(dt)


func _anima(dt: float) -> void:
	var largo: float
	if rapidez <= CAMINA:
		largo = ciclo["walk"]
	elif rapidez <= TROTA:
		largo = lerpf(ciclo["walk"], ciclo["jog"], (rapidez - CAMINA) / (TROTA - CAMINA))
	else:
		largo = lerpf(ciclo["jog"], ciclo["sprint"], (rapidez - TROTA) / (CORRE - TROTA))
	_arbol.set("parameters/marcha/blend_position", clampf(rapidez, CAMINA, CORRE))
	_arbol.set("parameters/ritmo/scale", rapidez / largo)
	_arbol.set("parameters/mezcla/blend_amount", smoothstep(0.05, 0.75, rapidez))
	if _muelles:
		# brisa suave que mueve las colas aunque este quieto
		_tiempo += dt
		var brisa := Vector3(0.55 + 0.35 * sin(_tiempo * 2.1), 0.30 * sin(_tiempo * 3.7 + 1.0), -0.35)
		_muelles.external_force = global_basis * brisa * 0.9


func estado() -> Dictionary:
	return {
		"x": snappedf(global_position.x, 0.01), "z": snappedf(global_position.z, 0.01), "y": snappedf(global_position.y, 0.001),
		"rapidez": snappedf(rapidez, 0.01), "rumbo": snappedf(rumbo, 0.01), "guinada": snappedf(camara.guinada, 0.01),
		"mezcla": snappedf(_arbol.get("parameters/mezcla/blend_amount"), 0.01), "ritmo": snappedf(_arbol.get("parameters/ritmo/scale"), 0.01),
	}
