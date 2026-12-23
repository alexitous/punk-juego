class_name ColapsoOrbita
extends Node3D
## Un punto negro con un disco naranja que tira en espiral de todo lo que hay a nueve metros: rivales, disparos y piedras del suelo.
## Luego se cierra sobre si mismo y estalla. Nadie queda preso: tira de ellos con `empuje`, asi que si desaparece no hay nada que devolver.

const ALCANZA := 9.0
const RADIO := 4.0             ## del estallido
const NACE := 0.35
const TIRA := 2.6
const CIERRA := 0.24
const MUERE := 0.7
const DANO := 40.0
const EMPUJE := 12.0
const ALZA := 5.0
const ALTURA := 1.65           ## a la que flota el agujero
const BOLA := 0.56
const DISCO := 2.1
const INCLINA := 0.36
const CERCA := 6.6             ## metros por segundo con que arrastra a quien tiene al lado...
const LEJOS := 2.6             ## ...y al borde: de ahi se puede salir corriendo
const LADO := 3.6              ## velocidad de costado: por eso caen dando la vuelta
const PIEDRAS := 20

var quien: Jugador
var ficha: Choque.Ataque
var tragados := 0
var hecho := false
var _t := 0.0
var _fin := -1.0
var _luz := 0.0
var _bola: MeshInstance3D
var _disco: MeshInstance3D
var _qd: ShaderMaterial
var _onda: MeshInstance3D      ## el segundo disco del estallido, de pie
var _qo: ShaderMaterial
var _nova := false             ## ha estallado, y no se ha apagado sin mas
var _suelo: MeshInstance3D
var _qs: ShaderMaterial
var _rocas: MultiMeshInstance3D
var _piedra: Array[Dictionary] = []
var _cinta: CintaOrbita
static var _brazo := PackedVector3Array()      ## un brazo del remolino, desde el pie del agujero
static var _anchos := PackedFloat32Array()
static var _esfera: SphereMesh
static var _negro: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_suelo = PiezasOrbita.suelo(ALCANZA, {"tira": 1.0, "opaco": 0.30, "brazos": 6.0, "enrosca": 2.0, "forma": 0.0, "hondo": 0.0})
	_suelo.position.y = 0.014
	_qs = _suelo.material_override
	add_child(_suelo)
	if _esfera == null:
		_esfera = SphereMesh.new()
		_esfera.radius = 1.0
		_esfera.height = 2.0
		_esfera.radial_segments = 28
		_esfera.rings = 14
		_negro = Aspecto.liso(Color(0.035, 0.03, 0.06), 0.030)
		_negro.set_shader_parameter("color_sombra", Color(1.0, 1.0, 1.0))
		(_negro.next_pass as ShaderMaterial).set_shader_parameter("tinta", PiezasOrbita.NARANJA)   # el borde de luz del agujero
	_bola = MeshInstance3D.new()
	_bola.mesh = _esfera
	_bola.material_override = _negro
	_bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bola)
	_disco = PiezasOrbita.disco(DISCO, {"espiral": 1.5, "media": PiezasOrbita.NARANJA, "oscura": Color(0.80, 0.24, 0.08)}, 0.34)
	_qd = _disco.material_override
	add_child(_disco)
	_onda = PiezasOrbita.disco(DISCO, {"espiral": 1.1, "media": PiezasOrbita.CREMA, "oscura": PiezasOrbita.COBALTO, "clara": PiezasOrbita.NARANJA}, 0.72)
	_qo = _onda.material_override
	_onda.visible = false
	add_child(_onda)
	_cinta = CintaOrbita.crea([PiezasOrbita.NARANJA, PiezasOrbita.COBALTO, PiezasOrbita.CREMA, PiezasOrbita.COBALTO])
	add_child(_cinta)
	if _brazo.is_empty():
		for i in CintaOrbita.PUNTOS:
			var s := float(i) / (CintaOrbita.PUNTOS - 1)
			var r := BOLA * 0.6 + 6.2 * pow(s, 1.35)
			var a := -2.5 * sqrt(s)
			_brazo.append(Vector3(cos(a) * r, lerpf(ALTURA, 0.12, pow(s, 0.7)), sin(a) * r))
			_anchos.append((0.05 + 0.26 * sin(PI * pow(s, 0.8))) * (1.0 - s * 0.35))
	_rocas = PiezasOrbita.copias(false, PIEDRAS)
	add_child(_rocas)
	for i in PIEDRAS:
		_piedra.append({"a": TAU * i * 0.381966, "r": randf_range(4.0, 8.2), "u": float(i) / PIEDRAS, "k": randf_range(0.12, 0.20) if i % 3 else randf_range(0.24, 0.34), "eje": Vector3(randf_range(-1, 1), 0.7, randf_range(-1, 1)).normalized()})
	if quien != null:
		ficha = Choque.nuevo(quien, "colapso", _anula)
		ficha.vence = _vence
	_pinta(0.0)


func centro() -> Vector3:
	return global_position + Vector3.UP * ALTURA


func tirando() -> bool:
	return _fin < 0.0 and _t >= NACE


## Otro ataque mas fuerte lo apaga: las piedras que llevaba caen
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_suelta_piedras(1.5)
	Efectos.humo(get_parent(), centro(), PiezasOrbita.COBALTO, 8, 0.3, 3.0, 0.5)
	_acaba()


## Se come los ataques con los que puede: aqui solo se cuenta, y ellos se deshacen a su manera
func _vence(_otro: Choque.Ataque, _punto: Vector3) -> bool:
	tragados += 1
	_luz = 1.0
	return false


func _physics_process(dt: float) -> void:
	if _fin >= 0.0:
		return
	if not is_instance_valid(quien):
		queue_free()
		return
	_t += dt
	var queda := NACE + TIRA + CIERRA - _t
	if _t >= NACE:
		_arrastra(dt)
		_traga(dt)
	if queda > 0.17:
		ficha.tramo(centro(), centro(), BOLA + 0.1)
	else:
		ficha.disco(global_position, RADIO, 3.2)
	if queda <= 0.0:
		_estalla()


func _arrastra(dt: float) -> void:
	for e in PiezasOrbita.rivales(quien, global_position, ALCANZA):
		if e.preso or e.aplomo <= 0.0 or _tapado(e):
			continue
		var d := PiezasOrbita.llano(global_position - e.global_position)
		var lejos := d.length()
		var v := Vector3.ZERO
		if lejos > 0.05:
			d /= lejos
			var k := clampf(lejos / ALCANZA, 0.0, 1.0)
			v = d * lerpf(CERCA, LEJOS, k) * clampf(lejos / 0.9, 0.0, 1.0) + Vector3.UP.cross(d) * LADO * (1.0 - 0.6 * k) * clampf(lejos / 1.3, 0.0, 1.0)
		e.empuje = e.empuje.move_toward(v * e.aplomo, 46.0 * dt)


func _tapado(e: Luchador) -> bool:
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		var b := n as Barrera
		if b.duenno != quien and b.bloquea() and not b.corta(centro(), e.pecho(), 0.0).is_empty():
			return true
	return false


## Los disparos del enemigo se doblan hacia el y desaparecen dentro
func _traga(dt: float) -> void:
	for n in get_tree().get_nodes_in_group(Proyectil.GRUPO):
		var p := n as Proyectil
		if p == null or not is_instance_valid(p.de) or p.de.bando == quien.bando:
			continue
		var d := centro() - p.global_position
		var lejos := d.length()
		if lejos > ALCANZA:
			continue
		if lejos < BOLA + 0.35:
			tragados += 1
			_luz = 1.0
			Efectos.chispas(get_parent(), p.global_position, Vector3.UP, PiezasOrbita.NARANJA, 6)
			p.queue_free()
			continue
		d /= lejos
		p.velocidad = p.velocidad.lerp(d * 13.0 + Vector3.UP.cross(d) * 5.0 * clampf(lejos / 3.0, 0.0, 1.0) + Vector3.UP * 0.4, 1.0 - exp(-6.0 * dt))


func _estalla() -> void:
	var mundo: Node3D = get_parent()
	for e in PiezasOrbita.rivales(quien, global_position, RADIO + 0.2):
		if Barrera.detiene(get_tree(), centro(), e.pecho(), 0.0, quien, 1.0, ficha) != null:
			continue
		if not ficha.ahora():
			return
		var d := PiezasOrbita.llano(e.global_position - global_position)
		d = d.normalized() if d.length() > 0.05 else PiezasOrbita.llano(e.global_position - quien.global_position).normalized()
		e.recibe(DANO, d + Vector3.UP.cross(d) * 0.35, EMPUJE)
		e.eleva(ALZA)
	ficha.vivo = false
	Efectos.aro(mundo, global_position, RADIO + 0.6, PiezasOrbita.NARANJA, 0.45, 0.26)
	Efectos.aro(mundo, global_position + Vector3.UP * 0.01, RADIO * 1.7, PiezasOrbita.COBALTO, 0.65, 0.12)
	_nova = true   # sin bolas de humo: tapaban a los que salen volando y parecian un bicho
	Efectos.chispas(mundo, centro(), Vector3.UP, PiezasOrbita.CREMA, 20)
	_suelta_piedras(9.0)
	var cerca := quien.global_position.distance_to(global_position)
	quien.camara.sacude(clampf(0.17 - cerca * 0.007, 0.05, 0.15), 0.5)
	_acaba()


## fuerza: metros por segundo con que salen
func _suelta_piedras(fuerza: float) -> void:
	var l := []
	for i in PIEDRAS:
		# al estallar salen de un corro, cada una de costado: se ve una espiral que se abre y no un racimo
		var p := _sitio(i) if fuerza < 5.0 else centro() + Vector3(cos(i * 2.4), 0.22 * (i % 3 - 1), sin(i * 2.4)) * lerpf(0.7, 1.9, float(i) / PIEDRAS)
		var d := PiezasOrbita.llano(p - global_position).normalized()
		d = (d + Vector3.UP.cross(d) * 0.75).normalized()
		l.append([p, d * fuerza * randf_range(0.7, 1.2) + Vector3.UP * fuerza * randf_range(0.10, 0.50), _piedra[i]["k"] * (1.0 if fuerza < 5.0 else 0.8), PiezasOrbita.DE_ROCA[i % 6], 2.6])
	TrozosOrbita.lanza(get_parent(), l, 1.25)
	_rocas.visible = false


func _acaba() -> void:
	hecho = true
	_fin = 0.0
	ficha.vivo = false
	_bola.visible = false
	_disco.visible = _nova
	_onda.visible = _nova


## Cada piedra sube del suelo dando vueltas cada vez mas cerradas y desaparece dentro; luego empieza otra vez desde el borde
func _vida(i: int) -> float:
	return fposmod(_t * 0.62 + float(_piedra[i]["u"]), 1.0)


func _sitio(i: int) -> Vector3:
	var u := _vida(i)
	var d := _piedra[i]
	var r: float = d["r"] * pow(1.0 - u, 0.8) + 0.25
	var a: float = d["a"] + 4.6 * u * u + 0.6 * u
	return global_position + Vector3(cos(a) * r, lerpf(0.10, ALTURA, u * u * u), sin(a) * r)


func _process(dt: float) -> void:
	if _fin >= 0.0:
		_fin += dt
		if _fin > MUERE:
			queue_free()
			return
	_pinta(dt)


## El disco se abre de golpe en espiral hasta donde hiere, con otro de pie que lo cruza, y los dos se deshacen a gajos
func _pinta_nova() -> void:
	var g := PiezasOrbita.guinada(self)
	var u := clampf(_fin / 0.30, 0.0, 1.0)
	var abre := 1.0 - pow(1.0 - u, 3.0)
	var fuera := clampf((_fin - 0.16) / 0.40, 0.0, 1.0)
	var r := lerpf(0.4, RADIO * 1.12, abre)
	_disco.transform = Transform3D(PiezasOrbita.plano(g, 0.16) * Basis.from_scale(Vector3(r, 1.0, r)), Vector3.UP * lerpf(ALTURA, 0.55, abre))
	_qd.set_shader_parameter("reloj", _t * 1.1 + _fin * 1.6)
	_qd.set_shader_parameter("roto", fuera)
	var q := lerpf(0.3, RADIO * 0.86, abre)
	_onda.transform = Transform3D(PiezasOrbita.plano(g + 0.5, 1.15) * Basis.from_scale(Vector3(q, 1.0, q)), Vector3.UP * ALTURA)
	_qo.set_shader_parameter("reloj", -_fin * 1.8)
	_qo.set_shader_parameter("roto", clampf((_fin - 0.10) / 0.34, 0.0, 1.0))
	for k in CintaOrbita.TIRAS:
		for i in CintaOrbita.PUNTOS:
			var s := float(i) / (CintaOrbita.PUNTOS - 1)
			var lejos := RADIO * 1.35 * abre * (1.0 - 0.62 * s)
			var a := TAU * k / CintaOrbita.TIRAS + 0.6 - 1.5 * abre * (1.0 - 0.75 * s)
			var alto := lerpf(ALTURA, 0.35, abre * (1.0 - s)) + 1.1 * sin(PI * abre * 0.8) * (1.0 - s)
			_cinta.pon(k, i, global_position + Vector3(cos(a) * lejos, alto, sin(a) * lejos), 0.30 * sin(PI * (0.06 + 0.94 * s)) * (1.0 - fuera))
	_cinta.sube()


func _pinta(dt: float) -> void:
	_luz = maxf(0.0, _luz - dt * 5.0)
	if _nova:
		_qs.set_shader_parameter("rompe", clampf(_fin / MUERE, 0.0, 1.0))
		_pinta_nova()
		return
	var nace := clampf(_t / NACE, 0.0, 1.0)
	var cierra := clampf((_t - NACE - TIRA) / CIERRA, 0.0, 1.0)
	var rompe := clampf(_fin / MUERE, 0.0, 1.0)
	_qs.set_shader_parameter("forma", 1.0 - pow(1.0 - nace, 2.0))
	_qs.set_shader_parameter("rompe", rompe)
	_qs.set_shader_parameter("reloj", _t * 1.35)
	_qs.set_shader_parameter("hondo", 0.75 * nace * (1.0 - cierra))
	# late al tragar; al cerrarse encoge hasta un punto
	var talla := (smoothstep(0.0, 1.0, nace) + 0.35 * sin(nace * PI)) * (1.0 - cierra * cierra) * (1.0 + 0.05 * sin(_t * 17.0) + 0.25 * _luz)
	_bola.position = Vector3.UP * ALTURA
	_bola.scale = Vector3.ONE * maxf(0.001, BOLA * talla)
	var g := PiezasOrbita.guinada(self)
	var kd := maxf(0.001, DISCO * talla * (1.0 + 0.6 * sin(cierra * PI)))
	_disco.transform = Transform3D(PiezasOrbita.plano(g, INCLINA) * Basis(Vector3.BACK, 0.20) * Basis.from_scale(Vector3(kd, 1.0, kd)), Vector3.UP * ALTURA)
	_qd.set_shader_parameter("reloj", _t * (1.1 + 2.0 * cierra))
	var mm := _rocas.multimesh
	for i in PIEDRAS:
		var u := _vida(i)
		var k: float = _piedra[i]["k"] * smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.80, 1.0, u)) * nace * (1.0 - cierra)
		mm.set_instance_transform(i, global_transform.affine_inverse() * Transform3D(Basis(_piedra[i]["eje"], _t * 5.0 + i).scaled_local(Vector3.ONE * maxf(k, 0.001)), _sitio(i)))
	# cuatro brazos que bajan de lejos y se enroscan en el: un remolino
	for k in CintaOrbita.TIRAS:
		if _fin >= 0.0 or nace < 0.1:
			_cinta.apaga(k)
			continue
		var largo := maxf(0.02, nace * (1.0 - cierra))
		var b := Basis(Vector3.UP, -(TAU * k / CintaOrbita.TIRAS + _t * 4.2)) * Basis.from_scale(Vector3(largo, 1.0, largo))
		_cinta.sigue(k, Transform3D(b, global_position), _brazo, _anchos, 0.4 + 0.6 * largo)
	_cinta.sube()


static func muestra(padre: Node3D) -> void:
	var g := ColapsoOrbita.new()
	g._t = 1.0
	padre.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g._onda.visible = true
