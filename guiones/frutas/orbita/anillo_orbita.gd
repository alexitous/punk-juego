class_name AnilloOrbita
extends Barrera
## Anillo de rocas inclinado, como el de un planeta, alrededor de su duenno. Para disparos y golpes hasta que no le quedan rocas:
## cada ataque se lleva las que tiene cerca. Al soltarlo sale despedido hacia fuera en espiral y hiere a quien pilla.

const RADIO := 2.1             ## metros a los que para los ataques
const FUERA := 2.45            ## borde de fuera de la banda
const CENTRO := 0.95
const INCLINA := 0.30          ## radianes: levantado por el lado de alla, para que se vea como una elipse abierta
const LADEA := 0.17            ## y algo caido hacia un lado, como el de un planeta
const AGUANTA := 60.0
const POR_GOLPE := 10.0        ## lo que gasta un ataque corriente: Barrera.detiene no dice su dano, solo su fuerza
const SEGUIDOS := 0.30         ## los que llegan antes de estos segundos tras otro gastan menos: son balas, espinas o rayos continuos
const ROCAS := 18
const GIRA := 2.1              ## radianes por segundo; las de dentro van mas deprisa, como en un anillo de verdad
const NACE := 0.26             ## protege desde el primer momento
const LLEGA := 5.2             ## metros a los que alcanza al soltarlo
const SALE := 0.36
const DANO := 14.0
const EMPUJE := 8.0

enum { GIRANDO, SALIENDO, ROTO }

var hace := GIRANDO
var gastado := 0.0
var _t := 0.0
var _desde := Vector3.ZERO      ## donde estaba el centro al soltarlo
var _heridos := {}
var _ficha: Choque.Ataque
var _luz := 0.0
var _hace := 9.0                ## segundos desde el ultimo ataque parado
var _cara := 0.0
var _rocas: MultiMeshInstance3D
var _banda: MeshInstance3D
var _q: ShaderMaterial
# de cada roca
var _a := PackedFloat32Array()
var _r := PackedFloat32Array()
var _y := PackedFloat32Array()
var _talla: Array[Vector3] = []
var _eje: Array[Vector3] = []
var _viva: Array[bool] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_banda = PiezasOrbita.disco(FUERA, {"reloj": 0.0, "alfa": 0.94})
	_q = _banda.material_override
	add_child(_banda)
	_rocas = PiezasOrbita.copias(false, ROCAS)
	add_child(_rocas)
	for i in ROCAS:
		var grande := i % 3 == 0
		_a.append(TAU * i / ROCAS + randf_range(-0.09, 0.09))
		_r.append(randf_range(1.86, 2.32))
		_y.append(randf_range(-0.05, 0.07))
		var k := randf_range(0.25, 0.31) if grande else randf_range(0.13, 0.20)
		_talla.append(Vector3(k * randf_range(0.9, 1.3), k * randf_range(0.8, 1.0), k * randf_range(0.85, 1.1)))
		_eje.append(Vector3(randf_range(-1.0, 1.0), 1.0, randf_range(-1.0, 1.0)).normalized())
		_viva.append(true)
	if duenno:
		global_position = duenno.global_position
		_cara = PiezasOrbita.guinada(self)
	_pinta()


func bloquea() -> bool:
	return hace == GIRANDO


func centro() -> Vector3:
	return (duenno.global_position if duenno else global_position) + Vector3.UP * CENTRO


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	var c := centro()
	var d := Vector2(pos.x - c.x, pos.z - c.z)
	var tope := RADIO + radio_
	if d.length_squared() >= tope * tope or pos.y > c.y + RADIO:
		return pos
	d = d.normalized() if d.length() > 0.01 else Vector2(0.0, -1.0)
	return Vector3(c.x + d.x * tope, pos.y, c.z + d.y * tope)


func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	var c := centro()
	var r := RADIO + radio_
	var o := a - c
	var d := b - a
	if o.length_squared() <= r * r:   # ya estaba dentro
		var n0 := o.normalized() if o.length() > 0.01 else Vector3.UP
		return {"punto": c + n0 * RADIO, "normal": n0}
	var aa := d.length_squared()
	var bb := o.dot(d)
	var det := bb * bb - aa * (o.length_squared() - r * r)
	if aa < 1e-9 or det < 0.0:
		return {}
	var t := (-bb - sqrt(det)) / aa
	if t < 0.0 or t > 1.0:
		return {}
	var n := (a + d * t - c).normalized()
	return {"punto": c + n * RADIO, "normal": n}


func vivas() -> int:
	return _viva.count(true)


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	gastado += POR_GOLPE * fuerza * clampf(_hace / SEGUIDOS, 0.2, 1.0)
	_hace = 0.0
	_luz = 1.0
	var n := (punto - centro()).normalized()
	Efectos.chispas(get_parent(), punto + n * 0.05, n, PiezasOrbita.NARANJA, 9)
	if duenno and duenno.marcador:
		duenno.marcador.texto(punto + n * 0.25, "BLOQUEADO", PiezasOrbita.COBALTO)
	# las que tenia mas cerca saltan en pedazos
	var deben := maxi(0, ceili(ROCAS * (1.0 - gastado / AGUANTA)))
	for k in ROCAS:
		if vivas() <= deben:
			break
		var mejor := -1
		var cuanto := INF
		for i in ROCAS:
			if _viva[i]:
				var d := _sitio(i).distance_squared_to(punto - global_position)
				if d < cuanto:
					cuanto = d
					mejor = i
		_viva[mejor] = false
		TrozosOrbita.revienta(get_parent(), global_position + _sitio(mejor), 4, 3.2, _talla[mejor].x * 0.6, PiezasOrbita.DE_ROCA[mejor % 6], n * 1.6)
	if gastado >= AGUANTA:
		rompe()


## Sale despedido hacia fuera
func lanza() -> void:
	if hace != GIRANDO:
		return
	hace = SALIENDO
	_t = 0.0
	_desde = duenno.global_position
	_ficha = Choque.nuevo(duenno, "anillo", func(_p: Vector3, _por: Choque.Ataque) -> void: rompe())
	(duenno as Jugador).camara.sacude(0.05, 0.3)
	Efectos.aro(get_parent(), _desde, LLEGA, PiezasOrbita.NARANJA, 0.42, 0.13)


## Las rocas que queden caen al suelo sin hacer nada
func rompe() -> void:
	if hace == ROTO:
		return
	var fuera := 1.4 if hace == GIRANDO else 5.0
	hace = ROTO
	set_physics_process(false)
	var l := []
	for i in ROCAS:
		if _viva[i]:
			var p := _sitio(i)
			var d := PiezasOrbita.llano(p).normalized()
			l.append([global_position + p, d * fuera + Vector3.UP.cross(d) * -2.4 + Vector3.UP * randf_range(0.2, 1.6), _talla[i].x, PiezasOrbita.DE_ROCA[i % 6], -2.2])
	if not l.is_empty():
		TrozosOrbita.lanza(get_parent(), l, 1.1)
	queue_free()


func _physics_process(dt: float) -> void:
	_t += dt
	_hace += dt
	if not is_instance_valid(duenno):
		queue_free()
		return
	if hace == GIRANDO:
		aparta()
		return
	var r := _frente()
	_ficha.disco(_desde, r, 2.2)
	for e in PiezasOrbita.rivales(duenno, _desde, r + 0.3):
		if _heridos.has(e) or e.global_position.y > _desde.y + 2.0:
			continue
		_heridos[e] = true
		if Barrera.detiene(get_tree(), _desde + Vector3.UP * CENTRO, e.pecho(), 0.0, duenno, 1.0, _ficha) != null:
			continue
		if not _ficha.ahora():
			return
		var d := PiezasOrbita.llano(e.global_position - _desde)
		d = d.normalized() if d.length() > 0.05 else duenno.global_basis.z
		e.recibe(DANO, d + Vector3.UP.cross(d) * -0.45, EMPUJE)
		Efectos.chispas(get_parent(), e.pecho() - d * 0.3, -d, PiezasOrbita.NARANJA, 10)
	if _t >= SALE:
		_ficha.vivo = false
		rompe()


func _frente() -> float:
	var k := clampf(_t / SALE, 0.0, 1.0)
	return lerpf(RADIO, LLEGA, 1.0 - (1.0 - k) * (1.0 - k)) if hace == SALIENDO else RADIO


## Al salir despedido se va poniendo llano
func _plano(abre: float) -> Basis:
	return PiezasOrbita.plano(_cara, INCLINA / (abre * abre)) * Basis(Vector3.BACK, LADEA / (abre * abre))


## Donde esta la roca, desde los pies de su duenno. Al salir se abre girando: ninguna va recta
func _sitio(i: int) -> Vector3:
	var abre := _frente() / RADIO
	return _en(i, abre, _plano(abre))


func _en(i: int, abre: float, plano: Basis) -> Vector3:
	var a := _a[i] - (abre - 1.0) * 0.95
	var nace := smoothstep(0.0, 1.0, clampf(_t / NACE - 0.35 * i / ROCAS, 0.0, 0.65) / 0.65) if hace == GIRANDO else 1.0
	return Vector3.UP * CENTRO / sqrt(abre) + plano * Vector3(cos(a) * _r[i], _y[i], sin(a) * _r[i]) * abre * lerpf(0.35, 1.0, nace)


func _process(dt: float) -> void:
	_luz = maxf(0.0, _luz - dt * 5.0)
	if hace == GIRANDO and is_instance_valid(duenno):
		global_position = duenno.get_global_transform_interpolated().origin
	_cara = lerp_angle(_cara, PiezasOrbita.guinada(self), 1.0 - exp(-4.0 * dt))
	for i in ROCAS:
		_a[i] -= GIRA * pow(2.05 / _r[i], 1.5) * dt
	_pinta()


func _pinta() -> void:
	var nace := clampf(_t / NACE, 0.0, 1.0) if hace == GIRANDO else 1.0
	var abre := _frente() / RADIO
	var plano := _plano(abre)
	var mm := _rocas.multimesh
	for i in ROCAS:
		var k := (smoothstep(0.0, 1.0, nace) + 0.25 * sin(nace * PI)) if _viva[i] else 0.0
		var b := Basis(_eje[i], _a[i] * 2.0 + i).scaled_local(_talla[i] * maxf(k, 0.001))
		mm.set_instance_transform(i, Transform3D(b, _en(i, abre, plano)))
		mm.set_instance_custom_data(i, Color(_luz * 0.35, 0.0, 0.0, 0.0))
	var r := FUERA * abre * lerpf(0.5, 1.0, 1.0 - pow(1.0 - nace, 3.0))
	_banda.transform = Transform3D(plano * Basis.from_scale(Vector3(r, 1.0, r)), Vector3.UP * (CENTRO / sqrt(abre)))
	_q.set_shader_parameter("reloj", _t * GIRA / TAU)
	_q.set_shader_parameter("forma", nace)
	_q.set_shader_parameter("roto", clampf(gastado / AGUANTA, 0.0, 1.0) * 0.9 if hace == GIRANDO else clampf(_t / SALE, 0.0, 1.0))


static func muestra(padre: Node3D) -> void:
	var a := AnilloOrbita.new()
	padre.add_child(a)
	a.remove_from_group(Barrera.GRUPO)
	a.set_process(false)
	a.set_physics_process(false)
	a._t = 1.0
	a._pinta()
