class_name IdoloDespierto
extends Node3D
## El dios despierto: su duenno flota con la mascara a la espalda y seis manos en rueda, tres a cada lado, encaja mejor los golpes, y de vez en cuando sale
## un puno del suelo debajo de cada rival. Es un nodo del personaje, no de la habilidad: los estados vuelven a su valor pase lo que pase
## (se acaba, cae, cambia de fruta o lo borran de golpe). Al terminar por su tiempo, la mascara cae de cara contra el suelo (IdoloCaida).

const DURA := 9.0
const ENCAJA := 0.4
const APLOMO := 0.25           ## tampoco se le mueve facilmente
const ALTURA := 1.2
const SUBE := 0.65             ## segundos en elevarse
const CADA := 1.2              ## entre una tanda de punos y la siguiente
const LEJOS := 12.0
const APRISA := 3.0            ## veces que corre la recarga de las otras habilidades
const ALEJA := 3.6
const DESHACE := 0.65

const MANOS := 3               ## a cada lado
const ABANICO := [0.93, 2.05, 2.66]   ## radianes desde lo alto: una junto a la cara y dos abajo. En medio, un hueco para ver al rival
const TALLA_MANO := 0.62
const RUEDA := [2.45, 2.10, 1.65]     ## metros del centro al medio de cada palma
const TALLA_MASCARA := 0.64

const AVISO := 0.36            ## segundos desde que el suelo se enciende hasta que sale el puno
const DANO := 20.0
const RADIO := 1.25
const ELEVA := 6.2
const ASOMA := 0.15            ## segundos antes de salir en que ya choca con otros ataques
const AGUANTA := 0.22
const HUNDE := 0.42
const TALLA_PUNO := 1.15
const CABEN := 8               ## punos a la vez

enum Fase { DESPIERTO, SE_VA }

var quien: Jugador
var fase := Fase.DESPIERTO
var queda := DURA
var _t := 0.0
var _tanda := CADA
var _alto := 0.0
var _antes := {}               ## estados del personaje antes de despertar
var _punos: Array = []         ## [donde, a quien, segundos, ya ha dado, ficha, giro, roto]
var _cierra := 0.0             ## las manos de la rueda aprietan el puno a la vez que salen los otros
var _oculta := 0.0             ## la mascara se retira mientras la usa la Mirada
var _sigue := Vector3.ZERO     ## la rueda va un poco detras: pesa
var _mira := 0.0
var _fin := 0.0
var _mascara: IdoloMascara
var _rueda: Array[MultiMeshInstance3D] = []   ## la derecha y la izquierda
var _suelo: MultiMeshInstance3D


static func pon(quien_: Jugador) -> IdoloDespierto:
	var g := IdoloDespierto.new()
	g.quien = quien_
	g.top_level = true
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g._antes = {"encaja": quien_.encaja, "aplomo": quien_.aplomo}
	g._alto = quien_.global_position.y
	g._sigue = quien_.global_position
	g._mira = quien_.rumbo
	g._monta()
	quien_.encaja = ENCAJA
	quien_.aplomo = APLOMO
	quien_.fruta_cambiada.connect(g.deshace)
	quien_.add_child(g)
	g.global_transform = Transform3D.IDENTITY
	g._coloca()
	return g


func _monta() -> void:
	_mascara = IdoloMascara.crea(TALLA_MASCARA)
	_mascara.suelta = 1.0
	add_child(_mascara)
	for derecha: bool in [true, false]:
		_rueda.append(_grupo(MANOS, derecha))
	_suelo = _grupo(CABEN, true)


func _grupo(cuantas: int, derecha: bool) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = IdoloMano.malla(derecha)
	m.instance_count = cuantas
	for i in cuantas:
		m.set_instance_color(i, Color.WHITE)
		m.set_instance_custom_data(i, Color(0.0, 1.0, 0.0, 0.0))
	m.visible_instance_count = 0
	m.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	n.multimesh = m
	n.material_override = IdoloMano.pintura()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)
	return n


# ---------------------------------------------------------------- lo que hace

func _physics_process(dt: float) -> void:
	if fase == Fase.SE_VA:
		return
	if not quien.en_pie():   # ha caido: se deshace sin golpe final
		deshace()
		return
	dt *= quien.tempo
	_t += dt
	queda -= dt
	_flota(dt)
	for t in quien.repertorio.fruta:
		if t.id != "despertar" and t.recarga > 0.0:
			t.recarga = maxf(0.0, t.recarga - (APRISA - 1.0) * dt)
	_tanda -= dt
	if _tanda <= 0.0 and queda > 0.5:
		_tanda += CADA
		_llama()
	_golpean(dt)
	if queda <= 0.0:
		_remata()


## En el aire mientras dure. Si lo encierran baja con su celda y luego vuelve a subir
func _flota(dt: float) -> void:
	var otra := quien.repertorio.en_marcha()
	if otra == null and quien._aire_meta == 0.0:
		quien.en_aire(true, "vuela")
	quien.camara.aleja = maxf(quien.camara.aleja, ALEJA)
	quien.camara.lado = minf(IdoloCamara.lado(quien), IdoloCamara.LADEA)   # en vertical, menos: si no, se corta una mano
	if quien.preso:
		_alto = quien.global_position.y
		return
	_alto = move_toward(_alto, ALTURA + 0.05 * sin(_t * 2.3), dt * ALTURA / SUBE)
	quien.global_position.y = _alto
	quien.velocity.y = 0.0


## Un puno por cada rival cercano: primero se enciende el suelo donde va a estar
func _llama() -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.oculto or _punos.size() >= CABEN:
			continue
		var d := e.global_position - quien.global_position
		d.y = 0.0
		if d.length() > LEJOS:
			continue
		var donde := e.global_position + e.velocity * Vector3(1.0, 0.0, 1.0) * AVISO * 0.7
		donde.y = 0.0
		var ficha := Choque.nuevo(quien, "despertar", Callable(), Choque.GOLPE)
		_punos.append([donde, e, 0.0, false, ficha, atan2(d.x, d.z) + randf_range(-0.5, 0.5), false])
		IdoloCascotes.rajas(quien.get_parent(), donde, RADIO, AVISO + AGUANTA)
	_cierra = 1.0


func _golpean(dt: float) -> void:
	for i in range(_punos.size() - 1, -1, -1):
		var p: Array = _punos[i]
		p[2] += dt
		var ficha: Choque.Ataque = p[4]
		if not p[3]:
			if p[2] > AVISO - ASOMA and ficha.vivo:
				ficha.disco(p[0], RADIO, 2.2)
			if p[2] >= AVISO:
				p[3] = true
				p[6] = not ficha.ahora()
				ficha.vivo = false
				_sale(p[0], p[6])
		elif p[2] > AVISO + AGUANTA + HUNDE:
			_punos.remove_at(i)


## El puno rompe el suelo. perdido: otro ataque lo ha parado y sale ya hecho pedazos
func _sale(donde: Vector3, perdido: bool) -> void:
	var mundo: Node3D = quien.get_parent()
	IdoloCascotes.salta(mundo, donde, 6, 0.55, 5.2, 0.27, 0.95)
	if perdido:
		return
	quien.camara.sacude(clampf(0.075 - quien.global_position.distance_to(donde) * 0.004, 0.02, 0.07), 0.3)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable or e.global_position.y > 2.0:
			continue
		var d := e.global_position - donde
		d.y = 0.0
		if d.length() > RADIO + e.radio * 0.5 or Barrera.detiene(get_tree(), quien.pecho(), e.pecho(), 0.0, quien) != null:
			continue
		e.recibe(DANO, d if d.length() > 0.05 else Vector3.BACK, 1.6)
		e.eleva(ELEVA)
		Efectos.chispas(mundo, donde + Vector3.UP * 0.8, Vector3.UP, IdoloCascotes.LAVA, 10)


## Se acaba su tiempo: la mascara crece y cae de cara sobre el rival que tenga mas a mano, o delante
func _remata() -> void:
	var e := quien.blanco(9.0)
	var hacia := Vector3(-sin(quien.camara.guinada), 0.0, -cos(quien.camara.guinada))
	var lejos := 4.2
	if e != null:
		var d := e.global_position - quien.global_position
		d.y = 0.0
		if d.length() > 0.5:
			hacia = d.normalized()
			lejos = maxf(3.4, d.length())
	IdoloCaida.lanza(quien, Vector3(quien.global_position.x, 0.0, quien.global_position.z) + hacia * lejos, hacia, _mascara.global_transform)
	_mascara.visible = false
	_acaba()


## Sin golpe final: cambia de fruta o ha caido
func deshace() -> void:
	if fase == Fase.DESPIERTO:
		_acaba()


## El personaje queda como estaba en este mismo instante; las manos tardan un poco mas en caerse a pedazos
func _acaba() -> void:
	fase = Fase.SE_VA
	_fin = 0.0
	_devuelve()


func _devuelve(de_golpe := false) -> void:
	if _antes.is_empty() or not is_instance_valid(quien):
		return
	quien.encaja = _antes["encaja"]
	quien.aplomo = _antes["aplomo"]
	_antes.clear()
	var otra := quien.repertorio.en_marcha()
	if de_golpe or otra == null or otra.id == "despertar":
		if not IdoloCamara.ocupada(quien):
			quien.camara.aleja = 0.0
			quien.camara.lado = 0.0
	else:
		IdoloCamara.sujeta(quien, 0.0, 0.0)   # vuelve cuando acabe la que esta en marcha
	if otra == null or otra.id != "plegaria":
		quien.en_aire(false)


func _exit_tree() -> void:
	_devuelve(true)


# ---------------------------------------------------------------- lo que se ve

func _process(dt: float) -> void:
	if fase == Fase.SE_VA:
		_fin += dt
		if _fin > DESHACE:
			queue_free()
			return
	_cierra = maxf(0.0, _cierra - dt / 0.75)
	var otra := quien.repertorio.en_marcha() if is_instance_valid(quien) else null
	_oculta = move_toward(_oculta, 1.0 if otra != null and otra.id == "mirada" else 0.0, dt * 5.0)
	if is_instance_valid(quien) and fase == Fase.DESPIERTO:
		var p := quien.get_global_transform_interpolated().origin
		_sigue = _sigue.lerp(p, 1.0 - exp(-9.0 * dt)) if _sigue.distance_to(p) < 6.0 else p
		_mira = lerp_angle(_mira, quien.rumbo, 1.0 - exp(-6.0 * dt))
	_coloca()


func _coloca() -> void:
	var frente := Vector3(sin(_mira), 0.0, cos(_mira))
	var derecha := frente.cross(Vector3.UP)
	var va := clampf(_fin / DESHACE, 0.0, 1.0) if fase == Fase.SE_VA else 0.0
	# el puno se cierra de golpe y se abre despacio
	var aprieta := smoothstep(0.0, 0.18, _cierra) * smoothstep(1.02, 0.80, _cierra) if _cierra < 1.0 else 0.0
	var centro := _sigue + Vector3.UP * 1.30 - frente * 0.55
	for l in 2:
		var s := 1.0 if l == 0 else -1.0
		_rueda[l].multimesh.visible_instance_count = MANOS
		for i in MANOS:
			var a: float = ABANICO[i] + 0.09 * sin(_t * 1.5 - i * 0.9)      # una ola que baja de mano en mano
			var fuera := Vector3.UP * cos(a) + derecha * s * sin(a)
			var nace := clampf((_t - 0.14 - 0.10 * i) / 0.22, 0.0, 1.0) if fase == Fase.DESPIERTO else 1.0
			var r: float = RUEDA[i] * (0.55 + 0.45 * smoothstep(0.0, 1.0, nace)) + 0.05 * sin(_t * 2.0 + i * 1.7) + 0.30 * aprieta + va * 0.5
			_rueda[l].multimesh.set_instance_transform(i, IdoloMano.en(centro + fuera * r, fuera, frente + fuera * 0.12, TALLA_MANO))
			_rueda[l].multimesh.set_instance_custom_data(i, Color(0.10 + 0.90 * aprieta, maxf(1.0 - nace, va), 0.0, 0.0))
	# la mascara, por encima de su cabeza
	if _mascara.visible or va == 0.0:
		var sube := smoothstep(0.0, 1.0, clampf(_t / 0.55, 0.0, 1.0))
		_mascara.transform = Transform3D(Basis(Vector3.UP, _mira) * Basis(Vector3.RIGHT, 0.10) * Basis().scaled(Vector3.ONE * TALLA_MASCARA), _sigue + Vector3.UP * (lerpf(0.4, 3.0, sube) + 0.05 * sin(_t * 1.9)) - frente * 0.95)
		_mascara.suelta = maxf(maxf(1.0 - clampf(_t / 0.42, 0.0, 1.0), _oculta), va)
		_mascara.parpado = clampf((_t - 0.50) / 0.14, 0.0, 1.0)
		_mascara.boca = 0.75 * aprieta
		_mascara.calor = 0.55 + 0.35 * aprieta
		_mascara.destello = 0.45 * maxf(0.0, 1.0 - absf(_t - 0.62) * 7.0)
	# los punos del suelo
	var n := 0
	for p: Array in _punos:
		if not p[3] or n >= CABEN:
			continue
		var t: float = p[2] - AVISO
		var sale := clampf(t / 0.09, 0.0, 1.0)
		sale = (1.0 - (1.0 - sale) * (1.0 - sale)) + 0.10 * sin(sale * PI)
		var baja := clampf((t - AGUANTA) / HUNDE, 0.0, 1.0)
		var y := lerpf(-2.0, 0.55, sale) - 2.6 * baja * baja
		_suelo.multimesh.set_instance_transform(n, IdoloMano.en((p[0] as Vector3) + Vector3.UP * y, Vector3.UP, Vector3(sin(p[5]), 0.0, cos(p[5])), TALLA_PUNO))
		_suelo.multimesh.set_instance_custom_data(n, Color(1.0, clampf(t / 0.35, 0.05, 1.0) if p[6] else 0.0, 0.0, 0.0))
		n += 1
	_suelo.multimesh.visible_instance_count = n
