class_name LunasOrbita
extends Node3D
## Las tres lunas que dan vueltas alrededor de quien lleva la fruta. Cuelgan de el: se van al cambiar de fruta o al caer.
## La que se lanza deja la orbita pequenna por una larga: sale de lado, dobla hacia el rival, le da y vuelve por el otro lado a su hueco.

const ORBITA := 1.22           ## metros hasta el centro de cada luna
const ALTURA := 1.05
const INCLINA := 0.34          ## radianes que se levanta el plano por el lado de alla
const SUYA := 0.20             ## y lo que se aparta de el la orbita de cada una
const GIRA := 3.2              ## radianes por segundo: una vuelta cada dos segundos
const TALLA: Array[float] = [0.23, 0.20, 0.25]
const ENCOGE := 0.32           ## parte de la talla que pierde al pasar entre la camara y el: si no, la perspectiva la hace enorme y tapa la pelea
const COLOR: Array[Color] = [PiezasOrbita.CREMA, PiezasOrbita.NARANJA, PiezasOrbita.COBALTO]
const PESO: Array[Color] = [PiezasOrbita.DE_CREMA, PiezasOrbita.DE_NARANJA, PiezasOrbita.DE_COBALTO]
const TARDA := 1.4             ## desde que sale hasta que vuelve a su hueco
const DANO := 9.0
const EMPUJE := 3.0
const ROCE := 4.0              ## dano de las que dan vueltas a quien se acerque
const EMPUJE_ROCE := 2.0
const CADA_ROCE := 54          ## pasos entre un roce y el siguiente al mismo rival
const REHACE := 1.5            ## segundos que tarda en rehacerse una luna rota
const CRECE := 0.30
const RASTRO := 32             ## pasos de camino que se recuerdan
const COLA := 1.35             ## radianes de orbita que ocupa la cola de las que dan vueltas

enum { GIRANDO, VA, VIENE, ROTA }


class Una:
	var i := 0
	var hace := 0
	var t := 0.0
	var fase := 0.0
	var crece := 0.0                 ## 0..1: talla
	var sitio := Vector3.ZERO
	var antes := Vector3.ZERO
	var luz := 0.0
	var giro := 0.0
	var eje := Vector3.UP
	var rastro := PackedVector3Array()
	# mientras esta fuera
	var dura := 0.4
	var sale := Vector3.ZERO
	var impulso := Vector3.ZERO
	var llega := Vector3.ZERO
	var punto := Vector3.ZERO
	var meta: Luchador
	var ficha: Choque.Ataque
	var tocados := {}
	var rendida := false             ## ha dado en una barrera: vuelve sin hacer nada


var quien: Jugador
var todas: Array[Una] = []
var abre := 1.0                      ## 1 su sitio; mas, la orbita se ensancha
var _giro := 0.0
var _cara := 0.0                     ## guinada con que se inclina el plano
var _lado := 1.0
var _guardadas := false
var _yendose := -1.0
var _roces := {}
var _bolas: MultiMeshInstance3D
var _cinta: CintaOrbita
static var _arco := PackedVector3Array()       ## la cola de una luna que da vueltas, de radio 1 y desde el angulo 0 hacia atras
static var _anchos := PackedFloat32Array()


static func pon(quien_: Jugador) -> LunasOrbita:
	var g := LunasOrbita.new()
	g.quien = quien_
	quien_.add_child(g)
	return g


func _ready() -> void:
	top_level = true
	transform = Transform3D()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_bolas = PiezasOrbita.copias(true, TALLA.size())
	_cinta = CintaOrbita.crea(COLOR)
	add_child(_cinta)
	add_child(_bolas)
	if _arco.is_empty():
		for i in CintaOrbita.PUNTOS:
			var s := float(i) / (CintaOrbita.PUNTOS - 1)
			_arco.append(Vector3(cos(COLA * s), 0.0, -sin(COLA * s)))
			_anchos.append(0.42 * (1.0 - s * s * (3.0 - 2.0 * s) * 0.55 - s * 0.45))
	for i in TALLA.size():
		var u := Una.new()
		u.i = i
		u.fase = TAU * i / TALLA.size()
		u.eje = Vector3(0.3 - 0.3 * i, 1.0, 0.25 * i).normalized()
		_bolas.multimesh.set_instance_color(i, PESO[i])
		todas.append(u)
	if quien != null:
		_cara = PiezasOrbita.guinada(self)
		for u in todas:
			_nace(u)


func _nace(u: Una) -> void:
	u.hace = GIRANDO
	u.t = 0.0
	u.crece = 0.0
	u.sitio = _hueco(u)
	u.antes = u.sitio
	u.rastro.clear()


func _centro() -> Vector3:
	return quien.global_position + Vector3.UP * ALTURA


func _en_plano(u: Una, a: float) -> Vector3:
	return PiezasOrbita.plano(_cara, INCLINA) * Basis(Vector3(cos(u.fase), 0.0, sin(u.fase)), SUYA) * Vector3(cos(a), 0.0, sin(a))


## Donde le toca estar ahora en la orbita
func _hueco(u: Una) -> Vector3:
	return _centro() + _en_plano(u, _giro + u.fase) * ORBITA * abre


func _tangente(u: Una) -> Vector3:
	return _en_plano(u, _giro + u.fase + PI * 0.5)


func hay_libre() -> bool:
	return _yendose < 0.0 and not _guardadas and todas.any(func(u: Una) -> bool: return u.hace == GIRANDO and u.crece > 0.85)


## En modo fisico se recogen; al volver a la fruta, salen otra vez
func guarda(si: bool) -> void:
	_guardadas = si


func yendose() -> bool:
	return _yendose >= 0.0


func deshace() -> void:
	if _yendose < 0.0:
		_yendose = 0.0
		for u in todas:
			if u.ficha != null:
				u.ficha.vivo = false


## Lanza la que mejor coge la curva hacia el rival, o hacia ese punto si no hay
func lanza(a: Luchador, hacia: Vector3) -> bool:
	var dir := PiezasOrbita.llano(hacia - _centro()).normalized()
	var mejor: Una = null
	var nota := -INF
	for u in todas:
		if u.hace == GIRANDO and u.crece > 0.85:
			var n := _tangente(u).dot(dir) + 0.4 * (u.sitio - _centro()).dot(dir)
			if n > nota:
				nota = n
				mejor = u
	if mejor == null:
		return false
	var u := mejor
	# sale por el lado en el que esta; si va por el medio, por el contrario al de la anterior
	var de_lado := Vector3.UP.cross(dir)
	var x := (u.sitio - _centro()).dot(de_lado)
	_lado = signf(x) if absf(x) > ORBITA * 0.45 else -_lado
	var lejos := maxf(PiezasOrbita.llano(hacia - u.sitio).length(), 2.4)
	u.hace = VA
	u.t = 0.0
	u.meta = a
	u.punto = hacia
	u.sale = u.sitio
	u.dura = clampf(0.18 + lejos * 0.030, 0.22, 0.48)
	u.impulso = (dir * 0.45 + de_lado * _lado * 1.35 + Vector3.UP * 0.30) * lejos + _tangente(u) * 1.6
	u.llega = (dir * 0.75 - de_lado * _lado * 1.15) * lejos
	u.tocados = {}
	u.rendida = false
	u.ficha = Choque.nuevo(quien, "satelite", _anula.bind(u.i))
	u.luz = 1.0
	return true


## Se ha roto contra otro ataque: se rehace al cabo de un rato en su orbita
func _anula(_punto: Vector3, _por: Choque.Ataque, i: int) -> void:
	_rompe(todas[i])


func _rompe(u: Una) -> void:
	TrozosOrbita.revienta(quien.get_parent(), u.sitio, 8, 3.4, TALLA[u.i] * 0.42, PESO[u.i])
	u.hace = ROTA
	u.t = 0.0
	u.crece = 0.0
	u.ficha.vivo = false
	u.rastro.clear()


func _vuelve(u: Una, impulso: Vector3) -> void:
	u.hace = VIENE
	u.dura = maxf(0.45, TARDA - u.t)
	u.t = 0.0
	u.sale = u.sitio
	u.impulso = impulso


func _physics_process(dt: float) -> void:
	if quien == null:
		return
	dt *= quien.tempo
	if _yendose >= 0.0:
		_yendose += dt
	_giro = fposmod(_giro + GIRA * dt, TAU)
	_cara = lerp_angle(_cara, PiezasOrbita.guinada(self), 1.0 - exp(-4.0 * dt))
	var fuera := _yendose >= 0.0 or _guardadas
	for u in todas:
		u.antes = u.sitio
		u.t += dt
		u.luz = maxf(0.0, u.luz - dt * 5.0)
		u.giro += dt * (2.0 if u.hace == GIRANDO else 9.0)
		if _yendose >= 0.0:
			u.crece = move_toward(u.crece, 0.0, dt / CRECE)
		match u.hace:
			GIRANDO:
				u.crece = move_toward(u.crece, 0.0 if fuera else 1.0, dt / CRECE)
				u.sitio = _hueco(u)
			VA:
				_va(u)
			VIENE:
				_viene(u)
			ROTA:
				u.sitio = _hueco(u)
				u.antes = u.sitio
				if u.t > REHACE and not fuera:
					_nace(u)
		if u.hace != ROTA:
			u.rastro.append(u.sitio)
			if u.rastro.size() > RASTRO:
				u.rastro.remove_at(0)
	if not fuera:
		_roza()
	if _yendose > CRECE:
		queue_free()


func _va(u: Una) -> void:
	if is_instance_valid(u.meta) and u.meta.en_pie() and not u.meta.intocable:
		u.punto = u.meta.pecho()
	var s := minf(1.0, u.t / u.dura)
	u.sitio = PiezasOrbita.curva(u.sale, u.impulso, u.punto, u.llega, s)
	if _choca(u):
		return
	if s >= 1.0:
		_vuelve(u, u.llega * 2.0)


func _viene(u: Una) -> void:
	var s := minf(1.0, u.t / u.dura)
	u.sitio = PiezasOrbita.curva(u.sale, u.impulso, _hueco(u), _tangente(u) * ORBITA * GIRA * u.dura, s)
	if _choca(u):
		return
	if s >= 1.0:
		u.hace = GIRANDO
		u.t = 0.0
		u.ficha.vivo = false


## Lo que encuentra en este paso: barreras, otros ataques y rivales. true: ya no sigue por donde iba
func _choca(u: Una) -> bool:
	if _yendose >= 0.0 or u.rendida:
		return false
	var a := u.antes
	var b := u.sitio
	var r := TALLA[u.i]
	if Barrera.detiene(get_tree(), a, b, r * 0.7, quien, 1.0, u.ficha) != null:
		u.sitio = a
		u.rendida = true
		u.ficha.vivo = false
		_vuelve(u, (a - b).normalized() * 4.0 + Vector3.UP * 2.0)
		return true
	u.ficha.tramo(a, b, r)
	for e in PiezasOrbita.rivales(quien, b, a.distance_to(b) + 1.2):
		if u.tocados.has(e):
			continue
		var pie := e.global_position
		var par := Geometry3D.get_closest_points_between_segments(a, b, pie + Vector3.UP * 0.2, pie + Vector3.UP * (e.alto - 0.1))
		if par[0].distance_to(par[1]) > e.radio + r:
			continue
		if not u.ficha.ahora():
			return true
		u.tocados[e] = true
		u.luz = 1.0
		var va := (b - a).normalized()
		e.recibe(DANO, va, EMPUJE)
		Efectos.chispas(quien.get_parent(), par[0] - va * 0.15, -va + Vector3.UP * 0.4, COLOR[u.i], 7)
		TrozosOrbita.revienta(quien.get_parent(), par[0] - va * 0.2, 4, 2.6, 0.085, PESO[u.i], -va * 1.2, 0.6)
		quien.camara.sacude(0.022, 0.18)
	return false


## Las que dan vueltas pegan a quien se arrime
func _roza() -> void:
	var cerca := PiezasOrbita.rivales(quien, quien.global_position, ORBITA * abre + 1.0)
	if cerca.is_empty():
		return
	var ahora := Engine.get_physics_frames()
	for u in todas:
		if u.hace != GIRANDO or u.crece < 1.0:
			continue
		for e in cerca:
			if ahora - int(_roces.get(e, -999)) < CADA_ROCE or PiezasOrbita.llano(e.global_position - u.sitio).length() > e.radio + TALLA[u.i] + 0.05:
				continue
			if u.sitio.y - TALLA[u.i] > e.global_position.y + e.alto or u.sitio.y + TALLA[u.i] < e.global_position.y:
				continue
			_roces[e] = ahora
			if Barrera.detiene(get_tree(), quien.pecho(), e.pecho(), 0.0, quien, 0.4) != null:
				continue
			u.luz = 1.0
			e.recibe(ROCE, (_tangente(u) * 0.6 + PiezasOrbita.llano(e.global_position - quien.global_position)), EMPUJE_ROCE)
			Efectos.chispas(quien.get_parent(), u.sitio, Vector3.UP, COLOR[u.i], 6)
	if _roces.size() > 12:
		_roces.clear()


func _process(_dt: float) -> void:
	if quien == null:
		return
	var f := Engine.get_physics_interpolation_fraction()
	var paso := get_physics_process_delta_time() * quien.tempo
	var mm := _bolas.multimesh
	var c := quien.get_global_transform_interpolated().origin + Vector3.UP * ALTURA
	var plano := PiezasOrbita.plano(_cara, INCLINA)
	var atras := Vector3(sin(_cara), 0.0, cos(_cara))
	for u in todas:
		# la que da vueltas va con el, y su cola tambien; la que esta fuera deja la cola por donde ha pasado
		var gira := u.hace == GIRANDO and u.t > 0.5
		var p := u.antes.lerp(u.sitio, f)
		var t := Transform3D()
		if gira:
			var a := _giro + u.fase - (1.0 - f) * GIRA * paso
			t = Transform3D((plano * Basis(Vector3(cos(u.fase), 0.0, sin(u.fase)), SUYA) * Basis(Vector3.UP, -a)) * (ORBITA * abre), c)
			p = t * Vector3.RIGHT
		var k := smoothstep(0.0, 1.0, u.crece)
		var radio := TALLA[u.i] * (1.0 - ENCOGE * smoothstep(-0.1, 1.0, (p - c).dot(atras) / ORBITA))
		var talla := radio * maxf(0.001, k + 0.22 * sin(k * PI) + 0.25 * u.luz * u.luz)
		var g := u.giro + f * paso * 2.0
		mm.set_instance_transform(u.i, Transform3D(Basis(u.eje, g).scaled_local(Vector3.ONE * talla), p))
		mm.set_instance_custom_data(u.i, Color(u.luz * 0.55, 0.0, 0.0, 0.0))
		if gira:
			_cinta.sigue(u.i, t, _arco, _anchos, radio * k)
			continue
		var n := u.rastro.size()
		var ancho := radio * (0.42 if u.hace == GIRANDO else 0.78) * k
		if n < 6 or k < 0.05:
			_cinta.apaga(u.i)
			continue
		_cinta.rastro(u.i, u.rastro, f, 1.15 if u.hace == GIRANDO else 1.25, ancho, 0.0, u.hace != GIRANDO)
	_cinta.sube()


## Copia quieta para compilar los sombreadores
static func muestra(padre: Node3D) -> void:
	var g := LunasOrbita.new()
	padre.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g._cinta.pon(0, 0, Vector3.ZERO, 0.01)
	g._cinta.pon(0, 1, Vector3.UP * 0.01, 0.01)
	g._cinta.sube()
