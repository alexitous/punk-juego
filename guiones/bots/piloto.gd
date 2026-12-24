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
const ESQUINA := 4.8                   ## a los que dobla una esquina cerrada
const FINO := 0.07                     ## radianes a los que deja a su presa del centro cuando la habilidad va hacia donde mira la camara
const MALHERIDO := 0.35                ## parte de la vida por debajo de la cual mira primero por si mismo
const ESPERA := 0.9                    ## segundos que espera como mucho a que la camara llegue a verla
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
var _via := PackedVector2Array()       ## camino hasta su presa, de medio en medio metro
var _dobla := INF                      ## metros por segundo con los que llegar a la siguiente esquina


func _init(j: Jugador) -> void:
	super(j)
	respiro = SOSIEGO
	cede = 0.0


# ---------------------------------------------------------------- el boton

func pulsa() -> void:
	if puesto or not quien.en_pie():
		return
	puesto = true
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
	_via.clear()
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
	super(dt)
	if presa == null or not quien.puede_actuar():
		quien.camara.busca = NAN
	else:
		_encuadra()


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
	var falta := absf(wrapf(_puesta - _de_verdad, -PI, PI))
	var fina := _de_frente(_idea, _plan)
	if falta <= (FINO * 1.6 if fina else _holgura(lejos, 0.9)):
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


## Malherido se cubre, se cura o se quita de en medio antes que un rival
func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	var peso := super(t, p, lejos)
	if quien.vida < quien.vida_maxima * MALHERIDO and p["hace"] != "ataca":
		peso *= 3.0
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
			_via.clear()
			presa = _suyo
		return
	var antes := presa
	super()
	if presa != antes:
		_via.clear()


# ---------------------------------------------------------------- los mandos

func _pon(v: Vector2) -> void:
	quien.entrada.solo = v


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
	if quien.repertorio.en_marcha() == null:
		quien.repertorio.modo = quien.repertorio.modo_de(t)


func _empieza(lejos: float) -> void:
	if _idea.id in GIRAN:      # empiezan a contar desde donde esta la camara: la de verdad
		_mira(_de_verdad)
	super(lejos)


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
	cam.busca = NAN if absf(falta) <= deja else g - signf(falta) * deja * 0.7


# ---------------------------------------------------------------- los pies, a cualquier velocidad

## Lo que hay que inclinar el joystick para ir a esos metros por segundo: lo contrario de lo que hace Jugador con el
func _inclina(mps: float) -> float:
	var trote := quien.trota()
	if mps <= 0.05:
		return 0.0
	if mps <= Jugador.CAMINA:
		return remap(maxf(mps, 0.8), 0.8, Jugador.CAMINA, EntradaTactil.MUERTA + 0.01, 0.55)
	if mps <= trote:
		return remap(mps, Jugador.CAMINA, trote, 0.55, 1.0)
	var pronto := Jugador.CORRE * minf(quien.velocidad, Jugador.DE_PRONTO)
	var fondo := Jugador.CORRE * quien.velocidad
	if mps <= pronto or fondo <= pronto:
		return EntradaTactil.A_TOPE if mps > lerpf(trote, pronto, 0.5) else 1.0
	return remap(minf(mps, fondo), pronto, fondo, EntradaTactil.A_TOPE, Jugador.A_FONDO)


## A cuanto puede ir y aun pararse en esos metros
func _que_pueda_parar(metros: float) -> float:
	return sqrt(2.0 * Jugador.FRENA * quien.velocidad * FRENADA * maxf(metros, 0.0))


## Metros por segundo que se le escapa la presa
func _huye() -> float:
	var d := presa.global_position - quien.global_position
	d.y = 0.0
	return clampf(presa.velocity.dot(d.normalized()), 0.0, Jugador.CORRE)


## Corre a fondo hasta donde le conviene y llega frenando; alli da vueltas despacio
func _anda(lejos: float) -> void:
	if not _a_la_vista:      # la direccion se la da el camino
		_pon(Vector2(0.0, -Jugador.A_FONDO))
		return
	var desde: float = _plan.get("desde", 0.0)
	var hasta: float = _plan.get("hasta", 8.0)
	var para := maxf(desde + 0.4, minf(hasta * 0.75, hasta - 0.5))
	if lejos > maxf(para, hasta * 0.92):
		_pon(Vector2(_lado * 0.08, -1.0).normalized() * _inclina(maxf(_que_pueda_parar(lejos - para) + _huye(), 1.5)))
	elif lejos < desde + 0.3:
		_pon(Vector2(_lado * 0.45, 0.9).normalized() * _inclina(Jugador.TROTA))
	elif lejos > 1.0:
		_pon(Vector2(_lado, 0.0) * _inclina(VUELTAS))
	else:
		_pon(Vector2.ZERO)


func _pisa(lejos: float) -> void:
	match _plan["mueve"]:
		"persigue":
			_pon(Vector2(0.0, -_inclina(maxf(_que_pueda_parar(lejos - 0.9) + _huye(), 1.2))) if lejos > 0.95 else Vector2.ZERO)
		"rodea":
			_pon(Vector2(_lado * 0.9, 0.44 if lejos < _plan["desde"] else 0.0) * _inclina(VUELTAS))
		_:
			_pon(Vector2.ZERO)


## Lo mismo que un rival, mirando mas a menudo cuanto mas corre y con el camino guardado: buscarlo de punta a punta del pueblo cuesta
func _vigila(dt: float) -> void:
	var villa := Escenario.actual
	if villa == null:
		return
	_mira_en -= dt
	if _mira_en <= 0.0:
		_mira_en = 0.12 if quien.rapidez < 5.0 else 0.06
		_a_la_vista = not villa.tapa(quien.global_position + Vector3.UP * 1.1, presa.global_position + Vector3.UP * 1.1, 0.12)
		_esquina = _por_donde(villa, quien.global_position, presa.global_position)
	_tapado = 0.0 if _a_la_vista else _tapado + dt
	if _tapado > 0.3 and _pulsada and _plan["hace"] == "ataca":
		_suelta_boton()


## Como Escenario.camino, pero sin volver a buscarlo mientras sirva el que tiene. Apunta ademas a cuanto se puede llegar a esa esquina
func _por_donde(villa: Escenario, desde: Vector3, hasta: Vector3) -> Vector3:
	var alto := Vector3.UP * 0.5
	_dobla = INF
	if not villa.tapa(desde + alto, hasta + alto, Escenario.HOLGURA):
		_via.clear()
		return hasta
	var aqui := Vector2(desde.x, desde.z)
	var i0 := -1
	if _via.size() > 1 and _parado < 0.3 and _via[-1].distance_to(Vector2(hasta.x, hasta.z)) < 2.0:      # si no avanza, algo ha cambiado: busca otro
		var cerca := 1.6
		for i in mini(_via.size(), 40):
			var l := _via[i].distance_to(aqui)
			if l < cerca:
				cerca = l
				i0 = i
	if i0 < 0:
		var a := villa._celda_libre(desde)
		var b := villa._celda_libre(hasta)
		if a.x < 0 or b.x < 0:
			return hasta
		_via = villa._ruta.get_point_path(a, b)
		i0 = 0
	elif i0 > 0:
		_via = _via.slice(i0)
	if _via.size() < 2:
		return hasta
	var ve := 1
	for i in range(mini(_via.size() - 1, 28), 1, -1):
		if not villa.tapa(desde + alto, Vector3(_via[i].x, desde.y + 0.5, _via[i].y), Escenario.HOLGURA):
			ve = i
			break
	var tramo := _via[ve] - aqui
	var otro := _via[mini(ve + 5, _via.size() - 1)] - _via[ve]
	if otro.length() > 0.1 and tramo.length() > 0.1:
		_dobla = lerpf(Jugador.CORRE * quien.velocidad, ESQUINA, clampf(absf(tramo.angle_to(otro)) / 1.2, 0.0, 1.0))
	return Vector3(_via[ve].x, desde.y, _via[ve].y)


## Rodea las paredes como un rival y, ademas, no llega a ninguna mas deprisa de lo que puede frenar
func _esquiva(dt: float) -> void:
	super(dt)
	var v := _palanca()
	var pide := v.length()
	if pide <= 1.0 and quien.rapidez < 5.0:
		return
	var villa := Escenario.actual
	var aqui := quien.global_position
	var tope := INF
	if _dobla < INF:
		var l := Vector2(_esquina.x - aqui.x, _esquina.z - aqui.z).length()
		tope = sqrt(_dobla * _dobla + 2.0 * Jugador.FRENA * quien.velocidad * FRENADA * l)
	var va := Vector3(quien.velocity.x, 0.0, quien.velocity.z)
	var pies := aqui + Vector3.UP * 0.5
	if va.length() > 4.0:
		var largo := va.length_squared() / (2.0 * Jugador.FRENA * quien.velocidad * FRENADA) + 0.4
		var c := villa.corta(pies, pies + va.normalized() * largo, quien.radio + 0.04)
		if not c.is_empty():
			tope = minf(tope, maxf(ESQUINA * 0.6, _que_pueda_parar(((c["punto"] as Vector3) - pies).length() - quien.radio - 0.1)))
	if tope < INF:
		_pon(v.normalized() * minf(pide, _inclina(tope)))
