class_name Arpon
extends Node3D
## Un disparo del arpon, de principio a fin: el antebrazo derecho se vuelve una caja con carrete, la punta sale con su
## cadena, se clava en un enemigo, lo trae de un tiron y vuelve al canon. La tecnica lo crea y mira `libre`; se borra solo.
## Las cuentas van en los pasos de fisica; punta y cadena se colocan en cada fotograma, justo despues del esqueleto.

enum Fase { CARGA, VUELA, CLAVA, TIRA, VUELVE, GUARDA }

const HUESO := "lowerarm_r"
const ALCANCE := 14.0
const RAPIDEZ := 28.0          ## m/s de ida
const GUIA := 0.9              ## radianes por segundo que la punta corrige hacia el blanco
const DESVIO := 0.6            ## si el blanco queda mas ladeado que esto (radianes), ya no lo sigue
const RADIO := 0.12            ## grosor de la punta para los choques
const DANO := 14.0
const CARGA := 0.20            ## segundos del toque al disparo: lo que tarda el brazo en ser arma
const FRENAZO := 0.08          ## al clavarse, todo quieto
const TIRON := 0.35            ## segundos que tarda en traerlo; menos si ya estaba cerca
const DELANTE := 1.5           ## metros a los que lo deja
const ATURDE := 0.9            ## segundos que sigue preso despues de llegar
const SUJETA := 0.07           ## segundos que la punta sigue clavada despues de llegar
const PEGADO := 0.72           ## durante el aturdimiento, lo mas cerca que puede ponersele el personaje
const ROBADO := 0.9            ## si aparece a mas de estos metros de donde lo deje, es que ya lo tiene otra cosa
const TOPE := 0.06             ## parada al llegar al final de la cadena
const RECOGE := 44.0           ## m/s de vuelta, como mucho
const RECOGE_SALE := 6.0
const RECOGE_ACELERA := 150.0
const ALEJA := 1.0             ## metros que se retira la camara
const LADEA := 0.40            ## radianes que se aparta la camara si esta justo detras: si no, el cuerpo lo tapa todo. 0: no se mueve
const LADEA_VERTICAL := 0.24   ## con la pantalla en vertical cabe menos a los lados
const VUELTAS := 1.35          ## radianes de carrete por metro de cadena

const LARGO := 0.42            ## de la punta, desde la argolla
const CUNA := Vector3(0.0, 0.300, 0.0)      ## en el arma: la argolla de la punta cargada...
const DENTRO := Vector3(0.0, 0.285, 0.0)    ## ...el fondo del que sale la cadena...
const BOCA := Vector3(0.0, 0.385, 0.0)      ## ...y el borde del canon
const EJE_CARRETE := Vector3(0.0, 0.100, 0.108)

const CHISPA := Color(0.98, 0.52, 0.12)
const CHISPA_ROJA := Color(0.80, 0.20, 0.07)
const TIERRA := Color(0.70, 0.62, 0.53)

static var _caja: ArrayMesh
static var _rueda: ArrayMesh
static var _cabeza: ArrayMesh
static var _tuercas: ArrayMesh
static var _cuadro: QuadMesh
static var _plano: PlaneMesh

var quien: Jugador
var blanco: Luchador           ## a quien va dirigido; null si no habia nadie
var fase := Fase.CARGA
var libre := false             ## el personaje ya puede hacer otra cosa
var acierto := false
var preso: Luchador            ## el que trae, hasta que se le pasa el aturdimiento
var arma: Node3D
var punta: MeshInstance3D
var cadena: Cadena
var ficha: Choque.Ataque       ## solo mientras va de ida
var boca := Vector3.ZERO       ## el borde del canon, donde se ha dibujado

var _t := 0.0                  ## segundos en esta fase
var _brazos: Brazos
var _rueda_arma: Node3D
var _cargada: Node3D
var _culatazo := false         ## el retroceso del disparo, todavia por dar
var _pinturas: Array[ShaderMaterial] = []
var _peso := 0.0
var _mira := Vector3.ZERO
var _cuna := Transform3D.IDENTITY
var _visto := false            ## ya se ha dibujado el arma alguna vez
# la punta: argolla y direccion
var _antes := Vector3.ZERO
var _ahora := Vector3.ZERO
var _dir := Vector3.BACK
var _ojo := Vector3.ZERO       ## donde se ha dibujado la argolla
var _rosca := 0.0
var _calor := 0.0
# a quien ha dado
var _victima: Luchador
var _esq_victima: Skeleton3D
var _hueso_victima := -1
var _clavo := Vector3.ZERO     ## donde esta clavada
# el tiron
var _tengo := false
var _sitio := Vector3.ZERO     ## donde lo deje en el ultimo paso
var _linea := Vector3.BACK     ## del personaje al enemigo, a ras de suelo
var _desde := 0.0
var _alto := 0.0
var _dura := TIRON
var _aturdido := -1.0          ## segundos desde que llego
var _giro := 0.0
var _inclina := 0.0
var _torcido: Luchador         ## el ultimo que solte, mientras se endereza
# la vuelta
var _lejos := 0.0
var _lejos_antes := 0.0
var _lejos_total := 1.0
var _vuelta := Vector3.BACK
var _pausa := 0.0
var _rebote := Vector3.ZERO
var _rosca_vuelta := 0.0
# lo que se ve de la cadena
var _onda := 0.0
var _comba := 0.0
var _fase_onda := 0.0
var _tension := 9.0            ## segundos desde que se tenso
var _piso := 0.0
# efectos
var _polvo: CPUParticles3D
var _surco: MeshInstance3D
var _surco_desde := Vector3.ZERO
var _borra := -1.0
var _estrella: MeshInstance3D
var _brilla := 9.0
var _brilla_dura := 0.15
var _mareo: MeshInstance3D
var _sin_polvo := 0.0
var _ladeado := 0.0            ## lo que le he sumado al giro de la camara; al acabar se lo resto
var _ladea := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	process_physics_priority = 20      # despues de los enemigos: tiene la ultima palabra sobre el que arrastra
	arma = arma_nueva()
	quien.transforma.pon(HUESO, arma)
	_rueda_arma = arma.get_node("carrete")
	_cargada = arma.get_node("punta")
	punta = _pieza(_cabeza)
	_pinturas = Aspecto.forja(punta)
	punta.visible = false
	add_child(punta)
	cadena = Cadena.new()
	add_child(cadena)
	_brazos = Brazos.new()
	_brazos.influence = 0.0
	var esq := quien.transforma.get_skeleton()
	esq.add_child(_brazos)
	esq.move_child(_brazos, 0)         # antes que el arma, que se pone donde quede el antebrazo
	quien.transforma.modification_processed.connect(_coloca)
	_polvo = _nuevo_polvo()
	_surco = _nuevo_surco()
	_estrella = _nueva_estrella()
	_mareo = _pieza(_tuercas)
	Aspecto.forja(_mareo)
	for n: Node3D in [_polvo, _surco, _estrella, _mareo]:
		add_child(n)
	for n: Node3D in [_surco, _estrella, _mareo]:
		n.visible = false
	_piso = quien.global_position.y
	quien.postura(true, ALEJA, "apunta")
	_toma_punteria()
	_aparta_camara()


## Pase lo que pase, no deja a nadie preso ni nada colgado del esqueleto
func _exit_tree() -> void:
	_suelta()
	if is_instance_valid(_torcido):
		_torcido.rotation.x = 0.0
		_torcido.rotation.z = 0.0
	if is_instance_valid(quien):
		quien.camara.guinada -= _ladeado
		if quien.transforma.modification_processed.is_connected(_coloca):
			quien.transforma.modification_processed.disconnect(_coloca)
		quien.transforma.quita(HUESO, arma if is_instance_valid(arma) else self)
		if not libre:
			_libera()
	if is_instance_valid(_brazos):
		_brazos.queue_free()


func _arma_mia() -> bool:
	return is_instance_valid(arma) and quien.transforma.arma(HUESO) == arma


func _vale(e: Variant) -> bool:
	return is_instance_valid(e) and e.is_inside_tree() and not e.is_queued_for_deletion() and e.en_pie()


func _physics_process(dt: float) -> void:
	_t += dt
	if fase != Fase.GUARDA and not _arma_mia():     # otra habilidad se ha quedado con el brazo
		_guarda()
	match fase:
		Fase.CARGA:
			_toma_punteria()
			if _t >= CARGA - dt * 0.5:
				_dispara()
		Fase.VUELA:
			_vuela(dt)
		Fase.CLAVA:
			if not _comprueba_preso() and _t >= FRENAZO * 0.6:
				_vuelve(0.0)
			elif _t >= FRENAZO - dt * 0.5:
				_empieza_tiron()
		Fase.TIRA:
			if not _comprueba_preso():
				_vuelve(0.0)
			elif _t < _dura + dt * 0.5:
				_tira(dt)
			elif _aturdido < 0.0:
				_llega()
			elif _t >= _dura + SUJETA:
				_vuelve(0.0)
		Fase.VUELVE:
			_regresa(dt)
	if _tengo:
		_aturde(dt)
	_endereza(dt)
	if fase == Fase.GUARDA and not _tengo and _t > 0.3 and _peso <= 0.0 and _borra < 0.0 and _sin_polvo > 0.8 and absf(_ladeado) < 0.004 and not is_instance_valid(arma):
		queue_free()


# ---------------------------------------------------------------- disparo

func _toma_punteria() -> void:
	if _vale(blanco):
		_mira = blanco.pecho() + blanco.velocity * Vector3(1.0, 0.0, 1.0) * (blanco.pecho().distance_to(quien.pecho()) / RAPIDEZ)
	elif _mira == Vector3.ZERO:
		_mira = quien.global_position + Vector3.UP * 1.36 + Vector3(sin(quien.rumbo), 0.0, cos(quien.rumbo)) * ALCANCE
	_encara(_mira)


func _encara(p: Vector3) -> void:
	var d := p - quien.global_position
	if not libre and Vector2(d.x, d.z).length() > 0.4:
		quien.apunta = atan2(d.x, d.z)


## Si la camara esta justo detras, la lleva a un lado (el del arma, salvo que ya estuviera en el otro)
func _aparta_camara() -> void:
	var d := _mira - quien.global_position
	var tras := wrapf(quien.camara.guinada - atan2(-d.x, -d.z), -PI, PI)
	var vista := get_viewport().get_visible_rect().size
	var hasta := LADEA if vista.x >= vista.y else LADEA_VERTICAL
	if absf(tras) < hasta:
		_ladea = (hasta if tras > -0.12 else -hasta) - tras


func _dispara() -> void:
	fase = Fase.VUELA
	_t = 0.0
	_ahora = _cuna.origin if _visto else quien.pecho()
	_antes = _ahora
	_ojo = _ahora
	_dir = (_mira - _ahora).normalized()
	_calor = 0.8
	ficha = Choque.nuevo(quien, "arpon", _anula)
	_cargada.visible = false
	punta.visible = true
	_culatazo = true
	quien.camara.sacude(0.022, 0.18)
	_destella(boca + _dir * 0.10, 0.62, 0.11)
	Efectos.chispas(get_parent(), boca, _dir, CHISPA, 9)
	# quien este pegado al canon tambien se lo lleva
	_choca(quien.pecho(), _ahora + _dir * LARGO)


func _vuela(dt: float) -> void:
	if _vale(blanco):
		var quiere := (blanco.pecho() - _ahora - _dir * LARGO).normalized()
		var falta := _dir.angle_to(quiere)
		if falta > 0.001 and falta < DESVIO:
			_dir = _dir.slerp(quiere, minf(1.0, GUIA * dt / falta)).normalized()
	_antes = _ahora
	var frente := _ahora + _dir * LARGO
	var queda := ALCANCE - frente.distance_to(quien.pecho())
	var paso := minf(RAPIDEZ * dt, queda)
	if _choca(frente, frente + _dir * paso):
		return
	_ahora += _dir * paso
	_encara(_ahora)
	if queda <= RAPIDEZ * dt:
		# se acaba la cadena: un tiron seco y vuelve
		_ojo = _ahora
		_tension = 0.0
		_brazos.recula = 0.6
		quien.camara.sacude(0.012, 0.15)
		_vuelve(TOPE)


## Lo primero que encuentra la punta de `a` a `b`: una barrera, el escenario o un enemigo
func _choca(a: Vector3, b: Vector3) -> bool:
	var dir := (b - a).normalized()
	var hasta := b
	var dado: Luchador = null
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == quien.bando or not e.en_pie() or e.intocable:
			continue
		var pies := e.global_position
		var c := Geometry3D.get_closest_points_between_segments(a, hasta, pies + Vector3.UP * 0.15, pies + Vector3.UP * (e.alto - 0.10))
		var hueco := c[0].distance_to(c[1])
		var tope := e.radio + RADIO
		if hueco < tope:
			# donde entra, no donde pasa mas cerca
			hasta = c[0] - dir * minf(sqrt(tope * tope - hueco * hueco), a.distance_to(c[0]))
			dado = e
	var q := Barrera.detiene(get_tree(), a, hasta, RADIO, quien, 1.0, ficha)
	if q != null:
		var c := q.corta(a, hasta, RADIO)
		_rebota(c.get("punto", hasta), c.get("normal", -dir))
		return true
	var rayo := PhysicsRayQueryParameters3D.create(a, hasta, 1)
	var pared := get_world_3d().direct_space_state.intersect_ray(rayo)
	if not pared.is_empty():
		_rebota(pared["position"], pared["normal"])
		return true
	ficha.tramo(a, hasta, RADIO + 0.06)
	if dado != null:
		if ficha.ahora():
			ficha.vivo = false
			_clava(dado, hasta)
		return true
	return false


## Ha perdido contra otro ataque: rebota en el, como en una barrera
func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	if fase == Fase.VUELA:
		_rebota(punto, -_dir)


func _rebota(donde: Vector3, normal: Vector3) -> void:
	_ahora = donde + normal * 0.06 - _dir * LARGO
	# si el choque ha sido junto al cuerpo, la punta no llega a salir del canon
	if (_ahora - _cuna.origin).dot(_dir) < 0.0:
		_ahora = _cuna.origin
	_antes = _ahora
	_ojo = _ahora
	Efectos.chispas(get_parent(), donde + normal * 0.08, normal, CHISPA, 16)
	Efectos.chispas(get_parent(), donde + normal * 0.08, normal, CHISPA_ROJA, 8)
	_destella(donde + normal * 0.12, 0.95, 0.15)
	quien.camara.sacude(0.03, 0.2)
	_vuelve(0.05, (_dir.bounce(normal) * 0.7 + Vector3.UP * 0.55).limit_length(1.0))


# ---------------------------------------------------------------- tiron

func _clava(e: Luchador, donde: Vector3) -> void:
	acierto = true
	fase = Fase.CLAVA
	_t = 0.0
	_ahora = donde + _dir * 0.12 - _dir * LARGO
	if (_ahora - _cuna.origin).dot(_dir) < 0.0:      # pegado al cuerpo: la punta ni sale del canon
		_ahora = _cuna.origin
	_ojo = _ahora
	_clavo = donde
	_victima = e
	var esqs := e.find_children("*", "Skeleton3D", true, false)
	_esq_victima = esqs[0] if not esqs.is_empty() else null
	_hueso_victima = _esq_victima.find_bone("spine_03") if _esq_victima else -1
	_linea = _llano(e.global_position - quien.global_position)
	_tension = 0.0
	var ya_preso := e.preso
	e.recibe(DANO, _dir, 0.0)
	if e.en_pie() and not ya_preso:
		preso = e
		_tengo = true
		e.preso = true
		_sitio = e.global_position
		_giro = e.rotation.y
	Efectos.chispas(get_parent(), donde, -_dir, CHISPA, 16)
	Efectos.chispas(get_parent(), donde, -_dir, CHISPA_ROJA, 9)
	_destella(donde, 1.25, 0.17)
	quien.camara.sacude(0.05, 0.25)


static func _llano(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.BACK


func _empieza_tiron() -> void:
	fase = Fase.TIRA
	_t = 0.0
	var d := preso.global_position - quien.global_position
	_linea = _llano(d)
	_desde = Vector2(d.x, d.z).length()
	_alto = preso.global_position.y
	_dura = TIRON * clampf((_desde - DELANTE) / 3.0, 0.25, 1.0)
	_surco_desde = preso.global_position
	_polvo.emitting = _desde > DELANTE + 0.3
	_surco.visible = _polvo.emitting
	_sin_polvo = 0.0
	quien.camara.sacude(0.035, 0.3)


func _tira(dt: float) -> void:
	var u := clampf(_t / _dura, 0.0, 1.0)
	# arranca de golpe y frena al final, con los pies por delante
	var w := smoothstep(0.0, 1.0, pow(u, 0.75))
	var meta := quien.global_position + _linea * lerpf(_desde, minf(_desde, DELANTE), w)
	meta.y = lerpf(_alto, maxf(quien.global_position.y, _alto), w) if _alto >= quien.global_position.y - 0.4 else lerpf(_alto, quien.global_position.y, w)
	if not _lleva(meta):
		# una barrera se ha puesto en medio: ahi se queda, y se suelta
		_suelta()
		_vuelve(0.0, Vector3.UP * 0.3)
		return
	_inclina = 0.46 * sin(PI * minf(1.0, u * 1.08))
	_postura_preso(dt)
	_encara(preso.global_position)


## Lleva al enemigo hasta `meta` a pasos cortos. false si una barrera le corta el paso
func _lleva(meta: Vector3) -> bool:
	var a := preso.global_position
	var pasos := ceili(a.distance_to(meta) / 0.15)
	var medio := Vector3.UP * preso.alto * 0.5
	var p := a
	var pasa := true
	for i in pasos:
		var s := a.lerp(meta, float(i + 1) / pasos)
		for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
			var q := n as Barrera
			if q.duenno == preso or not q.bloquea():
				continue
			var dentro := not q.expulsa(s, preso.radio * 0.9).is_equal_approx(s)
			var c := q.corta(p + medio, s + medio, preso.radio * 0.6)
			if dentro or not c.is_empty():
				pasa = false
				q.impacto(c.get("punto", s + medio))
				break
		if not pasa:
			break
		p = s
	preso.global_position = p
	_sitio = p
	return pasa


func _postura_preso(dt: float) -> void:
	var h := quien.global_position - preso.global_position
	_giro = lerp_angle(_giro, atan2(h.x, h.z), 1.0 - exp(-18.0 * dt))
	var vaiven := 0.0 if _aturdido < 0.0 else minf(1.0, _aturdido * 4.0)
	preso.rotation = Vector3(_inclina, _giro + sin(_aturdido * 8.0) * 0.22 * vaiven, sin(_aturdido * 6.1 + 0.8) * 0.07 * vaiven)


## Sigue siendo mio: ni ha caido, ni ha desaparecido, ni lo tiene otra cosa. Si no, lo suelta
func _comprueba_preso() -> bool:
	if not _tengo:
		return false
	if _vale(preso) and preso.preso and preso.techo == INF and preso.global_position.distance_to(_sitio) < ROBADO:
		return true
	_suelta()
	return false


func _llega() -> void:
	_aturdido = 0.0
	_polvo.emitting = false
	_borra = 0.0 if _surco.visible else -1.0
	_mareo.visible = true
	_mareo.scale = Vector3.ONE * 0.01
	Efectos.chispas(get_parent(), preso.global_position + _linea * -0.2 + Vector3.UP * 0.06, Vector3.UP, TIERRA.darkened(0.25), 9)
	quien.camara.sacude(0.028, 0.2)
	_libera()


## Aturdido delante del personaje: quieto, de cara y tambaleandose
func _aturde(dt: float) -> void:
	if _aturdido < 0.0:
		if fase != Fase.CLAVA and fase != Fase.TIRA:     # no llego a traerlo
			_suelta()
		return
	if not _comprueba_preso():
		return
	_aturdido += dt
	if _aturdido >= ATURDE:
		_suelta()
		return
	var d := preso.global_position - quien.global_position
	var lejos := Vector2(d.x, d.z).length()
	_sitio = Vector3(_sitio.x, preso.global_position.y, _sitio.z)
	if lejos < PEGADO:
		_sitio += _llano(d) * (PEGADO - lejos)
	preso.global_position = _sitio
	_inclina = lerpf(_inclina, 0.05, 1.0 - exp(-9.0 * dt))
	_postura_preso(dt)


## Lo deja en libertad. Si ya lo tiene otra cosa (lo delata el techo), solo lo olvida
func _suelta() -> void:
	if not _tengo:
		return
	_tengo = false
	if _polvo:
		_polvo.emitting = false
		if _surco.visible and _borra < 0.0:
			_borra = 0.0
	if is_instance_valid(preso):
		if preso.techo == INF:
			preso.preso = false
		_torcido = preso
	preso = null


func _endereza(dt: float) -> void:
	if not is_instance_valid(_torcido):
		return
	_torcido.rotation.x = move_toward(_torcido.rotation.x, 0.0, 3.0 * dt)
	_torcido.rotation.z = move_toward(_torcido.rotation.z, 0.0, 3.0 * dt)
	if _torcido.rotation.x == 0.0 and _torcido.rotation.z == 0.0:
		_torcido = null


# ---------------------------------------------------------------- vuelta

## Devuelve el cuerpo al jugador: ya puede andar, girarse y lanzar otra cosa
func _libera() -> void:
	libre = true
	quien.apunta = NAN
	quien.postura(false)


func _vuelve(pausa: float, rebote := Vector3.ZERO) -> void:
	fase = Fase.VUELVE
	_t = 0.0
	_pausa = pausa
	_rebote = rebote
	_lejos = _ojo.distance_to(_cuna.origin)
	_lejos_antes = _lejos
	_lejos_total = maxf(_lejos, 0.05)
	_vuelta = (_ojo - _cuna.origin).normalized() if _lejos > 0.05 else _dir
	_rosca_vuelta = _rosca


func _regresa(dt: float) -> void:
	_lejos_antes = _lejos
	if _t < _pausa:
		return
	if _lejos <= 0.0:
		_guarda()
		return
	_lejos = maxf(0.0, _lejos - minf(RECOGE_SALE + RECOGE_ACELERA * (_t - _pausa), RECOGE) * dt)


func _guarda() -> void:
	fase = Fase.GUARDA
	_t = 0.0
	punta.visible = false
	cadena.recoge()
	_brazos.recula = 0.45
	if _arma_mia():
		_cargada.visible = true
		quien.transforma.quita(HUESO, arma)
	if not libre:
		_libera()


# ---------------------------------------------------------------- lo que se ve

func _process(dt: float) -> void:
	_peso = move_toward(_peso, 0.0 if fase == Fase.GUARDA else 1.0, dt / (0.18 if fase == Fase.GUARDA else 0.12))
	_brazos.influence = smoothstep(0.0, 1.0, _peso)
	_brazos.recula = move_toward(_brazos.recula, 0.0, dt * 5.5)
	if _culatazo and _t > 0.025:       # cuando la argolla ya esta fuera: si no, el arma se le escapa de lado
		_culatazo = false
		_brazos.recula = 1.0
	var tira := fase == Fase.CLAVA or (fase == Fase.TIRA and _aturdido < 0.0)
	_brazos.tira = move_toward(_brazos.tira, 1.0 if tira else 0.0, dt * (8.0 if tira else 5.0))
	match fase:
		Fase.CARGA:
			_brazos.mira = _mira
		Fase.VUELA:
			_brazos.mira = _antes.lerp(_ahora, Engine.get_physics_interpolation_fraction())
		Fase.CLAVA, Fase.TIRA:
			_brazos.mira = _busca_clavo()
		_:
			_brazos.mira = _ojo
	# solo suma y resta: si el jugador arrastra la camara a la vez, lo suyo se respeta
	var gira := lerpf(_ladeado, _ladea if _tengo or fase != Fase.GUARDA else 0.0, 1.0 - exp(-(9.0 if fase != Fase.GUARDA else 5.0) * dt))
	quien.camara.guinada += gira - _ladeado
	_ladeado = gira
	_mueve_cadena(dt)
	_calor = maxf(0.0, _calor - dt / Transforma.ENFRIA)
	for m in _pinturas:
		m.set_shader_parameter("calor", _calor)
	_mueve_efectos(dt)


func _mueve_cadena(dt: float) -> void:
	_tension += dt
	_fase_onda += dt * 15.0
	var onda := 0.0
	var comba := 0.0
	var prisa := 9.0
	match fase:
		Fase.VUELA:
			onda = 0.12
			comba = 0.010
		Fase.CLAVA, Fase.TIRA:
			prisa = 45.0
		Fase.VUELVE:
			onda = 0.20 if _rebote != Vector3.ZERO else (0.0 if _t < _pausa else 0.12)
			comba = 0.030 if _rebote != Vector3.ZERO else 0.012
			prisa = 14.0
	_onda = lerpf(_onda, onda, 1.0 - exp(-prisa * dt))
	_comba = lerpf(_comba, comba, 1.0 - exp(-prisa * dt))
	var ardor := 1.0
	if fase == Fase.VUELVE:
		ardor = 0.75
	cadena.pintura.set_shader_parameter("calor", ardor)


## El pecho del que lleva la punta clavada, tal como se va a dibujar en este fotograma
func _busca_clavo() -> Vector3:
	if is_instance_valid(_victima) and _victima.is_inside_tree():
		if _hueso_victima >= 0 and is_instance_valid(_esq_victima):
			_clavo = (_esq_victima.get_global_transform_interpolated() * _esq_victima.get_bone_global_pose(_hueso_victima)).origin
		else:
			_clavo = _victima.get_global_transform_interpolated().origin + Vector3.UP * _victima.alto * 0.68
	return _clavo


## Justo despues de que el esqueleto coloque el arma: la cadena sale de donde se dibuja la boca, no de donde estaba antes
func _coloca() -> void:
	if not _arma_mia():
		punta.visible = false
		cadena.recoge()
		return
	var g := quien.transforma.get_skeleton().get_global_transform_interpolated() * arma.transform
	_cuna = g * Transform3D(Basis.IDENTITY, CUNA)
	boca = g * BOCA
	_visto = true
	if fase == Fase.CARGA or fase == Fase.GUARDA:
		return
	var dentro := g * DENTRO
	var recto := g.basis.y.normalized()
	var f := Engine.get_physics_interpolation_fraction()
	var eje := _dir
	match fase:
		Fase.VUELA:
			_ojo = _antes.lerp(_ahora, f)
			_rosca += get_process_delta_time() * 13.0
		Fase.CLAVA, Fase.TIRA:
			var p := _busca_clavo()
			eje = (p - dentro).normalized()
			# del sitio del choque al pecho en un par de fotogramas; muy cerca, la argolla no pasa del fondo del canon
			var meta := dentro + eje * maxf(0.03, dentro.distance_to(p) - LARGO - 0.04)
			_ojo = _ahora.lerp(meta, smoothstep(0.0, 0.05, _t)) if fase == Fase.CLAVA else meta
			eje = _dir.slerp(eje, smoothstep(0.0, 0.05, _t)) if fase == Fase.CLAVA else eje
		Fase.VUELVE:
			var lejos := lerpf(_lejos_antes, _lejos, f)
			var queda := lejos / _lejos_total
			_ojo = _cuna.origin + _vuelta * lejos + _rebote * sin(PI * clampf(_t / 0.34, 0.0, 1.0)) * smoothstep(0.3, 2.0, lejos)
			_ojo.y = maxf(_ojo.y, _piso + 0.12)
			var d := _ojo - dentro
			eje = recto.slerp(d.normalized(), smoothstep(0.02, 0.35, lejos)) if d.length() > 0.02 else recto
			if _rebote != Vector3.ZERO:
				eje = eje.rotated(eje.cross(Vector3.UP).normalized(), sin(_t * 21.0) * 1.1 * exp(-_t * 6.0) * smoothstep(0.3, 1.5, lejos))
			# llega al canon con los filos como los tenia cargada
			_rosca = lerpf(roundf(_rosca_vuelta / (TAU / 3.0)) * TAU / 3.0, _rosca_vuelta, smoothstep(0.0, 1.0, queda))
	var x := eje.cross(Vector3.UP)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
	punta.global_transform = Transform3D(Basis(x, eje, x.cross(eje)) * Basis(Vector3.UP, _rosca), _ojo)
	var largo := dentro.distance_to(_ojo)
	# al tensarse vibra un momento
	var vibra := sin(_tension * 95.0) * 0.035 * exp(-_tension * 9.0) * clampf(largo / 4.0, 0.0, 1.0)
	cadena.tiende(dentro, _ojo, BOCA.y - DENTRO.y, _onda + vibra, _comba * largo, _fase_onda, _piso)
	cadena.pintura.set_shader_parameter("boca", boca)
	_rueda_arma.rotation.x = largo * VUELTAS


func _destella(donde: Vector3, talla: float, dura: float) -> void:
	_estrella.global_position = donde
	_estrella.scale = Vector3.ONE * talla
	_estrella.visible = true
	_brilla = 0.0
	_brilla_dura = dura
	(_estrella.material_override as ShaderMaterial).set_shader_parameter("giro", randf() * TAU)
	(_estrella.material_override as ShaderMaterial).set_shader_parameter("edad", 0.0)


func _mueve_efectos(dt: float) -> void:
	if _estrella.visible:
		_brilla += dt
		_estrella.visible = _brilla < _brilla_dura
		(_estrella.material_override as ShaderMaterial).set_shader_parameter("edad", clampf(_brilla / _brilla_dura, 0.0, 1.0))
	if not _polvo.emitting:
		_sin_polvo += dt
	if _tengo and is_instance_valid(preso):
		var pies := preso.get_global_transform_interpolated().origin
		if _aturdido < 0.0:      # tambien antes de soltar polvo: la primera nube sale de donde estuviera un fotograma antes
			_polvo.global_transform = Transform3D(Basis.looking_at(_linea), pies + Vector3.UP * 0.05)
		if _surco.visible and _borra < 0.0:
			var d := pies - _surco_desde
			d.y = 0.0
			var largo := maxf(0.05, d.length())
			var z := d / largo if largo > 0.05 else -_linea
			_surco.global_transform = Transform3D(Basis(Vector3.UP.cross(z) * 0.62, Vector3.UP, z * largo), _surco_desde.lerp(pies, 0.5) + Vector3.UP * 0.014)
			(_surco.material_override as ShaderMaterial).set_shader_parameter("largo", largo)
			(_surco.material_override as ShaderMaterial).set_shader_parameter("borra", 0.0)
	if _borra >= 0.0:
		_borra += dt / 1.1
		(_surco.material_override as ShaderMaterial).set_shader_parameter("borra", clampf(_borra, 0.0, 1.0))
		if _borra >= 1.0:
			_borra = -1.0
			_surco.visible = false
	if _mareo.visible:
		# tres tuercas dan vueltas sobre la cabeza del aturdido
		var meta := 1.0 if _tengo else 0.0
		var talla := move_toward(_mareo.scale.x, maxf(0.01, meta), dt * 7.0)
		if _tengo and _aturdido >= 0.0:
			var alto := _busca_clavo() + Vector3.UP * 0.62
			_mareo.global_position = alto
		_mareo.global_basis = (Basis(Vector3.RIGHT, 0.16) * Basis(Vector3.UP, _tension * 7.0)).scaled(Vector3.ONE * talla)
		_mareo.visible = talla > 0.02


# ---------------------------------------------------------------- piezas

## El arma entera, con la punta cargada: lo que recibe Transforma
static func arma_nueva() -> Node3D:
	_forja_mallas()
	var a := Node3D.new()
	a.add_child(_pieza(_caja))
	var c := _pieza(_rueda)
	c.name = "carrete"
	c.position = EJE_CARRETE
	a.add_child(c)
	var p := _pieza(_cabeza)
	p.name = "punta"
	p.position = CUNA
	a.add_child(p)
	return a


static func _pieza(malla: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _pf(lista: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, lista.size(), 2):
		p.append(Vector2(lista[i], lista[i + 1]))
	return p


## Cada malla se construye una sola vez. En el arma: +Y hacia la boca, +Z arriba, +X hacia la derecha
static func _forja_mallas() -> void:
	if _caja != null:
		return
	var de_lado := Vector3(0.0, 0.0, -90.0)      # tumba el eje de un torno hacia +X
	# caja: codera de laton, cuerpo, canon hueco con boca de laton y dos carrilleras que sujetan el carrete
	var f := Forjado.new()
	f.torno("laton", _pf([0.0, -0.050, 0.044, -0.050, 0.060, -0.032, 0.060, 0.004, 0.050, 0.022, 0.0, 0.022]), Transform3D(), 14)
	f.caja("acero_osc", Vector3(0.112, 0.225, 0.108), Forjado.en(Vector3(0.0, 0.125, 0.0)), 0.022)
	f.torno("acero", _pf([0.030, 0.215, 0.064, 0.226, 0.064, 0.285, 0.057, 0.298, 0.057, 0.345]), Transform3D(), 14)
	f.torno("laton", _pf([0.057, 0.338, 0.073, 0.338, 0.077, 0.348, 0.077, 0.374, 0.069, 0.385, 0.047, 0.385]), Transform3D(), 14)
	f.torno("acero_osc", _pf([0.047, 0.385, 0.047, 0.250, 0.0, 0.250]), Transform3D(), 14)
	f.caja("acero_osc", Vector3(0.034, 0.100, 0.034), Forjado.en(Vector3(0.0, 0.190, -0.064)), 0.009)
	# la silueta de la carrillera se dibuja con X hacia abajo
	var carrillera := _pf([0.046, 0.020, 0.051, 0.100, 0.046, 0.222, 0.022, 0.262, -0.022, 0.262, -0.048, 0.222, -0.060, 0.170, -0.126, 0.134, -0.141, 0.100, -0.126, 0.066, -0.060, 0.032, -0.044, 0.020])
	for lado: float in [-1.0, 1.0]:
		f.placa("acero", carrillera, 0.014, Forjado.en(Vector3(0.063 * lado, 0.0, 0.0), Vector3(0.0, 90.0, 0.0)), 0.005)
		for p: Vector2 in [Vector2(-0.026, 0.048), Vector2(-0.026, 0.205), Vector2(0.026, 0.222)]:
			f.torno("laton", _pf([0.0, -0.002, 0.010, -0.002, 0.010, 0.004, 0.005, 0.008, 0.0, 0.008]), Forjado.en(Vector3(0.070 * lado, p.y, p.x), de_lado * lado), 6)
	_caja = f.malla()
	# carrete: tambor con vueltas de cadena, dos discos de ocho lados y una manivela, para que se le note el giro
	f = Forjado.new()
	f.torno("acero", _pf([0.0, -0.046, 0.044, -0.046, 0.060, -0.034, 0.044, -0.023, 0.060, -0.0115, 0.044, 0.0, 0.060, 0.0115, 0.044, 0.023, 0.060, 0.034, 0.044, 0.046, 0.0, 0.046]), Forjado.en(Vector3.ZERO, de_lado), 10)
	for lado: float in [-1.0, 1.0]:
		f.torno("laton", _pf([0.0, -0.005, 0.074, -0.005, 0.080, 0.0, 0.074, 0.005, 0.0, 0.005]), Forjado.en(Vector3(0.049 * lado, 0.0, 0.0), de_lado), 8)
	f.torno("acero", _pf([0.0, -0.082, 0.013, -0.082, 0.013, 0.094, 0.0, 0.094]), Forjado.en(Vector3.ZERO, de_lado), 8)
	f.caja("laton", Vector3(0.011, 0.024, 0.086), Forjado.en(Vector3(0.088, 0.0, 0.032)), 0.004)
	f.torno("acero", _pf([0.0, 0.0, 0.014, 0.002, 0.014, 0.038, 0.0, 0.042]), Forjado.en(Vector3(0.090, 0.0, 0.064), de_lado), 8)
	_rueda = f.malla()
	# punta: argolla, vastago, collar y tres filos con barba
	f = Forjado.new()
	var aro := TorusMesh.new()
	aro.inner_radius = 0.013
	aro.outer_radius = 0.029
	aro.rings = 10
	aro.ring_segments = 6
	f.suma("acero", aro, Forjado.en(Vector3.ZERO, Vector3(90.0, 0.0, 0.0)))
	f.torno("acero", _pf([0.0, 0.020, 0.018, 0.022, 0.018, 0.090, 0.031, 0.100, 0.031, 0.122, 0.021, 0.230, 0.0, 0.385]), Transform3D(), 9)
	f.torno("laton", _pf([0.018, 0.052, 0.031, 0.056, 0.031, 0.076, 0.018, 0.080]), Transform3D(), 10)
	var filo := _pf([0.0, LARGO, 0.017, 0.345, 0.046, 0.240, 0.076, 0.142, 0.092, 0.056, 0.058, 0.100, 0.036, 0.120, 0.0, 0.128])
	for i in 3:
		f.placa("acero", filo, 0.015, Forjado.en(Vector3.ZERO, Vector3(0.0, 120.0 * i + 90.0, 0.0)), 0.011, 0.0012, "filo")
	_cabeza = f.malla()
	f = Forjado.new()
	for i in 3:
		var a := TAU * i / 3.0
		f.torno("laton", _pf([0.030, -0.021, 0.064, -0.021, 0.064, 0.021, 0.030, 0.021, 0.030, -0.021]), Forjado.en(Vector3(cos(a), 0.0, sin(a)) * 0.29, Vector3(25.0 + 40.0 * i, 0.0, 35.0)), 6)
	_tuercas = f.malla()
	_cuadro = QuadMesh.new()
	_cuadro.size = Vector2.ONE
	_plano = PlaneMesh.new()
	_plano.size = Vector2.ONE


static func _nuevo_polvo() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c.mesh = _cuadro
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/arpon_polvo.gdshader")
	c.material_override = q
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.emitting = false
	c.amount = 36
	c.lifetime = 0.62
	c.local_coords = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(0.20, 0.03, 0.34)
	c.direction = Vector3.UP
	c.spread = 70.0
	c.initial_velocity_min = 0.3
	c.initial_velocity_max = 1.3
	c.gravity = Vector3(0.0, 0.6, 0.0)
	c.damping_min = 1.5
	c.damping_max = 3.0
	c.scale_amount_min = 0.30
	c.scale_amount_max = 0.72
	var v := Curve.new()
	v.add_point(Vector2(0.0, 0.40))
	v.add_point(Vector2(0.30, 0.85))
	v.add_point(Vector2(1.0, 1.0))
	c.scale_amount_curve = v
	return c


static func _con_sombreador(malla: Mesh, ruta: String) -> MeshInstance3D:
	var m := _pieza(malla)
	var q := ShaderMaterial.new()
	q.shader = load(ruta)
	m.material_override = q
	m.extra_cull_margin = 2.0
	return m


static func _nuevo_surco() -> MeshInstance3D:
	return _con_sombreador(_plano, "res://sombreadores/arpon_surco.gdshader")


static func _nueva_estrella() -> MeshInstance3D:
	var m := _con_sombreador(_cuadro, "res://sombreadores/arpon_golpe.gdshader")
	(m.material_override as ShaderMaterial).render_priority = 2
	return m


## Una copia quieta de todo lo que sale en un disparo, para compilar los sombreadores durante la carga
static func muestra(padre: Node3D) -> void:
	var a := arma_nueva()
	Aspecto.forja(a)
	padre.add_child(a)
	var c := Cadena.new()
	padre.add_child(c)
	c.tiende(Vector3.ZERO, Vector3(0.0, 0.0, 0.5))
	var p := _nuevo_polvo()
	padre.add_child(p)
	p.emitting = true
	padre.add_child(_nuevo_surco())
	padre.add_child(_nueva_estrella())


# ---------------------------------------------------------------- brazos

## El derecho, con el arma, apunta exactamente a un punto del mundo mientras las piernas van a lo suyo; el izquierdo la
## sujeta por debajo y la cabeza mira al frente. Se saca hacia fuera para que el arma se vea desde la espalda.
class Brazos extends SkeletonModifier3D:
	const CERCA := 0.60            ## mas cerca que esto, vale la ultima direccion
	const TUERCE := 0.16           ## radianes que gira el tronco hacia la derecha...
	const TUERCE_TIRA := 0.30      ## ...y los que anade al tirar
	const ECHA := 0.24             ## radianes que se echa atras al tirar
	const HUESOS := ["spine_01", "spine_02", "neck_01", "Head", "upperarm_r", "lowerarm_r", "upperarm_l", "lowerarm_l", "hand_l"]

	var mira := Vector3.ZERO       ## punto del mundo
	var recula := 0.0              ## 0..1: culatazo
	var tira := 0.0                ## 0..1: se echa atras y recoge el codo

	var _i := {}
	var _rumbo := Vector3.BACK     ## ultima direccion del arma, en ejes del esqueleto


	func _gira(esq: Skeleton3D, hueso: String, q: Quaternion) -> void:
		var g := esq.get_bone_global_pose(_i[hueso])
		g.basis = Basis(q) * g.basis
		esq.set_bone_global_pose(_i[hueso], g)


	func _process_modification_with_delta(_dt: float) -> void:
		var esq := get_skeleton()
		if _i.is_empty():
			for n: String in HUESOS:
				_i[n] = esq.find_bone(n)
		var punto := esq.get_global_transform_interpolated().affine_inverse() * mira
		var k := smoothstep(0.0, 1.0, tira)
		var cabeza := esq.get_bone_global_pose(_i["Head"]).basis
		var mano := esq.get_bone_global_pose(_i["hand_l"]).basis
		_gira(esq, "spine_01", Quaternion(Vector3.RIGHT, -ECHA * k - 0.09 * recula))
		_gira(esq, "spine_02", Quaternion(Vector3.UP, -TUERCE - TUERCE_TIRA * k))
		_gira(esq, "neck_01", Quaternion(Vector3.UP, (TUERCE + TUERCE_TIRA * k) * 0.5))
		var g := esq.get_bone_global_pose(_i["Head"])
		esq.set_bone_global_pose(_i["Head"], Transform3D(cabeza, g.origin))
		# brazo derecho
		var s := esq.get_bone_global_pose(_i["upperarm_r"])
		var c := esq.get_bone_global_pose(_i["lowerarm_r"])
		var d := punto - s.origin
		d = d.normalized() if d.length() > CERCA else _rumbo
		var lado := d.cross(Vector3.UP).normalized()
		var atras := maxf(recula * 0.55, k)
		var brazo := (d * lerpf(0.84, 0.30, atras) + lado * lerpf(0.52, 0.70, atras) + Vector3.UP * lerpf(0.02, -0.22, atras)).normalized()
		var codo := s.origin + brazo * s.origin.distance_to(c.origin)
		if punto.distance_to(codo) > CERCA:
			_rumbo = (punto - codo).normalized()
		esq.set_bone_global_pose(_i["upperarm_r"], Transform3D(Basis(Quaternion((c.origin - s.origin).normalized(), brazo)) * s.basis, s.origin))
		var x := _rumbo.cross(Vector3.UP).normalized()
		var alto := x.cross(_rumbo)
		esq.set_bone_global_pose(_i["lowerarm_r"], Transform3D(Basis(x, _rumbo, alto), codo))
		_sujeta(esq, codo + _rumbo * 0.155 - alto * 0.115 - x * 0.035, mano)


	## Dobla el brazo izquierdo para que la muneca llegue a `meta`, con el codo hacia abajo
	func _sujeta(esq: Skeleton3D, meta: Vector3, mano: Basis) -> void:
		var s := esq.get_bone_global_pose(_i["upperarm_l"])
		var c := esq.get_bone_global_pose(_i["lowerarm_l"]).origin
		var m := esq.get_bone_global_pose(_i["hand_l"]).origin
		var a := s.origin.distance_to(c)
		var b := c.distance_to(m)
		var n := (meta - s.origin).normalized()
		var lejos := clampf(s.origin.distance_to(meta), 0.12, (a + b) * 0.995)
		var polo := Vector3(0.35, -1.0, 0.1)
		polo = (polo - n * n.dot(polo)).normalized()
		var co := clampf((a * a + lejos * lejos - b * b) / (2.0 * a * lejos), -1.0, 1.0)
		var codo := s.origin + n * a * co + polo * a * sqrt(1.0 - co * co)
		esq.set_bone_global_pose(_i["upperarm_l"], Transform3D(Basis(Quaternion((c - s.origin).normalized(), (codo - s.origin).normalized())) * s.basis, s.origin))
		var g := esq.get_bone_global_pose(_i["lowerarm_l"])
		m = esq.get_bone_global_pose(_i["hand_l"]).origin
		var fin := s.origin + n * lejos
		esq.set_bone_global_pose(_i["lowerarm_l"], Transform3D(Basis(Quaternion((m - g.origin).normalized(), (fin - g.origin).normalized())) * g.basis, g.origin))
		g = esq.get_bone_global_pose(_i["hand_l"])
		esq.set_bone_global_pose(_i["hand_l"], Transform3D(mano, g.origin))
