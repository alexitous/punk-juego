class_name Mar
extends Node3D
## El mar abierto entre islas: el agua, el barco, las islas en el horizonte, la carta y sus mandos. Lo pone y lo quita Viaje; mientras esta, no hay ninguna isla cargada.
## Sus metros son los del mundo: x al este y z al sur, con el origen en la isla de la que se sale (CartaDatos).
## Aqui se lleva el barco: a mano, hacia donde empuja el joystick en la pantalla; con un destino elegido va solo, rodeando islas, y al soltar el joystick vuelve a su rumbo.

signal llega(isla: String)          ## ha atracado ahi. Solo en islas hechas (Islas.hecha)
signal cambia_de_mar(cual: int)     ## ha pasado la raya de La Bisagra
signal aborda(cual: String)         ## un barco lo ha alcanzado, o al reves: se pelea en su cubierta (Islas.CUBIERTAS) y despues `despierta`

const TOPE := CartaDatos.BARCO     ## metros por segundo
const ACELERA := 4.2
const FRENA := 2.6             ## al soltar: seis segundos hasta pararse
const VIRA := 0.80             ## radianes por segundo, como mucho
const VIRA_ARRANCA := 1.7      ## lo que gana o pierde el giro en un segundo
const DERRAPA := 1.9           ## lo deprisa que deja de irse de lado
const VUELVE := 1.5            ## segundos desde que se suelta el joystick hasta que vuelve a llevarlo el
const LLEGANDO := 1.35         ## metros por segundo que pierde cada segundo al llegar
const JUNTO := 60.0            ## metros hasta su muelle a los que ya se puede atracar...
const DESPACIO := 9.0          ## ...yendo a menos de esto
const AVISA := 130.0           ## metros de la orilla de una isla sin hacer a los que se dice que no se puede
const JUNTO_AL_PASO := 90.0      ## y de un paso a otro mar a los que se dice que falta para cruzarlo
const EN_EL_PASO := 2          ## los puntos de la ruta que van entre las dos corrientes
const PASANDO := 16.0          ## metros por segundo a los que cruza solo, sin contar lo que empuja el agua
const ASOMA := 1700.0          ## metros a La Bisagra a los que empieza a preparar el otro mar...
const SE_PIERDE := 2600.0      ## ...y a los que lo deja
const BRUMA := Color(1.0, 0.90, 0.88)
const SALTO := 480.0           ## las olas y el dibujo del agua se repiten a estos metros: el origen se cambia a multiplos
const MUY_LEJOS := 4000.0
const GUIA := 4.0              ## segundos que se respeta la camara tras girarla con el dedo
const ACOMPANNA := 0.26         ## radianes por segundo que gira la vista al empujar hacia un lado
const DE_LADO := 0.15              ## radianes que se aparta de la popa
const LEJOS := 15.5            ## de la camara al barco
const ALTO := 2.7              ## y a que altura mira

var jugador: Jugador
var camara: CamaraTercera
var entrada: EntradaTactil          ## el joystick: entrada.vector
var capa: CanvasLayer               ## donde van sus mandos y la carta
var desde := ""                     ## isla de la que ha salido
var destino := ""                   ## isla elegida en la carta; "", por libre

static var fingidas := {}           ## id -> {muelle, mira}: islas que las pruebas dan por hechas

var agua: AguaMar
var islas: IslasMar
var barco: Barco
var estela: EstelaMar
var mandos: MandosMar
var carta: Carta
var lente := Camera3D.new()
var origen := Vector2.ZERO          ## metros del mundo que caen en el cero de la escena
var sitio := Vector2.ZERO           ## donde esta el barco, en metros de la escena
var rumbo := 0.0                    ## como Jugador.rumbo: 0 mira al sur y PI * 0.5 al este
var vel := Vector2.ZERO
var solo := false                   ## lo lleva el barco
var zona := 0
var paso: Bisagra                   ## el que hay entre el Mar de Nacar y el de Cobre; en el de Tizon, ninguno
var llaves: Array[String] = []      ## lo que ya ha conseguido para cruzar (Progreso.llaves)
var arrastre := Vector2.ZERO        ## lo que lo lleva la corriente, en metros por segundo
var encuentro: Encuentro            ## el barco que puede salir al paso en este viaje

var _otras: IslasMar                ## las del mar de al lado, mientras se anda cerca del paso
var _mat: ShaderMaterial            ## el del barco, las gaviotas, las rocas del paso...
var _entre := Vector2.ZERO          ## de que mar es el aire (0.4: cuatro decimas partes del camino entre el 0 y el 1) y cuanta bruma hay
var _aire := Vector4.ZERO           ## con que se pinto: lo de _entre, lo nublado que estaba y el arco iris
var _chubasco: Chubasco
var _alza := 0.0                    ## lo que se levanta la vista para ver las dos corrientes, de 0 a 1
var _cielo: MeshInstance3D
var _gaviotas: Gaviotas
var _delfines: Delfines
var _t := 0.0
var _giro := 0.0
var _suelto := 99.0                 ## segundos sin tocar el joystick
var _sin_camara := 99.0
var _guinada_vista := 0.0
var _ruta := PackedVector2Array()   ## en metros del mundo
var _estrechos := PackedByteArray() ## 1 en los puntos que quedan entre orillas
var _tramo := 0
var _fin: Array = []                ## donde se atraca en el destino y hacia donde se sale
var _salio := false                 ## ya se ha apartado del muelle de partida
var _salido := false                ## acaba de cruzar y aun no se ha alejado del paso
var _atracado := false
var _abordado := false              ## con otro barco pegado al costado: nadie lleva el suyo
var _tiembla := 0.0
var _encalla := 0.0                 ## segundos sin acercarse...
var _mejor := INF                   ## ...a menos de esto
var _antes := {}                    ## como estaban el jugador y la camara en tierra
var _foco := Vector3.ZERO
var _abre := 0.0
var _sube := 0.0                    ## lo que se levanta la vista para ver por encima de la tierra
var _anda := false


# ---------------------------------------------------------------- lo que le piden desde tierra

## Sale del muelle de esa isla. hasta: rumbo ya elegido en la carta antes de embarcar
func zarpa(isla: String, hasta := "") -> void:
	desde = isla
	destino = ""
	zona = CartaDatos.ISLAS[isla]["zona"]
	origen = IslasMar.sitio(isla)
	_monta()
	var a := islas.atraque(isla, _ficha(isla), origen + Vector2(0.0, 1.0))
	sitio = (a[0] as Vector2) - origen
	rumbo = atan2(a[1].x, a[1].y)
	if not Islas.hecha(isla) and not fingidas.has(isla):      # solo pasa en las pruebas
		sitio += a[1] * 40.0
	_pon_origen()
	islas.prepara(sitio + origen)
	_embarca()
	encuentro.zarpa(_mat)
	if hasta != "":
		pon_rumbo(hasta)
	_anda = true


## Lo quita todo: el jugador, la camara y la pantalla se quedan como estaban en tierra
func acaba() -> void:
	_suelta_al_jugador()
	for n: Node in [mandos, carta]:
		if is_instance_valid(n):
			n.queue_free()
	queue_free()


## Se salta a la cubierta de otro barco: el mar se queda fuera del arbol, tal como esta, y quien juega vuelve a ser el de tierra. Lo guarda Viaje
func duerme() -> void:
	carta.cierra()
	_suelta_al_jugador()
	for n: Control in [mandos, carta]:
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
	get_parent().remove_child(self)


## Y se vuelve, ya otra vez dentro del arbol: en el mismo sitio y con el mismo rumbo. gana: ha limpiado la cubierta; si no, lo han tirado al agua
func despierta(gana: bool) -> void:
	for n: Control in [mandos, carta]:
		n.process_mode = Node.PROCESS_MODE_INHERIT
	mandos.visible = true
	_salio = true
	vel = Vector2(sin(rumbo), cos(rumbo)) * TOPE * 0.3
	arrastre = Vector2.ZERO
	encuentro.vuelve(gana)
	_embarca()
	if destino != "":
		_traza()
	_anda = true
	set_physics_process(true)
	set_process(true)


func _suelta_al_jugador() -> void:
	_anda = false
	set_physics_process(false)
	set_process(false)
	if not _antes.is_empty():
		for q: Array in _antes["figura"]:      # antes que nada, su figura entera
			if is_instance_valid(q[0]):
				(q[0] as Object).set(q[1], q[2])
		if is_instance_valid(jugador):
			jugador.postura(false)
			jugador.set_physics_process(true)
			jugador.rapidez = 0.0
			jugador.velocity = Vector3.ZERO
			jugador.rumbo = rumbo
			jugador.global_transform = Transform3D(Basis(Vector3.UP, rumbo), Vector3(jugador.global_position.x, 0.0, jugador.global_position.z))
			jugador.reset_physics_interpolation()
		if is_instance_valid(camara):
			camara.cabeceo = _antes["cabeceo"]
			camara.distancia = _antes["distancia"]
			camara.set_process(true)
			camara.lente.current = true
		_antes = {}


func atracado() -> bool:
	return _atracado


## Con un chubasco encima, o a punto
func nublado() -> bool:
	return _chubasco.cae()


## Lo tienen cogido por el costado
func la_abordan(si: bool) -> void:
	_abordado = si


## El golpe de un casco contra el otro
func sacude(cuanto: float) -> void:
	_tiembla = cuanto


## Lo que leen las pruebas: donde esta el barco, a cuanto va, hacia donde y lo que le falta
func estado() -> Dictionary:
	if barco == null:
		return {"desde": desde, "destino": destino}
	var p := sitio + origen
	var c := mandos.centro_carta() / mandos.size
	var b := mandos.centro_atraca() / mandos.size
	return {"desde": desde, "destino": destino, "x": snappedf(p.x, 0.1), "z": snappedf(p.y, 0.1), "rapidez": snappedf(vel.length(), 0.01), "rumbo": snappedf(rumbo, 0.01), "falta": roundi(_falta()),
		"solo": solo, "junto": mandos.isla, "atraca": mandos.puede and mandos.isla != "", "carta": carta.abierta, "zona": zona, "faltan_islas": islas.pendientes(),
		"boton_carta": [snappedf(c.x, 0.0001), snappedf(c.y, 0.0001)], "boton_atraca": [snappedf(b.x, 0.0001), snappedf(b.y, 0.0001)], "encuentro": encuentro.estado(), "se_aborda": mandos.abordable}


## Una copia quieta de cada cosa con sombreador propio, para compilarlo en la carga
static func muestra(padre: Node3D) -> void:
	var caja := BoxMesh.new()
	for m: Material in [IslasMar.material(0), AguaMar.de(0), (AguaMar.cielo(0) as MeshInstance3D).material_override, Bisagra.vapor()]:
		var q := MeshInstance3D.new()
		q.mesh = caja
		q.material_override = m
		padre.add_child(q)
	padre.add_child(BarcoAjeno.new("patrullera", IslasMar.material(0)))
	var g := Barco.gotas(IslasMar.material(0))
	padre.add_child(g)
	g.emitting = true
	CartaDibujo.malla()      # tarda lo suyo: mejor en la carga que al abrir la carta por primera vez


## El barco parado, con la vela recogida, para dejarlo amarrado en un muelle. Origen en la linea de flotacion y proa hacia -Z
static func bote() -> Node3D:
	return Barco.figura(true, IslasMar.material(0))


# ---------------------------------------------------------------- montarlo

func _monta() -> void:
	agua = AguaMar.new(zona)
	add_child(agua)
	if llaves.is_empty() and jugador.progreso != null:
		llaves.assign(jugador.progreso.llaves)
	_mat = IslasMar.material(zona)
	if zona < 2:
		paso = Bisagra.new(llaves)
		add_child(paso)
		paso.monta(agua, _mat)
	_entre = Vector2(zona, 0.0)
	_aire = Vector4(zona, 0.0, 0.0, 0.0)
	_cielo = AguaMar.cielo(zona)
	add_child(_cielo)
	islas = IslasMar.new(zona, agua, paso)
	add_child(islas)
	estela = EstelaMar.new(agua)
	add_child(estela)
	Barco.pon_quilla(llaves.has("quilla_vieja"))
	Barco.pon_forro(llaves.has("yunque"))
	barco = Barco.new(_mat)
	add_child(barco)
	_gaviotas = Gaviotas.new(_mat)
	add_child(_gaviotas)
	_delfines = Delfines.new(_mat)
	add_child(_delfines)
	_chubasco = Chubasco.new(_mat)
	add_child(_chubasco)
	encuentro = Encuentro.new(self)
	add_child(encuentro)
	lente.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lente.near = 0.5
	lente.far = AguaMar.LEJOS * 1.1
	add_child(lente)
	mandos = MandosMar.new()
	capa.add_child(mandos)
	mandos.pide_carta.connect(abre_carta)
	mandos.atraca.connect(_atraca)
	mandos.aborda.connect(encuentro.alcanza)
	if jugador.progreso != null:
		mandos.pon_lo_siguiente(Rumbo.siguiente(jugador.progreso))
	carta = Carta.new()
	carta.para = false
	capa.add_child(carta)
	carta.elige.connect(pon_rumbo)


func _embarca() -> void:
	_antes = {"cabeceo": camara.cabeceo, "distancia": camara.distancia, "figura": []}
	_aligera()
	jugador.set_physics_process(false)
	jugador.velocity = Vector3.ZERO
	jugador.rapidez = 0.0
	jugador.postura(true, 0.0, "guardia")
	camara.set_process(false)
	camara.guinada = wrapf(rumbo + PI, -PI, PI)
	camara.cabeceo = 0.30
	camara.distancia = CamaraTercera.DISTANCIA
	_guinada_vista = camara.guinada
	barco.flota(sitio, rumbo, 0.0, 0.0, agua, 0.0)
	_lleva_al_timonel(0.0)
	barco.reset_physics_interpolation()
	jugador.reset_physics_interpolation()
	_foco = barco.global_position + Vector3.UP * ALTO
	lente.current = true
	_mira(0.0)


## Visto a quince metros, al timonel le sobran el contorno de tinta, los accesorios menudos y la sombra: 28.000 triangulos en vez de 82.000. Se le devuelven al acabar
func _aligera() -> void:
	var quita := func(que: Object, cual: String, pon: Variant) -> void:
		_antes["figura"].append([que, cual, que.get(cual)])
		que.set(cual, pon)
	for m: MeshInstance3D in jugador._modelo.find_children("*", "MeshInstance3D", true, false):
		if m.name == &"Accesorios" or m.name.begins_with("Sombra"):
			quita.call(m, "visible", false)
			continue
		for i in m.get_surface_override_material_count():
			var piel := m.get_surface_override_material(i)
			if piel != null and piel.next_pass != null:
				quita.call(piel, "next_pass", null)


static func hecha(id: String) -> bool:
	return Islas.hecha(id) or fingidas.has(id)


static func _ficha(id: String) -> Dictionary:
	if fingidas.has(id):
		return fingidas[id]
	return Islas.ficha(id) if Islas.hecha(id) else {}


# ---------------------------------------------------------------- el rumbo

func pon_rumbo(id: String) -> void:
	if not CartaDatos.ISLAS.has(id) or CartaDatos.ISLAS[id]["zona"] != zona and not _se_cruza_a(CartaDatos.ISLAS[id]["zona"]):
		return
	destino = id
	_suelto = maxf(_suelto, VUELVE)
	_traza()


func _se_cruza_a(otra: int) -> bool:
	return paso != null and paso.abierta and otra < 2


## Los puntos por los que ir: hasta el destino o, si esta en el otro mar, hasta el paso, por el y luego en linea recta, que alli ya se vera
func _traza() -> void:
	var p := sitio + origen
	var otra: int = CartaDatos.ISLAS[destino]["zona"]
	_tramo = 1
	_encalla = 0.0
	_mejor = INF
	if paso != null and Bisagra.cerca(p) and Bisagra.dentro(Bisagra.uv(p)) and paso.abierta:      # en mitad del paso: primero, salir de el
		_ruta = Bisagra.camino(p, otra)
		_estrechos = IslasMar._todos(_ruta.size(), EN_EL_PASO)
		if otra != zona:
			_fin = [IslasMar.sitio(destino), Vector2.DOWN]
			_ruta.append(_fin[0])
			_estrechos.append(0)
		else:      # y desde donde se sale, hasta la isla
			var ya := _ruta
			var suyos := _estrechos
			_fin = islas.atraque(destino, _ficha(destino), ya[-1])
			_traza_hasta(ya[-1], _fin[0], _fin[1], hecha(destino))
			ya.append_array(_ruta.slice(1))
			suyos.append_array(_estrechos.slice(1))
			_ruta = ya
			_estrechos = suyos
		return
	if otra != zona:
		if _otras != null:
			_adelanta()
		_traza_hasta(p, Bisagra.puerta(zona), Vector2.ZERO, false)
		var c := Bisagra.camino(_ruta[-1], otra)
		_ruta.append_array(c.slice(1))
		_estrechos.append_array(IslasMar._todos(c.size() - 1, EN_EL_PASO))
		_fin = [IslasMar.sitio(destino), Vector2.DOWN]
		_ruta.append(_fin[0])
		_estrechos.append(0)
		return
	_fin = islas.atraque(destino, _ficha(destino), p)
	_traza_hasta(p, _fin[0], _fin[1], hecha(destino))


## El mapa menudo del muelle al que se va, si esta en el otro mar: asi trazar el camino al pasar la raya no cuesta nada
func _adelanta() -> void:
	if destino != "" and CartaDatos.ISLAS[destino]["zona"] == 1 - zona:
		_otras.adelanta(destino, _ficha(destino), Bisagra.puerta(1 - zona, false))


## De un punto a otro de este mar, entrando en el ultimo desde donde dice `sale` si es un muelle
func _traza_hasta(p: Vector2, fin: Vector2, sale: Vector2, es_muelle: bool) -> void:
	_ruta = PackedVector2Array([p])
	_estrechos = PackedByteArray([0])
	# del muelle se sale de frente, y al final se entra igual
	var a := p
	var va := Vector2(sin(rumbo), cos(rumbo))
	if not _salio and desde != destino:
		for d: float in [60.0, 35.0, 20.0]:
			if islas.libre(p, p + va * d, IslasMar.HOLGURA + 0.2):
				a = p + va * d
				_ruta.append(a)
				_estrechos.append(1)
				break
	var b := islas.boca(fin, sale) if es_muelle else fin
	if a.distance_to(fin) > 12.0 and not islas.libre(a, fin, IslasMar.JUSTO):
		var r := islas.ruta(a, b)
		_ruta.append_array((r[0] as PackedVector2Array).slice(1))
		_estrechos.append_array((r[1] as PackedByteArray).slice(1))
	elif a.distance_to(fin) > 160.0:
		_ruta.append(b)
		_estrechos.append(1)
	if b != fin or _ruta.size() == 1 or _ruta[_ruta.size() - 1] != fin:
		_ruta.append(fin)
		_estrechos.append(1)


## Metros hasta el destino, por el camino que va a seguir
func _falta() -> float:
	if destino == "" or _ruta.is_empty():
		return 0.0
	var p := sitio + origen
	var d := 0.0
	for i in range(_tramo, _ruta.size()):
		d += p.distance_to(_ruta[i])
		p = _ruta[i]
	return d


func _physics_process(dt: float) -> void:
	if not _anda:
		return
	_t += dt
	agua.t = _t
	var v := entrada.vector
	var m := v.length()
	var meta := 0.0
	var quiere := rumbo
	if m > 0.0 and not _atracado and not _abordado:
		_suelto = 0.0
		solo = false
		quiere = atan2(v.x, v.y) + camara.guinada
		meta = TOPE * clampf(remap(m, EntradaTactil.MUERTA, 1.0, 0.25, 1.0), 0.25, 1.0)
	else:
		_suelto += dt
		if destino != "" and _suelto >= VUELVE and not _atracado and not _abordado:
			if not solo:
				solo = true
				if _suelto < VUELVE + 1.0:
					_traza()
			var o := _sigue_la_ruta(dt)
			quiere = o.x
			meta = o.y
	_navega(quiere, meta, (m > 0.0 or solo) and not _abordado, dt)
	if paso != null:
		_mira_el_paso()
	if sitio.length() > MUY_LEJOS:
		_muda_origen()
	encuentro.paso(dt)
	var corre := clampf(vel.length() / TOPE, 0.0, 1.0)
	barco.flota(sitio, rumbo, _giro, corre, agua, dt)
	estela.sigue(sitio, rumbo, corre, _t)
	_lleva_al_timonel(dt)
	if Engine.get_physics_frames() % 6 == 0:
		_mira_las_islas()


## [hacia donde, a cuanto] para seguir el camino trazado
func _sigue_la_ruta(dt: float) -> Vector2:
	var p := sitio + origen
	if _estrechos[_tramo] == EN_EL_PASO:
		return _sigue_el_paso(p, dt)
	while _tramo < _ruta.size() - 1:
		var d := p.distance_to(_ruta[_tramo])
		var pasado := (p - _ruta[_tramo]).dot(_ruta[_tramo + 1] - _ruta[_tramo]) > 0.0
		if d > 160.0 or d > 26.0 and not pasado:
			break
		if d > 5.0 and (d > 26.0 or _estrechos[_tramo] + _estrechos[_tramo + 1] > 0) and not islas.libre(p, _ruta[_tramo + 1], IslasMar.HOLGURA + 0.4):
			break      # ni se da por pasado un punto que aun hace falta para rodear, ni en una cala se ataja por encima de la arena
		_tramo += 1
	var va := _ruta[_tramo] - p
	var falta := _falta()
	if falta < 3.0:
		if hecha(destino):
			_atraca()
		return Vector2(rumbo, 0.0)
	var meta := minf(TOPE, sqrt(2.0 * LLEGANDO * maxf(0.0, falta - 1.5)) + 0.6)
	if _tramo < _ruta.size() - 1 and _estrechos[_tramo] > 0:      # frena antes de un recodo
		var gira := absf(va.angle_to(_ruta[_tramo + 1] - _ruta[_tramo]))
		meta = minf(meta, sqrt(pow(lerpf(13.0, 4.5, smoothstep(0.3, 1.3, gira)), 2.0) + 2.0 * LLEGANDO * va.length()))
	var quiere := atan2(va.x, va.y)
	var mal := absf(wrapf(quiere - rumbo, -PI, PI))
	meta *= clampf(1.25 - mal * 0.75, 0.22, 1.0)
	# si se queda contra una orilla o no avanza, traza otra vez desde donde esta
	if falta < _mejor - 1.0:
		_mejor = falta
		_encalla = 0.0
	elif falta > 8.0 or vel.length() < 0.8:
		_encalla += dt
	if _encalla > 7.0:
		_salio = true
		_traza()
	return Vector2(quiere, meta)


## Lo mismo entre las dos corrientes: apunta contando con lo que lo van a llevar ellas
func _sigue_el_paso(p: Vector2, dt: float) -> Vector2:
	while _estrechos[_tramo] == EN_EL_PASO and _tramo < _ruta.size() - 1:
		var d := p.distance_to(_ruta[_tramo])
		if d > 60.0 or d > 13.0 and (p - _ruta[_tramo]).dot(_ruta[_tramo + 1] - _ruta[_tramo]) < 0.0:
			break
		_tramo += 1
		_encalla = 0.0
	var va := (_ruta[_tramo] - p).normalized()
	var ladea := arrastre - va * arrastre.dot(va)
	var propia := va * sqrt(maxf(PASANDO * PASANDO - ladea.length_squared(), 9.0)) - ladea
	var quiere := atan2(propia.x, propia.y)
	_encalla += dt
	if _encalla > 12.0:      # lo han apartado de su camino: otra vez, desde donde este
		_traza()
	return Vector2(quiere, minf(TOPE, propia.length()) * clampf(1.25 - absf(wrapf(quiere - rumbo, -PI, PI)) * 0.6, 0.35, 1.0))


## Vira con su inercia, coge arrancada, se va un poco de lado y resbala por la orilla
func _navega(quiere: float, meta: float, manda: bool, dt: float) -> void:
	var falta := wrapf(quiere - rumbo, -PI, PI) if manda else 0.0
	var rapidez := vel.length()
	var tope := VIRA * lerpf(0.55, 1.0, smoothstep(0.0, 6.0, rapidez))
	_giro = move_toward(_giro, clampf(falta * 1.7, -tope, tope), VIRA_ARRANCA * dt)
	rumbo = wrapf(rumbo + _giro * dt, -PI, PI)
	var va := Vector2(sin(rumbo), cos(rumbo))
	if manda and not solo:
		meta *= clampf(0.55 + 0.5 * cos(falta), 0.25, 1.0)
	var largo := vel.dot(va)
	var lado := vel - va * largo
	largo = move_toward(largo, meta, (ACELERA if meta > largo else FRENA * (1.0 + 0.6 * float(solo))) * dt)
	vel = (va * largo + lado * exp(-DERRAPA * dt)).limit_length(TOPE)
	var c := paso.corriente(sitio + origen) if paso != null else [Vector2.ZERO, 0.0, 0.0]
	rumbo = wrapf(rumbo + float(c[2]) * dt, -PI, PI)      # un remolino le da la vuelta
	arrastre = arrastre.lerp(c[0], 1.0 - exp(-3.2 * dt))
	barco.zarandeo = lerpf(barco.zarandeo, c[1], 1.0 - exp(-4.0 * dt))
	sitio += (vel + arrastre) * dt
	var p := sitio + origen
	var q := islas.aparta(p)
	if q != p:      # ha tocado. Si no, ni se mira: a 20 km del cero del mundo, ir y volver ya redondea milimetros
		var fuera := (q - p).normalized()
		sitio += q - p
		vel -= fuera * minf(0.0, vel.dot(fuera))
		vel *= exp(-0.5 * dt)


## Prepara el otro mar segun se llega, y al pasar la raya cambia de uno a otro
func _mira_el_paso() -> void:
	var p := sitio + origen
	if _otras == null:
		if Bisagra.cerca(p, ASOMA):
			_otras = IslasMar.new(1 - zona, agua, paso, true)
			_otras.prepara(p, true)
			_adelanta()
			add_child(_otras)
			_pon_origen()
		return
	if not Bisagra.cerca(p, SE_PIERDE):
		agua.olvida(_otras._mat_orilla)
		_otras.queue_free()
		_otras = null
		return
	_otras.asoma(p, lerpf(7500.0, 2200.0, smoothstep(150.0, 1500.0, p.distance_to(Bisagra.P))))
	if not Bisagra.cerca(p):
		_salido = _salido and _paso_cerca(p) != ""      # si no, al salir del otro lado aun le decia «Ya puedes cruzar»
		_entre = Vector2(zona, 0.0)
		return
	var u := Bisagra.uv(p).x
	if u > 4.0 and zona == 0 or u < -4.0 and zona == 1:
		zona = 1 - zona
		var i := islas
		islas = _otras
		_otras = i
		islas.acaba_las_costas()
		_salio = true
		islas.asoma(p, INF)
		_salido = true
		mandos.entra_en(zona)
		cambia_de_mar.emit(zona)
		if destino != "" and solo:
			_traza()
	_entre = Vector2(smoothstep(-30.0, 30.0, u), 1.0 - smoothstep(7.0, 32.0, absf(u)))


## El aire, el cielo y las olas de un mar, del otro o de entre medias. La bruma, a 1, es la de mitad del banco, que no deja ver mas alla de los remolinos de al lado. Y encima, el chubasco
func _pon_el_aire() -> void:
	var gris := _chubasco.gris
	var ya := Vector4(_entre.x, _entre.y, gris, _chubasco.arco)
	if _aire == ya:
		return
	_aire = ya
	var de_cual := _entre.x
	var bruma := _entre.y
	agua.zona = de_cual
	var a := int(de_cual)
	var b := a + int(de_cual > a)
	var mezcla := func(de: int, hasta: int) -> Color: return TallerMar.color(de).lerp(TallerMar.color(hasta), de_cual - a)
	var otro := func(i: int) -> Vector3: return AguaMar.vector((mezcla.call(AguaMar.CIELOS[a][i], AguaMar.CIELOS[b][i]) as Color).lerp(TallerMar.color(AguaMar.NUBLADO[i]), gris * 0.86))
	var aire: Vector3 = otro.call(2)
	aire = aire.lerp(AguaMar.vector(BRUMA), bruma)
	var macizos: Array[ShaderMaterial] = [_mat, islas._mat]
	if _otras != null:
		macizos.append(_otras._mat)
	var dice := {"aire": aire, "espesor": lerpf(2600.0, 1150.0, gris) * pow(48.0 / 2600.0, bruma), "claro": lerpf(60.0, 44.0, bruma)}
	for que: String in dice:
		agua.pon(que, dice[que])
		for m in macizos:
			m.set_shader_parameter(que, dice[que])
		if paso != null:
			paso._vapor.set_shader_parameter(que, dice[que])
	for m in macizos:
		m.set_shader_parameter("tope", lerpf(0.86, 1.0, bruma))
		m.set_shader_parameter("nublado", gris)
	agua.pon("nublado", gris)
	agua.pon("olas", (AguaMar.OLAS[a] as Vector3).lerp(AguaMar.OLAS[b], de_cual - a))
	var brillo := AguaMar.vector(mezcla.call(CartaDatos.ZONAS[a]["brillo"], CartaDatos.ZONAS[b]["brillo"])).lerp(aire, gris)
	agua.pon("brillo", brillo)
	var c: ShaderMaterial = _cielo.material_override
	for par: Array in [["arriba", otro.call(0)], ["medio", otro.call(1)], ["aire", aire], ["nube", otro.call(3)], ["nube_sombra", otro.call(4)], ["brillo", brillo], ["bruma", bruma], ["arco", _chubasco.arco * (1.0 - bruma)]]:
		c.set_shader_parameter(par[0], par[1])


func _lleva_al_timonel(dt: float) -> void:
	var b := barco.transform
	var recto := Basis(Vector3.UP, rumbo)
	jugador.rumbo = rumbo
	jugador.rapidez = 0.0
	jugador.global_transform = Transform3D(recto.slerp((b.basis * Basis(Vector3.UP, PI)).orthonormalized(), 0.6), global_position + b * Barco.TIMONEL)
	if dt > 0.0:
		jugador._anima(dt)


func _mira_las_islas() -> void:
	var p := sitio + origen
	if not _salio and p.distance_to(IslasMar.sitio(desde)) > 60.0 and vel.length() > 3.0 and _t > 6.0:
		_salio = true
	var c := islas.cercana(p)
	var id: String = c[0]
	var delante := _paso_cerca(p) if not _atracado else ""
	mandos.junto_a_un_paso(delante, llaves, _consejo(p, delante) if delante != "" else "")
	if id == "" or _atracado or delante != "":
		mandos.junto_a("", false)
		return
	if hecha(id):
		var a: Vector2 = islas.atraque(id, _ficha(id), p)[0]
		var si := p.distance_to(a) < JUNTO and vel.length() < DESPACIO and (_salio or id != desde)
		mandos.junto_a(id if si else "", si)
	else:
		mandos.junto_a(id if c[1] < AVISA else "", false)


## Lo que se dice delante de ese paso con las llaves en la mano. Yendo solo, dentro no se dice nada: que se vea
func _consejo(p: Vector2, cual: String) -> String:
	if cual != Bisagra.ID:
		return "Aún no se puede cruzar"
	if paso == null or not paso.abierta:
		return ""
	var u := absf(Bisagra.uv(p).x)
	if u > Bisagra.RIO * 1.6:
		return "Ya puedes cruzar" if not _salido else ""
	return "" if solo or _salido else "Cambia de corriente por un hueco entre los remolinos"


## El paso a otro mar que tenga delante, si lo hay
func _paso_cerca(p: Vector2) -> String:
	for q: Dictionary in CartaDatos.PASOS:
		if zona in q["entre"] and p.distance_to(Vector2(q["punto"][0], q["punto"][1])) < q["radio"] + JUNTO_AL_PASO:
			return q["id"]
	return ""


## Ha llegado. Se avisa una sola vez
func _atraca() -> void:
	if _atracado or _abordado:
		return
	var id := mandos.isla if mandos.isla != "" and mandos.puede else destino
	if id == "" or not hecha(id):
		return
	_atracado = true
	destino = id
	mandos.junto_a("", false)
	llega.emit(id)


## Lo que va en metros del mundo, a su sitio
func _pon_origen() -> void:
	for n: Node3D in [islas, _otras, paso]:
		if n != null:
			n.position = Vector3(-origen.x, 0.0, -origen.y)
	if paso != null:
		var c := Bisagra.C - origen
		var p := Bisagra.P - origen
		agua.pon("raya", Vector4(c.x, c.y, Bisagra.R, 1.0))
		agua.pon("a_lo_largo", Bisagra.N)
		agua.pon("bisagra", Vector4(p.x, p.y, 1.0 if Bisagra.cerca(sitio + origen, SE_PIERDE) else 0.0, 1.0 if paso.abierta else 0.0))


func _muda_origen() -> void:
	var d := (sitio / SALTO).round() * SALTO
	origen += d
	sitio -= d
	_foco -= Vector3(d.x, 0.0, d.y)
	estela.corre_origen(d)
	encuentro.corre_origen(d)
	_pon_origen()
	barco.flota(sitio, rumbo, _giro, clampf(vel.length() / TOPE, 0.0, 1.0), agua, 0.0)
	_lleva_al_timonel(0.0)
	barco.reset_physics_interpolation()
	jugador.reset_physics_interpolation()


# ---------------------------------------------------------------- la vista

func _process(dt: float) -> void:
	if not _anda:
		return
	_mira(dt)
	agua.sigue(lente.global_position, sitio, _t + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second)
	_gaviotas.sigue(barco.position, vel, dt)
	_delfines.sigue(barco.get_global_transform_interpolated().origin, rumbo, vel.length() / TOPE if _alza < 0.05 else 0.0, dt)      # entre remolinos, no
	if paso != null:
		paso.sigue(sitio + origen, _t)
	_chubasco.sigue(lente.global_transform, vel, dt, not _atracado and not encuentro.acecha() and (paso == null or not Bisagra.cerca(sitio + origen, ASOMA)))      # delante del paso, no: que se vea; ni con un barco encima
	_pon_el_aire()
	_cielo.position = Vector3(lente.global_position.x, 0.0, lente.global_position.z)
	var angulo := 0.0
	var nombre := ""
	if destino != "" and not _fin.is_empty():
		nombre = CartaDatos.ISLAS[destino]["nombre"]
		# si esta en el otro mar, la flecha lleva al paso
		var a: Vector2 = _fin[0] if CartaDatos.ISLAS[destino]["zona"] == zona else Bisagra.P
		var va := a - sitio - origen
		angulo = wrapf(PI - atan2(va.x, va.y) + camara.guinada, -PI, PI)
	mandos.pon(nombre, _falta(), angulo, (vel + arrastre).length(), solo, dt)
	_senala()
	if carta.abierta:
		carta.pon_barco(sitio + origen, rumbo)


## Por donde cae el barco que viene, mientras no se le vea
func _senala() -> void:
	if not encuentro.acecha():
		mandos.senala(false)
		return
	var p := encuentro.barco.get_global_transform_interpolated().origin + Vector3.UP * 9.0
	var d := encuentro.sitio - sitio
	mandos.senala(not lente.is_position_in_frustum(p), wrapf(PI - atan2(d.x, d.y) + camara.guinada, -PI, PI), d.length())


## Detras y por encima. Si no la toca nadie, se va poniendo a popa
func _mira(dt: float) -> void:
	_sin_camara = 0.0 if entrada.toca_camara() or absf(wrapf(camara.guinada - _guinada_vista, -PI, PI)) > 0.0005 else _sin_camara + dt
	var a_popa := wrapf(rumbo + PI - barco.banda() * DE_LADO - camara.guinada, -PI, PI)      # por la banda contraria a la vela, que no tape lo que hay delante
	if dt > 0.0:
		if entrada.vector != Vector2.ZERO:
			# como al andar: empujando hacia un lado, la vista acompanna
			if _sin_camara > 0.6:
				camara.guinada = wrapf(camara.guinada - clampf(entrada.vector.x, -1.0, 1.0) * ACOMPANNA * dt, -PI, PI)
		elif _sin_camara > GUIA and vel.length() > 1.5:
			camara.guinada = wrapf(camara.guinada + a_popa * (1.0 - exp(-0.9 * dt)), -PI, PI)
	_guinada_vista = camara.guinada
	var meta := barco.get_global_transform_interpolated().origin
	meta.y = meta.y * 0.35 + ALTO
	_foco = meta if dt <= 0.0 else Vector3(meta.x, lerpf(_foco.y, meta.y, 1.0 - exp(-3.0 * dt)), meta.z)
	var pantalla := get_viewport().get_visible_rect().size
	var alta := pantalla.x < pantalla.y
	var corre := clampf(vel.length() / TOPE, 0.0, 1.0)
	_abre = lerpf(_abre, corre, 1.0 - exp(-1.4 * dt)) if dt > 0.0 else 0.0
	var lejos := (LEJOS * (1.42 if alta else 1.0) + 2.0 * _abre) * camara.distancia / CamaraTercera.DISTANCIA
	# entre las dos corrientes, de mas arriba: que se vean venir los remolinos y sus huecos
	var alza := 0.0
	if paso != null and Bisagra.cerca(sitio + origen, 700.0):
		var q := Bisagra.uv(sitio + origen)
		alza = (1.0 - smoothstep(170.0, 520.0, absf(q.x))) * (1.0 - smoothstep(280.0, 460.0, absf(q.y)))
	_alza = lerpf(_alza, alza, 1.0 - exp(-1.1 * dt)) if dt > 0.0 else alza
	lejos *= 1.0 + (0.95 if alta else 0.75) * _alza
	var giro := Basis(Vector3.UP, camara.guinada) * Basis(Vector3.RIGHT, -lerpf(camara.cabeceo, maxf(camara.cabeceo, 0.56), _alza))
	var pos := _foco + giro * Vector3(0.0, 0.0, lejos)
	# con tierra detras, se sube lo justo para ver por encima
	var sube := maxf(0.0, minf(islas.por_encima(sitio + origen, Vector2(pos.x, pos.z) + origen, meta.y), lejos * 1.5) - pos.y)
	_sube = sube if dt <= 0.0 else lerpf(_sube, sube, 1.0 - exp(-2.2 * dt))
	pos.y = maxf(pos.y + _sube, 1.3)
	if _tiembla > 0.0:
		_tiembla = maxf(0.0, _tiembla - dt * 0.5)
		pos += Vector3(sin(_t * 61.0), sin(_t * 47.0 + 1.0), 0.0) * _tiembla
	lente.global_transform = Transform3D(Basis.looking_at(_foco + Vector3.UP * (lejos * 0.10) - pos), pos)
	lente.fov = (64.0 if alta else 50.0) + 8.0 * _abre


## La abre sobre el mar. Viaje la llama al levantarse el telon si se sale sin destino; cerrarla sin elegir es navegar por libre
func abre_carta() -> void:
	if barco == null or _atracado:
		return
	carta.destino = destino
	carta.mar = zona
	carta.barco = sitio + origen
	carta.rumbo = rumbo
	var p := jugador.progreso
	carta.encargos = p.encargos.por_islas() if p != null else {}
	carta.esconden = p.esconden() if p != null else {}
	carta.sigue = Rumbo.siguiente(p) if p != null else {}
	carta.llaves.assign(llaves)
	carta.abre(desde, p.talentos.nivel if p != null else 1)
