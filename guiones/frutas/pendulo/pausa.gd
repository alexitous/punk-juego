class_name PenduloPausa
extends Node3D
## Un enemigo parado en el tiempo, con un reloj detras que se vacia. Lo que le peguen se guarda a la vista y le llega de
## golpe al acabar. Vive por su cuenta: aunque cambie la fruta o desaparezca el nodo, lo suelta.

const DURA := 2.6
const MULTIPLICA := 1.25
const EMPUJE := 10.0
const RADIO := 1.50          ## del reloj
const CENTRO := 1.25         ## altura del reloj: asoma por encima de la barra de vida
const NACE := 0.22
const MUERE := 0.35

var quien: Luchador
var preso: Luchador
var _t := 0.0
var _suelto := false
var _hacia := Vector3.ZERO   ## suma de las direcciones de los golpes, segun su fuerza
var _golpe := 0.0            ## latido al recibir uno
var _esfera: MeshInstance3D
var _reloj: ShaderMaterial
var _cuenta: Label3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_esfera = PenduloPiezas.esfera(RADIO, {"opaco": 0.16, "opaco_lleno": 0.80, "lleno": PenduloPiezas.CELESTE, "trazo": 1.5, "forma": 0.0, "llena": 1.0})
	_reloj = _esfera.material_override
	add_child(_esfera)
	_cuenta = Label3D.new()
	_cuenta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cuenta.no_depth_test = true
	_cuenta.font_size = 96
	_cuenta.outline_size = 28
	_cuenta.pixel_size = 0.0060
	_cuenta.modulate = Color(0.80, 0.52, 0.08)
	_cuenta.outline_modulate = Color(1.0, 1.0, 0.96)
	_cuenta.render_priority = 3
	_cuenta.outline_render_priority = 2
	add_child(_cuenta)
	if preso != null:
		PenduloTempo.pon(preso, get_instance_id(), 0.0)
		preso.retiene = true
		preso.retenido = 0.0
		preso.golpeado.connect(_al_golpe)
	_coloca()


func _al_golpe(cantidad: float, direccion: Vector3) -> void:
	direccion.y = 0.0
	_hacia += direccion.normalized() * cantidad
	_golpe = 1.0
	if "_destello" in preso:
		preso._destello = 1.0


func _physics_process(dt: float) -> void:
	_t += dt
	if not _suelto and (not is_instance_valid(preso) or _t >= DURA):
		_t = maxf(_t, DURA)
		_suelta()


## Devuelve el tiempo y, si se habia guardado algo, lo da de golpe
func _suelta(con_golpe := true) -> void:
	if _suelto:
		return
	_suelto = true
	if not is_instance_valid(preso):
		return
	PenduloTempo.quita(preso, get_instance_id())
	preso.golpeado.disconnect(_al_golpe)
	preso.retiene = false
	var total := preso.retenido
	preso.retenido = 0.0
	if not con_golpe:
		return
	var p := preso.pecho()
	if total <= 0.0:
		Efectos.chispas(get_parent(), p, Vector3.UP, PenduloPiezas.CELESTE, 8)
		return
	var d := _hacia if _hacia.length() > 0.01 else preso.global_position - quien.global_position
	# lo guardado ya llevaba descontada su coraza
	preso.recibe(total * MULTIPLICA / maxf(preso.encaja, 0.05), d, EMPUJE)
	Efectos.chispas(get_parent(), p, d.normalized(), PenduloPiezas.LATON, 18)
	Efectos.chispas(get_parent(), p, Vector3.UP, PenduloPiezas.AZUL, 14)
	Efectos.aro(get_parent(), preso.global_position, 2.0, PenduloPiezas.LATON, 0.45, 0.3)
	(quien as Jugador).camara.sacude(0.05)


func _exit_tree() -> void:
	_suelta(false)


func _process(dt: float) -> void:
	_golpe = maxf(0.0, _golpe - dt * 5.0)
	if _t > DURA + MUERE:
		queue_free()
		return
	_coloca()


## El reloj va detras del enemigo y mira a la camara: se ve entero desde cualquier lado
func _coloca() -> void:
	var c := global_position + Vector3.UP * CENTRO
	if not _suelto and is_instance_valid(preso):
		c = preso.get_global_transform_interpolated().origin + Vector3.UP * CENTRO
	elif _suelto and _t > 0.0:
		c = _esfera.global_position
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	var d := camara.global_position - c
	d.y = 0.0
	d = d.normalized() if d.length() > 0.01 else Vector3.BACK
	var t := clampf(_t / DURA, 0.0, 1.0)
	var nace := clampf(_t / NACE, 0.0, 1.0)
	var rompe := clampf((_t - DURA) / MUERE, 0.0, 1.0)
	var talla := RADIO * (1.0 + 0.10 * _golpe + 0.25 * rompe + 0.12 * sin(nace * PI))
	if not _suelto:
		_esfera.global_transform = Transform3D(Basis(Vector3.UP.cross(d) * talla, d, Vector3.DOWN * talla), c - d * 0.55)
	else:
		_esfera.global_transform = Transform3D(Basis(Vector3.UP.cross(d) * talla, d, Vector3.DOWN * talla), c)
	_reloj.set_shader_parameter("forma", nace)
	_reloj.set_shader_parameter("rompe", rompe)
	# el sector que queda se encoge hacia las doce, con la aguja larga en el borde
	_reloj.set_shader_parameter("desde", t)
	_reloj.set_shader_parameter("minuto", t)
	_reloj.set_shader_parameter("hora", t / 12.0)
	if is_instance_valid(preso) and not _suelto:
		_cuenta.visible = preso.retenido > 0.0
		_cuenta.text = str(roundi(preso.retenido))
		# al lado que da al centro de la pantalla: en vertical, por el otro se saldria
		var lado := -1.0 if camara.unproject_position(c).x > get_viewport().get_visible_rect().size.x * 0.55 else 1.0
		_cuenta.global_position = c + Vector3.UP.cross(d) * (RADIO + 0.30) * lado + Vector3.UP * 0.45
		_cuenta.scale = Vector3.ONE * (1.0 + 0.35 * _golpe)
	else:
		_cuenta.visible = false


static func muestra(padre: Node3D) -> void:
	var p := PenduloPausa.new()
	padre.add_child(p)
	p.set_process(false)
	p.set_physics_process(false)
	p._esfera.transform = Transform3D()
	p._reloj.set_shader_parameter("forma", 1.0)
	p._cuenta.position = Vector3.ZERO
	p._cuenta.text = "0123456789"
	p._cuenta.visible = true
