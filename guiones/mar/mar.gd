class_name Mar
extends Node3D
## El mar abierto entre islas: el agua, el barco, las islas en el horizonte, la carta y sus mandos. Lo pone y lo quita Viaje; mientras esta, no hay ninguna isla cargada.
## Sus metros son los del mundo: x al este y z al sur, con el origen en la isla de la que se sale (CartaDatos).
## Aqui se lleva el barco: a mano, hacia donde empuja el joystick en la pantalla; con un destino elegido va solo, rodeando islas, y al soltar el joystick vuelve a su rumbo.

signal llega(isla: String)          ## ha atracado ahi. Solo en islas hechas (Islas.hecha)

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
var _atracado := false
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
	islas.position = Vector3(-origen.x, 0.0, -origen.y)
	islas.prepara(sitio + origen)
	_embarca()
	if hasta != "":
		pon_rumbo(hasta)
	_anda = true


## Lo quita todo: el jugador, la camara y la pantalla se quedan como estaban en tierra
func acaba() -> void:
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
	for n: Node in [mandos, carta]:
		if is_instance_valid(n):
			n.queue_free()
	queue_free()


## Lo que leen las pruebas: donde esta el barco, a cuanto va, hacia donde y lo que le falta
func estado() -> Dictionary:
	if barco == null:
		return {"desde": desde, "destino": destino}
	var p := sitio + origen
	var c := mandos.centro_carta() / mandos.size
	var b := mandos.centro_atraca() / mandos.size
	return {"desde": desde, "destino": destino, "x": snappedf(p.x, 0.1), "z": snappedf(p.y, 0.1), "rapidez": snappedf(vel.length(), 0.01), "rumbo": snappedf(rumbo, 0.01), "falta": roundi(_falta()),
		"solo": solo, "junto": mandos.isla, "atraca": mandos.puede and mandos.isla != "", "carta": carta.abierta, "zona": zona, "faltan_islas": islas.pendientes(),
		"boton_carta": [snappedf(c.x, 0.0001), snappedf(c.y, 0.0001)], "boton_atraca": [snappedf(b.x, 0.0001), snappedf(b.y, 0.0001)]}


## Una copia quieta de cada cosa con sombreador propio, para compilarlo en la carga
static func muestra(padre: Node3D) -> void:
	var caja := BoxMesh.new()
	for m: Material in [IslasMar.material(0), AguaMar.de(0), (AguaMar.cielo(0) as MeshInstance3D).material_override]:
		var q := MeshInstance3D.new()
		q.mesh = caja
		q.material_override = m
		padre.add_child(q)
	var g := Barco.gotas(IslasMar.material(0))
	padre.add_child(g)
	g.emitting = true
	CartaDibujo.malla()      # tarda lo suyo: mejor en la carga que al abrir la carta por primera vez


## El barco parado, con la vela recogida, para dejarlo amarrado en un muelle. Origen en la linea de flotacion y proa hacia -Z
static func bote() -> Node3D:
	return Barco.figura(true)


# ---------------------------------------------------------------- montarlo

func _monta() -> void:
	agua = AguaMar.new(zona)
	add_child(agua)
	_cielo = AguaMar.cielo(zona)
	add_child(_cielo)
	islas = IslasMar.new(zona, agua)
	add_child(islas)
	estela = EstelaMar.new(agua)
	add_child(estela)
	barco = Barco.new(zona)
	add_child(barco)
	_gaviotas = Gaviotas.new(IslasMar.material(zona))
	add_child(_gaviotas)
	_delfines = Delfines.new(IslasMar.material(zona))
	add_child(_delfines)
	lente.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lente.near = 0.5
	lente.far = AguaMar.LEJOS * 1.1
	add_child(lente)
	mandos = MandosMar.new()
	capa.add_child(mandos)
	mandos.pide_carta.connect(abre_carta)
	mandos.atraca.connect(_atraca)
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
	if not CartaDatos.ISLAS.has(id) or CartaDatos.ISLAS[id]["zona"] != zona:
		return
	destino = id
	_suelto = maxf(_suelto, VUELVE)
	_traza()


func _traza() -> void:
	var p := sitio + origen
	_fin = islas.atraque(destino, _ficha(destino), p)
	var fin: Vector2 = _fin[0]
	var sale: Vector2 = _fin[1]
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
	var b := fin
	if hecha(destino):
		for d: float in [70.0, 50.0, 35.0, 20.0]:
			if islas.libre(fin, fin + sale * d, IslasMar.HOLGURA + 0.2):
				b = fin + sale * d
				break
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
	_tramo = 1
	_encalla = 0.0
	_mejor = INF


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
	if m > 0.0 and not _atracado:
		_suelto = 0.0
		solo = false
		quiere = atan2(v.x, v.y) + camara.guinada
		meta = TOPE * clampf(remap(m, EntradaTactil.MUERTA, 1.0, 0.25, 1.0), 0.25, 1.0)
	else:
		_suelto += dt
		if destino != "" and _suelto >= VUELVE and not _atracado:
			if not solo:
				solo = true
				if _suelto < VUELVE + 1.0:
					_traza()
			var o := _sigue_la_ruta(dt)
			quiere = o.x
			meta = o.y
	_navega(quiere, meta, m > 0.0 or solo, dt)
	if sitio.length() > MUY_LEJOS:
		_muda_origen()
	var corre := clampf(vel.length() / TOPE, 0.0, 1.0)
	barco.flota(sitio, rumbo, _giro, corre, agua, dt)
	estela.sigue(sitio, rumbo, corre, _t)
	_lleva_al_timonel(dt)
	if Engine.get_physics_frames() % 6 == 0:
		_mira_las_islas()


## [hacia donde, a cuanto] para seguir el camino trazado
func _sigue_la_ruta(dt: float) -> Vector2:
	var p := sitio + origen
	while _tramo < _ruta.size() - 1:
		var d := p.distance_to(_ruta[_tramo])
		var pasado := (p - _ruta[_tramo]).dot(_ruta[_tramo + 1] - _ruta[_tramo]) > 0.0
		if d > 160.0 or d > 26.0 and not pasado:
			break
		if d > 5.0 and _estrechos[_tramo] + _estrechos[_tramo + 1] > 0 and not islas.libre(p, _ruta[_tramo + 1], IslasMar.HOLGURA + 0.4):
			break      # en una cala no se ataja por encima de la arena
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
	sitio += vel * dt
	var p := sitio + origen
	var q := islas.aparta(p)
	if q != p:      # ha tocado. Si no, ni se mira: a 20 km del cero del mundo, ir y volver ya redondea milimetros
		var fuera := (q - p).normalized()
		sitio += q - p
		vel -= fuera * minf(0.0, vel.dot(fuera))
		vel *= exp(-0.5 * dt)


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
	var paso := _paso_cerca(p) if not _atracado else ""
	mandos.junto_a_un_paso(paso, jugador.progreso.llaves if jugador.progreso != null else [])
	if id == "" or _atracado or paso != "":
		mandos.junto_a("", false)
		return
	if hecha(id):
		var a: Vector2 = islas.atraque(id, _ficha(id), p)[0]
		var si := p.distance_to(a) < JUNTO and vel.length() < DESPACIO and (_salio or id != desde)
		mandos.junto_a(id if si else "", si)
	else:
		mandos.junto_a(id if c[1] < AVISA else "", false)


## El paso a otro mar que tenga delante, si lo hay
func _paso_cerca(p: Vector2) -> String:
	for q: Dictionary in CartaDatos.PASOS:
		if zona in q["entre"] and p.distance_to(Vector2(q["punto"][0], q["punto"][1])) < q["radio"] + JUNTO_AL_PASO:
			return q["id"]
	return ""


## Ha llegado. Se avisa una sola vez
func _atraca() -> void:
	if _atracado:
		return
	var id := mandos.isla if mandos.isla != "" and mandos.puede else destino
	if id == "" or not hecha(id):
		return
	_atracado = true
	destino = id
	mandos.junto_a("", false)
	llega.emit(id)


func _muda_origen() -> void:
	var d := (sitio / SALTO).round() * SALTO
	origen += d
	sitio -= d
	_foco -= Vector3(d.x, 0.0, d.y)
	estela.corre_origen(d)
	islas.position = Vector3(-origen.x, 0.0, -origen.y)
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
	_delfines.sigue(barco.get_global_transform_interpolated().origin, rumbo, vel.length() / TOPE, dt)
	_cielo.position = Vector3(lente.global_position.x, 0.0, lente.global_position.z)
	var angulo := 0.0
	var nombre := ""
	if destino != "" and not _fin.is_empty():
		nombre = CartaDatos.ISLAS[destino]["nombre"]
		var va: Vector2 = (_fin[0] as Vector2) - sitio - origen
		angulo = wrapf(PI - atan2(va.x, va.y) + camara.guinada, -PI, PI)
	mandos.pon(nombre, _falta(), angulo, vel.length(), solo, dt)
	if carta.abierta:
		carta.pon_barco(sitio + origen, rumbo)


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
	var giro := Basis(Vector3.UP, camara.guinada) * Basis(Vector3.RIGHT, -camara.cabeceo)
	var pos := _foco + giro * Vector3(0.0, 0.0, lejos)
	# con tierra detras, se sube lo justo para ver por encima
	var sube := maxf(0.0, minf(islas.por_encima(sitio + origen, Vector2(pos.x, pos.z) + origen, meta.y), lejos * 1.5) - pos.y)
	_sube = sube if dt <= 0.0 else lerpf(_sube, sube, 1.0 - exp(-2.2 * dt))
	pos.y = maxf(pos.y + _sube, 1.3)
	lente.global_transform = Transform3D(Basis.looking_at(_foco + Vector3.UP * (lejos * 0.10) - pos), pos)
	lente.fov = (64.0 if alta else 50.0) + 8.0 * _abre


## La abre sobre el mar. Viaje la llama al levantarse el telon si se sale sin destino; cerrarla sin elegir es navegar por libre
func abre_carta() -> void:
	if barco == null or _atracado:
		return
	carta.destino = destino
	carta.barco = sitio + origen
	carta.rumbo = rumbo
	var p := jugador.progreso
	carta.encargos = p.encargos.por_islas() if p != null else {}
	carta.esconden = p.esconden() if p != null else {}
	carta.llaves.assign(p.llaves if p != null else [])
	carta.abre(desde, p.talentos.nivel if p != null else 1)
