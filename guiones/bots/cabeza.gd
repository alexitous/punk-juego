class_name Cabeza
extends RefCounted
## La cabeza de quien pelea sin que nadie lo lleve: elige presa, tiene una idea, se pone a la distancia que le conviene, rodea las paredes, y pulsa y suelta.
## Mueve un joystick y unos botones de mentira; el cuerpo es el de quien la lleva. La llevan los rivales (Bot), los marines (CabezaMarine) y, mientras
## tiene pulsado el boton Auto, quien juega (Piloto).

const GANAS := 0.3                     ## lo que crece el peso de una habilidad por cada otra que lanza sin usarla
const LEJANO := 26.0                   ## con la presa mas lejos que esto, mira menos veces por donde se va
const CAMBIA := Vector2(2.5, 4.5)     ## segundos entre replantearse a quien ataca
const RESPIRO := Vector2(0.45, 1.30)  ## segundos entre una habilidad y la siguiente
const PLAZO := 3.0                    ## segundos que persigue una ocasion antes de buscar otra
const PERDONA := 5.0                  ## tras un encierro, segundos en que no vuelve a encerrar al jugador
const REVANCHA := 0.6                 ## probabilidad de revolverse contra quien le acaba de dar
const PREFIERE_BOTS := 2.5            ## metros de ventaja que le da al jugador: que tambien peleen entre ellos
const HERIDO := 0.55                  ## parte de la vida por debajo de la cual piensa en curarse o escapar
const SE_LE_PASA := 12.0              ## segundos sin que le den a el ni a los suyos hasta que quien se defendia vuelve a lo suyo...
const LO_DEJA := 30.0                 ## ...y metros a los que deja de perseguir
const PASEA := 0.50                   ## parte del joystick con que anda quien esta en paz: al paso
const YA_ESTA := 0.45                 ## metros a los que da por bueno el sitio al que iba

var quien: Jugador
var humano: Jugador                   ## a quien le da ventaja y con quien vuelve si se queda sin pelea; null, con nadie
var presa: Luchador:                  ## a quien ataca
	get:
		return presa if is_instance_valid(presa) else null
var cede := PREFIERE_BOTS             ## metros de ventaja que le da al jugador al elegir presa
var respiro := RESPIRO
var usadas := {}                      ## id de habilidad -> veces que la ha lanzado

var paz := false                      ## va a lo suyo: solo pelea contra quien le haya dado a el o a los suyos (Cuadrilla)
var contra: Luchador:                 ## contra quien, mientras le dura el enfado
	get:
		return contra if is_instance_valid(contra) else null
var va_a := Vector3.INF               ## en paz, donde quiere estar
var mira_a := Vector3.INF             ## y hacia donde mira una vez alli

var _enfado := 0.0
var _por := Vector3.INF               ## la esquina por la que pasa
var _busca_por := 0.0
var _elige_en := 0.0
var _pausa := 0.5
var _idea: Tecnica                    ## la que quiere usar en cuanto este a tiro
var _plan := {}
var _plazo := 0.0
var _usa: Tecnica                     ## la que esta usando
var _t := 0.0                         ## segundos usandola
var _dura := 0.0
var _toques := 0
var _ultimo := 0.0                    ## segundo del ultimo toque
var _pulsada := false
var _lado := 1.0
var _cambia_lado := 0.0
var _memoria: Array[float] = []       ## vida que tenia en los ultimos tres segundos, cada medio
var _memoria_t := 0.0
var _olvidada := {}                    ## habilidad -> cuantas ha lanzado desde la ultima vez que uso esa
var _a_la_vista := true               ## no hay una pared de la villa entre su presa y el
var _tapado := 0.0                    ## segundos que lleva sin verla
var _mira_en := 0.0
var _esquina := Vector3.ZERO          ## hacia donde andar para rodear lo que la tapa
var _parado := 0.0                    ## segundos empujando sin avanzar
var _donde := Vector3.ZERO
var _suelta_t := 0.0                  ## segundos que le quedan andando hacia `_salida` para soltarse de una esquina
var _salida := Vector3.ZERO
var _a_otro_sitio := false            ## no anda respecto a su presa, sino hacia donde le ha dicho `_pon_hacia`


func _init(j: Jugador) -> void:
	quien = j


## Un paso de la pelea: decide y mueve los mandos. Va antes que el de quien la lleva
func paso(dt: float) -> void:
	_a_otro_sitio = false
	_piensa(dt)
	if Escenario.actual:
		_esquiva(dt)


## Deja lo que estuviera haciendo y lo que pensara hacer
func olvida() -> void:
	_suelta_boton()
	_usa = null
	_idea = null


## Se lo mandan: lo siguiente que hace es eso y a ese, aunque acabara de hacerlo
func manda(t: Tecnica, a: Luchador) -> void:
	presa = a
	_elige_en = CAMBIA.y
	_idea = t
	_plan = Tacticas.de(t.id).merged({"desde": 0.0}, true)      # no se aparta para coger carrerilla
	_plazo = PLAZO + 1.0
	_pausa = 0.0
	t.recarga = 0.0


## Empieza de cero, con otra fruta o recien llegado: descansa un poco antes de lanzar nada
func estrena() -> void:
	_pausa = randf_range(0.5, 1.0)
	_memoria.clear()
	_olvidada.clear()


# ---------------------------------------------------------------- los mandos

## El joystick, relativo a `_angulo()`
func _pon(v: Vector2) -> void:
	quien.entrada.vector = v


func _palanca() -> Vector2:
	return quien.entrada.vector


## Hacia donde mira la camara. La de los rivales es de mentira y se clava en su presa; la de quien juega no puede dar saltos
func _mira(guinada: float) -> void:
	quien.camara.guinada = guinada


func _angulo() -> float:
	return quien.camara.guinada


## Con el joystick hacia ese lado del mundo, mire a donde mire
func _pon_hacia(d: Vector3) -> void:
	var v := d.rotated(Vector3.UP, -_angulo())
	_pon(Vector2(v.x, v.z))
	_a_otro_sitio = true


## Las habilidades van a por el que tenga elegido
func _marca() -> void:
	quien.seleccion.elegido = presa


## Con el arma que toque en la mano
func _empunna(t: Tecnica) -> void:
	if quien.repertorio.posturas and quien.repertorio.en_marcha() == null:
		quien.repertorio.modo = quien.repertorio.modo_de(t)


# ---------------------------------------------------------------- en paz

## Le han dado, a el o a uno de los suyos: ahora va contra ese, hasta que se le pase
func enfada(con: Luchador) -> void:
	if not paz or con == null or con.bando == quien.bando or not quien.en_pie():
		return
	_enfado = SE_LE_PASA
	if contra == con:
		return
	contra = con
	quien.apunta = NAN
	presa = con
	_idea = null
	_elige_en = randf_range(CAMBIA.x, CAMBIA.y)
	_pausa = randf_range(0.35, 0.9)      # lo que tarda en echar mano a lo suyo
	_de_humor(true)


func _se_calma(dt: float) -> void:
	if contra == null and presa == null:
		return
	_enfado -= dt
	var c := contra
	if _enfado <= 0.0 or c == null or not c.en_pie() or quien.global_position.distance_to(c.global_position) > LO_DEJA:
		perdona()


## Se le ha pasado
func perdona() -> void:
	contra = null
	presa = null
	_enfado = 0.0
	olvida()
	quien.apunta = NAN
	_busca_por = 0.0
	_de_humor(false)


## Acaba de enfadarse, o se le ha pasado
func _de_humor(_enfadado: bool) -> void:
	pass


## Va al paso hasta donde le toca y alli se queda, mirando a los suyos
func _pasea(dt: float) -> void:
	var d := va_a - quien.global_position if va_a.is_finite() else Vector3.ZERO
	d.y = 0.0
	if d.length() < YA_ESTA:
		_pon(Vector2.ZERO)
		var m := mira_a - quien.global_position if mira_a.is_finite() else Vector3.ZERO
		quien.apunta = atan2(m.x, m.z) if Vector2(m.x, m.z).length() > 0.2 else NAN
		return
	quien.apunta = NAN
	_busca_por -= dt
	if _busca_por <= 0.0 or not _por.is_finite() or quien.global_position.distance_to(_por) < 0.5:
		_busca_por = randf_range(0.35, 0.55)
		_por = Escenario.actual.camino(quien.global_position, va_a) if Escenario.actual else va_a
	var h := _por - quien.global_position
	_mira(atan2(-h.x, -h.z))
	_pon(Vector2(0.0, -PASEA))


# ---------------------------------------------------------------- a quien y por donde

func _piensa(dt: float) -> void:
	_recuerda(dt)
	if paz:
		_se_calma(dt)
	if not quien.puede_actuar():
		_suelta_boton()
		if _usa != null and not _usa.activa:
			_acaba()
		_pon(Vector2.ZERO)
		return
	_elige_en -= dt
	if paz and contra == null:
		presa = null
	elif _elige_en <= 0.0 or not _vale(presa):
		_elige_presa()
	if presa == null:   # nadie a la vista: pasea hacia el jugador si se ha quedado lejos
		_suelta_boton()
		_usa = null
		if paz:
			_pasea(dt)
		else:
			_vuelve_a_la_zona()
		return
	var d := presa.global_position - quien.global_position
	d.y = 0.0
	var lejos := d.length()
	_mira(atan2(-d.x, -d.z))
	_marca()
	_vigila(dt)
	_cambia_lado -= dt
	if _cambia_lado <= 0.0:
		_cambia_lado = randf_range(0.7, 1.9)
		_lado = -_lado if randf() < 0.65 else _lado
	if _usa != null:
		_sigue(dt, lejos)
		return
	_pausa -= dt
	_plazo -= dt
	if _idea == null or _plazo <= 0.0 or _idea.recarga > 0.0:
		_ten_una_idea(lejos)
	_anda(lejos)
	if _a_punto(lejos):
		_empieza(lejos)


## Ya puede lanzar lo que tenia pensado: ha descansado, esta a la distancia que toca y no hay una pared en medio
func _a_punto(lejos: float) -> bool:
	return _pausa <= 0.0 and _idea != null and lejos >= _plan["desde"] and lejos <= _plan["hasta"] and (_a_la_vista or _plan["hace"] != "ataca")


func _vale(e: Luchador) -> bool:
	return e != null and e.is_inside_tree() and e.en_pie() and not e.oculto and not e.sin_senas and not e.de_charla and e.bando != quien.bando \
			and (not paz or contra != null and e.bando == contra.bando)


## El mas a mano, mejor si esta herido y si no lo tienen ya rodeado
func _elige_presa() -> void:
	_elige_en = randf_range(CAMBIA.x, CAMBIA.y)
	var mejor: Luchador = null
	var nota := INF
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or not _vale(e):
			continue
		var v := quien.global_position.distance_to(e.global_position) - 4.0 * (1.0 - e.vida / e.vida_maxima) + randf() * 2.5
		if e == presa:
			v -= 2.0
		if e == humano:
			v += cede
		if Escenario.actual and Escenario.actual.tapa(quien.pecho(), e.pecho()):
			v += 5.0
		for b in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
			if b is Bot and b != quien and (b as Bot).presa == e:
				v += 3.5
		if v < nota:
			nota = v
			mejor = e
	if mejor != presa:
		_idea = null
	presa = mejor


## Va a por el que probablemente le ha dado: el mas cercano de los que acaban de usar una habilidad
func se_revuelve() -> void:
	var mejor: Jugador = null
	var cuanto := 16.0
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Jugador
		if e == null or e == quien or not _vale(e) or e.lanzo_hace > 1.6:
			continue
		var d := quien.global_position.distance_to(e.global_position)
		if d < cuanto:
			cuanto = d
			mejor = e
	if mejor != null and mejor != presa:
		presa = mejor
		_idea = null
		_elige_en = randf_range(CAMBIA.x, CAMBIA.y)


func distrae(senuelo: Luchador, de: Luchador) -> void:
	if presa == de:
		presa = senuelo
		_elige_en = 2.0


## Mira cada poco si una pared le tapa a su presa y, si es asi, por donde se la rodea. A traves de ella no ataca
func _vigila(dt: float) -> void:
	var villa := Escenario.actual
	if villa == null:
		return
	_mira_en -= dt
	# de lejos, menos veces: buscar el camino de una punta a otra del pueblo cuesta catorce veces mas que por el barrio
	var lejos := quien.global_position.distance_squared_to(presa.global_position) > LEJANO * LEJANO
	if _mira_en <= 0.0 and (not lejos or _mira_en <= -0.4 or quien.global_position.distance_to(_esquina) < 1.0):
		_mira_en = 0.12
		_a_la_vista = not villa.tapa(quien.global_position + Vector3.UP * 1.1, presa.global_position + Vector3.UP * 1.1, 0.12)
		_esquina = villa.camino(quien.global_position, presa.global_position)
	_tapado = 0.0 if _a_la_vista else _tapado + dt
	if _tapado > 0.3 and _pulsada and _plan["hace"] == "ataca":   # se le ha metido detras de una esquina: suelta
		_suelta_boton()


## Ultima palabra sobre el joystick: rodea las paredes y no se queda empujando una. El joystick es relativo a la guinada, que apunta
## a la presa y no se toca: lo que gira es el vector
func _esquiva(dt: float) -> void:
	var v := _palanca()
	var fuerza := v.length()
	var villa := Escenario.actual
	_suelta_t -= dt
	if _usa != null and _usa.activa and _usa.paso() < 0.1 or not quien.puede_actuar():
		_parado = 0.0
		return
	var hacia := Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, _angulo())
	if _suelta_t > 0.0:
		hacia = _salida - quien.global_position
		fuerza = 1.0
	elif presa != null and not _a_la_vista and not _a_otro_sitio:
		hacia = _esquina - quien.global_position
		fuerza = maxf(fuerza, 1.0)
	elif presa != null and not _a_otro_sitio and fuerza > 0.0 and hacia.dot(presa.global_position - quien.global_position) > 0.0:
		var directo := presa.global_position - quien.global_position
		if _esquina.distance_to(presa.global_position) > 0.5:   # la ve, pero de frente no cabe: un barril, una farola, una esquina
			hacia = hacia.rotated(Vector3.UP, directo.signed_angle_to(_esquina - quien.global_position, Vector3.UP))
	hacia.y = 0.0
	if fuerza <= 0.0 or hacia.length() < 0.05:
		_parado = 0.0
		return
	hacia = hacia.normalized()
	var pies := quien.global_position + Vector3.UP * 0.5
	var c := villa.corta(pies, pies + hacia * 0.9, quien.radio + 0.06)
	if not c.is_empty() and _estorba(villa):   # resbala por la pared; si le viene de frente, prueba por el otro lado
		var n: Vector3 = c["normal"]
		var de_lado := Vector3(-n.z, 0.0, n.x)
		var s := hacia.dot(de_lado)
		if absf(s) < 0.35:
			s = _lado
		hacia = (de_lado * signf(s) + n * 0.15).normalized()
		if villa.tapa(pies, pies + hacia * 0.7, quien.radio + 0.04):   # rincon
			_lado = -_lado
			hacia = (n - de_lado * signf(s)).normalized()
	# si aun asi no avanza, sale unos pasos hacia donde haya sitio
	_parado = _parado + dt if quien.global_position.distance_to(_donde) < 0.25 else 0.0
	if _parado == 0.0:
		_donde = quien.global_position
	elif _parado > 0.8:
		_parado = 0.0
		_lado = -_lado
		var mejor := -1.0
		for k in 10:
			var a := randf_range(-PI, PI)
			var p := quien.global_position + Vector3(sin(a), 0.0, cos(a)) * 2.2
			if villa.libre(p, quien.radio + 0.15) and not villa.tapa(pies, p + Vector3.UP * 0.5, quien.radio + 0.02):
				var gusta := 1.0 - 0.02 * p.distance_to(_esquina if presa != null else p)
				if gusta > mejor:
					mejor = gusta
					_salida = p
		_suelta_t = 0.6 if mejor >= 0.0 else 0.0
	hacia = hacia.rotated(Vector3.UP, -_angulo())
	_pon(Vector2(hacia.x, hacia.z) * fuerza)


## Con eso con lo que acaba de topar `Escenario.corta` no hay quien pase
func _estorba(_villa: Escenario) -> bool:
	return true


func _vuelve_a_la_zona() -> void:
	_pon(Vector2.ZERO)
	if humano == null:
		return
	var d := humano.global_position - quien.global_position
	d.y = 0.0
	if d.length() > Bot.CERCA.x:
		if Escenario.actual:
			d = Escenario.actual.camino(quien.global_position, humano.global_position) - quien.global_position
		_mira(atan2(-d.x, -d.z))
		_pon(Vector2(0.0, -0.8))


# ---------------------------------------------------------------- con que

## Elige la siguiente habilidad entre las que tiene listas, segun la distancia y como le va
func _ten_una_idea(lejos: float) -> void:
	_plazo = PLAZO
	_idea = null
	var total := 0.0
	var pesos := []
	var lista := quien.repertorio.fruta + quien.repertorio.fisico
	for p in quien.repertorio.posturas:
		lista.append_array(p["tecnicas"])
	for t in lista:
		var peso := _cuanto_apetece(t, Tacticas.de(t.id), lejos)
		if quien.dotes != null:      # le gusta mas lo que mejor sabe hacer
			peso *= quien.dotes.confia(t)
		pesos.append(peso)
		total += peso
	if total <= 0.0:
		_plan = Tacticas.BASE
		return
	var x := randf() * total
	for i in lista.size():
		x -= pesos[i]
		if x <= 0.0 and pesos[i] > 0.0:
			_idea = lista[i]
			break
	_plan = Tacticas.de(_idea.id if _idea else "")


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if not t.lista or t.recarga > 0.0:
		return 0.0
	var peso: float = p["peso"]
	match p["hace"]:
		"defiende":
			peso *= 2.6 if quien._sin_dano < 0.7 else 0.12
		"cura":
			peso = 3.0 if quien.vida < quien.vida_maxima * HERIDO else 0.0
		"huye":
			peso *= 1.8 if quien.vida < quien.vida_maxima * HERIDO or quien._sin_dano < 0.7 else 0.25
		"rebobina":
			peso = 5.0 if not _memoria.is_empty() and _memoria[0] - quien.vida > 25.0 else 0.0
	# al jugador no se le encadena un encierro con otro
	if p["atrapa"] and presa is Jugador and not presa is Bot and (presa.preso or (presa as Jugador).suelto_hace < PERDONA):
		return 0.0
	if p["atrapa"] and presa.preso:
		return 0.0
	# las que hace mucho que no usa le apetecen mas: asi las ensena todas
	peso *= 1.0 + GANAS * minf(_olvidada.get(t.id, 0), 12.0)
	# lo que tenga que andar para usarla le quita ganas
	return peso / (1.0 + 0.35 * maxf(0.0, maxf(p["desde"] - lejos, lejos - p["hasta"])))


func _recuerda(dt: float) -> void:
	_memoria_t -= dt
	if _memoria_t <= 0.0:
		_memoria_t = 0.5
		_memoria.append(quien.vida)
		if _memoria.size() > 6:
			_memoria.pop_front()


# ---------------------------------------------------------------- pies y botones

## Se pone a la distancia que le conviene para lo que quiere hacer y, mientras tanto, no se esta quieto
func _anda(lejos: float) -> void:
	var desde: float = _plan.get("desde", 0.0)
	var hasta: float = _plan.get("hasta", 8.0)
	var v := Vector2.ZERO
	if lejos > hasta * 0.92:
		v = Vector2(_lado * 0.12, -1.35 if lejos > hasta + 3.5 else -1.0)
	elif lejos < desde + 0.3:
		v = Vector2(_lado * 0.45, 0.9)
	elif lejos > 1.0:
		v = Vector2(_lado * 0.8, 0.0)
	_pon(v)


func _pisa(lejos: float) -> void:
	match _plan["mueve"]:
		"persigue":
			_pon(Vector2(0.0, -1.0) if lejos > 0.9 else Vector2.ZERO)
		"rodea":
			_pon(Vector2(_lado * 0.7, 0.35 if lejos < _plan["desde"] else 0.0))
		_:
			_pon(Vector2.ZERO)


func _empieza(lejos: float) -> void:
	_pisa(lejos)
	_empunna(_idea)
	if not quien.repertorio.lanza(_idea, quien):
		_idea = null
		return
	_usa = _idea
	_idea = null
	_pulsada = true
	_t = 0.0
	_ultimo = 0.0
	_toques = 1
	_dura = randf_range(_plan["dura"].x, _plan["dura"].y)
	usadas[_usa.id] = usadas.get(_usa.id, 0) + 1
	for t in quien.repertorio.fruta:
		_olvidada[t.id] = 0 if t == _usa else _olvidada.get(t.id, 0) + 1


func _sigue(dt: float, lejos: float) -> void:
	_t += dt
	_pisa(lejos)
	match _plan["como"]:
		Tacticas.TOQUE:
			if _t > 0.08:
				_suelta_boton()
			if not _usa.activa and _t > 0.15:
				_acaba()
		Tacticas.SERIE:
			if _t - _ultimo > 0.06:
				_suelta_boton()
			if _t - _ultimo >= _plan["ritmo"]:
				if _toques < _plan["toques"] and lejos < _plan["hasta"] * 1.4 + 0.5:
					if quien.repertorio.lanza(_usa, quien):
						_pulsada = true
						_toques += 1
						_ultimo = _t
					elif _usa.recarga > 0.0 or _t - _ultimo > 1.2:
						_acaba()
				elif not _usa.activa:
					_acaba()
		_:
			if _t >= _dura or (_usa.id == "buceo" and _t > 0.7 and lejos < 1.1):
				_suelta_boton()
			if not _pulsada and not _usa.activa:
				_acaba()
			elif _pulsada and not _usa.activa and _t > 0.2:   # se ha acabado sola antes de soltar
				_suelta_boton()
				_acaba()
	if _usa != null and _t > 7.0:   # algo se ha quedado enganchado: lo deja
		_suelta_boton()
		_acaba()


func _suelta_boton() -> void:
	if _pulsada:
		_pulsada = false
		if _usa != null:
			_usa.suelta(quien)


func _acaba() -> void:
	_suelta_boton()
	_usa = null
	_pausa = randf_range(respiro.x, respiro.y)
