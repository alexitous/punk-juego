class_name Voluntad
extends RefCounted
## Lo que hacen en la pelea dos de las ramas de Temple: Observacion (apartarse, el punto flaco, El instante) y Conquistador (la presencia y todo lo que
## dobla a los demas sin tocarlos). Cuelga de Dotes, que la llama en cada golpe y en cada paso. Vale igual para quien juega y para los rivales.
## Cuanto pesa la voluntad de uno sobre otro sale de sus dos puntuaciones de poder: `pesa`.

const T := RamaTemple.N
const VERDIN := RamaTemple.CARDENILLO
const LACRE := RamaTemple.LACRE
const CADA := 0.25                ## segundos entre dos miradas de la presencia

var d: Dotes
var quien: Jugador
var t: Talentos

# observacion
var aparta := 0.0                 ## segundos que sigue apartandose: nada le da
var quiebro: TecnicaQuiebro       ## el que esta dando; null si se ha apartado solo
var espera := 0.0                 ## lo que falta para el siguiente paso al lado
var abiertos := {}                ## rival -> [segundos que ensena el punto flaco, cuanto mas le duele]
var esquivados := 0               ## veces que se ha apartado de un golpe
var evitados := 0                 ## golpes que no le han dado: en un mismo salto pueden ser varios
var _sabe := {}                   ## [rival, habilidad] -> veces que le ha dado
var _rapido := 0.0
var _seguidas := 0
var _instante_cd := 0.0
var _contras: Array = []          ## a quien tiene que contestar en el proximo paso
var _lado := 1.0
var _ve: Percepcion               ## los avisos en pantalla: solo de quien mira

# conquistador
var bajo := {}                    ## rival -> segundos que sigue bajo su voluntad
var en_sello := 0.0               ## esta dentro de su propio sello
var _tiembla := {}                ## rival -> segundos que lleva sintiendo una presencia que no aguanta
var _mira_t := 0.0


func _init(dotes: Dotes) -> void:
	d = dotes
	quien = d.quien
	t = d.t


# ---------------------------------------------------------------- cuanto pesa

## Lo que pesa la voluntad de alguien de esa puntuacion sobre otro de esta. 0: ni lo nota (vale el doble que el); 0,33: son iguales; 1: vale la cuarta
## parte o menos. Va por dobles, como el choque de ataques: de 7 a 14 hay lo mismo que de 500 a 1000
static func pesa(mia: float, suya: float) -> float:
	return clampf((log(maxf(mia, 1.0) / maxf(suya, 1.0)) / log(2.0) + 1.0) / 3.0, 0.0, 1.0)


## Lo que cuenta la puntuacion de ese rival para su voluntad: con «Quien sangra, cede», menos cuanto mas herido este
func cuenta(e: Luchador) -> float:
	return e.poderio() * (1.0 - t.v("herido") * (1.0 - clampf(e.vida / e.vida_maxima, 0.0, 1.0)))


## Cae redondo, sin que nadie lo toque. A quien juega no se le tumba asi: se arrodilla y le cuesta un cuarto de la vida
func tumba(e: Luchador, id := "mandato") -> void:
	var hacia := e.global_position - quien.global_position
	if e is Jugador and not e is Bot:
		_pega(e, e.vida_maxima * 0.25, hacia, id, true)
		e.aturde(2.2)
		dobla(e, 1.0, T["mandato_dura"])
		return
	# lo justo para que caiga aunque aguante mas que los demas, sin escribir un numero disparatado encima de su cabeza
	_pega(e, (e.vida + 1.0) / maxf(0.2, e.encaja) * (1.0 if e.dotes == null else 2.0), hacia, id, true)
	if e.marcador:
		e.marcador.texto(e.global_position + Vector3.UP * (e.alto + 0.5), "SE DESPLOMA", LACRE)


func _pega(e: Luchador, cuanto: float, hacia: Vector3, id: String, tal_cual := false) -> void:
	Autoria.pon(quien, Autoria.CUERPO, Autoria.ECO if tal_cual else id)
	e.recibe(cuanto, hacia, 1.0)
	Autoria.quita()


## Lo deja bajo su voluntad: anda menos y pega menos. fuerza: de 0 a 1
func dobla(e: Luchador, fuerza: float, dura: float) -> void:
	var f := clampf(fuerza * (1.0 + t.v("rodillas")), 0.0, 1.0)
	dura *= 1.0 + t.v("rodillas")
	e.frena(1.0 - 0.60 * f, dura)
	var parte := 1.0 - 0.50 * f
	if e._flojo_t <= 0.0 or parte <= e._flojo:      # manda lo que mas afloje
		e.afloja(parte, dura)
	bajo[e] = maxf(bajo.get(e, 0.0), dura)


## El Mandato le llega a ese rival. fuerza: 1, con la carga entera. Devuelve si se ha doblado
func manda(e: Luchador, fuerza: float) -> bool:
	var suya := cuenta(e)
	var veces := quien.poderio() / maxf(1.0, suya)
	if veces >= float(T["mandato_cae"]) / clampf(fuerza, 0.25, 1.0):
		tumba(e)
		_cobra()
		return true
	var f := pesa(quien.poderio(), suya) * fuerza
	var hacia := e.global_position - quien.global_position
	dobla(e, f, float(T["mandato_dura"]) * (0.4 + 0.6 * clampf(f * 3.0, 0.0, 1.0)))
	_pega(e, float(T["mandato_dano"]) * fuerza * (0.35 + 1.1 * f), hacia, "mandato")
	if not is_instance_valid(e) or not e.en_pie():
		return true
	if f < 0.2:      # es mas fuerte: apenas lo nota
		return false
	e.aturde((0.25 + 1.45 * f) * (1.0 + t.v("rodillas")))
	_cobra()
	return true


func _cobra() -> void:
	if t.v("tributo") > 0.0:
		quien.cura(quien.vida_maxima * t.v("tributo"))


# ---------------------------------------------------------------- golpes que llegan

## Se aparta de ese golpe? Mientras dura el salto no le da nada; y, solo, de uno cada varios segundos
func esquiva(cantidad: float, de: Luchador, direccion: Vector3) -> bool:
	if Autoria.id == Autoria.ECO and de != null:
		return false
	if aparta > 0.0:
		if cantidad >= quien.vida_maxima * float(T["paso_minimo"]):
			evitados += 1
			if quiebro != null:
				clavado(de)
		return true
	if t.rango("reflejo") == 0 or espera > 0.0 or de == null or d.guardia != null or cantidad < quien.vida_maxima * float(T["paso_minimo"]) or not quien.puede_actuar():
		return false
	evitados += 1
	espera = cada()
	aparta = T["paso_dura"]
	quiebro = null
	var va := Vector3(direccion.x, 0.0, direccion.z)
	va = va.normalized() if va.length() > 0.05 else -quien.global_basis.z
	var lado := Vector3(-va.z, 0.0, va.x) * _lado
	if Escenario.actual and Escenario.actual.tapa(quien.global_position + Vector3.UP * 0.6, quien.global_position + lado * 1.4 + Vector3.UP * 0.6, 0.3):
		lado = -lado
	_lado = -_lado
	quien.empuje = lado * float(T["paso_salto"]) * salta() + va * 1.0
	quien.ladea(lado)
	Efectos.humo(quien.get_parent(), quien.global_position + Vector3.UP * 0.15, VERDIN.lightened(0.45), 5, 0.13, 2.0, 0.4, 0.4)
	_ha_esquivado(de, false)
	return true


## Por cuanto se multiplica lo que salta al apartarse: a quien corre mucho, un paso corto ni se le veria
func salta() -> float:
	return 1.0 + float(T["salto_corre"]) * (quien.velocidad - 1.0)


## Un ataque le ha pasado por encima en pleno quiebro
func clavado(de: Luchador) -> void:
	if quiebro != null and quiebro.clava():
		_ha_esquivado(de, true)


## El ataque de otro bando que alcanzaria en este momento a ese personaje si estuviera ahi; null si no hay ninguno
static func amenaza(donde: Vector3, j: Luchador) -> Choque.Ataque:
	var yo := Vector2(donde.x, donde.z)
	for lista: Array in [Choque._antes, Choque._lista]:
		for x: Choque.Ataque in lista:
			if not x.vivo or x.bando == j.bando or x.bajo > donde.y + j.alto or x.alto < donde.y:
				continue
			if x.forma == Choque.ARCO:
				if Choque._en_arco(x, yo, j.radio + 0.1):
					return x
			elif Geometry2D.get_closest_point_to_segment(yo, x.a, x.b).distance_to(yo) < x.radio + j.radio + 0.45:
				return x
	return null


## Segundos entre dos pasos al lado
func cada() -> float:
	return (float(T["paso_cada"]) - float(T["paso_menos"]) * (t.rango("reflejo") - 1)) * (1.0 - t.v("calma"))


func _ha_esquivado(de: Luchador, clavado: bool) -> void:
	esquivados += 1
	Sonido.toca("esquiva", quien.pecho())
	_seguidas += 1
	d.dice("¡JUSTO A TIEMPO!" if clavado else "Esquiva", VERDIN)
	Efectos.aro(quien.get_parent(), quien.global_position, 1.5 if clavado else 1.0, VERDIN, 0.35, 0.18)
	if is_instance_valid(de):
		var mas := t.v("flaco") + (0.25 if clavado else 0.0)
		if mas > 0.0:
			abiertos[de] = [float(T["abierto_dura"]), mas]
			Efectos.chispas(quien.get_parent(), de.pecho(), Vector3.UP, VERDIN.lightened(0.2), 8)
		if t.tiene("contra") and not de in _contras and de.global_position.distance_to(quien.global_position) < float(T["contra_cerca"]):
			_contras.append(de)
	if t.tiene("estela"):
		_rapido = T["estela_dura"]
		d.adelanta(T["estela_adelanta"], quien.repertorio.en_marcha())
	if t.tiene("instante") and _instante_cd <= 0.0 and (clavado or _seguidas >= int(T["instante_golpes"])):
		_seguidas = 0
		_instante_cd = T["instante_cada"]
		Instante.abre(quien)
		Sonido.toca("instante", quien.pecho())
		d.dice("¡EL INSTANTE!", VERDIN)


## Parte de un golpe que le llega, segun lo que sabe de quien se lo da
func encaja(de: Luchador, direccion: Vector3) -> float:
	var m := 1.0
	if t.v("enmovimiento") > 0.0 and quien.rapidez > 1.0:
		m *= 1.0 - t.v("enmovimiento")
	if t.v("espalda") > 0.0 and Vector3(direccion.x, 0.0, direccion.z).normalized().dot(quien.global_basis.z) > 0.2:
		m *= 1.0 - t.v("espalda")
	if t.v("sabido") > 0.0 and de != null and Autoria.id != Autoria.ECO:
		var clave := [de.get_instance_id(), Autoria.id]
		m *= 1.0 - t.v("sabido") * int(_sabe.get(clave, 0))
		_sabe[clave] = mini(int(_sabe.get(clave, 0)) + 1, T["sabido_veces"])
	return m


## Lo que hace de mas a ese rival
func dano(e: Luchador) -> float:
	var m := 1.0
	if abiertos.has(e):
		m *= 1.0 + float(abiertos[e][1])
	if t.v("contrapie") > 0.0 and e is Jugador and (e as Jugador).repertorio.en_marcha() != null:
		m *= 1.0 + t.v("contrapie")
	if t.v("aire") > 0.0 and bajo.has(e):
		m *= 1.0 + t.v("aire")
	if en_sello > 0.0:
		m *= 1.0 + float(T["sello_dano"])
	return m


# ---------------------------------------------------------------- punnetazos que no tocan

## El punnetazo sigue mas alla del brazo: a los de delante que no ha alcanzado, parte de su dano
func sin_tocar(dano_: float, fuerza: float, alcance: float) -> void:
	var frente := quien.global_basis.z
	for e in Cuchillas.al_alcance(quien, float(T["lejos_metros"]) + 0.35, 0.72):
		var hacia := e.global_position - quien.global_position
		hacia.y = 0.0
		if hacia.length() < alcance + e.radio or Barrera.tapado(quien, quien.pecho(), e.pecho()):
			continue
		var f := Choque.suelto(quien, "golpe", quien.temple + 1, Callable(), Choque.RAYO)
		f.tramo(quien.pecho(), e.pecho(), 0.2)
		if not f.ahora():      # algo se lo ha llevado por el camino
			continue
		f.vivo = false
		e.recibe(dano_ * t.v("lejos"), hacia, fuerza * 0.5)
		Efectos.chispas(quien.get_parent(), e.pecho() - hacia.normalized() * 0.3, -hacia.normalized(), LACRE.lightened(0.15), 9)
	SelloTemple.golpe(quien, quien.global_position + frente * 0.9, frente, float(T["lejos_metros"]) - 0.9)


# ---------------------------------------------------------------- cada paso

func paso(dt: float) -> void:
	aparta -= dt
	if aparta <= 0.0:
		quiebro = null
	espera -= dt * (1.0 + float(T["paso_corre"]) * (quien.presteza() - 1.0))      # no con lo que corre: a diez veces mas no habria quien le diera
	_instante_cd -= dt
	en_sello -= dt
	_rapido -= dt
	quien.impulso = 1.0 + float(T["estela_corre"]) if _rapido > 0.0 else 1.0
	for e: Variant in abiertos.keys():
		if not is_instance_valid(e):
			abiertos.erase(e)
			continue
		abiertos[e][0] -= dt
		if abiertos[e][0] <= 0.0:
			abiertos.erase(e)
	for e: Variant in bajo.keys():
		if not is_instance_valid(e):
			bajo.erase(e)
			continue
		bajo[e] -= dt
		if bajo[e] <= 0.0:
			bajo.erase(e)
	if not _contras.is_empty():
		_contesta()
	if t.rango("presencia") > 0:
		_mira_t -= dt
		if _mira_t <= 0.0:
			_mira_t = CADA
			_impone()


## El puno contesta solo a quien ha fallado. En el paso siguiente al golpe: en ese mismo, el rival esta a medio ataque y no se le puede cortar
func _contesta() -> void:
	var a := _contras
	_contras = []
	if not quien.puede_actuar():
		return
	for e: Variant in a:
		if not is_instance_valid(e) or not (e as Luchador).en_pie() or Barrera.tapado(quien, quien.pecho(), (e as Luchador).pecho()):
			continue
		var hacia: Vector3 = e.global_position - quien.global_position
		if quien.repertorio.en_marcha() == null:
			quien.gesto("golpe2", quien.presteza())
		_pega(e, T["contra_dano"], hacia, "golpe")
		if is_instance_valid(e) and (e as Luchador).en_pie():
			(e as Luchador).aturde(T["contra_aturde"])
			Efectos.chispas(quien.get_parent(), (e as Luchador).pecho() - hacia.normalized() * 0.3, Vector3.UP, Color(1.0, 0.93, 0.7), 12)


func radio_presencia() -> float:
	return float(T["presencia_radio"]) + t.rango("presencia")


## La presencia, que se nota siempre
func _impone() -> void:
	if not quien.en_pie() or quien.oculto:
		return
	var rango := t.rango("presencia")
	var siguen := {}
	for e in Cuchillas.al_alcance(quien, radio_presencia()):
		var suya := cuenta(e)
		var f := pesa(quien.poderio(), suya) * (0.4 + 0.2 * rango)
		if f <= 0.02 or Barrera.tapado(quien, quien.pecho(), e.pecho()):
			continue
		dobla(e, f, CADA * 1.8)
		if rango >= 3 and quien.poderio() >= suya * float(T["presencia_cae"]) and (e is Bot or not e is Jugador):
			siguen[e] = float(_tiembla.get(e, 0.0)) + CADA
	_tiembla = siguen
	for e: Luchador in siguen.keys():
		if siguen[e] >= 1.0:
			_tiembla.erase(e)
			tumba(e)


# ---------------------------------------------------------------- lo que se ve

## Los avisos en pantalla son de quien mira: ni los rivales ni las pruebas sin marcador los tienen
func pon_ojos() -> void:
	var toca: bool = t.tiene("oido") and quien.marcador != null and quien.marcador.jugador == quien and quien.is_inside_tree()
	if toca and _ve == null:
		_ve = Percepcion.new()
		_ve.quien = quien
		quien.marcador.add_child(_ve)
	elif not toca:
		quita_ojos()


func quita_ojos() -> void:
	if is_instance_valid(_ve):
		_ve.queue_free()
	_ve = null


func limpia() -> void:
	aparta = 0.0
	quiebro = null
	espera = 0.0
	abiertos.clear()
	_sabe.clear()
	_contras.clear()
	_rapido = 0.0
	_seguidas = 0
	_instante_cd = 0.0
	bajo.clear()
	_tiembla.clear()
	en_sello = 0.0
	quien.impulso = 1.0


## El instante: los rivales de alrededor, y lo que han lanzado, a camara lenta
class Instante:
	extends Node3D

	var quien: Jugador
	var _t := 0.0
	var _van := {}

	static func abre(j: Jugador) -> void:
		var i := Instante.new()
		i.quien = j
		i.position = j.global_position
		j.get_parent().add_child(i)
		Efectos.aro(j.get_parent(), j.global_position, 6.0, VERDIN, 0.7, 0.10)

	func _physics_process(dt: float) -> void:
		_t += dt
		if _t >= float(T["instante_dura"]) or not is_instance_valid(quien) or not quien.en_pie():
			queue_free()      # al salir de la escena suelta a todos
			return
		for g: String in [Luchador.GRUPO, Proyectil.GRUPO]:
			for n in get_tree().get_nodes_in_group(g):
				var de: Variant = n if n is Luchador else n.get("de")
				if not _van.has(n) and is_instance_valid(de) and de.bando != quien.bando and n.global_position.distance_to(quien.global_position) < float(T["instante_radio"]):
					_van[n] = true
					PenduloTempo.pon(n, get_instance_id(), T["instante_tiempo"])

	func _exit_tree() -> void:
		for n: Variant in _van:
			if is_instance_valid(n):
				PenduloTempo.quita(n, get_instance_id())
		_van.clear()
