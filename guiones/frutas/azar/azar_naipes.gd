class_name AzarNaipes
extends Node3D
## Los naipes lanzados. Los de una tirada normal salen en abanico y se quedan en el primero que tocan; los cinco de la escalera
## (del diez al as) atraviesan, dan la vuelta y se cierran sobre el rival antes de volver a la mano. Todos en una llamada de dibujo.

const MAXIMO := 24
const RAPIDEZ := 18.0
const ALCANCE := 9.0
const IDA := 7.0             ## hasta donde llegan los de la escalera
const DANO := 3.0
const EMPUJE := 0.7
const ANCHO := 0.26          ## radio con el que toca
const ABRE := 0.19           ## radianes entre uno y el siguiente
const ABRE_ESCALERA := 0.15
const CAE := 0.55            ## lo que tarda en caer al suelo el que ya ha dado
const GIRO := 15.0

enum { VA, VUELVE, SUELTA }


class Una:
	var hace := 0
	var t := 0.0
	var p := Vector3.ZERO
	var antes := Vector3.ZERO
	var dir := Vector3.FORWARD
	var v := 0.0
	var hecho := 0.0
	var escalera := false
	var palo := 1
	var figura := 0
	var giro := 0.0
	var heridos := {}
	var ficha: Choque.Ataque
	var numero := 0


var quien: Luchador
var vivas: Array[Una] = []
var _objetivo: Luchador      ## sobre quien se cierra la escalera
var _lanzadas := 0
var _piezas: MultiMeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_piezas = AzarPiezas.copias(AzarPiezas.carta(), MAXIMO, 0.008)
	_piezas.multimesh.visible_instance_count = 0
	_piezas.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(_piezas)


## Una tirada: tres naipes en abanico o la escalera de cinco
func tira(mano: Vector3, dir: Vector3, escalera: bool, a_quien: Luchador) -> void:
	var cuantos := 5 if escalera else 3
	var lado := dir.cross(Vector3.UP).normalized()
	var palo := 1 + randi() % 4
	_objetivo = a_quien
	for i in cuantos:
		if vivas.size() >= MAXIMO:
			vivas.pop_front()
		var x := i - (cuantos - 1) * 0.5
		var u := Una.new()
		u.p = mano + lado * 0.17 * x
		u.antes = u.p
		u.dir = dir.rotated(Vector3.UP, -x * (ABRE_ESCALERA if escalera else ABRE))
		u.v = RAPIDEZ
		u.escalera = escalera
		u.palo = palo if escalera else 1 + (palo + i) % 4
		u.figura = i + 1 if escalera else 0
		u.giro = -x * 0.5
		_lanzadas += 1
		u.numero = _lanzadas
		u.ficha = Choque.nuevo(quien, "naipes", _anula.bind(u.numero))
		vivas.append(u)


## A ese lo ha roto otro ataque; los demas siguen
func _anula(_punto: Vector3, _por: Choque.Ataque, numero: int) -> void:
	for u in vivas:
		if u.numero == numero and u.hace != SUELTA:
			_suelta(u, -u.dir * 2.0)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	for i in range(vivas.size() - 1, -1, -1):
		var u := vivas[i]
		u.t += dt
		u.antes = u.p
		if u.hace == SUELTA:
			u.v = maxf(0.0, u.v - 9.0 * dt)
			u.p += (u.dir * u.v + Vector3(sin(u.t * 11.0 + u.numero) * 0.9, -2.6, 0.0)) * dt
			u.p.y = maxf(u.p.y, 0.05)
			if u.t > CAE:
				vivas.remove_at(i)
		elif _vuela(u, dt):
			vivas.remove_at(i)
	if vivas.is_empty():
		queue_free()


## true: ya esta otra vez en la mano
func _vuela(u: Una, dt: float) -> bool:
	if u.hace == VUELVE:
		u.v = minf(u.v + 60.0 * dt, RAPIDEZ * 1.15)
		var meta := quien.pecho()
		# antes de volver, todos pasan por el rival
		if is_instance_valid(_objetivo) and _objetivo.en_pie() and not u.heridos.has(_objetivo) and u.t < 0.7:
			meta = _objetivo.pecho()
		var d := meta - u.p
		if meta == quien.pecho() and d.length() < maxf(0.6, u.v * dt):
			return true
		if d.length() > 0.05:
			u.dir = u.dir.lerp(d.normalized(), 1.0 - exp(-16.0 * dt)).normalized()
		if u.t > 2.0:
			_suelta(u, u.dir * 2.0)
			return false
	elif u.escalera:
		u.v = RAPIDEZ * sqrt(maxf(0.04, 1.0 - u.hecho / IDA))
		if u.hecho >= IDA * 0.97:
			u.hace = VUELVE
			u.t = 0.0
			u.v = 3.0
			u.dir = -u.dir
			u.heridos.clear()
	elif u.hecho >= ALCANCE:
		_suelta(u, u.dir * 4.0)
		return false
	var a := u.p
	var b := a + u.dir * u.v * dt
	if Barrera.detiene(get_tree(), a, b, 0.08, quien, 0.6, u.ficha) != null or not AzarPiezas.pared(self, a, b).is_empty():
		_suelta(u, -u.dir * 2.5)
		return false
	u.ficha.tramo(a, b, ANCHO)
	u.p = b
	u.hecho += a.distance_to(b)
	for e in AzarPiezas.rivales(quien, b, 2.5):
		if u.heridos.has(e):
			continue
		var pie := e.global_position
		var par := Geometry3D.get_closest_points_between_segments(a, b, pie + Vector3.UP * 0.2, pie + Vector3.UP * (e.alto - 0.1))
		if par[0].distance_to(par[1]) > e.radio + ANCHO:
			continue
		if not u.ficha.ahora():
			return false
		u.heridos[e] = true
		Efectos.chispas(get_parent(), par[0], -u.dir, AzarPiezas.ROJO if u.palo <= AzarPiezas.DIAMANTE else AzarPiezas.NEGRO, 4)
		e.recibe(DANO, u.dir, EMPUJE)
		if not u.escalera:
			u.p = par[0]
			_suelta(u, -u.dir * 2.2)
			return false
	return false


func _suelta(u: Una, va: Vector3) -> void:
	u.hace = SUELTA
	u.t = 0.0
	u.ficha.vivo = false
	u.v = va.length()
	u.dir = va.normalized() if u.v > 0.01 else u.dir


func _process(_dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var mm := _piezas.multimesh
	var ojo := AzarPiezas.ojo(self)
	var i := 0
	for u in vivas:
		var p := u.antes.lerp(u.p, f)
		var t := u.t + (f - 1.0) * get_physics_process_delta_time()
		var n := ojo - p
		n.y = 0.0
		n = (n.normalized() * 0.72 + Vector3.UP * 0.62).normalized()   # vuelan tumbados hacia quien mira: se ve la cara, no el canto
		var talla := 1.0
		var giro := u.giro + u.hecho * GIRO / RAPIDEZ * 1.6
		if u.hace == SUELTA:
			giro += t * 5.0
			n = (n + Vector3(sin(t * 13.0 + u.numero), 0.8, cos(t * 9.0)) * 0.8 * minf(1.0, t * 5.0)).normalized()
			talla = 1.0 - smoothstep(CAE - 0.18, CAE, t)
		elif u.hace == VA:
			talla = lerpf(0.55, 1.0, minf(1.0, t / 0.07))
		var b := Basis(n, giro) * AzarPiezas.vuelve(Vector3.BACK, Vector3.UP, n)
		mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3.ONE * maxf(talla * (1.25 if u.escalera else 1.0), 0.01)), p))
		mm.set_instance_custom_data(i, Color(u.palo, u.figura, 0.0, 0.0))
		i += 1
	mm.visible_instance_count = i


static func muestra(padre: Node3D) -> void:
	var m := AzarPiezas.copias(AzarPiezas.carta(), 1, 0.008)
	m.multimesh.set_instance_custom_data(0, Color(1.0, 0.0, 0.0, 0.0))
	padre.add_child(m)
