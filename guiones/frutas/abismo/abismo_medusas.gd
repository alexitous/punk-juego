class_name AbismoMedusas
extends Node3D
## El banco de medusas de un personaje: hasta cinco, que nadan a tirones hacia el rival mas cercano y, sin nadie a la vista, se quedan flotando de mina.
## Todas van en una sola llamada de dibujo. Cada una choca por su cuenta con los ataques del enemigo.

const CABEN := 5
const GRUESO := 0.40           ## radio con que choca
const TOCA := 0.46             ## metros, ademas del cuerpo del rival, a los que pica
const VIVE := 11.0
const VE := 7.5                ## metros a los que persigue
const SALE := 8.5              ## m/s al soltarla...
const NADA := 3.8              ## ...y nadando, de media
const PULSO := 0.60            ## segundos entre una brazada y la siguiente
const DANO := 10.0
const FRENO := 0.5
const FRENO_DURA := 1.2
const FLOTA := 1.50            ## altura a la que se queda y a la que se acerca: por encima del hombro de quien las suelta
const SEPARA := 1.25           ## metros que guardan entre ellas
const ROMPE := 0.20
const GRANDE := 1.12           ## talla: la malla mide 0,8 m de ancho


class Medusa:
	extends RefCounted
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var mira := Vector3.UP
	var edad := 0.0
	var fase := 0.0
	var rota := -1.0
	var ficha: Choque.Ataque


var quien: Luchador
var todas: Array[Medusa] = []
var _banco: MultiMeshInstance3D
var _vacio := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_banco = AbismoMalla.banco(AbismoMalla.medusa(), AbismoMalla.MEDUSA, CABEN + 3, 0.010)
	_banco.multimesh.visible_instance_count = 0
	add_child(_banco)


func vivas() -> int:
	return todas.filter(func(m: Medusa) -> bool: return m.rota < 0.0).size()


## Sale una de la mano. Con cinco vivas, la mas vieja revienta para dejarle sitio
func suelta(donde: Vector3, hacia: Vector3) -> void:
	if vivas() >= CABEN:
		for m in todas:
			if m.rota < 0.0:
				_revienta(m)
				break
	var m := Medusa.new()
	m.p = donde
	m.v = hacia.normalized() * SALE
	m.mira = hacia.normalized()
	m.fase = randf()
	m.ficha = Choque.nuevo(quien, "medusas", func(_p: Vector3, _x: Choque.Ataque) -> void: _revienta(m))
	todas.append(m)
	_vacio = 0.0


func _revienta(m: Medusa) -> void:
	if m.rota >= 0.0:
		return
	m.rota = 0.0
	m.ficha.vivo = false
	AbismoCorona.gotas(get_parent(), m.p, 6, 0.13, 3.0, 0.5)
	Efectos.chispas(get_parent(), m.p, Vector3.UP, AbismoCorona.LUZ, 6)


## El mas cercano a ella, que se vea
func _presa(m: Medusa) -> Luchador:
	var mejor: Luchador = null
	var cuanto := VE
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.oculto or e.intocable:
			continue
		var d := Vector2(e.global_position.x - m.p.x, e.global_position.z - m.p.z).length()
		if d < cuanto:
			cuanto = d
			mejor = e
	return mejor


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	for i in range(todas.size() - 1, -1, -1):
		var m := todas[i]
		if m.rota >= 0.0:
			m.rota += dt
			if m.rota > ROMPE:
				m.ficha = null   # se guardan la una a la otra: sin esto no se borraria ninguna
				todas.remove_at(i)
			continue
		m.edad += dt
		if m.edad > VIVE:
			_revienta(m)
			continue
		_nada(m, dt)
	_vacio = _vacio + dt if todas.is_empty() else 0.0
	if _vacio > 2.0:
		queue_free()


func _exit_tree() -> void:
	for m in todas:
		m.ficha = null


func _nada(m: Medusa, dt: float) -> void:
	var e := _presa(m)
	var ciclo := fposmod(m.edad / PULSO + m.fase, 1.0)
	var empuja := 0.35 + 2.1 * exp(-5.0 * ciclo)      # de media, uno
	var quiere := Vector3.ZERO
	var alto := FLOTA + 0.12 * sin(m.edad * 2.1 + m.fase * TAU)
	if e != null:
		quiere = e.global_position - m.p
		quiere.y = 0.0
		quiere = quiere.normalized() * NADA * empuja
		var falta := Vector2(e.global_position.x - m.p.x, e.global_position.z - m.p.z).length()
		alto = e.global_position.y + lerpf(e.alto * 0.62, FLOTA, smoothstep(0.8, 2.4, falta))
	for o in todas:   # que no se amontonen
		if o != m and o.rota < 0.0:
			var hueco := Vector2(m.p.x - o.p.x, m.p.z - o.p.z)
			if hueco.length() < SEPARA:
				var h := (hueco.normalized() if hueco.length() > 0.02 else Vector2.from_angle(m.fase * TAU)) * 2.4 * (1.0 - hueco.length() / SEPARA)
				quiere += Vector3(h.x, 0.0, h.y)
	var y := m.v.y
	m.v = m.v.lerp(quiere, 1.0 - exp(-(3.4 if m.edad < 0.50 else 6.0) * dt))
	m.v.y = lerpf(y, (alto - m.p.y) * 3.0, 1.0 - exp(-6.0 * dt))
	var choca := AbismoMalla.pared(self, m.p, m.p + m.v * dt, GRUESO)
	if not choca.is_empty():   # resbala por las paredes
		m.v = m.v.slide(choca["normal"])
	var b := m.p + m.v * dt
	if Barrera.detiene(get_tree(), m.p, b, GRUESO * 0.8, quien, 0.7, m.ficha) != null:
		_revienta(m)
		return
	m.ficha.tramo(m.p, b, GRUESO)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var r := n as Luchador
		if r.bando == quien.bando or not r.en_pie() or r.intocable:
			continue
		var d := Vector2(r.global_position.x - b.x, r.global_position.z - b.z).length()
		if d > r.radio + TOCA or b.y < r.global_position.y - 0.3 or b.y > r.global_position.y + r.alto + 0.35:
			continue
		if not m.ficha.ahora():
			return
		r.frena(FRENO, FRENO_DURA)
		r.recibe(DANO, m.v, 1.6)
		Efectos.aro(get_parent(), Vector3(b.x, 0.0, b.z), 1.0, AbismoMalla.PIEL.lightened(0.2), 0.35, 0.24)
		m.p = b
		_revienta(m)
		return
	m.p = b
	var va := Vector3(m.v.x, 0.0, m.v.z)
	m.mira = m.mira.lerp(Vector3.UP + va * 0.30, 1.0 - exp(-7.0 * dt)).normalized()


func _process(_dt: float) -> void:
	var mm := _banco.multimesh
	mm.visible_instance_count = mini(todas.size(), CABEN + 3)
	for i in mm.visible_instance_count:
		var m := todas[i]
		var ciclo := fposmod(m.edad / PULSO + m.fase, 1.0)
		var eje := Vector3.UP.cross(m.mira)
		var b := Basis(eje.normalized(), Vector3.UP.angle_to(m.mira)) if eje.length() > 0.01 else Basis()
		mm.set_instance_transform(i, Transform3D(b * Basis(Vector3.UP, m.fase * TAU), m.p))
		var talla := GRANDE * (0.30 + 0.70 * smoothstep(0.0, 0.22, m.edad))
		var encoge := exp(-4.0 * ciclo) * smoothstep(0.0, 0.10, ciclo)
		mm.set_instance_custom_data(i, Color(talla, encoge * 1.35, m.fase, clampf(m.rota / ROMPE, 0.0, 1.0)))


static func muestra(padre: Node3D) -> void:
	var b := AbismoMalla.banco(AbismoMalla.medusa(), AbismoMalla.MEDUSA, 1)
	b.multimesh.set_instance_custom_data(0, Color(1.0, 0.3, 0.0, 0.0))
	padre.add_child(b)
