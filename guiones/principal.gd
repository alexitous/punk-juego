extends Node3D
## Monta la escena: plano vacio, luz, jugador, camara y controles en pantalla.

var jugador := Jugador.new()
var camara := CamaraTercera.new()
var entrada := EntradaTactil.new()
var calidad := Calidad.new()
var botonera := Botonera.new()
var marcador := Marcador.new()
var seleccion := Seleccion.new()
var enemigos: Array[Enemigo] = []

var _plano: MeshInstance3D
var _fps := Label.new()
var _ayuda := Label.new()
var _cuenta := 0.0
var _tibias := {}         ## frutas cuyos sombreadores ya estan compilados
## Materiales de todos los efectos. Hay que conservarlos: si nadie usa un sombreador, Godot lo suelta y la siguiente vez
## que se lanza la habilidad lo compila de nuevo, con un tiron cada vez
var _guardados := {}


func _ready() -> void:
	get_window().size_changed.connect(_encaja)
	_encaja()
	add_child(calidad)
	_mundo()
	_suelo()
	var capa := CanvasLayer.new()
	add_child(capa)
	capa.add_child(marcador)
	capa.add_child(entrada)
	capa.add_child(botonera)   # la ultima: recibe los toques antes que el joystick y la camara
	_textos(capa)
	jugador.entrada = entrada
	jugador.marcador = marcador
	marcador.jugador = jugador
	botonera.quien = jugador
	jugador.camara = camara
	camara.objetivo = jugador
	add_child(jugador)
	add_child(camara)
	# empieza de frente a la camara para que se vea el personaje
	jugador.rumbo = 0.35
	jugador.rotation.y = 0.35
	camara.coloca()
	if OS.has_feature("web"):
		var pedida := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('fruta') || ''", true))
		if pedida in Frutas.TODAS:
			jugador.come(pedida)
	entrada.camara_arrastrada.connect(camara.arrastra)
	entrada.pellizco.connect(camara.acerca)
	botonera.arrastra_camara.connect(camara.arrastra)
	seleccion.quien = jugador
	jugador.seleccion = seleccion
	add_child(seleccion)
	entrada.toque.connect(seleccion.toca)
	_enemigo(Enemigo.Tipo.PEGADOR, Vector3(-2.6, 0.0, -8.0))
	_enemigo(Enemigo.Tipo.LANZADOR, Vector3(3.2, 0.0, -9.5))
	_precalienta()
	jugador.fruta_cambiada.connect(_calienta_fruta)
	# pruebas automaticas: -- --escenario <nombre> [carpeta]  carga pruebas/prueba_<nombre>.gd
	var a := OS.get_cmdline_user_args()
	for par in [["--prueba", "prueba"], ["--estudio", "estudio"], ["--escenario", ""]]:
		if par[0] in a:
			var n: String = par[1] if par[1] != "" else "prueba_" + a[a.find(par[0]) + 1]
			if ResourceLoader.exists("res://pruebas/%s.gd" % n):
				var p: Node = load("res://pruebas/%s.gd" % n).new()
				p.set("juego", self)
				add_child(p)


## En el navegador el movil puede estar en vertical: cambia la medida de referencia para que el joystick no encoja.
func _encaja() -> void:
	var v := get_window()
	var ancho := v.size.x >= v.size.y
	v.content_scale_size = Vector2i(1600, 720) if ancho else Vector2i(720, 1280)
	var ayuda := ["Joystick para moverte", "Arrastra para girar la cámara", "Toca a un enemigo para elegirlo"]
	if OS.has_feature("web") and not (OS.has_feature("web_android") or OS.has_feature("web_ios")):
		ayuda = ["WASD para moverte", "Q cambia entre físico y fruta", "Del 1 al 5, las habilidades", "E cambia de fruta"]
	_ayuda.text = ("      " if ancho else "\n").join(ayuda)


func _mundo() -> void:
	var cielo := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/cielo.gdshader")
	cielo.sky_material = mat
	cielo.radiance_size = Sky.RADIANCE_SIZE_32
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var m := WorldEnvironment.new()
	m.environment = e
	add_child(m)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-58.0, -38.0, 0.0)
	sol.light_energy = 1.0
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 9.0
	sol.shadow_bias = 0.03
	sol.shadow_blur = 0.6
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
	Apunte.muestra(caja)
	Seleccion.muestra(caja)


func _caja_tibia() -> Node3D:
	var caja := Node3D.new()
	caja.scale = Vector3.ONE * 0.002
	camara.lente.add_child(caja)
	caja.position = Vector3(0.0, 0.0, -1.0)
	_enfria(caja)
	return caja


func _enfria(caja: Node3D) -> void:
	for i in 4:
		await get_tree().process_frame
	for n in caja.find_children("*", "GeometryInstance3D", true, false):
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
	caja.queue_free()


## Uno por sombreador basta: los demas materiales que lo usen ya no lo compilan
func _guarda(m: Material) -> void:
	while m:
		var clave: Variant = (m as ShaderMaterial).shader if m is ShaderMaterial else m
		if clave != null and not _guardados.has(clave):
			_guardados[clave] = m
		m = m.next_pass


## Los efectos de una fruta se preparan al comerla, no todos en la carga
func _calienta_fruta() -> void:
	var id := jugador.repertorio.id_fruta
	if id in _tibias:
		return
	_tibias[id] = true
	var caja := _caja_tibia()
	for t in jugador.repertorio.fruta:
		t.muestra(caja)


func _estado() -> Dictionary:
	var e := jugador.estado()
	e["enemigos"] = enemigos.map(func(q: Enemigo) -> Array: return [snappedf(q.vida, 0.1), snappedf(q.global_position.distance_to(jugador.global_position), 0.01)])
	e["lanzadas"] = botonera.lanzadas
	e["recargas"] = jugador.repertorio.actuales().map(func(t: Tecnica) -> float: return snappedf(t.recarga, 0.01))
	e["elegido"] = enemigos.find(seleccion.elegido)
	e["botones"] = range(jugador.repertorio.actuales().size()).map(func(i: int) -> Array: return [botonera.centro(i).x / botonera.size.x, botonera.centro(i).y / botonera.size.y])
	e["boton"] = [botonera.centro(0).x / botonera.size.x, botonera.centro(0).y / botonera.size.y]
	e["selector"] = [botonera.caja_selector().get_center().x / botonera.size.x, botonera.caja_selector().get_center().y / botonera.size.y, botonera.caja_selector().size.x * 0.25 / botonera.size.x]
	e["fps"] = Engine.get_frames_per_second()
	e["escala"] = snappedf(get_viewport().scaling_3d_scale, 0.01)
	e["triangulos"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	e["dibujos"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	return e


func _process(dt: float) -> void:
	# el plano sigue al jugador a saltos de 10 m: la cuadricula va en coordenadas del mundo y no se nota
	_plano.position = Vector3(snappedf(jugador.position.x, 10.0), 0.0, snappedf(jugador.position.z, 10.0))
	# los enemigos esperan a que toques algo por primera vez
	if not enemigos[0].despierto and (entrada.usado or not botonera._dedos.is_empty() or jugador.rapidez > 0.1):
		for e in enemigos:
			e.despierto = true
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
