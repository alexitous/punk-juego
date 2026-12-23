class_name Enemigo
extends Luchador
## Enemigo de entrenamiento. El pegador se acerca y golpea; el lanzador guarda distancia y tira bolas. Al caer, se levanta.

enum Tipo { PEGADOR, LANZADOR }
enum Hace { ESPERA, ANDA, ATACA, AGUANTA, CAIDO, LEVANTA }

const COLOR := { Tipo.PEGADOR: [Color(0.80, 0.33, 0.27), Color(0.20, 0.17, 0.20)], Tipo.LANZADOR: [Color(0.36, 0.44, 0.68), Color(0.17, 0.17, 0.23)] }

var tipo := Tipo.PEGADOR
var objetivo: Luchador
var despierto := false

var _hace := Hace.ESPERA
var _t := 0.0
var _dado := false
var _pausa := 1.0
var _tope := 0.0            ## segundos desde que una barrera le corto el paso
var _repro: AnimationPlayer
var _pinturas: Array[ShaderMaterial] = []
var _destello := 0.0


func _ready() -> void:
	vida_maxima = 80.0
	vida = vida_maxima
	bando = 1
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = radio
	capsula.height = alto
	forma.shape = capsula
	forma.position.y = alto * 0.5
	add_child(forma)
	# los personajes se apartan entre ellos por codigo; la fisica solo ve el suelo
	collision_layer = 2
	collision_mask = 1
	var m: Node3D = load("res://personaje/enemigo.glb").instantiate()
	add_child(m)
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var malla := n as MeshInstance3D
		malla.extra_cull_margin = 1.0
		for i in malla.mesh.get_surface_count():
			var c: Color = COLOR[tipo][0 if malla.mesh.surface_get_material(i).resource_name == "enemigo" else 1]
			var p := Aspecto.liso(c, 0.0026)
			_pinturas.append(p)
			malla.set_surface_override_material(i, p)
	_repro = m.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["idle", "walk", "jog"]:
		_repro.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_repro.play("idle")
	_repro.seek(randf() * 2.0)


func _toca(n: String, mezcla := 0.15, ritmo := 1.0) -> void:
	if _repro.current_animation != n or n not in ["idle", "walk", "jog"]:
		_repro.play(n, mezcla, ritmo)
		if n not in ["idle", "walk", "jog"]:
			_repro.seek(0.0)
	_repro.speed_scale = 1.0


func _physics_process(dt: float) -> void:
	_t += dt
	_tope += dt
	_pausa = maxf(0.0, _pausa - dt)
	_frena_empuje(dt)
	var d := objetivo.global_position - global_position
	d.y = 0.0
	var lejos := d.length()
	var dir := d / maxf(lejos, 0.01)
	var va := Vector3.ZERO
	match _hace:
		Hace.ESPERA, Hace.ANDA:
			if despierto:
				va = _decide(lejos, dir)
				_encara(dir, dt)
			else:
				_toca("idle")
		Hace.ATACA:
			_encara(dir, dt * 0.6)
			_ataca(lejos, dir)
		Hace.AGUANTA:
			if _t > 0.55:
				_hace = Hace.ESPERA
		Hace.CAIDO:
			if _t > 3.2:
				_hace = Hace.LEVANTA
				_t = 0.0
				_toca("levanta", 0.25)
		Hace.LEVANTA:
			if _t > 1.45:
				vida = vida_maxima
				_hace = Hace.ESPERA
				_pausa = 1.0
	velocity = Vector3(va.x + empuje.x, 0.0 if is_on_floor() else velocity.y - GRAVEDAD * dt, va.z + empuje.z)
	move_and_slide()
	_separa()


func _process(dt: float) -> void:
	if _destello > 0.0:
		_destello = maxf(0.0, _destello - dt * 6.0)
		for p in _pinturas:
			p.set_shader_parameter("destello", _destello)


func _encara(dir: Vector3, dt: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-9.0 * dt))


func _decide(lejos: float, dir: Vector3) -> Vector3:
	var cortado := _tope < 0.15
	if tipo == Tipo.PEGADOR:
		if lejos < 1.35 or cortado:
			_toca("idle")
			if _pausa <= 0.0:
				_empieza("golpe")
			return Vector3.ZERO
		var v := 3.4 if lejos > 4.5 else 1.9
		_toca("jog" if v > 3.0 else "walk", 0.2, 0.72 if v > 3.0 else 1.75)
		return dir * v
	if lejos < 4.2 and not cortado:
		_toca("jog", 0.2, 0.72)
		rotation.y = atan2(-dir.x, -dir.z)
		return -dir * 3.4
	if lejos > 10.5:
		_toca("jog", 0.2, 0.72)
		return dir * 3.4
	_toca("idle")
	if _pausa <= 0.0:
		_empieza("lanza")
	return Vector3.ZERO


func _empieza(n: String) -> void:
	_hace = Hace.ATACA
	_t = 0.0
	_dado = false
	_toca(n, 0.12)


func _ataca(lejos: float, dir: Vector3) -> void:
	if tipo == Tipo.PEGADOR:
		if not _dado and _t > 0.33:
			_dado = true
			var a := pecho()
			# una barrera entre los dos se lleva el golpe; y no alcanza a quien tiene los pies por encima de su pecho
			if Barrera.detiene(get_tree(), a, a + dir * minf(1.7, lejos), 0.12, self) == null and lejos < 1.75 and objetivo.global_position.y < a.y and objetivo.en_pie():
				objetivo.recibe(8.0, dir, 2.6)
				Efectos.chispas(get_parent(), objetivo.pecho() - dir * 0.3, -dir, Color(1.0, 0.85, 0.6), 9)
		if _t > 0.95:
			_hace = Hace.ESPERA
			_pausa = 0.55
	else:
		if not _dado and _t > 0.62:
			_dado = true
			var b := Proyectil.new()
			b.de = self
			get_parent().add_child(b)
			b.global_position = global_position + Vector3.UP * 1.62 + dir * 0.45
			b.reset_physics_interpolation()
			var hacia := objetivo.pecho() + objetivo.velocity * 0.25 - b.global_position
			var v := 11.0
			b.velocidad = hacia.normalized() * v + Vector3.UP * 1.6 * hacia.length() / v
		if _t > 1.25:
			_hace = Hace.ESPERA
			_pausa = 1.1


func _separa() -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == self or not e.en_pie() or not en_pie():
			continue
		var d := global_position - e.global_position
		d.y = 0.0
		var tope := radio + e.radio
		if d.length() < tope and d.length() > 0.001:
			global_position += d.normalized() * (tope - d.length()) * 0.6


func _al_recibir(_cantidad: float) -> void:
	_destello = 1.0
	_t = 0.0
	if vida <= 0.0:
		_hace = Hace.CAIDO
		_toca("cae", 0.08)
	else:
		_hace = Hace.AGUANTA
		_toca("dano", 0.05)


func apartado(_barrera: Barrera, direccion: Vector3, de_golpe: bool) -> void:
	_tope = 0.0
	if not en_pie():
		return
	if de_golpe:
		empuje = direccion * 6.5
		_hace = Hace.AGUANTA
		_t = 0.0
		_toca("empujon", 0.05)
