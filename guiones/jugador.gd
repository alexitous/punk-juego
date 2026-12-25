class_name Jugador
extends Luchador
## Personaje: se mueve segun el joystick, relativo a la camara, y mezcla reposo, paseo, trote y carrera sin patinar.

signal fruta_cambiada
signal cae                     ## lo han tumbado. Solo a quien es `mortal`; los rivales caen a su manera (Bot)

const CAMINA := 1.45
const TROTA := 4.6
const CORRE := 6.6
const ACELERA := 11.0
const FRENA := 17.0
const GIRO := 11.0
const A_FONDO := 1.6           ## parte del joystick con que corre todo lo que puede: entre A_TOPE y aqui va subiendo, para poder ir a medias
const DE_PRONTO := 1.3         ## al llegar a A_TOPE, como mucho tantas veces CORRE
const AL_TROTE := 1.75         ## con el dedo dentro del anillo, como mucho tantas veces TROTA: ahi se maneja igual corra lo que corra
const SE_LANZA := 1.1          ## segundos que tarda en ir a fondo quien lo lleva con el joystick: da tiempo a corregir

## Metros que avanza cada ciclo de dos pasos, medidos en las animaciones (personaje/punk.json).
var ciclo := {"walk": 1.02, "jog": 4.4, "sprint": 4.5}

var entrada: EntradaTactil
var camara: CamaraTercera
var seleccion: Seleccion
var rapidez := 0.0
var corrio := 0.0              ## lo mas que ha corrido desde la ultima vez que se pregunto (estado): lo miran las pruebas del navegador
var rumbo := 0.0
var repertorio := Repertorio.new()
var talentos: Talentos                ## lo que ha aprendido; null si nada
var progreso: Progreso                ## experiencia y partida: solo quien juega
var arsenal: Arsenal                  ## el sable y el fusil, si los lleva
var vida_base := 100.0                ## la que tiene a nivel 1 y sin talentos
var corpulencia := 1.0                ## para su puntuacion: 1, la vida y la pegada de un jugador que empieza
var impulso := 1.0                    ## lo que corre de mas un momento: tras esquivar, con Dejar el hueco
var piloto: Piloto                    ## el boton Auto: pelea por quien juega mientras lo tiene pulsado; null, si no hay
var pasos := 0.0                      ## los que lleva dados (Sonido.anda)
var velocidad := 1.0                  ## por cuanto multiplica lo que corre, lo que acelera y lo que gira: sale de sus estadisticas, hasta 10
var _presteza := 1.0
var _polvo: Polvareda                 ## el que levantan los pies; solo si puede correr mas que los demas
var _trazos: Trazos                   ## y los que deja en el aire

## huesos que obedecen a la postura de la barrera mientras las piernas andan
const ARRIBA := ["spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]

## animaciones que se lanzan una vez; las de CINTURA solo mueven de cintura para arriba y dejan andar
const GESTOS := ["golpe1", "golpe2", "tajo1", "tajo2", "tajo3", "lanza", "tira", "gancho", "planta", "mazazo", "rueda", "dispara", "salto", "aterriza", "dano"]
const CINTURA := ["dano", "lanza", "dispara", "tira"]

var vuelco := 0.0            ## inclinacion del modelo hacia delante, en radianes; la ponen las habilidades

var _modelo: Node3D
var _arbol: AnimationTree
var _muelles: SpringBoneSimulator3D
var transforma := Transforma.new()   ## partes del cuerpo convertidas en armas
var apunta := NAN                     ## si tiene valor, mira hacia ese angulo aunque ande hacia otro lado
var vuelta := 0.0                     ## giro del modelo sobre si mismo, en radianes; lo ponen las habilidades
var _sentido := Vector3.BACK
var _atras := false
var _inclina := 0.0
var _tiempo := 0.0
var _postura := 0.0
var _postura_meta := 0.0
var _aire := 0.0
var _aire_meta := 0.0
var _sin_dano := 99.0
var _encarar := NAN
var _pinturas: Array[ShaderMaterial] = []
var _destello := 0.0
var _avisado := -9999

# lo que le hacen los rivales
var aguante := 0.6             ## parte de los aturdimientos que le llega: al jugador no se le deja vendido tanto rato
var regenera := 14.0           ## vida por segundo tras un rato sin recibir golpes
var pesa := {}                 ## id de ataque -> por cuanto se multiplica lo que quita. Solo la gastan los duenos (Dueno)
var suelto_hace := 99.0        ## segundos desde que salio del ultimo encierro
var lanzo_hace := 99.0         ## segundos desde que uso una habilidad
var _aturdido := 0.0           ## segundos que le quedan sin poder moverse ni atacar
var _sube := 0.0               ## velocidad hacia arriba que le acaban de dar
var mortal := false            ## se le puede tumbar (Derrota). Entrenando y en las pruebas, no: se queda con un punto de vida
var _caido_t := -1.0           ## segundos desde que cayo; -1, en pie
var _cae_hacia := -1.0
var _chafado := 0.0            ## segundos que sigue aplastado
var _deforme := false          ## el modelo no tiene su talla: hay que devolversela
var _tempo_visto := 1.0
var _encogido := false         ## agachado porque el techo de su encierro no le deja estar de pie
var _de_talento := {}          ## id -> tecnica que le ha dado un talento: siempre la misma, para que no pierda su recarga
var _fruta_vista := ""
var _ritmos := {}              ## gesto -> a que velocidad va, si no es la suya
var de_viaje := false          ## entre isla e isla: ni habilidades, ni experiencia, ni boton Auto
var _propios: Array[Node] = []  ## lo que cuelga de el siempre; lo demas se lo han puesto las habilidades


func _ready() -> void:
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.32
	capsula.height = 1.8
	forma.shape = capsula
	forma.position.y = 0.9
	add_child(forma)
	floor_snap_length = 0.3
	collision_layer = 2
	collision_mask = 1
	repertorio.fisico = [Combo.new()]
	repertorio.come("panal")
	repertorio.modo = Repertorio.Modo.FRUTA
	_carga_modelo()
	add_child(_modelo)
	_lee_ciclos()
	_prepara_animacion()
	_prepara_muelles()
	_modelo.find_children("*", "Skeleton3D", true, false)[0].add_child(transforma)
	_propios.assign(get_children())
	if talentos != null:
		_con_talentos.call_deferred()


func _carga_modelo() -> void:
	_modelo = load("res://personaje/punk.glb").instantiate()
	_pinturas = Aspecto.aplica(_modelo)


func _lee_ciclos() -> void:
	var t := FileAccess.get_file_as_string("res://personaje/punk.json")
	var d: Variant = JSON.parse_string(t) if t != "" else null
	if d is Dictionary:
		for k: String in ciclo:
			if d.has(k) and float(d[k].get("avance_ciclo", 0.0)) > 0.3:
				ciclo[k] = float(d[k]["avance_ciclo"])


func _prepara_animacion() -> void:
	var repro: AnimationPlayer = _modelo.find_children("*", "AnimationPlayer", true, false)[0]
	for n in repro.get_animation_list():
		repro.get_animation(n).loop_mode = Animation.LOOP_NONE if n in GESTOS else Animation.LOOP_LINEAR
	# paseo, trote y carrera duran un segundo exacto y empiezan con el mismo pie: se mezclan en fase
	var marcha := AnimationNodeBlendSpace1D.new()
	marcha.min_space = 0.0
	marcha.max_space = CORRE
	marcha.sync_mode = AnimationNodeBlendSpace1D.SYNC_MODE_INDEPENDENT
	for par in [["walk", CAMINA], ["jog", TROTA], ["sprint", CORRE]]:
		var a := AnimationNodeAnimation.new()
		a.animation = par[0]
		marcha.add_blend_point(a, par[1], -1, par[0])
	var reposo := AnimationNodeAnimation.new()
	reposo.animation = "idle"
	var arbol := AnimationNodeBlendTree.new()
	arbol.add_node("reposo", reposo)
	arbol.add_node("marcha", marcha)
	arbol.add_node("ritmo", AnimationNodeTimeScale.new())
	arbol.add_node("mezcla", AnimationNodeBlend2.new())
	arbol.connect_node("ritmo", 0, "marcha")
	arbol.connect_node("mezcla", 0, "reposo")
	arbol.connect_node("mezcla", 1, "ritmo")
	# encima de la marcha: la postura de la barrera (solo de cintura para arriba), los golpes y el dano
	var brazos: Array[NodePath] = []
	var toma := repro.get_animation("idle")
	for i in toma.get_track_count():
		if String(toma.track_get_path(i).get_concatenated_subnames()) in ARRIBA:
			brazos.append(toma.track_get_path(i))
	var guardia := AnimationNodeAnimation.new()
	guardia.animation = "guardia"
	var postura_ := AnimationNodeBlend2.new()
	postura_.filter_enabled = true
	for p in brazos:
		postura_.set_filter_path(p, true)
	arbol.add_node("guardia", guardia)
	arbol.add_node("postura", postura_)
	arbol.connect_node("postura", 0, "mezcla")
	arbol.connect_node("postura", 1, "guardia")
	var ultimo := "postura"
	# en el aire: el cuerpo entero
	var vuela := AnimationNodeAnimation.new()
	vuela.animation = "vuela"
	arbol.add_node("vuela", vuela)
	arbol.add_node("aire", AnimationNodeBlend2.new())
	arbol.connect_node("aire", 0, ultimo)
	arbol.connect_node("aire", 1, "vuela")
	ultimo = "aire"
	for n: String in GESTOS:
		var a := AnimationNodeAnimation.new()
		a.animation = n
		var u := AnimationNodeOneShot.new()
		u.fadein_time = 0.06
		u.fadeout_time = 0.18
		if n in CINTURA:
			u.filter_enabled = true
			for p in brazos:
				u.set_filter_path(p, true)
		arbol.add_node(n, a)
		arbol.add_node("toma_" + n, u)
		arbol.connect_node("toma_" + n, 0, ultimo)
		arbol.connect_node("toma_" + n, 1, n)
		ultimo = "toma_" + n
	arbol.connect_node("output", 0, ultimo)
	_arbol = AnimationTree.new()
	_arbol.tree_root = arbol
	repro.get_parent().add_child(_arbol)
	_arbol.anim_player = _arbol.get_path_to(repro)
	_arbol.active = true


func _prepara_muelles() -> void:
	# las colas del panuelo cuelgan de cadenas de huesos con muelle
	var esq: Skeleton3D = _modelo.find_children("*", "Skeleton3D", true, false)[0]
	if esq.find_bone("cola_a_1") < 0:
		return
	_muelles = SpringBoneSimulator3D.new()
	esq.add_child(_muelles)
	_muelles.setting_count = 2
	for i in 2:
		var t: String = ["a", "b"][i]
		_muelles.set_root_bone_name(i, "cola_%s_1" % t)
		_muelles.set_end_bone_name(i, "cola_%s_4" % t)
		_muelles.set_extend_end_bone(i, true)
		_muelles.set_end_bone_length(i, 0.05)
		_muelles.set_stiffness(i, 1.1)
		_muelles.set_drag(i, 0.32)
		_muelles.set_gravity(i, 0.55)
		_muelles.set_radius(i, 0.02)


func _physics_process(dt: float) -> void:
	dt *= tempo   # su propio tiempo: lento en un remanso, parado en una pausa
	a_salvo = maxf(0.0, a_salvo - dt)
	if _caido_t >= 0.0 and mortal:
		_va_al_suelo(dt)
	if piloto != null and not de_viaje:
		piloto.paso(dt)
	if dotes != null:
		dotes.paso(dt)
	if progreso != null and not de_viaje:
		progreso.paso(dt)
	_aturdido = maxf(0.0, _aturdido - dt)
	suelto_hace = 0.0 if preso else suelto_hace + dt
	lanzo_hace = 0.0 if repertorio.en_marcha() != null else lanzo_hace + dt
	var v := entrada.vector if entrada and puede_actuar() else Vector2.ZERO
	var m := v.length()
	var meta := 0.0
	if m >= EntradaTactil.A_TOPE:
		meta = CORRE * lerpf(minf(velocidad, DE_PRONTO), velocidad, clampf((m - EntradaTactil.A_TOPE) / (A_FONDO - EntradaTactil.A_TOPE), 0.0, 1.0))
	elif m >= 0.55:
		meta = remap(minf(m, 1.0), 0.55, 1.0, CAMINA, trota())
	elif m > 0.0:
		meta = remap(m, EntradaTactil.MUERTA, 0.55, 0.8, CAMINA)
	if piloto != null and piloto.lleva_los_pies():      # sabe a cuanto quiere ir: no pasa por el joystick
		meta = piloto.mps
	var marcha := repertorio.en_marcha()
	if marcha != null:
		meta = minf(meta, trota()) * marcha.paso()
	meta *= freno() * impulso
	var giro := 0.0
	if not is_nan(apunta):
		if m > 0.0:
			var va := lerp_angle(atan2(_sentido.x, _sentido.z), atan2(v.x, v.y) + camara.guinada, 1.0 - exp(-12.0 * dt))
			_sentido = Vector3(sin(va), 0.0, cos(va))
		rumbo = lerp_angle(rumbo, apunta, 1.0 - exp(-14.0 * dt))
		_atras = _sentido.dot(Vector3(sin(rumbo), 0.0, cos(rumbo))) < -0.25
	elif not is_nan(_encarar):
		# al golpear se gira hacia el enemigo aunque el joystick diga otra cosa
		rumbo = lerp_angle(rumbo, _encarar, 1.0 - exp(-22.0 * dt))
		if marcha == null:
			_encarar = NAN
	elif m > 0.0:
		var dir := Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, camara.guinada)
		var quiere := atan2(dir.x, dir.z)
		var falta := wrapf(quiere - rumbo, -PI, PI)
		# en un giro brusco primero frena y luego sale
		meta *= clampf(0.55 + 0.6 * cos(falta), 0.12, 1.0)
		giro = clampf(falta * GIRO, -9.0, 9.0) * sqrt(velocidad)
		rumbo = wrapf(rumbo + giro * dt, -PI, PI)
	if is_nan(apunta):
		_sentido = Vector3(sin(rumbo), 0.0, cos(rumbo))
		_atras = false
	rapidez = move_toward(rapidez, meta, (_acelera() if meta > rapidez else FRENA * velocidad) * dt)
	corrio = maxf(corrio, rapidez)
	_frena_empuje(dt)
	velocity.x = _sentido.x * rapidez + empuje.x
	velocity.z = _sentido.z * rapidez + empuje.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVEDAD * dt
	if _sube > 0.0:
		velocity.y = _sube
		_sube = 0.0
	if preso:
		rapidez = 0.0
		empuje = Vector3.ZERO
		velocity = Vector3(0.0, clampf(velocity.y, -4.0, 0.0), 0.0)
	elif marcha != null and dt > 0.0:   # con su tiempo parado, muchas habilidades dividirian entre cero
		velocity = marcha.mueve(self, velocity, dt)
	if rapidez > Destrozos.ARROLLA and Destrozos.actual != null and marcha == null and dt > 0.0:
		if Destrozos.actual.arrolla(self, velocity, dt) > 0:
			camara.sacude(0.03, 0.14)
	var suya := velocity
	velocity = suya * tempo
	move_and_slide()
	if tempo != 1.0:
		velocity = suya
	_forma(dt)
	rotation.y = rumbo
	_inclina = lerpf(_inclina, clampf(-giro * rapidez * 0.012, -0.22, 0.22), 1.0 - exp(-8.0 * dt))
	_modelo.rotation.z = _inclina
	_modelo.rotation.x = vuelco
	_modelo.rotation.y = vuelta
	camara.acompana(clampf(v.x, -1.0, 1.0) if piloto == null or not piloto.puesto else 0.0, minf(rapidez, CORRE) / TROTA, dt)
	if not de_viaje:
		for t in repertorio.todas():
			Autoria.pon(self, t.rama, t.id)
			t.sigue(self, dt if piloto == null or not t.activa else dt * piloto.cola(t))
		Autoria.quita()
		if piloto != null:
			piloto.acaba_paso()
	if _polvo != null:      # corre mas que cualquiera: que se note
		camara.lanzado = clampf(log(maxf(rapidez / CORRE, 1.0)) / log(10.0), 0.0, 1.0)      # el doble ya se nota; diez veces, tres veces mas que el doble
		camara.suelta = piloto != null and piloto.puesto
		_polvo.levanta(rapidez / CORRE, is_on_floor() and _modelo.visible)
		_trazos.corre(camara.lanzado if rapidez > CORRE * Trazos.DESDE and _modelo.visible else 0.0)
	if arsenal != null and not (self is Marine or self is Cabo):      # ellos llevan siempre la suya
		arsenal.con_la_postura(dt)
	_sin_dano += dt
	if _sin_dano > 2.5 and en_pie():
		vida = minf(vida_maxima, vida + (regenera if dotes == null else regenera * vida_maxima / vida_base) * dt)
	_anima(dt)


## Al trote solo le llega la mitad de lo que corre de mas, y hasta un tope: con el joystick a medias tiene que poder ir despacio
func trota() -> float:
	return TROTA * minf(1.0 + 0.5 * (velocidad - 1.0), AL_TROTE)


## Lo que gana en un segundo. Llevado a mano, de ahi para arriba va cogiendo carrera: si saliera disparado no habria quien lo parase. Con el boton Auto,
## los rivales y quien acaba de esquivar con Dejar el hueco, todo de golpe
func _acelera() -> float:
	var pronto := CORRE * minf(velocidad, DE_PRONTO)
	if impulso > 1.0:
		return ACELERA * maxf(velocidad, 2.25)
	if self is Bot or rapidez < pronto or piloto != null and piloto.puesto:
		return ACELERA * velocidad
	return maxf(ACELERA, (CORRE * velocidad - pronto) / SE_LANZA)


## Ni preso, ni aturdido, ni con el tiempo parado
func puede_actuar() -> bool:
	return en_pie() and not preso and _aturdido <= 0.0 and tempo > 0.0


## Le cortan lo que estuviera haciendo, como si levantara el dedo del boton
func _corta() -> void:
	var t := repertorio.en_marcha()
	if t != null:
		t.suelta(self)


func aturde(dura: float) -> void:
	if preso or intocable or not en_pie():
		return
	if dotes != null:
		dura *= dotes.aturdible()
		if dura <= 0.02:
			return
	_aturdido = maxf(_aturdido, dura * aguante)
	_corta()
	gesto("dano")


func eleva(v: float) -> void:
	if preso or intocable or aplomo <= 0.0 or (dotes != null and dotes.firme() <= 0.0):
		return
	_sube = v * aplomo
	global_position.y += 0.03
	_aturdido = maxf(_aturdido, 0.45 * aguante)
	_corta()


func apartado(_barrera: Barrera, direccion: Vector3, de_golpe: bool) -> void:
	if not de_golpe or preso or intocable or not en_pie():
		return
	empuje = direccion * 6.5
	_aturdido = maxf(_aturdido, 0.4 * aguante)
	_corta()
	gesto("dano")


func chafa(talla: Vector3, dura: float) -> void:
	_modelo.scale = talla
	_chafado = dura
	_deforme = true


func _al_encerrar() -> void:
	if preso:
		_corta()
		gesto("dano")
		return
	techo = INF
	_estira()


## Se levanta si estaba agachado bajo un techo. Se apunta aparte porque hay habilidades que quitan el techo antes que el encierro
func _estira() -> void:
	if _encogido:
		_encogido = false
		en_aire(false)


## Preso bajo un techo que baja: se agacha y, si ya no cabe, se chafa. Al salir recupera su talla
func _forma(dt: float) -> void:
	_chafado = maxf(0.0, _chafado - dt)
	if preso and techo < alto:
		var cabe := clampf(techo / 0.80, 0.5, 1.0)
		en_aire(true, "agacha")
		_encogido = true
		_modelo.scale = Vector3(cabe, clampf(techo / 1.15, 0.25, 1.0), cabe)
		_deforme = true
		return
	_estira()
	if _deforme and not preso and _chafado <= 0.0:
		_modelo.scale = _modelo.scale.move_toward(Vector3.ONE, dt * 5.0)
		_deforme = _modelo.scale != Vector3.ONE


## Postura de brazos que se mantiene mientras las piernas andan: "guardia" (las dos manos al frente), "apunta" (brazo extendido),
## "empuja" (manos por delante a la altura de la cabeza), "alza" (una mano delante, como con un farol), "invoca" (brazos al cielo) o "cruz"
func postura(si: bool, aleja := 2.7, toma := "guardia") -> void:
	if si:
		_toma("guardia", toma)
	_postura_meta = 1.0 if si else 0.0
	camara.aleja = aleja if si else 0.0


## Lanza una animacion de GESTOS, mas deprisa si se le dice
func gesto(toma: String, ritmo := 1.0) -> void:
	Sonido.gesto(self, toma)
	if arsenal != null:
		toma = arsenal.traduce(toma)
		if toma == "":
			return
	if not is_equal_approx(_ritmos.get(toma, 1.0), ritmo):      # el mismo nodo lo usan otras habilidades: cada una lo pone al suyo
		_ritmos[toma] = ritmo
		var a := (_arbol.tree_root as AnimationNodeBlendTree).get_node(toma) as AnimationNodeAnimation
		a.use_custom_timeline = true
		a.stretch_time_scale = true
		a.timeline_length = (_arbol.get_node(_arbol.anim_player) as AnimationPlayer).get_animation(a.animation).length / ritmo
	_arbol.set("parameters/toma_%s/request" % toma, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## Corta un gesto a medias, con un fundido corto
func deja_gesto(toma: String) -> void:
	_arbol.set("parameters/toma_%s/request" % toma, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func _toma(nodo: String, toma: String) -> void:
	((_arbol.tree_root as AnimationNodeBlendTree).get_node(nodo) as AnimationNodeAnimation).animation = toma


## Pose de cuerpo entero que se mantiene: "vuela", "agacha", "invoca" o "cruz"
func en_aire(si: bool, toma := "vuela") -> void:
	if si:
		_toma("vuela", toma)
	_aire_meta = 1.0 if si else 0.0


## A quien va dirigida una habilidad: el seleccionado o, si no hay, el que este delante y mas cerca. null si no hay nadie
func blanco(alcance: float, cono := 0.5) -> Luchador:
	var s := seleccion.objetivo(alcance) if seleccion else null
	if s != null:
		return s
	var mejor: Luchador = null
	var nota := 1e9
	var frente := Vector3(-sin(camara.guinada), 0.0, -cos(camara.guinada))
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == self or e.bando == bando or not e.en_pie():
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		if d.length() < alcance and d.normalized().dot(frente) > cono and d.length() < nota:
			nota = d.length()
			mejor = e
	return mejor


## Texto corto sobre su cabeza: por que no ha salido una habilidad. No se repite mientras dura el anterior
func avisa(que: String) -> void:
	if marcador and Engine.get_physics_frames() - _avisado > 42:
		_avisado = Engine.get_physics_frames()
		marcador.texto(global_position + Vector3.UP * (alto + 0.2), que, Color(0.78, 0.27, 0.16))


## Cambia de fruta (solo en el entrenamiento)
func come(id: String) -> bool:
	if repertorio.en_marcha() != null:
		return false
	if piloto != null:
		piloto.olvida()
	repertorio.come(id)
	fruta_cambiada.emit()
	return true


## Como nuevo: sin nada de lo que le hubieran puesto las habilidades, suyas o ajenas
func _limpia() -> void:
	for n in get_children():
		if not n in _propios:
			n.queue_free()
	for h: String in transforma._partes.keys():
		transforma.quita(h)
	preso = false
	intocable = false
	oculto = false
	retiene = false
	retenido = 0.0
	encaja = 1.0
	aplomo = 1.0
	techo = INF
	_encogido = false
	empuje = Vector3.ZERO
	velocity = Vector3.ZERO
	apunta = NAN
	_encarar = NAN
	vuelco = 0.0
	vuelta = 0.0
	_aturdido = 0.0
	_freno_t = 0.0
	_flojo_t = 0.0
	_flojo = 1.0
	_caido_t = -1.0
	if dotes != null:
		dotes.limpia()
	_modelo.position = Vector3.ZERO
	postura(false)
	en_aire(false)
	esconde(false)


## Se va de esta isla: suelta lo que tenga entre manos, se quita lo que lleve puesto y descansa. Las dotes vuelven al desembarcar (`_con_talentos`)
func se_embarca() -> void:
	de_viaje = true
	if piloto != null:
		piloto.suelta()
	for t in repertorio.todas():
		if t.activa:
			t.suelta(self)
		t.deja()
		t.activa = false
		t.recarga = 0.0
	Autoria.quita()
	_limpia()
	if arsenal != null:
		arsenal.limpia()
	if dotes != null:
		dotes.deja()
		dotes = null
	tempo = 1.0
	rapidez = 0.0
	_sube = 0.0
	_chafado = 0.0
	_sin_dano = 99.0
	vida = vida_maxima
	if progreso != null:
		progreso.escribe()


## Pone el pie en ese sitio, mirando hacia ahi y con la camara a su espalda
func desembarca(donde: Vector3, hacia: float) -> void:
	de_viaje = false
	global_position = donde
	velocity = Vector3.ZERO
	rumbo = hacia
	rotation.y = hacia
	reset_physics_interpolation()
	camara.guinada = wrapf(hacia + PI, -PI, PI)
	_con_talentos()
	camara.coloca()


## Hace desaparecer el cuerpo y su sombra (bajo el suelo, convertido en otra cosa)
func esconde(si: bool) -> void:
	_modelo.visible = not si


## Se vuelve hacia el enemigo en pie mas cercano, si hay alguno a esa distancia
func encara(hasta: float) -> void:
	var mejor := hasta
	_encarar = rumbo
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == self or e.bando == bando or not e.en_pie():
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		if d.length() < mejor:
			mejor = d.length()
			_encarar = atan2(d.x, d.z)


## Echa el cuerpo hacia ese lado; el mismo se endereza
func ladea(hacia: Vector3) -> void:
	_inclina = -0.75 * signf(hacia.dot(global_basis.x))


func golpea(toma: String, ritmo := 1.0) -> void:
	gesto(toma, ritmo)
	empuje += Vector3(sin(_encarar), 0.0, cos(_encarar)) * 2.2


# ---------------------------------------------------------------- talentos

## Le da esos talentos, o se los quita con null. Desde entonces hace caso de lo que se aprenda
func pon_talentos(t: Talentos) -> void:
	if talentos != null and talentos.cambia.is_connected(_con_talentos):
		talentos.cambia.disconnect(_con_talentos)
	if t != talentos and dotes != null:
		dotes.deja()
		dotes = null
	talentos = t
	if t != null:
		t.cambia.connect(_con_talentos)
	_con_talentos()


## Lo que ha aprendido, puesto en el personaje: vida, temple, habilidades y armas. Sin nada aprendido se queda como si no existieran
func _con_talentos() -> void:
	if not is_node_ready():      # se pondran al entrar en la escena
		return
	var nada := talentos == null or talentos.vacio()
	if nada:
		if dotes != null:
			dotes.deja()
		dotes = null
	elif dotes == null:
		dotes = Dotes.new(self, talentos)
	else:
		dotes.relee()
	temple = 0 if nada else clampi(roundi(talentos.v("temple")), 0, 10)
	var parte := vida / vida_maxima
	vida_maxima = vida_base if nada else roundf(vida_base * talentos.cuerpo.veces(Estadisticas.VIDA) * (1.0 + talentos.v("vida")))
	velocidad = 1.0 if nada else talentos.cuerpo.veces(Estadisticas.VELOCIDAD) * (1.0 + talentos.v("ligero"))
	_presteza = 1.0 if nada else talentos.cuerpo.presteza()
	_prepara_carrera()
	vida = vida_maxima * parte
	_pon_posturas()
	cambia_poderio()


## Lo que se ve cuando corre mas que cualquiera. Los nodos se cuelgan una sola vez, al ganar velocidad y no en plena carrera
func _prepara_carrera() -> void:
	if velocidad > Polvareda.DESDE and _polvo == null and not self is Bot:
		_polvo = Polvareda.new()
		add_child(_polvo)
		_trazos = Trazos.new(self)
		add_child(_trazos)
		_propios.append_array([_polvo, _trazos])


## Las habilidades de los talentos: unas van con los golpes fisicos y otras traen su propia postura
func _pon_posturas() -> void:
	var estaba := repertorio.postura()
	var antes := _de_talento.keys()
	var siguen := []
	var nuevas: Array[Dictionary] = []
	for r: Script in Ramas.TODAS:
		var suyas: Array[Tecnica] = []
		for id: String in r.TECNICAS:
			if talentos != null and talentos.tiene(id):
				if not _de_talento.has(id):
					_de_talento[id] = r.tecnica(id)
				suyas.append(_de_talento[id])
				siguen.append(id)
		if r.POSTURA.is_empty():
			continue
		if r.POSTURA["id"] == "fisico":
			if repertorio.fisico and repertorio.fisico[0] is Combo:      # con Sin tocar los punnetazos llegan lejos, y un rival tiene que saberlo (Tacticas)
				repertorio.fisico[0].id = "golpelejos" if talentos != null and talentos.tiene("distancia") else "golpe"
			if suyas or repertorio.fisico.size() > 1 and repertorio.fisico[0] is Combo:
				var golpes: Array[Tecnica] = [repertorio.fisico[0]]
				repertorio.fisico = golpes + suyas
		elif suyas:
			nuevas.append({"id": r.POSTURA["id"], "nombre": r.POSTURA["nombre"], "color": r.COLOR, "activa": r.ACTIVA, "tecnicas": suyas})
	for id: String in antes:
		if not id in siguen:
			var t: Tecnica = _de_talento[id]
			t.suelta(self)
			t.deja()
			t.activa = false
			_de_talento.erase(id)
	if nuevas and arsenal == null:
		arsenal = Arsenal.new(self)
		arsenal.prepara()
	repertorio.posturas = nuevas
	for m in repertorio.modos():
		repertorio.modo = m
		if repertorio.postura() == estaba:
			return
	repertorio.modo = Repertorio.Modo.FRUTA if repertorio.tiene_fruta() else Repertorio.Modo.FISICO


func tecnica(id: String) -> Tecnica:
	for t in repertorio.todas():
		if t.id == id:
			return t
	return null


## Lleva ahora mismo esa arma en la mano (Arsenal.SABLE, Arsenal.FUSIL)
func empunna(que: int) -> bool:
	return arsenal != null and arsenal.arma == que


## El golpe que esta dando es el tercer tajo de la cadena
func lanza_tercero() -> bool:
	var s := tecnica("sable") as TecnicaSable
	return s != null and s.va_por() == 2


func prisa(t: Tecnica) -> float:
	return (dotes.prisa(t) if dotes != null else 1.0) * presteza()


## Lo deprisa que pega, apunta y recarga
func presteza() -> float:
	return _presteza


func ha_encajado(quita: float) -> void:
	if progreso != null:
		progreso.por_encajar(quita)


func ha_dado(a: Luchador, quita: float, rama: StringName, id: String) -> void:
	if progreso != null:
		progreso.por_dano(a, quita, rama)
	if dotes != null:
		dotes.ha_dado(a, quita, rama, id)


## Un ataque suyo se ha encontrado con el de otro. gana: null si se han anulado los dos
func ha_chocado(suyo: Choque.Ataque, otro: Choque.Ataque, gana: Choque.Ataque) -> void:
	if gana == suyo and progreso != null and is_instance_valid(otro.quien):
		progreso.por_choque(otro.quien)
	if dotes != null:
		dotes.ha_chocado(suyo.id, suyo.rama, gana == suyo)


## Su puntuacion cambia tambien al comer otra fruta, y hay quien se la da sin avisar
func poderio() -> int:
	if _fruta_vista != repertorio.id_fruta:
		_fruta_vista = repertorio.id_fruta
		_poderio = 0
	return super()


func ficha() -> FichaPoder:
	var f := FichaPoder.new()
	f.corpulencia = corpulencia
	f.fruta = Frutas.PODER.get(repertorio.id_fruta, 0)
	if talentos != null:
		f.nivel = talentos.nivel
		for r: Script in Ramas.TODAS:
			f.ramas[r.ID] = talentos.maestria(r)
	return f


# ---------------------------------------------------------------- golpes que recibe

## Un golpe que quite esta parte de la vida le quita la punteria
const DESCOLOCA := 0.08


## Con el fusil en la cara, un golpe de verdad le hace perder el tiro
func _descoloca(cantidad: float) -> void:
	if arsenal != null and arsenal.encarado and talentos != null and cantidad >= vida_maxima * DESCOLOCA and not talentos.tiene("enmarcha"):
		var f := tecnica("fusil") as TecnicaFusil
		if f != null:
			f.falla(self)


## En el entrenamiento no se muere: se queda con un hilo de vida y se recupera
func _al_recibir(cantidad: float) -> void:
	_descoloca(cantidad)
	_sin_dano = 0.0
	_destello = 1.0
	gesto("dano")
	if mortal and vida <= 0.0:
		_se_desploma()
		if piloto != null:
			piloto.suelta()
		_corta()
		cae.emit()
	else:
		vida = maxf(1.0, vida)


## Empieza a caer, de espaldas o de bruces segun de donde venga el golpe
func _se_desploma() -> void:
	_caido_t = 0.0
	Sonido.se_cae(self)
	_cae_hacia = -1.0 if empuje.dot(global_basis.z) <= 0.0 else 1.0


func _va_al_suelo(dt: float) -> void:
	_caido_t += dt
	var u := clampf(_caido_t / 0.42, 0.0, 1.0)
	vuelco = _cae_hacia * PI * 0.5 * (u * u + 0.10 * sin(u * PI))
	_modelo.position.y = 0.15 * u


func _process(dt: float) -> void:
	# con el tiempo cambiado, las animaciones las mueve el
	if tempo != _tempo_visto:
		_tempo_visto = tempo
		_arbol.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE if tempo == 1.0 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if tempo != 1.0:
		_arbol.advance(dt * tempo)
	if a_salvo > 0.0:      # recien levantado: parpadea mientras nada lo hiere
		_destello = 0.42 * (0.5 + 0.5 * sin(a_salvo * 21.0))
	if _destello > 0.0:
		_destello = maxf(0.0, _destello - dt * 5.0)
		for p in _pinturas:
			p.set_shader_parameter("destello", _destello)


func _anima(dt: float) -> void:
	var largo: float
	if rapidez <= CAMINA:
		largo = ciclo["walk"]
	elif rapidez <= TROTA:
		largo = lerpf(ciclo["walk"], ciclo["jog"], (rapidez - CAMINA) / (TROTA - CAMINA))
	else:
		largo = lerpf(ciclo["jog"], ciclo["sprint"], minf(1.0, (rapidez - TROTA) / (CORRE - TROTA)))
		if rapidez > CORRE:      # mas deprisa que la animacion: zancadas mas largas, y no los pies como un molinillo
			largo *= pow(rapidez / CORRE, 0.65)
	Sonido.anda(self, rapidez / largo, dt)
	_arbol.set("parameters/marcha/blend_position", clampf(rapidez, CAMINA, CORRE))
	_arbol.set("parameters/ritmo/scale", rapidez / largo * (-1.0 if _atras else 1.0))
	_arbol.set("parameters/mezcla/blend_amount", smoothstep(0.05, 0.75, rapidez))
	_postura = move_toward(_postura, _postura_meta, dt * 9.0)
	_arbol.set("parameters/postura/blend_amount", smoothstep(0.0, 1.0, _postura))
	_aire = move_toward(_aire, _aire_meta, dt * 7.0)
	_arbol.set("parameters/aire/blend_amount", smoothstep(0.0, 1.0, _aire))
	if arsenal != null:
		arsenal.anima(dt)
	if _muelles:
		# brisa suave que mueve las colas aunque este quieto
		_tiempo += dt
		var brisa := Vector3(0.55 + 0.35 * sin(_tiempo * 2.1), 0.30 * sin(_tiempo * 3.7 + 1.0), -0.35)
		_muelles.external_force = global_basis * brisa * 0.9


func estado() -> Dictionary:
	var lo_mas := corrio
	corrio = rapidez
	var domos := get_tree().get_nodes_in_group(Barrera.GRUPO).filter(func(b: Barrera) -> bool: return b.bloquea() and not b is Muralla)
	return {
		"vida": snappedf(vida, 0.1), "fruta": repertorio.id_fruta, "modo": repertorio.modo, "tecnica": repertorio.en_marcha().id if repertorio.en_marcha() else "", "domo": domos.size(), "paradas": domos[0].paradas if domos else 0,
		"x": snappedf(global_position.x, 0.01), "z": snappedf(global_position.z, 0.01), "y": snappedf(global_position.y, 0.001),
		"rapidez": snappedf(rapidez, 0.01), "corrio": snappedf(lo_mas, 0.01), "rumbo": snappedf(rumbo, 0.01), "guinada": snappedf(camara.guinada, 0.01),
		"mezcla": snappedf(_arbol.get("parameters/mezcla/blend_amount"), 0.01), "ritmo": snappedf(_arbol.get("parameters/ritmo/scale"), 0.01),
	}
