class_name VerbenaCuerpo
extends SkeletonModifier3D
## Posturas de risa que las animaciones del juego no tienen: sentado de culo, resbalando, colgado de unos globos, bailando, soplando, tapandose del susto.
## Se cuelga del esqueleto de cualquiera (personaje, bot o muneco) y corrige los huesos despues de su animacion: al borrarse no queda nada puesto.
## `colocado` avisa cuando los huesos ya estan en su sitio: lo que cuelga de la mano o de la boca se pone entonces.
## Cada postura son direcciones de los huesos en los ejes del cuerpo (X a su izquierda, Z adelante); unos muelles las persiguen y por eso rebotan.

signal colocado

enum { NADA, SENTADO, RESBALA, CUELGA, FIESTA, SOPLA, SUSTO, BANDEJA }
## que se guarda en cada muelle
enum { CADERA, GIRO, MUSLO_L, MUSLO_R, GEMELO_L, GEMELO_R, PIE_L, PIE_R, BRAZO_L, BRAZO_R, ANTE_L, ANTE_R, CABEZA, TRONCO, CUANTOS }

const DURO := 420.0             ## muelles: cuanto tiran...
const BLANDO := 25.0            ## ...y cuanto frenan. Por debajo de 41 se pasan y vuelven
const CAE := 0.40               ## segundos que tarda en tocar el suelo quien resbala
const HUESOS := ["pelvis", "", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "Head", "spine_01"]
const HIJOS := {2: "calf_l", 3: "calf_r", 4: "foot_l", 5: "foot_r", 6: "ball_l", 7: "ball_r", 8: "lowerarm_l", 9: "lowerarm_r", 10: "hand_l", 11: "hand_r"}

var postura := NADA
var sopla := 0.0                ## -1 coge aire, 1 sopla: lo pone el matasuegras
var mano := Vector3.ZERO        ## donde queda la mano derecha, en el mundo
var boca := Vector3.ZERO        ## y la boca
var aunque_caiga := false       ## la conserva sin vida: la pregonera se queda sentada en su pista

var _quien: Luchador
var _meta := 0.0
var _peso := 0.0
var _entra := 0.10
var _sale := 0.22
var _queda := INF
var _t := 0.0                   ## segundos en la postura
var _x: Array[Vector3] = []
var _v: Array[Vector3] = []
var _i: Array[int] = []
var _h: Array[int] = []
var _gorro: MeshInstance3D
var _gorro_t := 0.0
var _gorro_dura := 0.0


## La de ese personaje; la crea si no tiene
static func de(e: Luchador) -> VerbenaCuerpo:
	var esq := esqueleto(e)
	if esq == null:
		return null
	for n in esq.get_children():
		if n is VerbenaCuerpo and not n.is_queued_for_deletion():
			return n
	var c := VerbenaCuerpo.new()
	c._quien = e
	for h: String in HUESOS:
		c._i.append(esq.find_bone(h) if h != "" else -1)
		c._x.append(Vector3.ZERO)
		c._v.append(Vector3.ZERO)
	for k in CUANTOS:
		c._h.append(esq.find_bone(HIJOS[k]) if HIJOS.has(k) else -1)
	esq.add_child(c)
	return c


static func esqueleto(e: Luchador) -> Skeleton3D:
	if e is Jugador:
		return (e as Jugador).transforma.get_skeleton()
	var hay := e.find_children("*", "Skeleton3D", true, false)
	return hay[0] if hay else null


func pon(cual: int, dura := INF, entra := 0.10) -> void:
	if cual != postura:
		var nueva := _peso <= 0.01
		postura = cual
		_t = 0.0
		if nueva:   # sin nada puesto, los muelles empiezan ya en su sitio
			var p := _pide()
			for k in CUANTOS:
				_x[k] = p[k]
				_v[k] = Vector3.ZERO
	_entra = entra
	_queda = dura
	_meta = 1.0


## cual: si se indica, solo si es esa la que tiene
func quita(cual := NADA, sale := 0.22) -> void:
	if cual == NADA or cual == postura:
		_meta = 0.0
		_sale = sale
		_queda = INF


## Se va al suelo de espaldas y se queda sentado hasta que pasen esos segundos
func resbala(dura: float) -> void:
	pon(RESBALA, dura, 0.05)
	_t = 0.0


## Algo en la cabeza durante unos segundos: el gorro de fiesta o el piso de arriba de la tarta
func gorro(cual: String, dura: float) -> void:
	if _gorro != null:
		_gorro.queue_free()
	_gorro = VerbenaPiezas.pieza(cual)
	_gorro.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_gorro.scale = Vector3.ONE * 0.01
	get_skeleton().add_child(_gorro)
	_gorro_t = 0.0
	_gorro_dura = dura


## Lo que pide la postura ahora mismo
func _pide() -> Array[Vector3]:
	var p: Array[Vector3] = []
	p.resize(CUANTOS)
	var c := postura
	var t := _t
	if c == RESBALA and t > CAE:   # ya ha tocado el suelo
		c = SENTADO
		t -= CAE
	match c:
		SENTADO:
			p[CADERA] = Vector3(0.0, 0.13 + 0.20 * absf(sin(t * 10.5)) * exp(-5.0 * t), -0.05)
			p[GIRO] = Vector3(-0.24, 0.0, 0.05 * sin(t * 6.0))
			_par(p, MUSLO_L, Vector3(0.30, 0.20, 0.93))
			_par(p, GEMELO_L, Vector3(0.20, -0.20, 0.96))
			_par(p, PIE_L, Vector3(0.12, 0.86, 0.50))
			_par(p, BRAZO_L, Vector3(0.52, -0.62, -0.58))
			_par(p, ANTE_L, Vector3(0.14, -0.93, -0.33))
			p[CABEZA] = Vector3(-0.10, 0.34 * sin(t * 8.0), 0.20 * sin(t * 8.0 + 1.2)) * exp(-0.5 * t)
			p[TRONCO] = Vector3(0.14, 0.0, 0.0)
		RESBALA:
			var u := clampf(t / CAE, 0.0, 1.0)
			var aspa := t * 24.0
			p[CADERA] = Vector3(0.0, 0.92 + 0.42 * sin(u * PI) - 0.72 * u * u, -0.10 * u)
			p[GIRO] = Vector3(-1.45 * sin(minf(u * 1.5, 1.0) * PI * 0.5), 0.0, 0.0)
			p[MUSLO_L] = Vector3(0.25, 0.55 + 0.2 * sin(aspa), 0.80)
			p[MUSLO_R] = Vector3(-0.25, 0.75 - 0.2 * sin(aspa), 0.60)
			_par(p, GEMELO_L, Vector3(0.12, 0.45, 0.88))
			_par(p, PIE_L, Vector3(0.10, 0.95, 0.10))
			p[BRAZO_L] = Vector3(0.80, sin(aspa) * 0.8, cos(aspa) * 0.8)
			p[BRAZO_R] = Vector3(-0.80, -sin(aspa) * 0.8, -cos(aspa) * 0.8)
			p[ANTE_L] = p[BRAZO_L]
			p[ANTE_R] = p[BRAZO_R]
			p[CABEZA] = Vector3(0.35, 0.0, 0.0)
		CUELGA:
			var a := t * 6.2
			p[CADERA] = Vector3(0.0, 0.0, 0.0)
			p[GIRO] = Vector3(0.10 * sin(t * 2.1), 0.0, 0.12 * sin(t * 2.7))
			p[MUSLO_L] = Vector3(0.12, -0.90, 0.35 + 0.42 * sin(a))
			p[MUSLO_R] = Vector3(-0.12, -0.90, 0.35 - 0.42 * sin(a))
			p[GEMELO_L] = Vector3(0.05, -0.95, -0.42 + 0.35 * sin(a + 0.9))
			p[GEMELO_R] = Vector3(-0.05, -0.95, -0.42 - 0.35 * sin(a + 0.9))
			_par(p, PIE_L, Vector3(0.05, -0.75, 0.55))
			p[BRAZO_R] = Vector3(-0.16, 0.98, 0.08)
			p[ANTE_R] = Vector3(0.12, 0.99, 0.02)
			p[BRAZO_L] = Vector3(0.86, -0.30 + 0.25 * sin(t * 4.1), 0.20)
			p[ANTE_L] = Vector3(0.75, 0.25 + 0.35 * sin(t * 4.1 + 0.8), 0.25)
			p[CABEZA] = Vector3(-0.30, 0.15 * sin(t * 1.7), 0.0)
		FIESTA:
			var s := sin(t * 13.0)
			var alza := maxf(0.0, s)
			var baja := maxf(0.0, -s)
			p[CADERA] = Vector3(0.07 * s, -0.05 - 0.05 * absf(s), 0.0)
			p[GIRO] = Vector3(-0.05, 0.25 * s, 0.10 * s)
			p[MUSLO_L] = Vector3(0.22, -0.90, 0.20 + 0.75 * alza)
			p[MUSLO_R] = Vector3(-0.22, -0.90, 0.20 + 0.75 * baja)
			p[GEMELO_L] = Vector3(0.10, -1.0, -0.20 - 0.50 * alza)
			p[GEMELO_R] = Vector3(-0.10, -1.0, -0.20 - 0.50 * baja)
			_par(p, PIE_L, Vector3(0.15, -0.35, 0.90))
			p[BRAZO_L] = Vector3(0.75 - 0.25 * s, 0.70 + 0.25 * s, 0.10)
			p[BRAZO_R] = Vector3(-0.75 - 0.25 * s, 0.70 - 0.25 * s, 0.10)
			p[ANTE_L] = Vector3(0.15 - 0.55 * s, 0.95, 0.10)
			p[ANTE_R] = Vector3(-0.15 - 0.55 * s, 0.95, 0.10)
			p[CABEZA] = Vector3(-0.12, 0.0, -0.30 * s)
		SUSTO:   # hecho un ovillo, con los brazos por encima de la cabeza: de espaldas tambien se ve
			var q := sin(t * 47.0) * 0.06
			p[CADERA] = Vector3(q * 0.4, -0.32, -0.04)
			p[GIRO] = Vector3(0.22, 0.0, q)
			_par(p, MUSLO_L, Vector3(0.38, -0.45, 0.82))
			_par(p, GEMELO_L, Vector3(0.02, -0.86, -0.50))
			_par(p, PIE_L, Vector3(0.18, -0.35, 0.92))
			_par(p, BRAZO_L, Vector3(0.62, 0.74 + q, 0.22))
			_par(p, ANTE_L, Vector3(-0.80, 0.52, 0.10 + q))
			p[TRONCO] = Vector3(0.20, 0.0, 0.0)
			p[CABEZA] = Vector3(0.25, -0.45, q)
		BANDEJA:   # la tarta en la palma, a la altura de la cabeza, y el otro brazo haciendo equilibrios
			var q := sin(t * 5.0)
			p[BRAZO_R] = Vector3(-0.80, 0.18 + 0.05 * q, 0.42)
			p[ANTE_R] = Vector3(-0.16, 0.97, 0.12)
			p[BRAZO_L] = Vector3(0.88, -0.20 - 0.22 * q, -0.12)
			p[ANTE_L] = Vector3(0.85, 0.22 - 0.30 * q, 0.20)
			p[TRONCO] = Vector3(-0.07, 0.0, 0.09 * q + 0.05)
			p[CABEZA] = Vector3(-0.05, -0.18, 0.0)
		SOPLA:
			p[CABEZA] = Vector3(-0.14 * minf(sopla, 0.0) * -1.0 + 0.10 * maxf(sopla, 0.0), 0.0, 0.0)
			p[TRONCO] = Vector3(0.34 * sopla - 0.02, 0.0, 0.0)
			# la izquierda, en jarras
			p[BRAZO_L] = Vector3(0.80, -0.55, -0.30)
			p[ANTE_L] = Vector3(-0.55, -0.50, 0.62)
	return p


func _par(p: Array[Vector3], izquierda: int, d: Vector3) -> void:
	p[izquierda] = d
	p[izquierda + 1] = d * Vector3(-1.0, 1.0, 1.0)


func _gobierna(k: int) -> bool:
	match postura:
		SOPLA:
			return k in [BRAZO_L, ANTE_L, CABEZA, TRONCO]
		BANDEJA:
			return k in [BRAZO_L, BRAZO_R, ANTE_L, ANTE_R, CABEZA, TRONCO]
		_:
			return true


func _process_modification_with_delta(dt: float) -> void:
	dt = minf(dt, 0.05) * (_quien.tempo if is_instance_valid(_quien) else 1.0)   # con su tiempo parado, tambien se para la risa
	var esq := get_skeleton()
	_t += dt
	_queda -= dt
	if _queda <= 0.0 or (is_instance_valid(_quien) and (not _quien.en_pie() and not aunque_caiga or _quien.preso)):
		_meta = 0.0
	_peso = move_toward(_peso, _meta, dt / (_entra if _meta > 0.5 else _sale))
	if _peso <= 0.0 and _meta <= 0.0:
		postura = NADA
		if _gorro == null:
			queue_free()
			return
	if postura != NADA:
		_muelles(dt)
		_coloca(esq, smoothstep(0.0, 1.0, _peso))
	var cab := esq.get_bone_global_pose(_i[CABEZA])
	var mundo := esq.get_global_transform_interpolated()
	boca = mundo * (cab * Vector3(0.0, 0.055, 0.12))
	mano = mundo * esq.get_bone_global_pose(_h[ANTE_R]).origin
	colocado.emit()
	if _gorro != null:
		_gorro_t += dt
		var k := smoothstep(0.0, 0.12, _gorro_t) + 0.35 * sin(clampf(_gorro_t / 0.30, 0.0, 1.0) * PI)
		k *= 1.0 - smoothstep(_gorro_dura - 0.15, _gorro_dura, _gorro_t)
		var b := cab.basis.orthonormalized()
		_gorro.transform = Transform3D(b * Basis(Vector3.BACK, -0.20 + 0.10 * sin(_gorro_t * 9.0)) * Basis.from_scale(Vector3.ONE * maxf(k, 0.01)), cab.origin + b * Vector3(-0.03, 0.215, 0.0))
		if _gorro_t >= _gorro_dura:
			_gorro.queue_free()
			_gorro = null


func _muelles(dt: float) -> void:
	var pide := _pide()
	for k in CUANTOS:
		for paso in 2:   # a mitad de paso: con pocos fotogramas no se disparan
			_v[k] += ((pide[k] - _x[k]) * DURO - _v[k] * BLANDO) * dt * 0.5
			_x[k] += _v[k] * dt * 0.5


func _coloca(esq: Skeleton3D, w: float) -> void:
	if _gobierna(CADERA):
		var g := esq.get_bone_global_pose(_i[CADERA])
		# sentado y resbalando la altura es la que se pide; en lo demas se suma a la de la animacion
		var o := _x[CADERA] if postura in [SENTADO, RESBALA] else g.origin + _x[CADERA]
		var b := Basis.from_euler(_x[GIRO] * w)
		esq.set_bone_global_pose(_i[CADERA], Transform3D(b * g.basis, g.origin.lerp(o, w)))
	if _x[TRONCO] != Vector3.ZERO:
		_gira(esq, _i[TRONCO], _x[TRONCO] * w)
	for k: int in [MUSLO_L, MUSLO_R, GEMELO_L, GEMELO_R, PIE_L, PIE_R, BRAZO_L, BRAZO_R, ANTE_L, ANTE_R]:
		if _gobierna(k) and _x[k].length_squared() > 0.01:
			_hacia(esq, _i[k], _h[k], _x[k].normalized(), w)
	_gira(esq, _i[CABEZA], _x[CABEZA] * w)
	if postura == SOPLA:
		_mano_a_la_boca(esq, w)


func _gira(esq: Skeleton3D, h: int, grados: Vector3) -> void:
	var g := esq.get_bone_global_pose(h)
	esq.set_bone_global_pose(h, Transform3D(Basis.from_euler(grados) * g.basis, g.origin))


## Gira un hueso para que su hijo quede en esa direccion: vale para cualquier esqueleto
func _hacia(esq: Skeleton3D, h: int, hijo: int, d: Vector3, w: float) -> void:
	var g := esq.get_bone_global_pose(h)
	var ahora := esq.get_bone_global_pose(hijo).origin - g.origin
	if ahora.length_squared() < 1e-8:
		return
	var q := Quaternion.IDENTITY.slerp(Quaternion(ahora.normalized(), d), w)
	esq.set_bone_global_pose(h, Transform3D(Basis(q) * g.basis, g.origin))


func _mano_a_la_boca(esq: Skeleton3D, w: float) -> void:
	var cab := esq.get_bone_global_pose(_i[CABEZA])
	var meta := cab * Vector3(-0.03, 0.045, 0.20)
	var s := esq.get_bone_global_pose(_i[BRAZO_R]).origin
	var c := esq.get_bone_global_pose(_i[ANTE_R]).origin
	var a := s.distance_to(c)
	var b := c.distance_to(esq.get_bone_global_pose(_h[ANTE_R]).origin)
	var d := meta - s
	var l := clampf(d.length(), 0.05, (a + b) * 0.98)
	d = d.normalized()
	var lado := Vector3(-0.85, -0.45, 0.10)   # el codo, hacia fuera
	lado = (lado - d * lado.dot(d)).normalized()
	var x := (a * a + l * l - b * b) / (2.0 * l)
	var codo := s + d * x + lado * sqrt(maxf(0.0, a * a - x * x))
	_hacia(esq, _i[BRAZO_R], _i[ANTE_R], (codo - s).normalized(), w)
	_hacia(esq, _i[ANTE_R], _h[ANTE_R], (s + d * l - codo).normalized(), w)
