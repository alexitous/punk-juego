class_name Bot
extends Jugador
## Rival con una fruta al azar. Usa las mismas habilidades que el jugador, pelea contra todos y, cuando muere, vuelve con otra fruta.
## Su cabeza mueve un joystick y unos botones de mentira: lo demas es exactamente lo que hace el jugador.

const VIDA := 100.0
const TARDA := 3.0                    ## segundos desde que cae hasta que vuelve
const SE_VA := 1.5                    ## segundos que el cuerpo sigue en el suelo antes de deshacerse en humo
const GANAS := 0.3                     ## lo que crece el peso de una habilidad por cada otra que lanza sin usarla
const CERCA := Vector2(7.0, 12.0)     ## metros del jugador a los que aparece
const SEPARADO := 3.2                 ## metros libres que busca a su alrededor al aparecer
const LEJANO := 26.0                  ## mas lejos del jugador que esto, y sin pelea, vuelve hacia el
const CAMBIA := Vector2(2.5, 4.5)     ## segundos entre replantearse a quien ataca
const RESPIRO := Vector2(0.45, 1.30)  ## segundos entre una habilidad y la siguiente
const PLAZO := 3.0                    ## segundos que persigue una ocasion antes de buscar otra
const PERDONA := 5.0                  ## tras un encierro, segundos en que no vuelve a encerrar al jugador
const REVANCHA := 0.6                 ## probabilidad de revolverse contra quien le acaba de dar
const PREFIERE_BOTS := 2.5            ## metros de ventaja que le da al jugador: que tambien peleen entre ellos
const HERIDO := 0.55                  ## parte de la vida por debajo de la cual piensa en curarse o escapar

var humano: Jugador                   ## alrededor de el aparece
var primera := ""                     ## fruta con la que empieza; vacia, una al azar
var pelea := true                     ## false: se queda quieto (pruebas)
var presa: Luchador:                  ## a quien ataca
	get:
		return presa if is_instance_valid(presa) else null
var salud := VIDA                     ## la vida con que sale
var cede := PREFIERE_BOTS             ## metros de ventaja que le da al jugador al elegir presa
var respiro := RESPIRO
var muertes := 0
var usadas := {}                      ## id de habilidad -> veces que la ha lanzado

var _piel: ShaderMaterial
var _propios: Array[Node] = []        ## sus nodos de siempre: el resto lo han puesto las habilidades
var _nace := 0.0                      ## 0..1: crece al aparecer
var _caido_t := -1.0
var _cae_hacia := -1.0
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


static var _lienzo: ImageTexture
static var mesa: Array = []           ## frutas con las que salen los bots en esta partida; vacia, cualquiera


static func frutas() -> Array:
	return mesa if mesa.size() > 1 else Frutas.TODAS


func _init() -> void:
	entrada = EntradaTactil.new()
	camara = CamaraBot.new()
	seleccion = SeleccionBot.new()
	aguante = 1.0
	regenera = 0.0


func _ready() -> void:
	camara.objetivo = self
	seleccion.quien = self
	add_child(camara)
	add_child(seleccion)
	super()
	vida_base = salud
	vida_maxima = salud
	vida = salud
	_propios.assign(get_children())
	_estrena(primera if primera != "" else _sortea(""))


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and is_instance_valid(entrada):
		entrada.free()   # nunca entra en la escena: solo presta su `vector`


## Del modelo del personaje, solo la malla sencilla que en el jugador proyecta la sombra, entera del color de su fruta:
## mismo esqueleto y animaciones con la decima parte de triangulos
func _carga_modelo() -> void:
	if _lienzo == null:      # con un cuarto de opacidad en todas partes: es lo que el sombreador tine con `color_zona`
		var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		im.fill(Color(1.0, 1.0, 1.0, 0.25))
		_lienzo = ImageTexture.create_from_image(im)
	_modelo = load("res://personaje/punk.glb").instantiate()
	_piel = Aspecto.liso(Color.WHITE, 0.0034)
	_piel.set_shader_parameter("textura", _lienzo)
	for n in _modelo.find_children("*", "MeshInstance3D", true, false):
		var malla := n as MeshInstance3D
		if not malla.name.begins_with("Sombra"):
			malla.free()
			continue
		malla.extra_cull_margin = 1.0
		malla.material_override = _piel
	_pinturas = [_piel]


## No lleva nada que cuelgue
func _prepara_muelles() -> void:
	pass


func avisa(_que: String) -> void:
	pass


## Con que vuelve: una fruta que no sea la que tenia
func _sortea(tenia: String) -> String:
	return frutas().filter(func(f: String) -> bool: return f != tenia).pick_random()


func _equipa(id: String) -> void:
	repertorio.come(id)
	_piel.set_shader_parameter("color_zona", color())


## Lo que se lee de el en el borde de la pantalla
func rotulo() -> String:
	return repertorio.nombre_fruta


## Con lo que le ha tocado, entre humo
func _estrena(id: String) -> void:
	_suelta_boton()
	_usa = null       # lo que pensaba hacer era con lo de antes
	_idea = null
	_equipa(id)
	_nace = 0.0
	_pausa = randf_range(0.5, 1.0)
	_memoria.clear()
	_olvidada.clear()
	if is_inside_tree():
		Efectos.aro(get_parent(), global_position + Vector3.UP * 0.02, 1.5, color(), 0.5)
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.8, color().lightened(0.25), 10, 0.3)


## El de su fruta, con mas luz: los de los botones son oscuros
func color() -> Color:
	var c: Color = Frutas.FICHAS[repertorio.id_fruta][1]
	return Color.from_hsv(c.h, c.s * 0.92, clampf(c.v * 1.25, 0.40, 0.86))


# ---------------------------------------------------------------- vida y muerte

func _al_recibir(cantidad: float) -> void:
	_descoloca(cantidad)
	_sin_dano = 0.0
	_destello = 1.0
	if vida > 0.0:
		gesto("dano")
		if randf() < REVANCHA:
			_se_revuelve()
		return
	muertes += 1
	_caido_t = 0.0
	_cae_hacia = -1.0 if empuje.dot(global_basis.z) <= 0.0 else 1.0
	_suelta_boton()
	_corta()
	_usa = null
	_idea = null
	entrada.vector = Vector2.ZERO
	gesto("dano")


## Va a por el que probablemente le ha dado: el mas cercano de los que acaban de usar una habilidad
func _se_revuelve() -> void:
	var mejor: Jugador = null
	var cuanto := 16.0
	for n in get_tree().get_nodes_in_group(GRUPO):
		var e := n as Jugador
		if e == null or e == self or not _vale(e) or e.lanzo_hace > 1.6:
			continue
		var d := global_position.distance_to(e.global_position)
		if d < cuanto:
			cuanto = d
			mejor = e
	if mejor != null and mejor != presa:
		presa = mejor
		_idea = null
		_elige_en = randf_range(CAMBIA.x, CAMBIA.y)


## Cae de espaldas o de bruces segun de donde venga el golpe, se deshace en humo y al rato vuelve
func _caido(dt: float) -> void:
	var antes := _caido_t
	_caido_t += dt
	var u := clampf(_caido_t / 0.42, 0.0, 1.0)
	vuelco = _cae_hacia * PI * 0.5 * (u * u + 0.10 * sin(u * PI))
	_modelo.position.y = 0.15 * u
	if antes < SE_VA and _caido_t >= SE_VA:
		esconde(true)
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.25, color().lightened(0.25), 12, 0.32)
	if _caido_t >= TARDA:
		_vuelve()


func _vuelve() -> void:
	_limpia()
	global_position = _sitio()
	reset_physics_interpolation()
	vida = vida_maxima
	_caido_t = -1.0
	_elige_en = 0.0
	presa = null
	_estrena(_sortea(repertorio.id_fruta))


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
	if dotes != null:
		dotes.limpia()
	_modelo.position = Vector3.ZERO
	postura(false)
	en_aire(false)
	esconde(false)


## Cerca del jugador, casi siempre a la vista, y lejos de los demas
func _sitio() -> Vector3:
	var centro := humano.global_position if humano else global_position
	var frente := humano.camara.guinada + PI if humano else 0.0
	var ancho := minf(1.1, humano.camara.medio_ancho() * 1.25) if humano else 1.1
	var mejor := centro
	var hueco := -1.0
	var villa := Escenario.actual
	for k in (12 if villa == null else 40):
		# primero, sitios que se ven; si estan ocupados, cualquiera
		var a := frente + (randf_range(-ancho, ancho) if k < 9 else randf_range(-PI, PI))
		var p := centro + Vector3(sin(a), 0.0, cos(a)) * randf_range(CERCA.x, CERCA.y)
		if villa:   # ni dentro de una casa ni, si se puede evitar, al otro lado de una pared
			if k >= 30:
				p = villa.sitio_libre(p, radio + 0.3)
			elif not villa.libre(p, radio + 0.3) or villa.tapa(centro + Vector3.UP, p + Vector3.UP, 0.2):
				continue
		var libre := INF
		for n in get_tree().get_nodes_in_group(GRUPO):
			# donde acaba de morir cuenta como ocupado: siempre vuelve en otro sitio
			libre = minf(libre, (n as Luchador).global_position.distance_to(p) * (2.0 if n == self else 1.0))
		if libre > hueco:
			hueco = libre
			mejor = p
		if libre >= SEPARADO:
			break
	if villa:
		mejor = villa.sitio_libre(mejor, radio + 0.1)
	return Vector3(mejor.x, 0.0, mejor.z)


# ---------------------------------------------------------------- cabeza

func _physics_process(dt: float) -> void:
	if not en_pie():
		_caido(dt)
	elif pelea:
		_piensa(dt * tempo)
		if Escenario.actual:
			_esquiva(dt * tempo)
	else:
		entrada.vector = Vector2.ZERO
	super(dt)
	if _nace < 1.0:
		_nace = minf(1.0, _nace + dt / 0.28)
		_modelo.scale = Vector3.ONE * maxf(0.02, _nace * (1.0 + 0.25 * sin(_nace * PI)))
	if en_pie():
		_separa()


func _separa() -> void:
	if preso or intocable:
		return
	for n in get_tree().get_nodes_in_group(GRUPO):
		var e := n as Luchador
		if e == self or not e.en_pie() or e.intocable:
			continue
		var d := global_position - e.global_position
		if absf(d.y) > alto * 0.8:
			continue
		d.y = 0.0
		var tope := radio + e.radio
		if d.length() < tope and d.length() > 0.001:
			global_position += d.normalized() * (tope - d.length()) * 0.6


func _piensa(dt: float) -> void:
	_recuerda(dt)
	if not puede_actuar():
		_suelta_boton()
		if _usa != null and not _usa.activa:
			_acaba()
		entrada.vector = Vector2.ZERO
		return
	_elige_en -= dt
	if _elige_en <= 0.0 or not _vale(presa):
		_elige_presa()
	if presa == null:   # nadie a la vista: pasea hacia el jugador si se ha quedado lejos
		_suelta_boton()
		_usa = null
		_vuelve_a_la_zona()
		return
	var d := presa.global_position - global_position
	d.y = 0.0
	var lejos := d.length()
	camara.guinada = atan2(-d.x, -d.z)
	seleccion.elegido = presa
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
	if _pausa <= 0.0 and _idea != null and lejos >= _plan["desde"] and lejos <= _plan["hasta"] and (_a_la_vista or _plan["hace"] != "ataca"):
		_empieza(lejos)


func _vale(e: Luchador) -> bool:
	return e != null and e.is_inside_tree() and e.en_pie() and not e.oculto and e.bando != bando


## El mas a mano, mejor si esta herido y si no lo tienen ya rodeado
func _elige_presa() -> void:
	_elige_en = randf_range(CAMBIA.x, CAMBIA.y)
	var mejor: Luchador = null
	var nota := INF
	for n in get_tree().get_nodes_in_group(GRUPO):
		var e := n as Luchador
		if e == self or not _vale(e):
			continue
		var v := global_position.distance_to(e.global_position) - 4.0 * (1.0 - e.vida / e.vida_maxima) + randf() * 2.5
		if e == presa:
			v -= 2.0
		if e == humano:
			v += cede
		if Escenario.actual and Escenario.actual.tapa(pecho(), e.pecho()):
			v += 5.0
		for b in get_tree().get_nodes_in_group(GRUPO):
			if b is Bot and b != self and (b as Bot).presa == e:
				v += 3.5
		if v < nota:
			nota = v
			mejor = e
	if mejor != presa:
		_idea = null
	presa = mejor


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
	var lejos := global_position.distance_squared_to(presa.global_position) > LEJANO * LEJANO
	if _mira_en <= 0.0 and (not lejos or _mira_en <= -0.4 or global_position.distance_to(_esquina) < 1.0):
		_mira_en = 0.12
		_a_la_vista = not villa.tapa(global_position + Vector3.UP * 1.1, presa.global_position + Vector3.UP * 1.1, 0.12)
		_esquina = villa.camino(global_position, presa.global_position)
	_tapado = 0.0 if _a_la_vista else _tapado + dt
	if _tapado > 0.3 and _pulsada and _plan["hace"] == "ataca":   # se le ha metido detras de una esquina: suelta
		_suelta_boton()


## Ultima palabra sobre el joystick: rodea las paredes y no se queda empujando una. El joystick es relativo a la guinada, que apunta
## a la presa y no se toca: lo que gira es el vector
func _esquiva(dt: float) -> void:
	var v := entrada.vector
	var fuerza := v.length()
	var villa := Escenario.actual
	_suelta_t -= dt
	if _usa != null and _usa.activa and _usa.paso() < 0.1 or not puede_actuar():
		_parado = 0.0
		return
	var hacia := Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, camara.guinada)
	if _suelta_t > 0.0:
		hacia = _salida - global_position
		fuerza = 1.0
	elif presa != null and not _a_la_vista:
		hacia = _esquina - global_position
		fuerza = maxf(fuerza, 1.0)
	elif presa != null and fuerza > 0.0 and hacia.dot(presa.global_position - global_position) > 0.0:
		var directo := presa.global_position - global_position
		if _esquina.distance_to(presa.global_position) > 0.5:   # la ve, pero de frente no cabe: un barril, una farola, una esquina
			hacia = hacia.rotated(Vector3.UP, directo.signed_angle_to(_esquina - global_position, Vector3.UP))
	hacia.y = 0.0
	if fuerza <= 0.0 or hacia.length() < 0.05:
		_parado = 0.0
		return
	hacia = hacia.normalized()
	var pies := global_position + Vector3.UP * 0.5
	var c := villa.corta(pies, pies + hacia * 0.9, radio + 0.06)
	if not c.is_empty():   # resbala por la pared; si le viene de frente, prueba por el otro lado
		var n: Vector3 = c["normal"]
		var de_lado := Vector3(-n.z, 0.0, n.x)
		var s := hacia.dot(de_lado)
		if absf(s) < 0.35:
			s = _lado
		hacia = (de_lado * signf(s) + n * 0.15).normalized()
		if villa.tapa(pies, pies + hacia * 0.7, radio + 0.04):   # rincon
			_lado = -_lado
			hacia = (n - de_lado * signf(s)).normalized()
	# si aun asi no avanza, sale unos pasos hacia donde haya sitio
	_parado = _parado + dt if global_position.distance_to(_donde) < 0.25 else 0.0
	if _parado == 0.0:
		_donde = global_position
	elif _parado > 0.8:
		_parado = 0.0
		_lado = -_lado
		var mejor := -1.0
		for k in 10:
			var a := randf_range(-PI, PI)
			var p := global_position + Vector3(sin(a), 0.0, cos(a)) * 2.2
			if villa.libre(p, radio + 0.15) and not villa.tapa(pies, p + Vector3.UP * 0.5, radio + 0.02):
				var gusta := 1.0 - 0.02 * p.distance_to(_esquina if presa != null else p)
				if gusta > mejor:
					mejor = gusta
					_salida = p
		_suelta_t = 0.6 if mejor >= 0.0 else 0.0
	hacia = hacia.rotated(Vector3.UP, -camara.guinada)
	entrada.vector = Vector2(hacia.x, hacia.z) * fuerza


func _vuelve_a_la_zona() -> void:
	entrada.vector = Vector2.ZERO
	if humano == null:
		return
	var d := humano.global_position - global_position
	d.y = 0.0
	if d.length() > CERCA.x:
		if Escenario.actual:
			d = Escenario.actual.camino(global_position, humano.global_position) - global_position
		camara.guinada = atan2(-d.x, -d.z)
		entrada.vector = Vector2(0.0, -0.8)


## Elige la siguiente habilidad entre las que tiene listas, segun la distancia y como le va
func _ten_una_idea(lejos: float) -> void:
	_plazo = PLAZO
	_idea = null
	var total := 0.0
	var pesos := []
	var lista := repertorio.fruta + repertorio.fisico
	for p in repertorio.posturas:
		lista.append_array(p["tecnicas"])
	for t in lista:
		var peso := _cuanto_apetece(t, Tacticas.de(t.id), lejos)
		if dotes != null:      # le gusta mas lo que mejor sabe hacer
			peso *= dotes.confia(t)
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
			peso *= 2.6 if _sin_dano < 0.7 else 0.12
		"cura":
			peso = 3.0 if vida < vida_maxima * HERIDO else 0.0
		"huye":
			peso *= 1.8 if vida < vida_maxima * HERIDO or _sin_dano < 0.7 else 0.25
		"rebobina":
			peso = 5.0 if not _memoria.is_empty() and _memoria[0] - vida > 25.0 else 0.0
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
		_memoria.append(vida)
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
	entrada.vector = v


func _pisa(lejos: float) -> void:
	match _plan["mueve"]:
		"persigue":
			entrada.vector = Vector2(0.0, -1.0) if lejos > 0.9 else Vector2.ZERO
		"rodea":
			entrada.vector = Vector2(_lado * 0.7, 0.35 if lejos < _plan["desde"] else 0.0)
		_:
			entrada.vector = Vector2.ZERO


func _empieza(lejos: float) -> void:
	_pisa(lejos)
	if repertorio.posturas and repertorio.en_marcha() == null:      # con el arma que toque en la mano
		repertorio.modo = repertorio.modo_de(_idea)
	if not repertorio.lanza(_idea, self):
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
	for t in repertorio.fruta:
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
					if repertorio.lanza(_usa, self):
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
			_usa.suelta(self)


func _acaba() -> void:
	_suelta_boton()
	_usa = null
	_pausa = randf_range(respiro.x, respiro.y)
