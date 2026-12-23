class_name PenduloAgujas
extends Node3D
## Las manecillas lanzadas: vuelan, se clavan en quien encuentren o en el suelo y, al cabo de un momento, repiten el golpe.
## Todas comparten tres llamadas de dibujo. El nodo se borra solo cuando no queda ninguna.

const MAXIMO := 8
const RAPIDEZ := 26.0
const ALCANCE := 16.0
const DANO := 8.0
const EMPUJE := 1.4
const GRUESO := 0.10         ## radio con el que toca
const TALLA := 1.2           ## agranda la manecilla de 0,7 m: a ocho metros no se leia
const REPITE := 1.4          ## segundos clavada hasta que el golpe se repite
const RADIO_ECO := 1.0       ## a quien alcanza la repeticion
const HUNDE := 0.17          ## lo que entra la punta en el suelo; en un cuerpo llega hasta su eje
const ROMPE := 0.24
const ESTELA := 7.0          ## largo de la estela, y lo que tarda en recogerse al clavarse
const RECOGE := 0.16
const TIC := 0.35            ## cada cuanto da un saltito mientras espera

enum { VUELA, CLAVADA, ROTA }


class Una:
	var hace := 0
	var t := 0.0
	var punta := Vector3.ZERO
	var antes := Vector3.ZERO
	var va := Vector3.ZERO
	var hecho := 0.0
	var origen := Vector3.ZERO
	var dir := Vector3.FORWARD
	var en_cuerpo := false         ## clavada en `huesped`; si no, en el suelo
	var huesped: Luchador
	var esqueleto: Skeleton3D
	var hueso := -1
	var suyo := Transform3D()      ## su sitio respecto al hueso
	var ficha: Choque.Ataque
	var numero := 0


var quien: Luchador
var vivas: Array[Una] = []
var _lanzadas := 0
var _piezas: MultiMeshInstance3D
var _estelas: MultiMeshInstance3D
var _cuentas: MultiMeshInstance3D
static var _tira: ArrayMesh
static var _luz: ShaderMaterial
static var _reloj: ShaderMaterial
static var _plano: PlaneMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_piezas = PenduloPiezas.copias(PenduloPiezas.manecilla(), MAXIMO, PenduloPiezas.pintura())
	_estelas = PenduloPiezas.copias(_hazla_tira(), MAXIMO, _luz)
	_cuentas = PenduloPiezas.copias(_plano, MAXIMO, _reloj)
	for n in [_cuentas, _estelas, _piezas]:
		add_child(n)


static func _hazla_tira() -> ArrayMesh:
	if _tira == null:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3(0, -1, 0), Vector3(0, -1, 0)])
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 2, 1, 3])
		_tira = ArrayMesh.new()
		_tira.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_luz = ShaderMaterial.new()
		_luz.shader = load("res://sombreadores/pendulo_estela.gdshader")
		_reloj = ShaderMaterial.new()
		_reloj.shader = load("res://sombreadores/pendulo_cuenta.gdshader")
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.2, 2.2)
	return _tira


func lanza(desde: Vector3, hacia: Vector3) -> void:
	if vivas.size() >= MAXIMO:   # la mas vieja da ya su segundo golpe
		for v in vivas:
			if v.hace != ROTA:
				_repite(v)
				break
		if vivas.size() >= MAXIMO:
			vivas.pop_front()
	var u := Una.new()
	u.dir = (hacia - desde).normalized()
	u.punta = desde
	u.antes = desde
	u.origen = desde
	u.va = u.dir * RAPIDEZ
	_lanzadas += 1
	u.numero = _lanzadas
	u.ficha = Choque.nuevo(quien, "aguja", _anula.bind(u.numero))
	vivas.append(u)


## Se ha roto en el aire contra otro ataque
func _anula(_punto: Vector3, _por: Choque.Ataque, numero: int) -> void:
	for u in vivas:
		if u.numero == numero and u.hace == VUELA:
			_rompe(u, -u.va * 0.12)


func _physics_process(dt: float) -> void:
	for i in range(vivas.size() - 1, -1, -1):
		var u := vivas[i]
		u.t += dt
		u.antes = u.punta
		match u.hace:
			VUELA:
				_vuela(u, dt)
			CLAVADA:
				if u.en_cuerpo and not is_instance_valid(u.huesped):
					u.en_cuerpo = false
					_rompe(u, Vector3.ZERO)
				elif u.t >= REPITE:
					_repite(u)
			ROTA:
				u.va.y -= 12.0 * dt
				u.punta += u.va * dt
				if u.t > ROMPE:
					vivas.remove_at(i)
	if vivas.is_empty():
		queue_free()


func _vuela(u: Una, dt: float) -> void:
	if u.hecho > ALCANCE:   # sin fuerza: cae y se clava
		u.va = u.va.move_toward(Vector3(u.va.x * 0.3, -12.0, u.va.z * 0.3), 90.0 * dt)
		u.dir = u.va.normalized()
	var a := u.punta
	var b := a + u.va * dt
	if Barrera.detiene(get_tree(), a, b, 0.05, quien, 1.0, u.ficha) != null:
		_rompe(u, -u.va * 0.12)
		return
	u.ficha.tramo(a, b, GRUESO)
	var cerca := INF
	var tocado: Luchador = null
	var donde := b
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == quien.bando or not e.en_pie() or e.intocable:
			continue
		var pie := e.global_position
		var par := Geometry3D.get_closest_points_between_segments(a, b, pie + Vector3.UP * 0.2, pie + Vector3.UP * (e.alto - 0.1))
		if par[0].distance_to(par[1]) < e.radio + GRUESO and a.distance_to(par[0]) < cerca:
			cerca = a.distance_to(par[0])
			tocado = e
			donde = par[0]
	if tocado != null:
		if u.ficha.ahora():
			u.ficha.vivo = false
			_clava(u, tocado, donde)
		return
	if b.y <= 0.0:
		u.punta = a.lerp(b, clampf(a.y / maxf(a.y - b.y, 0.0001), 0.0, 1.0)) + u.dir * HUNDE
		# en el suelo queda mas de pie de lo que volaba, para que se vea
		u.dir = (u.dir + Vector3.DOWN * 0.9).normalized()
		u.punta.y = -HUNDE * 0.6
		u.antes = u.punta
		u.hace = CLAVADA
		u.ficha.vivo = false
		u.t = 0.0
		Efectos.chispas(get_parent(), Vector3(u.punta.x, 0.05, u.punta.z), Vector3.UP, PenduloPiezas.LATON, 5)
		return
	u.punta = b
	u.hecho += u.va.length() * dt
	if u.t > 3.0:
		_rompe(u, Vector3.ZERO)


func _clava(u: Una, e: Luchador, donde: Vector3) -> void:
	u.hace = CLAVADA
	u.t = 0.0
	u.en_cuerpo = true
	u.huesped = e
	u.punta = donde
	u.antes = u.punta
	# cuelga del hueso mas cercano: sigue al cuerpo aunque se doble o caiga
	var esq := e.find_children("*", "Skeleton3D", true, false)
	if not esq.is_empty():
		u.esqueleto = esq[0]
		var mejor := INF
		for h: String in ["spine_02", "spine_03", "Head", "thigh_l", "thigh_r"]:
			var i := u.esqueleto.find_bone(h)
			if i >= 0:
				var d := (u.esqueleto.global_transform * u.esqueleto.get_bone_global_pose(i).origin).distance_to(donde)
				if d < mejor:
					mejor = d
					u.hueso = i
	u.suyo = _base(u, false).affine_inverse() * Transform3D(_ejes(u.dir), u.punta)
	Efectos.chispas(get_parent(), donde - u.dir * 0.2, -u.dir, PenduloPiezas.LATON, 7)
	e.recibe(DANO, u.dir, EMPUJE)


## Donde esta ahora aquello en lo que esta clavada
func _base(u: Una, suave := true) -> Transform3D:
	if not u.en_cuerpo or not is_instance_valid(u.huesped):
		return Transform3D()
	var e := u.huesped
	var t := e.get_global_transform_interpolated() if suave else e.global_transform
	if u.hueso < 0:
		return t
	var g := u.esqueleto.get_bone_global_pose(u.hueso)
	return t * e.global_transform.affine_inverse() * u.esqueleto.global_transform * Transform3D(g.basis.orthonormalized(), g.origin)


## Ejes de una manecilla que apunta hacia `d`, con la cara plana lo mas a la vista posible
static func _ejes(d: Vector3) -> Basis:
	var z := (Vector3.UP - d * d.y)
	z = z.normalized() if z.length() > 0.01 else Vector3.BACK
	return Basis(d.cross(z), d, z)


func _repite(u: Una) -> void:
	var p := u.punta
	var suyo: Luchador = u.huesped if u.en_cuerpo and is_instance_valid(u.huesped) else null
	if suyo != null:
		p = (_base(u, false) * u.suyo).origin
		u.dir = (_base(u, false) * u.suyo).basis.y.normalized()
		if suyo.en_pie():
			Efectos.chispas(get_parent(), p - u.dir * 0.2, -u.dir, PenduloPiezas.AZUL, 9)
			suyo.recibe(DANO, u.dir, EMPUJE)
	for e in PenduloPiezas.rivales(quien, p, RADIO_ECO + 0.2):
		if e != suyo and e.global_position.y < p.y + 1.0 and Barrera.detiene(get_tree(), Vector3(p.x, maxf(p.y, 0.6), p.z), e.pecho(), 0.0, quien) == null:
			e.recibe(DANO, e.global_position - p, EMPUJE)
			Efectos.chispas(get_parent(), e.pecho(), Vector3.UP, PenduloPiezas.AZUL, 7)
	Efectos.aro(get_parent(), Vector3(p.x, 0.02, p.z), RADIO_ECO * 1.15, PenduloPiezas.AZUL, 0.40, 0.34)
	u.punta = p
	u.antes = p
	u.en_cuerpo = false
	_rompe(u, -u.dir * 1.6 + Vector3.UP * 1.2)


func _rompe(u: Una, va: Vector3) -> void:
	if u.hace != CLAVADA or u.t < REPITE - 0.1:
		Efectos.chispas(get_parent(), u.punta, Vector3.UP, PenduloPiezas.LATON, 6)
	u.hace = ROTA
	u.t = 0.0
	u.va = va


func _process(_dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var paso := get_physics_process_delta_time()
	var piezas := _piezas.multimesh
	var estelas := _estelas.multimesh
	var cuentas := _cuentas.multimesh
	var np := 0
	var ne := 0
	var nc := 0
	var con_cuenta := {}
	for u in vivas:
		var p := u.antes.lerp(u.punta, f)
		var t := u.t + (f - 1.0) * paso
		var q := Transform3D(_ejes(u.dir), p)
		var frio := 0.0
		var talla := 1.0
		var saca := 0.0
		match u.hace:
			VUELA:
				ne = _estela(estelas, ne, p, u.dir, minf(ESTELA, p.distance_to(u.origen)), 1.0)
			CLAVADA:
				if t < RECOGE:
					var r := 1.0 - t / RECOGE
					ne = _estela(estelas, ne, p, u.va.normalized(), minf(ESTELA, p.distance_to(u.origen)) * r, r)
				var cuerpo := u.en_cuerpo and is_instance_valid(u.huesped)
				if cuerpo:
					q = _base(u) * u.suyo
				# se enfria, da saltitos como un segundero y, al final, sale hacia atras y vuelve a clavarse
				frio = smoothstep(0.05, 0.35, t) * (1.0 - smoothstep(REPITE - 0.1, REPITE, t))
				var tic := fmod(t, TIC)
				q.basis = q.basis * Basis(Vector3.UP, (floorf(t / TIC) + smoothstep(0.0, 0.07, tic)) * PI / 6.0)
				q.basis = Basis(q.basis.x.normalized(), sin(tic * 70.0) * 0.10 * exp(-tic * 16.0)) * q.basis
				saca = smoothstep(REPITE - 0.50, REPITE - 0.16, t) * 0.62 * (1.0 - smoothstep(REPITE - 0.09, REPITE, t))
				var pie := Vector3(q.origin.x, 0.018, q.origin.z)
				var quien_es: Variant = u.huesped if cuerpo else u
				if not con_cuenta.has(quien_es):
					con_cuenta[quien_es] = true
					if cuerpo:
						pie = Vector3(_base(u).origin.x, 0.018, _base(u).origin.z)
					cuentas.set_instance_transform(nc, Transform3D(Basis.from_scale(Vector3(RADIO_ECO, 1.0, RADIO_ECO)), pie))
					cuentas.set_instance_custom_data(nc, Color(1.0 - t / REPITE, smoothstep(0.0, 0.12, t), 0.0, 0.0))
					nc += 1
			ROTA:
				talla = 1.0 - smoothstep(0.0, ROMPE, t)
				q.basis = Basis(q.basis.x.normalized(), t * 9.0) * q.basis
				frio = 0.6
		q.origin -= q.basis.y.normalized() * (PenduloPiezas.PUNTA * TALLA + saca)
		q.basis = q.basis.orthonormalized().scaled_local(Vector3.ONE * maxf(talla * TALLA, 0.01))
		piezas.set_instance_transform(np, q)
		piezas.set_instance_custom_data(np, Color(frio, 0.0, 0.0, 0.0))
		np += 1
	piezas.visible_instance_count = np
	estelas.visible_instance_count = ne
	cuentas.visible_instance_count = nc


func _estela(estelas: MultiMesh, i: int, p: Vector3, dir: Vector3, largo: float, fuerza: float) -> int:
	if largo < 0.3:
		return i
	estelas.set_instance_transform(i, Transform3D(_ejes(dir).scaled_local(Vector3(1.0, largo, 1.0)), p - dir * 0.35))
	estelas.set_instance_custom_data(i, Color(fuerza, 0.0, 0.0, 0.0))
	return i + 1


## Copia quieta para compilar los sombreadores
static func muestra(padre: Node3D) -> void:
	var a := PenduloAgujas.new()
	padre.add_child(a)
	a.set_process(false)
	a.set_physics_process(false)
	for n: MultiMeshInstance3D in [a._piezas, a._estelas, a._cuentas]:
		n.multimesh.visible_instance_count = 1
		n.multimesh.set_instance_transform(0, Transform3D())
		n.multimesh.set_instance_custom_data(0, Color(0.5, 0.5, 0.0, 0.0))
