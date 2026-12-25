extends Node3D
## Monta la escena: la villa (o el plano vacio de las pruebas), luz, jugador, camara y controles en pantalla.

var jugador := Jugador.new()
var camara := CamaraTercera.new()
var entrada := EntradaTactil.new()
var calidad := Calidad.new()
var botonera := Botonera.new()
var marcador := Marcador.new()
var minimapa := Minimapa.new()   ## solo se ve con el pueblo puesto
var seleccion := Seleccion.new()
var choque := Choque.new()
var enemigos: Array[Enemigo] = []   ## munecos de entrenamiento: en las pruebas y con ?entrena=1
var bots: Array[Bot] = []
var ambiente := Environment.new()
var sol: DirectionalLight3D    ## cada isla puede tener el suyo mas alto o mas bajo (Escenario.sol)
var escenario: Escenario      ## la villa; null en el plano vacio de las pruebas
var talentos_boton := BotonTalentos.new()
var talentos_pantalla := PantallaTalentos.new()
var auto_boton := BotonAuto.new()   ## pelea solo mientras se pulsa; ni en las pruebas ni en el entrenamiento
var viaje := Viaje.new()            ## el muelle, el barco y las demas islas
var derrota := Derrota.new()        ## lo que pasa cuando lo tumban
var tablon := Tablon.new()          ## los encargos de las bases
var barra_dueno := BarraDueno.new()
var faro := Faro.new()
var gente := Gente.new()             ## los vecinos de la isla y lo que cuentan
var poblacion := Poblacion.new()     ## la gente normal que anda por la isla, y los piratas
var llave := Llave.new()             ## lo que hace falta para cruzar a otro mar, si se consigue en esta isla
var duelo: Duelo                    ## la pelea con el dueno de esta isla, si tiene
var encargos_renglones := RenglonesEncargos.new()
var paquetes := Paquetes.new()      ## y las que en la web se bajan aparte
var listo := false                  ## ya esta preparado todo lo de la carga
var _de_la_isla: Array[Node] = []   ## el escenario, el bote, el cofre: lo que se va con ella y no antes
var _fijos := {}                    ## lo que se queda al cambiar de isla: numero de cada nodo
var _empezado := false    ## el jugador ya ha tocado algo

const RIVALES := 0         ## con fruta. De momento no sale ninguno; en la web, ?bots=1&marines=3 pone uno
const CAPA_TIBIA := 20     ## capa visual de lo que se prepara: la camara del juego no la dibuja
const ESPERA_MAXIMA := 900 ## cuadros que se le dan como mucho al navegador para compilar lo que falte
const AYUDA_ALTO := 340.0  ## donde empieza la ayuda en vertical: debajo de los encargos y por encima de la cabeza
const MESA := 7            ## frutas que se preparan en cada partida: la del jugador y otras al azar, que son las que traen los rivales.
                           ## Con todas, la espera de la carga creceria con cada fruta nueva

var _plano: MeshInstance3D
var _fps := Label.new()
var _ayuda := Label.new()
var _cuenta := 0.0
var _tibias := {}         ## frutas cuyos sombreadores ya estan compilados
## Materiales de todos los efectos. Hay que conservarlos: si nadie usa un sombreador, Godot lo suelta y la siguiente vez
## que se lanza la habilidad lo compila de nuevo, con un tiron cada vez
var _guardados := {}
var _en_camino := ""      ## fruta sin preparar que ha pedido el jugador y se esta preparando
var _huecos := 0          ## cosas que se estan preparando ahora mismo
var _pereza: Variant = null     ## en la web, web_pereza.js: cuantos programas faltan por compilar
var _quiere := ""         ## la ultima que ha pedido


func _ready() -> void:
	get_window().size_changed.connect(_encaja)
	_encaja()
	add_child(calidad)
	add_child(paquetes)
	derrota.juego = self
	add_child(derrota)
	var isla := _donde_empieza()
	if not Paquetes.completa(isla):
		isla = await _espera_la_isla(isla)
	_mundo()
	_suelo()
	minimapa.visible = false
	if not _entrena() and _pedido("plano") != "1":
		pon_isla(isla)
	var capa := CanvasLayer.new()
	add_child(capa)
	capa.add_child(marcador)
	capa.add_child(barra_dueno)
	capa.add_child(entrada)
	capa.add_child(encargos_renglones)      # debajo de la lista de frutas, que al abrirse los tapa
	capa.add_child(botonera)   # detras del joystick y de la camara: recibe los toques antes que ellos
	capa.add_child(minimapa)   # y el mapa antes que nadie, porque abierto tapa lo demas
	capa.add_child(talentos_boton)
	capa.add_child(auto_boton)
	viaje.juego = self
	capa.add_child(viaje)
	tablon.juego = self
	tablon.pantalla.sueltan = [entrada, botonera, minimapa, auto_boton]
	capa.add_child(tablon)
	faro.juego = self
	capa.add_child(faro)
	llave.juego = self
	capa.add_child(llave)
	gente.juego = self
	capa.add_child(gente)
	poblacion.juego = self
	add_child(poblacion)
	minimapa.pide_carta.connect(viaje.abre_carta)
	_textos(capa)
	Sonido.pon(self, capa)
	jugador.entrada = entrada
	jugador.marcador = marcador
	marcador.jugador = jugador
	marcador.minimapa = minimapa
	minimapa.jugador = jugador
	minimapa.camara = camara
	botonera.quien = jugador
	jugador.camara = camara
	camara.objetivo = jugador
	add_child(jugador)
	add_child(camara)
	add_child(talentos_pantalla)
	if not _entrena():      # las pruebas corren sin experiencia ni partida: la que la quiera la pone ella
		empieza_carrera()
		pon_auto()
		if escenario != null:
			viaje.donde = isla
			if _pedido("inmortal") != "1":      # las pruebas del navegador que lo dejan quieto entre enemigos
				derrota.pon(jugador)
	choque.jugador = jugador
	add_child(choque)
	# empieza de frente a la camara para que se vea el personaje
	jugador.rumbo = 0.35
	jugador.rotation.y = 0.35
	camara.coloca()
	viaje.prisa = clampf(float(_pedido("barco")), 1.0, 8.0)
	# los barcos que andan por el mar: ?abordaje=1 deja uno delante del muelle nada mas zarpar (o el que se diga: patrullera, pirata); ?abordaje=0, ninguno. En las pruebas tampoco, que no cuentan con ellos
	Trafico.fuerza = _pedido("abordaje") if _pedido("abordaje") != "" or not _entrena() else "0"
	if viaje.donde != "" and (viaje.donde != Islas.PRIMERA or _pedido("isla") != ""):      # donde lo dejo la ultima vez
		viaje.pisa_tierra()
	_al_sitio(_pedido("sitio"))
	if OS.has_feature("web"):
		var pedida := _pedido("fruta")
		if pedida in Frutas.TODAS:
			jugador.come(pedida)
		jugador.puntos_fijos = clampi(int(_pedido("puntos")), 0, 1000)
	entrada.camara_arrastrada.connect(camara.arrastra)
	entrada.pellizco.connect(camara.acerca)
	botonera.arrastra_camara.connect(camara.arrastra)
	auto_boton.arrastra_camara.connect(camara.arrastra)
	seleccion.quien = jugador
	jugador.seleccion = seleccion
	add_child(seleccion)
	entrada.toque.connect(seleccion.toca)
	var munecos := _entrena()
	if not munecos:
		botonera.prepara = _se_puede_comer
	if munecos:
		_enemigo(Enemigo.Tipo.PEGADOR, Vector3(-2.6, 0.0, -8.0))
		_enemigo(Enemigo.Tipo.LANZADOR, Vector3(3.2, 0.0, -9.5))
	_precalienta()
	_a_jugar()
	if not munecos:
		_salen_los_bots()
	jugador.fruta_cambiada.connect(_calienta_fruta)
	# pruebas automaticas: -- --escenario <nombre> [carpeta]  carga pruebas/prueba_<nombre>.gd
	var a := OS.get_cmdline_user_args()
	for par in [["--prueba", "prueba"], ["--estudio", "estudio"], ["--escenario", ""]]:
		if par[0] in a:
			var n: String = par[1] if par[1] != "" else "prueba_" + a[a.find(par[0]) + 1]
			var guion: GDScript = load("res://pruebas/%s.gd" % n) if ResourceLoader.exists("res://pruebas/%s.gd" % n) else null
			if guion == null or not guion.can_instantiate():
				if get_tree().get_script() == null:      # con -s (torneo, equilibrio) la lleva otro; si no, que no se quede esperando a nadie
					print("RESULTADO la prueba no existe o no compila")
					get_tree().quit(3)
				break
			var p: Node = guion.new()
			p.set("juego", self)
			add_child(p)
	for n in get_children():
		if not n in _de_la_isla and not n is Luchador or n == jugador:      # la primera isla no es fija: tambien se va, con su bote, su cofre y lo que se mueve en ella
			_fijos[n.get_instance_id()] = true


## En la web, ?isla=cascabel&sitio=plaza empieza a la entrada de su plaza; sitio=cofre, junto al cofre; sitio=casa, delante de la casa que se cae (y con una fruta
## fuerte, si no se tiene ninguna); sitio=12,-30, ahi mismo. Para probar sin ir andando
func _al_sitio(cual: String) -> void:
	if cual == "" or escenario == null:
		return
	var f := Islas.ficha(viaje.donde)
	var mira := Vector3.ZERO
	var p := Vector3.INF
	if cual in ["plaza", "dueno"] and f.has("pista"):
		mira = f["pista"]
		p = mira + (Vector3(-mira.x, 0.0, -mira.z).normalized() if mira.length() > 1.0 else Vector3.BACK) * (Duelo.ENTRA + 2.0)
	elif cual == "cofre" and f.has("cofre"):
		mira = f["cofre"]
		p = mira + Vector3(sin(f.get("cofre_mira", 0.0)), 0.0, cos(f.get("cofre_mira", 0.0))) * 5.0
	elif cual == "faro" and f.has("faro"):
		mira = f.get("linterna", f["faro"])
		p = f["faro"]
	elif cual == "casa" and escenario.destrozos.derrumbes != null:
		p = escenario.destrozos.derrumbes.delante()
		mira = escenario.destrozos.derrumbes.casas[0].centro()
		if not jugador.repertorio.tiene_fruta() and _pedido("fruta") == "":
			jugador.come(Frutas.TODAS.reduce(func(a: String, b: String) -> String: return b if int(Frutas.PODER[b]) > int(Frutas.PODER[a]) else a))
	elif cual in Llave.QUE and f.has(cual):
		p = f[cual]
		mira = p + (p - Vector3(f.get("pista", Vector3.ZERO))).normalized()
	elif cual.split_floats(",").size() == 2:
		p = Vector3(cual.split_floats(",")[0], 0.0, cual.split_floats(",")[1])
	if p.is_finite():
		var q := escenario.sitio_libre(p, jugador.radio + 0.1)
		jugador.desembarca(q, atan2(mira.x - q.x, mira.z - q.z))


## La isla en la que se quedo la ultima vez. En la web, ?isla=socaire empieza en esa; con lo demas que no toca la partida, y al borrarla, en la primera
func _donde_empieza() -> String:
	var id := _pedido("isla")
	if id == "" and not _entrena() and ["nivel", "talentos", "velocidad", "borra"].all(func(q: String) -> bool: return _pedido(q) == ""):
		id = str(Partida.lee().get("isla", ""))
	return id if Islas.hecha(id) else Islas.PRIMERA


## La partida se quedo en una isla que hay que bajar: antes que nada, ella. Si no hay manera, se empieza en la primera
func _espera_la_isla(isla: String) -> String:
	set_process(false)
	var capa := CanvasLayer.new()
	var dice := Label.new()
	dice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dice.add_theme_font_size_override("font_size", 34)
	dice.text = "Cargando %s" % Islas.ficha(isla)["nombre"]
	capa.add_child(dice)
	add_child(capa)
	var esta := await paquetes.trae(isla)
	capa.queue_free()
	set_process(true)
	return isla if esta else Islas.PRIMERA


## La experiencia y los talentos de quien juega. En la web, ?nivel=40 empieza con ese nivel y sus puntos y ?talentos=libre deja aprender y quitar sin
## limite. ?velocidad=10 corre esas veces mas, sea cual sea el nivel. ?llaves=bisagra (o todas) da lo que hace falta para cruzar ese paso. Con cualquiera de los
## cuatro no se toca la partida guardada. ?borra=1 empieza de cero
func empieza_carrera() -> void:
	var carrera := Progreso.new(jugador)
	var libre := _pedido("talentos") == "libre"
	var nivel := int(_pedido("nivel"))
	var veces := float(_pedido("velocidad"))
	var llaves := _pedido("llaves")
	if nivel > 0 or libre or veces > 0.0:
		carrera.talentos.nivel = clampi(maxi(1 if veces <= 0.0 else 2, nivel), 1, Talentos.NIVEL_MAXIMO)      # a nivel 1 y sin nada aprendido no hay estadisticas
		carrera.talentos.libre = libre
		carrera.talentos.cuerpo.de_prueba = clampf(veces, 1.0, 1.0 + Estadisticas.TOPE * float(Estadisticas.DA[Estadisticas.VELOCIDAD])) if veces > 0.0 else 0.0
	else:
		if _pedido("borra") == "1" and llaves == "":
			Partida.borra()
		carrera.de_datos(Partida.lee())
		if llaves == "":
			carrera.guarda = true
			Partida.al_irse(carrera.se_va)
	for p: Dictionary in CartaDatos.PASOS:
		if llaves == p["id"] or llaves == "todas":
			for isla: String in p["llaves"]:
				if not carrera.llaves.has(isla):
					carrera.llaves.append(isla)
	var viste_el_barco := func(_dice := []) -> void:      # tambien el bote amarrado
		Barco.pon_quilla(carrera.llaves.has("quilla_vieja"))
		Barco.pon_forro(carrera.llaves.has("yunque"))
	viste_el_barco.call()
	carrera.premia.connect(viste_el_barco)
	jugador.progreso = carrera
	jugador.pon_talentos(carrera.talentos)
	talentos_boton.pon(jugador, talentos_pantalla)
	encargos_renglones.pon(jugador)
	tablon.pantalla.quien = jugador
	talentos_pantalla.quien = jugador
	talentos_pantalla.sueltan = [entrada, botonera, minimapa, auto_boton]


## El boton que anda y pelea solo mientras se pulsa
func pon_auto() -> void:
	auto_boton.pon(jugador)
	_ayuda.add_theme_color_override("font_outline_color", Color(1.0, 1.0, 0.96, 0.85))      # ahora va arriba, sobre las casas y el monte
	_ayuda.add_theme_constant_override("outline_size", 8)
	_encaja()


## Las pruebas necesitan rivales que hagan siempre lo mismo: dos munecos en vez de los bots
func _entrena() -> bool:
	for a in ["--escenario", "--prueba", "--estudio"]:
		if a in OS.get_cmdline_user_args():
			return true
	return _pedido("entrena") == "1"


## Valor de ?que=... en la direccion de la pagina, o ""
func _pedido(que: String) -> String:
	if not OS.has_feature("web"):      # en las pruebas, PIDE="isla=cascabel&nivel=7"
		for par in OS.get_environment("PIDE").split("&", false):
			if par.get_slice("=", 0) == que:
				return par.get_slice("=", 1)
		return ""
	return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % que, true))


## Antes se preparan las frutas de la partida, de una en una, para que ni un rival que vuelve con otra ni el jugador al cambiar den tirones en plena pelea
func _salen_los_bots() -> void:
	var aviso := Label.new()
	aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	aviso.offset_top = 150.0 if get_window().size.x >= get_window().size.y else AYUDA_ALTO - 50.0      # en vertical, debajo de los encargos
	aviso.add_theme_font_size_override("font_size", 30)
	aviso.add_theme_color_override("font_color", Color(0.1, 0.09, 0.1))
	aviso.add_theme_color_override("font_outline_color", Color(1.0, 1.0, 0.96))
	aviso.add_theme_constant_override("outline_size", 10)
	marcador.add_sibling(aviso)
	var mesa := _mesa()
	var hechas := 0
	for id: String in mesa:
		hechas += 1
		aviso.text = "Preparando las frutas: %d de %d" % [hechas, mesa.size()]
		await get_tree().process_frame
		_calienta(id, Frutas.tecnicas(id))
		await _preparado()
	aviso.queue_free()
	Bot.mesa = mesa
	listo = true
	get_tree().create_timer(5.0, true, false, true).timeout.connect(paquetes.pide_la_gente)
	puebla()


## Los piratas que tocan en esta isla, cada cuadrilla por su lado y a lo suyo (Poblacion). Se llama una vez por visita: el que cae no vuelve.
## Para probar, ?bots=2&marines=1 pone en su lugar esos, que atacan y vuelven como siempre: de entrada, a la vista; `cerca`, por donde quepan alrededor de quien juega
func puebla(cerca := false) -> void:
	var rivales := clampi(int(_pedido("bots")), 0, 6) if _pedido("bots") != "" else RIVALES
	var marines := clampi(int(_pedido("marines")), 0, 6)
	var cuantos := rivales + marines
	if _pedido("bots") == "" and _pedido("marines") == "" and escenario != null:
		poblacion.pon_piratas(clampi(int(_pedido("piratas")), 0, 30) if _pedido("piratas") != "" else Islas.piratas(escenario.datos.id))
	for i in cuantos:
		var b: Bot = _marine("", _salida(i, cuantos)) if i < marines else _bot("", _salida(i, cuantos))
		if cerca:
			b.global_position = b._sitio()
			b.reset_physics_interpolation()
		b.pelea = _empezado
	if duelo != null and _pedido("dueno") != "0":
		duelo.prepara()


## La del jugador y, al azar, las que caben. En la web, ?frutas=idolo,azar pone esas
func _mesa() -> Array:
	var suya := jugador.repertorio.id_fruta
	var pedidas := Array(_pedido("frutas").split(",", false)).filter(func(f: String) -> bool: return f in Frutas.TODAS and f != suya)
	var otras := Frutas.TODAS.filter(func(f: String) -> bool: return f != suya)
	otras.shuffle()
	return [suya] + (pedidas if pedidas else otras.slice(0, MESA - 1))


## El jugador ha elegido una fruta. true: ya se puede comer. Si no, la prepara habilidad por habilidad, con aviso, mientras sigue jugando
## con la que tiene, y se la da al acabar
func _se_puede_comer(id: String) -> bool:
	if _en_camino == "" and id in _tibias:
		return true
	_quiere = id
	if _en_camino == "":
		_trae(id)
	return false


func _trae(id: String) -> void:
	_en_camino = id
	var nombre: String = Frutas.FICHAS[id][0]
	var tecnicas := Frutas.tecnicas(id)
	if id not in _tibias:
		for i in tecnicas.size():
			botonera.avisa("Preparando %s: %d de %d" % [nombre, i + 1, tecnicas.size()])
			for k in 2:   # que se vea el aviso, por si es de los que se paran
				await get_tree().process_frame
			tecnicas[i].muestra(_caja_tibia())
			await _preparado()
		_tibias[id] = true
	_en_camino = ""
	if _quiere != id:
		_trae(_quiere)
		return
	for k in 600:   # si esta en medio de una habilidad, en cuanto acabe
		if jugador.come(id):
			botonera.avisa("Fruta %s" % nombre)
			return
		await get_tree().process_frame


## Repartidos por lo que abarca la pantalla, que en vertical es poco: que se vean todos desde el principio
func _salida(i: int, cuantos: int) -> Vector3:
	var lejos := 7.5 + 1.8 * (i % 3)
	var ancho := minf(4.0, tan(camara.medio_ancho()) * (lejos + CamaraTercera.DISTANCIA) * 0.75)
	var lado := 0.0 if cuantos == 1 else lerpf(-ancho, ancho, float(i) / (cuantos - 1))
	return jugador.global_position + Basis(Vector3.UP, camara.guinada) * Vector3(lado, 0.0, -lejos)


## Rival con esa fruta, o con una al azar que no tenga otro bot. Cada uno va por su cuenta
func _bot(fruta := "", donde := Vector3.ZERO) -> Bot:
	var b := Bot.new()
	b.humano = jugador
	b.marcador = marcador
	b.bando = 10 + bots.size()
	var libres := Bot.frutas().filter(func(f: String) -> bool: return bots.all(func(q: Bot) -> bool: return q.repertorio.id_fruta != f))
	b.primera = fruta if fruta != "" else (libres if libres else Bot.frutas()).pick_random()
	b.position = donde
	add_child(b)
	b.reset_physics_interpolation()
	bots.append(b)
	return b


## Marine raso con esa arma ("sable" o "fusil"), o con la que le toque. Entre ellos no se pegan
func _marine(arma := "", donde := Vector3.ZERO) -> Marine:
	var m := Marine.new()
	m.humano = jugador
	m.marcador = marcador
	m.primera = arma
	m.position = donde
	add_child(m)
	m.reset_physics_interpolation()
	bots.append(m)
	return m


## Ya elegido y en su cuadrilla (Poblacion): donde ella le ha dicho
func pon_pirata(m: Pirata) -> void:
	m.humano = jugador
	m.marcador = marcador
	var d := m.cabeza.mira_a - m.cabeza.va_a
	m.position = m.cabeza.va_a
	m.rumbo = atan2(d.x, d.z)
	m.rotation.y = m.rumbo
	add_child(m)
	m.reset_physics_interpolation()
	m.desenvaina(false)
	bots.append(m)


## En el navegador el movil puede estar en vertical: cambia la medida de referencia para que el joystick no encoja.
func _encaja() -> void:
	var v := get_window()
	var ancho := v.size.x >= v.size.y
	v.content_scale_size = Vector2i(1600, 720) if ancho else Vector2i(720, 1280)
	var ayuda := ["Joystick para moverte", "Arrastra para girar la cámara", "Toca a un enemigo para elegirlo"]
	if OS.has_feature("web") and not (OS.has_feature("web_android") or OS.has_feature("web_ios")):
		ayuda = ["WASD para moverte", "Q cambia entre físico y fruta", "Del 1 al 5, las habilidades", "E cambia de fruta"]
	if auto_boton.visible:      # va donde estaba esta ayuda
		ayuda.append("Mantén Auto y pelea solo" if not "WASD para moverte" in ayuda else "Mantén la barra espaciadora y pelea solo")
		_ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if ancho else Control.PRESET_TOP_WIDE)
		_ayuda.grow_vertical = Control.GROW_DIRECTION_BEGIN if ancho else Control.GROW_DIRECTION_END
		_ayuda.offset_top = -186.0 if ancho else AYUDA_ALTO
		_ayuda.offset_bottom = -152.0 if ancho else AYUDA_ALTO + 34.0
	_ayuda.text = ("      " if ancho else "\n").join(ayuda)


func _mundo() -> void:
	var cielo := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/cielo.gdshader")
	cielo.sky_material = mat
	cielo.radiance_size = Sky.RADIANCE_SIZE_32
	var e := ambiente
	e.background_mode = Environment.BG_SKY
	e.sky = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var m := WorldEnvironment.new()
	m.environment = e
	add_child(m)
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(Escenario.SOL, -38.0, 0.0)
	sol.light_energy = 1.0
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 9.0
	sol.shadow_bias = 0.03
	sol.shadow_blur = 0.6
	sol.layers = 1 | 1 << (CAPA_TIBIA - 1)      # solo alumbra a las camaras que ven su capa, y lo que se prepara tiene la suya
	add_child(sol)


func _suelo() -> void:
	var malla := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(400.0, 400.0)
	plano.subdivide_width = 39
	plano.subdivide_depth = 39
	malla.mesh = plano
	malla.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_plano = malla
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/suelo.gdshader")
	malla.material_override = mat
	add_child(malla)
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	cuerpo.add_child(forma)
	add_child(cuerpo)


## Cambia el plano vacio por el pueblo
func pon_villa() -> void:
	pon_isla(Islas.PRIMERA)


## Cambia el plano vacio por esa isla. Si se estaba en otra, antes hay que quitarla
func pon_isla(id: String) -> void:
	var antes := get_child_count()
	escenario = Escenario.new(id)
	add_child(escenario)
	ambiente.sky.sky_material = Escenario.cielo()
	sol.rotation_degrees.x = Escenario.sol()
	_plano.visible = false
	minimapa.pon_isla(escenario.datos)
	minimapa.muelle = Islas.ficha(id)["muelle"] if viaje.donde != "" or not _entrena() else Vector3.INF
	minimapa.visible = true
	var ficha := Islas.ficha(id)
	if minimapa.muelle.is_finite():
		Amarre.pon(self, id, escenario.datos.nivel_del_mar)
	tablon.juego = self
	tablon.pon_isla(id)
	faro.juego = self
	faro.pon_isla(id)
	llave.juego = self
	llave.pon_isla(id)
	gente.juego = self
	gente.pon_isla(id)
	poblacion.juego = self
	poblacion.pon_isla(id)
	minimapa.tablon = ficha.get("tablon", Vector3.INF)
	escenario.destrozos.roto.connect(_han_roto)
	duelo = Duelo.pon(self, id)
	if ficha.has("cofre"):
		Cofre.pon(self, id, ficha["cofre"], ficha.get("cofre_mira", 0.0), jugador)
	var vivo := "res://islas/%s/vivo.gd" % id      # lo que se mueve en ella: la noria, el haz del faro
	if ResourceLoader.exists(vivo):
		var n: Node3D = load(vivo).new()
		n.name = "Vivo"
		add_child(n)
		if duelo == null and n.has_method("libre"):      # no manda nadie: los telares tejen y la grua iza desde el principio
			n.call("libre", true)
	_de_la_isla = get_children().slice(antes)
	if camara.is_inside_tree():      # al arrancar aun no lo esta: entonces lo hace `_precalienta`. Y despues de apuntar lo que es de la isla: el hueco se va solo
		_calienta_al_dueno()


## Lo que rompe quien juega cuenta para sus encargos. Los bichos no se rompen: huyen
func _han_roto(o: int) -> void:
	var d := escenario.destrozos
	if jugador.progreso != null and d.de_quien == jugador.get_instance_id() and not d.nombre(o) in Destrozos.ANIMALES:
		jugador.progreso.encargos.rompe()


## Se lleva la isla y todo lo que hay encima (rivales, efectos, lo que haya plantado una fruta) menos a quien juega. Acaba cuando ya no queda nada
func quita_isla() -> void:
	gente.quita_isla()
	poblacion.quita_isla()
	for n: Variant in _de_la_isla:
		if is_instance_valid(n):
			_conserva_sombreadores(n)
	_de_la_isla.clear()
	escenario = null
	sol.rotation_degrees.x = Escenario.SOL
	duelo = null
	await despeja()


## Se lleva lo que haya por ahi suelto y, si no se le dice otra cosa, tambien a los rivales. Deja la isla
func despeja(y_a_ellos := true) -> void:
	seleccion.elige(null)
	marcador.olvida()
	if y_a_ellos:
		bots.clear()
		enemigos.clear()
		poblacion.se_van()
	for n in get_children():
		if not _fijos.has(n.get_instance_id()) and not n in _de_la_isla and not (n is Bot and bots.has(n)):
			n.queue_free()
	for i in 2:
		await get_tree().process_frame


func _textos(capa: CanvasLayer) -> void:
	_fps.position = Vector2(26.0, 54.0)
	_fps.add_theme_font_size_override("font_size", 20)
	_fps.add_theme_color_override("font_color", Color(0.1, 0.09, 0.1, 0.55))
	capa.add_child(_fps)
	_ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ayuda.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ayuda.offset_top = -56.0
	_ayuda.offset_bottom = -20.0
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ayuda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ayuda.add_theme_font_size_override("font_size", 24)
	_ayuda.add_theme_color_override("font_color", Color(0.1, 0.09, 0.1, 0.8))
	capa.add_child(_ayuda)


func _enemigo(tipo: Enemigo.Tipo, donde: Vector3) -> void:
	var e := Enemigo.new()
	e.tipo = tipo
	e.objetivo = jugador
	e.marcador = marcador
	add_child(e)
	e.global_position = donde
	e.reset_physics_interpolation()
	enemigos.append(e)


## Dibuja una vez, muy pequeno, todo lo que saldra despues: asi los sombreadores se compilan durante la carga y no en pleno combate
func _precalienta() -> void:
	_calienta_fruta()
	_calienta_al_dueno()
	var caja := _caja_tibia()
	var pieza := MeshInstance3D.new()
	pieza.mesh = BoxMesh.new()
	pieza.material_override = Aspecto.metal("acero")
	caja.add_child(pieza)
	var bola := Proyectil.new()
	caja.add_child(bola)
	bola.set_physics_process(false)
	Efectos.chispas(caja, caja.global_position, Vector3.UP, Color.WHITE, 2)
	Efectos.humo(caja, caja.global_position, Color.WHITE, 2)
	Efectos.aro(caja, caja.global_position, 1.0, Color.WHITE)
	Choque.muestra(caja)
	Apunte.muestra(caja)
	Seleccion.muestra(caja)
	Marine.muestra(caja)
	SelloTemple.muestra(caja)
	Mar.muestra(caja)
	Cofre.muestra(caja)
	if escenario:
		escenario.muestra(caja)


## Donde se dibuja lo que se prepara: un hueco que no sale en pantalla, con su propia camara en el mismo sitio, la misma luz y el mismo cielo.
## Delante de la del juego no vale por pequeno que sea: hay efectos que no hacen caso de la talla de la caja y durante unos cuadros llenaban la pantalla
func _caja_tibia() -> Node3D:
	var lente := camara.lente
	lente.set_cull_mask_value(CAPA_TIBIA, false)
	var hueco := SubViewport.new()
	hueco.size = Vector2i(32, 32)
	hueco.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	hueco.msaa_3d = get_viewport().msaa_3d
	hueco.scaling_3d_scale = get_viewport().scaling_3d_scale      # a escala 1 Godot usa otra variante de cada sombreador: se prepararian las que no son
	var ojo := Camera3D.new()
	ojo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ojo.transform = lente.global_transform
	ojo.fov = lente.fov
	ojo.near = CamaraTercera.CERCANO      # no el suyo: metida en una pared, empieza a dibujar a dos metros y la caja esta a uno
	ojo.far = lente.far
	ojo.cull_mask = 0
	ojo.set_cull_mask_value(CAPA_TIBIA, true)
	hueco.add_child(ojo)
	var caja := Node3D.new()
	caja.scale = Vector3.ONE * 0.05
	caja.position = Vector3(0.0, 0.0, -1.0)
	ojo.add_child(caja)
	var a_su_capa := func(n: Node) -> void:
		if n is VisualInstance3D and hueco.is_ancestor_of(n):
			(n as VisualInstance3D).layers = 1 << (CAPA_TIBIA - 1)
	var arbol := get_tree()
	arbol.node_added.connect(a_su_capa)
	hueco.tree_exiting.connect(func() -> void: arbol.node_added.disconnect(a_su_capa), CONNECT_ONE_SHOT)      # se vaya cuando se vaya
	add_child(hueco)
	_enfria(hueco, caja)
	return caja


func _enfria(hueco: SubViewport, caja: Node3D) -> void:
	_huecos += 1
	for i in 4:
		await get_tree().process_frame
		if i in [0, 3]:
			_guarda_todo(caja)      # cuanto antes: hay efectos que se acaban solos, y con ellos se iria su sombreador
	# en la web, jugando, se van compilando sin parar el juego: espera a que esten, y dos cuadros mas para que se dibujen una vez
	var lleva := 0
	while _faltan() > 0 and lleva < ESPERA_MAXIMA:
		lleva += 1
		await get_tree().process_frame
	for i in (2 if lleva > 0 else 0):
		await get_tree().process_frame
	_huecos -= 1
	if is_instance_valid(hueco) and not hueco.is_queued_for_deletion():
		_guarda_todo(caja)
		hueco.queue_free()


## Conserva los materiales de todo lo que cuelgue de ahi
func _guarda_todo(caja: Variant) -> void:      # sin tipo: si ya se ha borrado, con tipo no llega ni a entrar, y corta a quien llama
	if not is_instance_valid(caja):
		return
	for n in (caja as Node3D).find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var malla: Mesh = null
		_guarda(g.material_override)
		_guarda(g.material_overlay)
		if g is MeshInstance3D:
			malla = (g as MeshInstance3D).mesh
			for i in (g as MeshInstance3D).get_surface_override_material_count():
				_guarda((g as MeshInstance3D).get_surface_override_material(i))
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			malla = (g as MultiMeshInstance3D).multimesh.mesh
		elif g is CPUParticles3D:
			malla = (g as CPUParticles3D).mesh
		if malla:
			for i in malla.get_surface_count():
				_guarda(malla.surface_get_material(i))


## Los de la isla que se quita valen para la siguiente: si nadie los tiene, Godot los suelta y al llegar hay que volver a hacerlos. Solo ellos y no sus
## materiales, que se quedarian con las texturas de una isla en la que ya no se esta
func _conserva_sombreadores(raiz: Node) -> void:
	if raiz == null:
		return
	for n in raiz.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var suyos: Array[Material] = [g.material_override, g.material_overlay]
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			for i in (g as MeshInstance3D).mesh.get_surface_count():
				suyos.append((g as MeshInstance3D).get_active_material(i))
		for m in suyos:
			while m != null:
				if m is ShaderMaterial and (m as ShaderMaterial).shader != null and not _guardados.has((m as ShaderMaterial).shader):
					_guardados[(m as ShaderMaterial).shader] = (m as ShaderMaterial).shader
				m = m.next_pass


## Hasta que no quede nada preparandose
func _preparado() -> void:
	while _huecos > 0:
		await get_tree().process_frame


## Programas que el navegador tiene aun por compilar. Fuera de la web se compilan al dibujar y no falta nunca ninguno
func _faltan() -> int:
	return int(_pereza.faltan) if _pereza else 0


## Lo de la carga ya esta: desde ahora, preparar algo no debe parar el juego
func _a_jugar() -> void:
	await _preparado()
	if OS.has_feature("web") and JavaScriptBridge.eval("!!window.pereza", true):   # con ?sinpereza=1 no esta
		_pereza = JavaScriptBridge.get_interface("pereza")
		_pereza.jugando = true


## Uno por sombreador basta: los demas materiales que lo usen ya no lo compilan
func _guarda(m: Material) -> void:
	while m:
		var clave: Variant = (m as ShaderMaterial).shader if m is ShaderMaterial else m
		if clave != null and not _guardados.has(clave):
			_guardados[clave] = m
		m = m.next_pass


## Los efectos de una fruta se preparan al comerla, no todos en la carga
func _calienta_fruta() -> void:
	_calienta(jugador.repertorio.id_fruta, jugador.repertorio.fruta)


## Lo que hace el dueno de esta isla, listo antes de que lo haga
func _calienta_al_dueno() -> void:
	if duelo != null:
		var suyo: Dictionary = Islas.ficha(duelo.isla)["dueno"]
		if suyo.has("fruta"):
			_calienta(suyo["fruta"], Frutas.tecnicas(suyo["fruta"]))
		if not suyo["es"] in _tibias:
			_tibias[suyo["es"]] = true
			load(Duelo.CLASES[suyo["es"]]).muestra(_caja_tibia())


func _calienta(id: String, tecnicas: Array[Tecnica]) -> void:
	if id in _tibias:
		return
	_tibias[id] = true
	var caja := _caja_tibia()
	for t in tecnicas:
		t.muestra(caja)


func _estado() -> Dictionary:
	var e := jugador.estado()
	e["enemigos"] = enemigos.map(func(q: Enemigo) -> Array: return [snappedf(q.vida, 0.1), snappedf(q.global_position.distance_to(jugador.global_position), 0.01)])
	e["lanzadas"] = botonera.lanzadas
	e["bots"] = bots.map(func(b: Bot) -> Dictionary: return {"fruta": b.repertorio.id_fruta, "arma": b.rotulo().to_lower() if b is Marine else "", "vida": roundi(b.vida), "muertes": b.muertes, "usa": b.repertorio.en_marcha().id if b.repertorio.en_marcha() else "", "lanza": b.usadas.values().reduce(func(a: int, c: int) -> int: return a + c, 0), "va_a_por": bots.find(b.presa) if b.presa is Bot else -1, "x": snappedf(b.global_position.x, 0.1), "z": snappedf(b.global_position.z, 0.1)})
	e["recargas"] = jugador.repertorio.actuales().map(func(t: Tecnica) -> float: return snappedf(t.recarga, 0.01))
	e["elegido"] = enemigos.find(seleccion.elegido) if seleccion.elegido is Enemigo else -1   # buscar a un bot en la lista de munecos escribe un error
	e["botones"] = range(jugador.repertorio.actuales().size()).map(func(i: int) -> Array: return [botonera.centro(i).x / botonera.size.x, botonera.centro(i).y / botonera.size.y])
	e["boton"] = [botonera.centro(0).x / botonera.size.x, botonera.centro(0).y / botonera.size.y]
	e["selector"] = [botonera.caja_selector().get_center().x / botonera.size.x, botonera.caja_selector().get_center().y / botonera.size.y, botonera.caja_selector().size.x * 0.25 / botonera.size.x]
	e["carrera"] = talentos_pantalla.estado()
	e["viaje"] = viaje.estado()
	e["derrotas"] = derrota.veces
	e["poblacion"] = poblacion.estado()
	e["encargos"] = jugador.progreso.encargos.a_datos() if jugador.progreso != null else {}
	e["tablon"] = tablon.estado()
	if duelo != null:
		e["duelo"] = duelo.estado()
	e["faro"] = faro.estado()
	e["llave"] = llave.estado()
	e["gente"] = gente.estado()
	e["sonido"] = Sonido.uno.estado()
	if escenario != null and escenario.destrozos != null and escenario.destrozos.derrumbes != null:
		e["casa"] = escenario.destrozos.derrumbes.estado()
	if auto_boton.visible:
		e["auto"] = [auto_boton.centro().x / auto_boton.size.x, auto_boton.centro().y / auto_boton.size.y, jugador.piloto.puesto]
	e["fps"] = Engine.get_frames_per_second()
	e["reloj"] = snappedf(Engine.get_physics_frames() / 60.0, 0.1)      # segundos de juego: a pocos fps corren menos que los de verdad
	e["escala"] = snappedf(get_viewport().scaling_3d_scale, 0.01)
	e["triangulos"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	e["dibujos"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	return e


func _process(dt: float) -> void:
	# el plano sigue al jugador a saltos de 10 m: la cuadricula va en coordenadas del mundo y no se nota
	_plano.position = Vector3(snappedf(jugador.position.x, 10.0), 0.0, snappedf(jugador.position.z, 10.0))
	# los rivales esperan a que toques algo por primera vez
	if entrada.usado or not botonera._dedos.is_empty() or jugador.rapidez > 0.1:
		if enemigos and not enemigos[0].despierto:
			for e in enemigos:
				e.despierto = true
		if not _empezado:
			_empezado = true
			for b in bots:
				b.pelea = true
	_cuenta += dt
	if _cuenta > 0.5:
		_cuenta = 0.0
		_fps.text = "%d fps   %s" % [Engine.get_frames_per_second(), calidad.texto()]
		if OS.is_debug_build():
			print("ESTADO ", JSON.stringify(_estado()))
		if OS.has_feature("web"):   # lo leen las pruebas en el navegador
			JavaScriptBridge.eval("window.punk = %s" % JSON.stringify(_estado()), true)
	if entrada.usado and _ayuda.modulate.a > 0.0:
		_ayuda.modulate.a = move_toward(_ayuda.modulate.a, 0.0, dt * 0.6)
