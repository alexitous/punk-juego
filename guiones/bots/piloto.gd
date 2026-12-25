class_name Piloto
extends Cabeza
## El boton Auto: mientras se mantiene pulsado, la cabeza de los rivales pelea por quien juega. Al soltarlo se para, como si se levantaran todos los dedos,
## y vuelve a la postura que tenia.
## Mandan los dedos: el joystick lleva los pies, la habilidad que se pulse sale antes que las suyas y la camara es de quien la arrastra durante un rato.
##
## La camara de los rivales es de mentira y se clava en su presa; la de verdad gira poco a poco (CamaraTercera.busca). Para que las habilidades apunten bien
## mientras tanto, durante el paso de fisica del personaje la guinada es la de su cabeza y al acabarlo vuelve la de verdad: nadie llega a verlo.

const SOSIEGO := Vector2(0.12, 0.42)   ## segundos entre una habilidad y la siguiente: la mitad que un rival
const SUYA := 2.0                      ## segundos que la camara es de quien la ha arrastrado
const PACIENCIA := 1.2                 ## segundos que guarda la habilidad que se ha pulsado con otra a medias
const FRENADA := 0.70                  ## parte de lo que puede frenar con la que cuenta para pararse a tiempo
const VUELTAS := 3.0                   ## metros por segundo a los que da vueltas alrededor de su presa, corra lo que corra
const DESPACIO := 2.8                  ## a los que llega a una pared
const SE_ABRE := 0.45                  ## metros que puede abrirse al doblar una esquina
const RAYO := 4.0                      ## con tantas veces mas de velocidad ya pelea a carreras: se planta delante, pega y a por el siguiente
const PEGADO := 1.15                   ## metros a los que se planta delante de su presa
const A_SU_LADO := 2.5                 ## tan cerca, su presa se ve mire hacia donde mire la camara
const SEGUIDOS := 14.0                 ## metros hasta los que la camara no se vuelve hacia cada rival cuando va de uno a otro en un parpadeo...
const SUELTA := 1.2                    ## ...mientras no quede mas de estos radianes a un lado
const RECOGE := 4.0                    ## y las veces mas deprisa que acaba entonces lo que le queda a una habilidad que ya ha dado
const TOQUES := 4.0                    ## y los que da seguidos como mucho antes de irse a por otro
const CALMA := 0.15                    ## segundos sin volver a dar para saber que ya no va a dar mas
const PRISA := 1.5                     ## lo que pesa entonces en la eleccion lo que ha visto que quita cada una por segundo
const CUERPO_A_CUERPO := 1.6           ## y lo que le gustan de mas entonces los ataques de cerca
const FINO := 0.07                     ## radianes a los que deja a su presa del centro cuando la habilidad va hacia donde mira la camara
const MALHERIDO := 0.35                ## parte de la vida por debajo de la cual mira primero por si mismo
const ESPERA := 0.9                    ## segundos que espera como mucho a que la camara llegue a verla
const A_LO_SUYO := 7.0                 ## y a quien va a lo suyo lo ve tanto mas lejos: primero, los que ya van a por el
const PUERTA := Vector2(24.0, 16.0)    ## a menos de estos metros del dueno que espera en su pista, lo ve estos otros mas cerca: quien se planta ahi con Auto quiere esa pelea, y su tropa no se acaba
const GIRAN := ["cambiazo"]            ## las que mueven ellas la camara: se les deja
const DE_FRENTE := ["ballena", "medusas", "enhebra", "capilla", "ovejas"]      ## las que van hacia donde se mira, sin buscar a nadie

var puesto := false
var tenia := 0                         ## la postura de quien juega: la que tenia, o la que haya elegido despues. Es la que ensenan los botones
var _vuelve := false                   ## suelto, pero con una habilidad a medias: la postura vuelve al acabarla
var _suyo: Luchador                    ## el rival que ha elegido quien juega
var _marcado: Luchador                 ## el que ha marcado el
var _de_verdad := 0.0                  ## la guinada que se ve
var _puesta := 0.0                     ## la que ven las habilidades en este paso
var _dentro := false                   ## a medio paso, con la guinada cambiada
var _la_lleva_ella := false            ## esta en marcha una habilidad que mueve la camara por su cuenta
var _suya: Tecnica                     ## la habilidad que ha pulsado quien juega
var _suya_t := 0.0
var _suya_sale := false                ## ya esta en marcha
var _suya_dedo := false                ## y sigue pulsandola
var _espera := 0.0
var _recien: Luchador                  ## al que acaba de pegar
var _a_quien: Luchador                 ## a por quien va la habilidad que tiene en marcha
var _le_queda := 0.0                   ## la vida que le ha visto
var _ha_dado := false                  ## y si ya le ha dado, con esta o, si son varios toques, con el ultimo
var _dio_hace := 0.0
var _vidas := {}                       ## la que le ha visto a cada rival en el paso anterior
var _quita := 0.0                      ## la que han perdido entre todos desde que empezo su ultima habilidad...
var _desde_que := 0.0                  ## ...y los segundos que hace
var _ultima := ""
var _rinde := {}                       ## habilidad -> vida por segundo, contando lo que tarda en llegar a la siguiente
var _media := 0.0
var mps := 0.0                         ## metros por segundo a los que quiere ir
var _via := PackedVector2Array()       ## camino hasta su presa, de medio en medio metro
var _en_via := 0                       ## hasta donde lo tiene ya repartido en esquinas
var _hitos: Array[Vector3] = []        ## esas esquinas
var _hasta := Vector3.ZERO             ## donde estaba su presa cuando lo busco
var _busca_en := 0.0
var _dicho := false                    ## ya ha avisado de que no queda nadie


func _init(j: Jugador) -> void:
	super(j)
	respiro = SOSIEGO
	cede = 0.0


# ---------------------------------------------------------------- el boton

func pulsa() -> void:
	if puesto or not quien.en_pie():
		return
	puesto = true
	_dicho = false
	if not _vuelve:
		tenia = quien.repertorio.modo
	_vuelve = false
	_suyo = quien.seleccion.elegido
	_marcado = null
	_suya = quien.repertorio.en_marcha()      # si tenia un dedo puesto en una habilidad, sigue siendo suya
	_suya_t = 0.0
	_suya_sale = _suya != null
	_suya_dedo = _suya != null
	presa = null
	_usa = null
	_idea = null
	_elige_en = 0.0
	_pausa = 0.0
	_mira_en = 0.0
	_a_la_vista = true
	_parado = 0.0
	_suelta_t = 0.0
	mps = 0.0
	_via.clear()
	_hitos.clear()
	_busca_en = 0.0
	_ultima = ""
	_vidas.clear()
	_memoria.clear()


## Como si se levantaran todos los dedos
func suelta() -> void:
	if not puesto:
		return
	puesto = false
	olvida()
	_suya = null
	quien.entrada.solo = Vector2.ZERO
	quien.camara.busca = NAN
	if quien.seleccion.elegido != null and quien.seleccion.elegido == _marcado and _marcado != _suyo:
		quien.seleccion.elige(null)
	_marcado = null
	_vuelve = true
	_recoge()


func _recoge() -> void:
	if quien.repertorio.en_marcha() != null:
		return
	_vuelve = false
	if tenia in quien.repertorio.modos():
		quien.repertorio.modo = tenia


## La postura que tienen que ensenar los botones: si fueran cambiando con las suyas, no habria forma de acertar a ninguno
func postura() -> int:
	return tenia if puesto or _vuelve else quien.repertorio.modo


## Quien juega ha tocado una habilidad: deja la suya y sale esa, en cuanto se pueda
func pide(t: Tecnica) -> void:
	if not t.puede() and not t.activa:
		return
	if t == _usa and t.activa:      # la que ya estaba usando el pasa a ser de la mano
		_pulsada = false
		_usa = null
	olvida()
	_suya = t
	_suya_t = 0.0
	_suya_sale = not t.puede()
	_suya_dedo = true


## Y ha levantado el dedo
func despide(t: Tecnica) -> void:
	if t == _suya:
		_suya_dedo = false
	elif t != _usa:
		t.suelta(quien)


## Cambia la postura de los botones. Con un dedo puesto en una habilidad, no: al levantarlo soltaria otra
func elige(m: int) -> bool:
	if m == tenia or _suya != null or not m in quien.repertorio.modos():
		return false
	tenia = m
	return true


# ---------------------------------------------------------------- cada paso

func paso(dt: float) -> void:
	if not puesto:
		if _vuelve:
			_recoge()
		return
	if not quien.en_pie():
		suelta()
		return
	_de_verdad = quien.camara.guinada
	_puesta = _de_verdad
	_dentro = true
	var t := quien.repertorio.en_marcha()
	_la_lleva_ella = t != null and t.id in GIRAN
	_mira_a_quien_toca()
	if _rayo() > 0.0:
		_apunta_lo_que_quita(dt)
	if not Farol.encendidos.is_empty() and Farol.da_en(quien):      # le da la luz del sereno: quieto hasta que pase
		_suelta_boton()
		_pon(Vector2.ZERO)
	elif not Hebra.tendidas.is_empty() and Hebra.sujeta(quien) != null:      # lo ha cosido la sastra: a pasar el hilo por las tijeras
		_suelta_boton()
		_ve_a(Hebra.sujeta(quien).salida())
	elif not Minero.embisten.is_empty() and Minero.refugio(quien).is_finite():      # el capitan de la mina va a embestir: detras de una columna
		_suelta_boton()
		_ve_a(Minero.refugio(quien))
	elif not Alcaide.enrocan.is_empty() and Alcaide.espera_en(quien).is_finite():      # el capitan de la Aldaba va a cambiarse por una torre: a esperarlo alli
		_suelta_boton()
		_ve_a(Alcaide.espera_en(quien))
	elif not Bulto.cuelgan.is_empty() and Bulto.lleva(quien).is_finite():      # la capitana de los cables le ha echado una carga: a llevarsela, y a un lado
		_suelta_boton()
		_ve_a(Bulto.lleva(quien))
	else:
		super(dt)
	if presa == null or not quien.puede_actuar():
		quien.camara.busca = NAN
	else:
		_encuadra()


## Derecho a ese sitio, mire hacia donde mire, y sin pasarse
func _ve_a(p: Vector3) -> void:
	var d := p - quien.global_position
	d.y = 0.0
	if not p.is_finite() or d.length() < 0.12:
		_pon(Vector2.ZERO)
		return
	var g := _angulo()
	_ve(Vector2(d.x * cos(g) - d.z * sin(g), d.x * sin(g) + d.z * cos(g)), maxf(1.5, _que_pueda_parar(d.length())))


## Acaba el paso del personaje: la camara vuelve a ser la de verdad. Lo que la haya girado una habilidad se le queda
func acaba_paso() -> void:
	if not _dentro:
		return
	_dentro = false
	quien.camara.guinada = wrapf(_de_verdad + wrapf(quien.camara.guinada - _puesta, -PI, PI), -PI, PI)
	quien.entrada.giro = 0.0


## Si quien juega toca a un rival con el boton puesto, va a por ese
func _mira_a_quien_toca() -> void:
	if not is_instance_valid(_suyo) or not _vale(_suyo):
		_suyo = null
	if not is_instance_valid(_marcado):
		_marcado = null
	var e := quien.seleccion.elegido
	if e != null and e != _marcado and e != _suyo and _vale(e):
		_suyo = e
		_elige_en = 0.0


func _piensa(dt: float) -> void:
	if _suya != null:
		_la_suya(dt)
	super(dt)


## La habilidad que ha pulsado quien juega: sale en cuanto acaba lo que hubiera a medias, y dura lo que dure el dedo
func _la_suya(dt: float) -> void:
	_suya_t += dt
	if _suya_sale:
		if not _suya_dedo and _suya_t > 0.08:
			_suya.suelta(quien)
		if not _suya.activa and _suya_t > 0.3:
			_suya = null
		return
	var otra := quien.repertorio.en_marcha()
	if quien.puede_actuar() and (otra == null or otra == _suya):
		_empunna(_suya)
		_suya_sale = quien.repertorio.lanza(_suya, quien)
		_suya_t = 0.0
		if not _suya_sale:
			_suya = null
	elif _suya_t > PACIENCIA:
		_suya = null


## Nada sale antes de que se vea a quien ataca, y lo que va hacia donde mira la camara espera a tenerlo de frente
func _a_punto(lejos: float) -> bool:
	if _suya != null or quien.repertorio.en_marcha() != null or not super(lejos):
		return false
	if _plan["hace"] != "ataca":
		return true
	if lejos > lerpf(_plan["hasta"], _parada(_plan) + 0.7, _rayo()):      # con esas piernas, antes se planta delante
		return false
	var falta := absf(wrapf(_puesta - _de_verdad, -PI, PI))
	var fina := _de_frente(_idea, _plan)
	if falta <= (FINO * 1.6 if fina else (PI if lejos < A_SU_LADO else _holgura(lejos, 0.9))):
		_espera = 0.0
		return true
	_espera += quien.get_physics_process_delta_time()
	if _espera < ESPERA:
		return false
	_espera = 0.0
	if fina:      # la camara la lleva quien juega y no mira hacia alli: otra cosa
		_idea = null
		return false
	return true


## Malherido se cubre, se cura o se quita de en medio antes que un rival. Y a quien corre mucho no le cuesta nada acercarse: le gusta mas pegar de cerca
func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	var peso := super(t, p, lejos)
	if peso <= 0.0:
		return 0.0
	if quien.vida < quien.vida_maxima * MALHERIDO and p["hace"] != "ataca":
		peso *= 3.0
	elif p["hace"] == "defiende" and quien.vida > quien.vida_maxima * HERIDO:      # entero, le renta mas pegar que cubrirse
		peso *= lerpf(0.35, 0.08, _rayo())
	if _rayo() > 0.0 and _de_frente(t, p) and absf(wrapf(_puesta - _de_verdad, -PI, PI)) > 0.5:      # habria que esperar a la camara
		peso *= 1.0 - 0.7 * _rayo()
	var anda := maxf(0.0, maxf(p["desde"] - lejos, lejos - p["hasta"]))
	peso *= (1.0 + 0.35 * anda) / (1.0 + 0.35 * anda / quien.velocidad)
	if p["hace"] == "ataca" and _media > 0.0:      # con prisa, las que mas quitan para lo que le entretienen
		peso *= pow(clampf(float(_rinde.get(t.id, _media)) / _media, 0.2, 3.0), PRISA * _rayo())
	if p["hace"] == "ataca" and p["hasta"] <= 3.0:
		peso *= 1.0 + CUERPO_A_CUERPO * _rayo()
	return peso


## La habilidad sale hacia donde mira la camara, no hacia el elegido
func _de_frente(t: Tecnica, p: Dictionary) -> bool:
	return p["como"] == Tacticas.MANTEN and p["hace"] == "ataca" and p["hasta"] > 3.0 or t.id in DE_FRENTE or t.id in GIRAN


## Al que haya elegido quien juega; si no, al que elegiria un rival
func _elige_presa() -> void:
	if _suyo != null:
		_elige_en = 0.5
		if presa != _suyo:
			_idea = null
			_hitos.clear()
			_via.clear()
			presa = _suyo
		return
	_elige_en = randf_range(CAMBIA.x, CAMBIA.y)
	var de_frente := Vector3(-sin(_de_verdad), 0.0, -cos(_de_verdad))
	var mejor: Luchador = null
	var nota := INF
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or not _vale(e):
			continue
		var d := e.global_position - quien.global_position
		d.y = 0.0
		# el que tenga mas a mano para sus piernas, mejor si esta herido, si ya se ve en la pantalla y si no hay una pared en medio
		var v := d.length() / (0.5 + 0.5 * quien.velocidad) - 5.0 * (1.0 - e.vida / e.vida_maxima) + randf() * 1.5 - 1.2 * d.normalized().dot(de_frente)
		if Escenario.actual and Escenario.actual.tapa(quien.pecho(), e.pecho()):
			v += 5.0
		if e.preso:      # ya tiene bastante
			v += 6.0
		if e is Dueno and (e as Dueno).espera and d.length() < PUERTA.x and quien.vida > quien.vida_maxima * HERIDO:
			v -= PUERTA.y
		if e is Bot and (e as Bot).tranquilo():
			v += A_LO_SUYO
		if e == presa:
			v += -2.0 if _recien == null else 0.0
		if e == _recien:
			v += 3.0 * _rayo()
		if v < nota:
			nota = v
			mejor = e
	_recien = null
	if mejor == null and not _dicho:
		_dicho = true
		quien.avisa("No queda nadie con quien pelear")
	if mejor != presa:
		_idea = null
		_hitos.clear()
		_via.clear()
	presa = mejor


# ---------------------------------------------------------------- los mandos

func _pon(v: Vector2) -> void:
	quien.entrada.solo = v
	if v == Vector2.ZERO:
		mps = 0.0


func _palanca() -> Vector2:
	return quien.entrada.solo


func _mira(guinada: float) -> void:
	if _la_lleva_ella:
		return
	quien.camara.guinada = guinada
	quien.entrada.giro = wrapf(guinada - _de_verdad, -PI, PI)
	_puesta = guinada


func _marca() -> void:
	if quien.global_position.distance_to(presa.global_position) < Seleccion.SE_PIERDE:
		quien.seleccion.elegido = presa
		_marcado = presa


func _empunna(t: Tecnica) -> void:
	var modo := quien.repertorio.modo_de(t)
	if modo == quien.repertorio.modo or quien.repertorio.en_marcha() != null:
		return
	quien.repertorio.modo = modo
	if quien.arsenal != null:      # la lanza en este mismo paso: si no baja antes la guardia del sable, se le quedan asi los brazos
		quien.arsenal.con_la_postura(0.0)


func _empieza(lejos: float) -> void:
	if _idea.id in GIRAN:      # empiezan a contar desde donde esta la camara: la de verdad
		_mira(_de_verdad)
	var r := _rayo()
	if r > 0.0:      # llega y se clava; y no se entretiene: un combo y a por otro
		quien.rapidez = minf(quien.rapidez, VUELTAS)
		_plan["toques"] = roundi(lerpf(_plan["toques"], minf(_plan["toques"], TOQUES), r))
		_plan["ritmo"] = float(_plan["ritmo"]) / quien.presteza()
		if _plan["hace"] == "defiende":
			_plan["dura"] = (_plan["dura"] as Vector2) * lerpf(1.0, 0.5, r)
	super(lejos)
	_a_quien = presa
	_le_queda = presa.vida
	_ha_dado = false
	if _usa != null:
		if _ultima != "" and _desde_que < 8.0:
			var da := _quita / maxf(_desde_que, 0.1)
			_rinde[_ultima] = lerpf(_rinde.get(_ultima, da), da, 0.4)
			var suyas := quien.repertorio.todas().filter(func(t: Tecnica) -> bool: return _rinde.has(t.id))      # si ha comido otra fruta, las de antes ya no cuentan
			_media = suyas.reduce(func(s: float, t: Tecnica) -> float: return s + float(_rinde[t.id]), 0.0) / maxi(1, suyas.size())
		_ultima = _usa.id
		_quita = 0.0
		_desde_que = 0.0


## Lo que van perdiendo los rivales, para saber que habilidades le rinden
func _apunta_lo_que_quita(dt: float) -> void:
	_desde_que += dt
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando != quien.bando:
			var tenia_: float = _vidas.get(e.get_instance_id(), e.vida)
			_quita += maxf(0.0, tenia_ - e.vida)
			_vidas[e.get_instance_id()] = e.vida


## Con piernas de sobra no se entretiene: en cuanto da, el siguiente toque; y si ya ha caido, lo deja y a por otro
func _sigue(dt: float, lejos: float) -> void:
	var r := _rayo()
	var toque := _toques
	if r > 0.0 and _plan["hace"] == "ataca":
		var cae := not is_instance_valid(_a_quien) or not _a_quien.en_pie()
		_dio_hace += dt
		if cae:
			_ha_dado = true
			_dio_hace = CALMA
		else:
			if _a_quien.vida < _le_queda - 0.01:
				_ha_dado = true
				_dio_hace = 0.0
			_le_queda = _a_quien.vida
		if _plan["como"] == Tacticas.SERIE:
			if cae:
				_toques = maxi(_toques, _plan["toques"])
			elif _ha_dado and not _usa.activa and randf() < r:
				_ultimo = minf(_ultimo, _t - float(_plan["ritmo"]))
		elif cae and _plan["como"] == Tacticas.MANTEN:
			_suelta_boton()
	super(dt, lejos)
	if _toques > toque and _pulsada:
		_ha_dado = false


## Cuantas veces mas deprisa pasa el tiempo para lo que esta usando. Solo se nota con piernas de sobra y cuando ya ha dado: se acorta lo que tarda en recogerse,
## no el golpe
func cola(t: Tecnica) -> float:
	if not puesto or t != _usa or not _ha_dado or _plan["como"] != Tacticas.SERIE and (_pulsada or _dio_hace < CALMA):
		return 1.0
	return 1.0 + RECOGE * _rayo()


## Con piernas de sobra casi no descansa, y despues de cada una mira si hay otro al que ir
func _acaba() -> void:
	super()
	var r := _rayo()
	_pausa /= 1.0 + 4.0 * r
	_ha_dado = false
	if r > 0.0 and _suyo == null:
		_recien = _a_quien if is_instance_valid(_a_quien) else null
		_elige_en = 0.0


# ---------------------------------------------------------------- la camara

## Radianes que puede quedar la presa a un lado y seguir viendose bien. De cerca son muchos: la camara va detras y casi no se mueve en la pantalla
func _holgura(lejos: float, parte: float) -> float:
	var atras := quien.camara.lente.global_position.distance_to(quien.global_position)
	return asin(clampf(tan(quien.camara.medio_ancho() * parte) * (atras + lejos) / maxf(lejos, 0.3), 0.0, 0.94))


## Le dice a la camara hacia donde girar: hasta tener a la presa a la vista y, si no se la ve, hacia donde anda
func _encuadra() -> void:
	var cam := quien.camara
	if cam._sin_tocar < SUYA or _la_lleva_ella:
		cam.busca = NAN
		return
	var d := (presa.global_position if _a_la_vista else _esquina) - quien.global_position
	d.y = 0.0
	var lejos := d.length()
	if lejos < 0.4:
		cam.busca = NAN
		return
	var g := atan2(-d.x, -d.z)
	var falta := wrapf(g - _de_verdad, -PI, PI)
	var fina: bool = _a_la_vista and (_usa != null and _de_frente(_usa, _plan) or _usa == null and _idea != null and _de_frente(_idea, _plan) and lejos < _plan["hasta"] * 1.4)
	var deja := FINO if fina else _holgura(lejos, 0.45)
	if not fina and _a_la_vista and lejos < SEGUIDOS:      # yendo de uno a otro en un parpadeo, girar hacia cada uno marearia
		deja = maxf(deja, SUELTA * _rayo())
	cam.busca = NAN if absf(falta) <= deja else g - signf(falta) * deja * 0.7


# ---------------------------------------------------------------- los pies, a cualquier velocidad
# Nada de lo que sigue da por hecho cuanto se puede llegar a correr: todo sale de `quien.velocidad` y de lo que corre en ese momento

## Hacia donde (relativo a su cabeza) y a cuantos metros por segundo. Jugador va a esos, sin pasar por el joystick: a diez veces la velocidad de cualquiera,
## entre medio joystick y el joystick a fondo hay demasiado para afinar con el
func _ve(hacia: Vector2, a: float) -> void:
	mps = clampf(a, 0.0, Jugador.CORRE * quien.velocidad)
	quien.entrada.solo = hacia.normalized() if mps > 0.05 else Vector2.ZERO


## Los pies los lleva el, y no el dedo
func lleva_los_pies() -> bool:
	return puesto and quien.entrada.mano == Vector2.ZERO


## Lo que frena en un segundo, contando con un margen
func _freno() -> float:
	return Jugador.FRENA * quien.velocidad * lerpf(FRENADA, 0.92, _rayo())


## A cuanto puede ir y aun pararse en esos metros. Descuenta lo que anda en medio paso de fisica: a 66 m/s, mas de medio metro
func _que_pueda_parar(metros: float) -> float:
	return sqrt(2.0 * _freno() * maxf(metros - quien.rapidez / 120.0, 0.0))


## Metros por segundo que se le escapa la presa
func _huye() -> float:
	var d := presa.global_position - quien.global_position
	d.y = 0.0
	return clampf(presa.velocity.dot(d.normalized()), 0.0, Jugador.CORRE)


## De 0 a 1: cuanto se fia de sus piernas. Con las de cualquiera pelea desde donde le alcanza; con muchas mas, se planta delante, pega y se va a por otro
func _rayo() -> float:
	return clampf((quien.velocidad - 1.0) / RAYO, 0.0, 1.0)


## A cuantos metros de su presa se planta para usar esa
func _parada(plan: Dictionary) -> float:
	var desde: float = plan.get("desde", 0.0)
	var hasta: float = plan.get("hasta", 8.0)
	var lejos := maxf(desde + 0.4, minf(hasta * 0.75, hasta - 0.5))
	return lerpf(lejos, clampf(desde + 0.35, PEGADO, maxf(PEGADO, hasta - 0.3)), _rayo())


## Corre todo lo que puede hasta donde le conviene y llega frenando; alli da vueltas despacio
func _anda(lejos: float) -> void:
	if not _a_la_vista:      # la direccion se la da el camino
		_ve(Vector2(0.0, -1.0), Jugador.CORRE * quien.velocidad)
		return
	var desde: float = _plan.get("desde", 0.0)
	var hasta: float = _plan.get("hasta", 8.0)
	var para := _parada(_plan)
	if lejos > maxf(para, lerpf(hasta * 0.92, para + 0.35, _rayo())):
		_ve(Vector2(_lado * 0.08 * (1.0 - _rayo()), -1.0), maxf(_que_pueda_parar(lejos - para) + _huye(), 1.5))
	elif lejos < desde + 0.3:
		_ve(Vector2(_lado * 0.45, 0.9), minf(Jugador.TROTA * sqrt(quien.velocidad), _que_pueda_parar(desde + 0.8 - lejos) + 2.0))
	elif lejos > 1.0:
		_ve(Vector2(_lado, 0.0), VUELTAS)
	else:
		_ve(Vector2.ZERO, 0.0)


func _pisa(lejos: float) -> void:
	match _plan["mueve"]:
		"persigue":
			_ve(Vector2(0.0, -1.0), maxf(_que_pueda_parar(lejos - 0.9) + _huye(), 1.2) if lejos > 0.95 else 0.0)
		"rodea":
			_ve(Vector2(_lado * 0.9, 0.44 if lejos < _plan["desde"] else 0.0), VUELTAS)
		_:
			_ve(Vector2.ZERO, 0.0)


## Se llega en linea recta: no hay nada en medio, o lo que hay se lo lleva por delante
func _recto(villa: Escenario, a: Vector3, b: Vector3) -> bool:
	var c := villa.corta(a, b, Escenario.HOLGURA)
	if c.is_empty():
		return true
	var d := Destrozos.actual
	if d == null or Jugador.CORRE * quien.velocidad < Destrozos.ARROLLA * 1.2:
		return false
	var largo := a.distance_to(b)
	var hacia := (b - a) / maxf(largo, 0.001)
	var va := 0.0
	for i in 8:
		va = maxf(va, ((c["punto"] as Vector3) - a).dot(hacia))
		var llega := minf(sqrt(quien.rapidez * quien.rapidez + 2.0 * Jugador.ACELERA * quien.velocidad * va), sqrt(2.0 * _freno() * maxf(largo - va - PEGADO, 0.0)))
		if not d.cede(villa.cual, llega):
			return false
		va += 0.6
		if va >= largo:
			return true
		c = villa.corta(a + hacia * va, b, Escenario.HOLGURA)
		if c.is_empty():
			return true
	return false


func _estorba(villa: Escenario) -> bool:
	return Destrozos.actual == null or not Destrozos.actual.cede(villa.cual, quien.rapidez)


## Lo mismo que un rival, pero mirando en cada paso que ande mas de un palmo y con el camino guardado: buscarlo de punta a punta del pueblo cuesta
func _vigila(dt: float) -> void:
	var villa := Escenario.actual
	if villa == null:
		return
	_mira_en -= dt
	_busca_en -= dt
	if _mira_en <= 0.0 or _hitos.is_empty():
		_mira_en = 0.12 if quien.rapidez < 2.0 else clampf(0.35 / quien.rapidez, 0.0, 0.12)
		var aqui := quien.global_position
		_a_la_vista = not villa.tapa(aqui + Vector3.UP * 1.1, presa.global_position + Vector3.UP * 1.1, 0.12)
		_sigue_el_camino(villa, aqui, presa.global_position)
		_esquina = _hitos[0]
	_tapado = 0.0 if _a_la_vista else _tapado + dt
	if _tapado > 0.3 and _pulsada and _plan["hace"] == "ataca":
		_suelta_boton()


## Las esquinas que le faltan, en `_hitos`: la primera es hacia donde andar y la ultima, su presa. Solo vuelve a buscar el camino si el que tiene ya no lleva a ella
func _sigue_el_camino(villa: Escenario, aqui: Vector3, hasta: Vector3) -> void:
	var alto := Vector3.UP * 0.5
	if _recto(villa, aqui + alto, hasta + alto):
		_via.clear()
		_hitos.assign([hasta])
		return
	var vale := _via.size() > 1 and not _hitos.is_empty() and _parado < 0.3
	if vale:
		if _hasta.distance_to(hasta) > 1.5:
			vale = _busca_en > 0.0
		elif villa.tapa(aqui + alto, _hitos[0] + alto, quien.radio - 0.06):      # se ha salido
			vale = _busca_en > 0.12
	if not vale:
		# lejos no hace falta afinar tanto adonde va, y es cuando mas cuesta
		_busca_en = 0.25 if aqui.distance_to(hasta) < LEJANO else 0.6
		var a := villa._celda_libre(aqui)
		var b := villa._celda_libre(hasta)
		_via = villa._ruta.get_point_path(a, b) if a.x >= 0 and b.x >= 0 else PackedVector2Array()
		_hitos.clear()
		_en_via = 0
		_hasta = hasta
		if _via.size() < 2:
			_via.clear()
			_hitos.assign([hasta])
			return
	# las que ya ha pasado, o a las que ya no hace falta llegar porque se ve la siguiente
	var cerca := maxf(0.3, quien.rapidez / 60.0)
	for i in 3:
		if _hitos.size() > 1 and (_recto(villa, aqui + alto, _hitos[1] + alto) or Vector2(_hitos[0].x - aqui.x, _hitos[0].z - aqui.z).length() < cerca):
			_hitos.remove_at(0)
		else:
			break
	_alarga(villa, aqui)


## Saca del camino las esquinas que hacen falta para saber a tiempo cuanto hay que frenar, unas pocas cada vez
func _alarga(villa: Escenario, aqui: Vector3) -> void:
	var alto := Vector3.UP * 0.5
	var hace_falta := 8.0 + 1.6 * quien.rapidez * quien.rapidez / (2.0 * _freno())
	var hay := 0.0
	var p := aqui
	for h in _hitos:
		hay += p.distance_to(h)
		p = h
	var ultima := _via.size() - 1
	for n in 4:
		if hay > hace_falta or _en_via >= ultima:
			return
		# la mas lejana a la que se llega en linea recta: a saltos cada vez mayores y luego por mitades
		var bien := _en_via + 1
		var salto := 2
		var mal := -1
		while mal < 0 and bien < ultima:
			var i := mini(bien + salto, ultima)
			if villa.tapa(p + alto, Vector3(_via[i].x, p.y, _via[i].y) + alto, Escenario.HOLGURA):
				mal = i
			else:
				bien = i
				salto *= 2
		while mal > bien + 1:
			var i := (mal + bien) >> 1
			if villa.tapa(p + alto, Vector3(_via[i].x, p.y, _via[i].y) + alto, Escenario.HOLGURA):
				mal = i
			else:
				bien = i
		_en_via = bien
		var h := Vector3(_via[bien].x, p.y, _via[bien].y)
		hay += p.distance_to(h)
		p = h
		_hitos.append(h)


## A cuanto puede ir ahora para doblar bien las esquinas que vienen
func _tope_del_camino(aqui: Vector3) -> float:
	var frena := _freno()
	var hasta_parar := quien.rapidez * quien.rapidez / (2.0 * frena) + quien.rapidez / 30.0 + 1.0
	var tope := INF
	var s := -quien.rapidez / 60.0
	var p := aqui
	for i in _hitos.size() - 1:
		var tramo := _hitos[i] - p
		var otro := _hitos[i + 1] - _hitos[i]
		s += Vector2(tramo.x, tramo.z).length()
		if s > hasta_parar:
			break
		var gira := absf(Vector2(tramo.x, tramo.z).angle_to(Vector2(otro.x, otro.z)))
		# se abre lo que anda mientras acaba de volverse
		var dobla := SE_ABRE * Jugador.GIRO * sqrt(quien.velocidad) / maxf(gira, 0.02)
		tope = minf(tope, sqrt(dobla * dobla + 2.0 * frena * maxf(s, 0.0)))
		p = _hitos[i]
	return tope


## Rodea las paredes como un rival y, ademas, no llega a ninguna mas deprisa de lo que puede frenar
func _esquiva(dt: float) -> void:
	super(dt)
	if quien.entrada.solo == Vector2.ZERO:
		return
	mps = maxf(mps, 1.2)
	if _suelta_t > 0.0:      # saliendo de un rincon
		mps = minf(mps, Jugador.TROTA)
		return
	var villa := Escenario.actual
	var aqui := quien.global_position
	var tope := _tope_del_camino(aqui)
	var va := Vector3(quien.velocity.x, 0.0, quien.velocity.z)
	if va.length() > 4.0:
		var pies := aqui + Vector3.UP * 0.5
		var c := villa.corta(pies, pies + va.normalized() * (va.length_squared() / (2.0 * _freno()) + va.length() / 30.0 + 0.4), quien.radio + 0.02)
		if not c.is_empty() and _estorba(villa):
			tope = minf(tope, maxf(DESPACIO, _que_pueda_parar(((c["punto"] as Vector3) - pies).length() - quien.radio - 0.1)))
	mps = minf(mps, tope)
