class_name CazaNegro
extends Node
## Solo para buscar manchas (?caza=1): mira cada cuadro y, si una parte grande queda en negro, para el juego y va apagando piezas por mitades
## hasta dar con la que la pinta. Lo cuenta por la consola

const PARTE := 0.07
const CUANTAS := 2

var carpeta := ""
var _ocupado := false
var _halladas := 0
var _miradas := 0
var _avisos := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000


func _negro() -> float:
	var f := get_viewport().get_texture().get_image()
	f.convert(Image.FORMAT_RGB8)
	var w := f.get_width()
	var h := f.get_height()
	var d := f.get_data()
	var n := 0
	var si := 0
	for y in range(int(h * 0.12), int(h * 0.95), 7):
		for x in range(0, w, 5):
			var i := (y * w + x) * 3
			n += 1
			si += int(d[i] < 4 and d[i + 1] < 4 and d[i + 2] < 4)
	return float(si) / n


func _cuadro() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _process(_dt: float) -> void:
	if _ocupado or _halladas >= CUANTAS:
		return
	_ocupado = true
	_miradas += 1
	if _miradas % 100 == 0:
		print("CAZA van ", _miradas)
	if OS.has_feature("web"):      # vigila la pagina, desde fuera: leer aqui la imagen en cada cuadro cambia los tiempos y puede tapar el fallo
		var c := int(JavaScriptBridge.eval("window.caza || 0", true))
		if c > _avisos:
			await _investiga()
			_avisos = int(JavaScriptBridge.eval("window.caza || 0", true))
	else:
		await RenderingServer.frame_post_draw
		if _negro() > PARTE:
			await _investiga()
	_ocupado = false


func _enciende(l: Array, si: bool) -> void:
	for n: VisualInstance3D in l:
		if is_instance_valid(n):
			RenderingServer.instance_set_visible(n.get_instance(), si)


func _sin(l: Array) -> float:
	_enciende(l, false)
	await _cuadro()
	var v := _negro()
	_enciende(l, true)
	return v


func _investiga() -> void:
	get_tree().paused = true
	var primero := _negro()
	await _cuadro()
	var segundo := _negro()
	await _cuadro()
	var base := _negro()
	print("CAZA aviso: al parar %.3f, un cuadro despues %.3f, dos %.3f" % [primero, segundo, base])
	if base < PARTE * 0.7:
		_cuenta_cuerpos()
		get_tree().paused = false
		return
	_halladas += 1
	print("CAZA === mancha %d: %.3f de la pantalla" % [_halladas, base])
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.foto = (window.foto || 0) + 1", true)
	elif carpeta != "":
		get_viewport().get_texture().get_image().save_png("%s/mancha_%d.png" % [carpeta, _halladas])
	for k in 3:
		await _cuadro()
	var piezas := []
	for n in get_tree().root.find_children("*", "VisualInstance3D", true, false):
		var v := n as VisualInstance3D
		if v.is_visible_in_tree() and v.layers & 1:
			piezas.append(v)
	var todo := await _sin(piezas)
	print("CAZA sin ninguna de las %d piezas queda %.3f" % [piezas.size(), todo])
	var sos := piezas
	while sos.size() > 1:
		var a := sos.slice(0, sos.size() / 2)
		var b := sos.slice(sos.size() / 2)
		var va := await _sin(a)
		var vb := await _sin(b)
		sos = a if va < vb else b
	var solo := await _sin(sos)
	var g := sos[0] as VisualInstance3D
	print("CAZA culpable %s [%s] sin ella %.3f" % [g.get_path(), g.get_class(), solo])
	_cuenta(g)
	var p := g.get_parent()
	while p:
		if p.get_script():
			print("CAZA   dentro de %s %s" % [p.name, (p.get_script() as Script).resource_path])
		p = p.get_parent()
	if g is GeometryInstance3D:
		await _que_material(g)
	if g is MultiMeshInstance3D:
		await _que_dato(g)
	get_tree().paused = false


func _cuenta(g: VisualInstance3D) -> void:
	print("CAZA   sitio %s" % g.global_transform)
	print("CAZA   caja %s" % g.get_aabb())
	if g is MeshInstance3D:
		var m := g as MeshInstance3D
		print("CAZA   malla %s superficies %d caja propia %s" % [m.mesh.resource_path if m.mesh else "?", m.mesh.get_surface_count() if m.mesh else 0, m.mesh.get_aabb() if m.mesh else AABB()])
		for i in m.get_blend_shape_count():
			if m.get_blend_shape_value(i) != 0.0:
				print("CAZA   forma %s = %f" % [m.mesh.get("blend_shapes/" + str(i)), m.get_blend_shape_value(i)])
		var sk := m.get_node_or_null(m.skeleton) as Skeleton3D
		if sk:
			for i in sk.get_bone_count():
				var t := sk.get_bone_global_pose(i)
				var s := t.basis.get_scale()
				var raro := not t.is_finite() or s.x < 0.02 or s.y < 0.02 or s.z < 0.02 or s.length() > 6.0 or t.origin.length() > 8.0
				if raro:
					print("CAZA   hueso %s talla %s sitio %s" % [sk.get_bone_name(i), s, t.origin])
	if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
		var mm := (g as MultiMeshInstance3D).multimesh
		print("CAZA   multimalla %d de %d" % [mm.visible_instance_count, mm.instance_count])


func _sombreador(m: Material) -> String:
	if m == null:
		return "-"
	var s := ""
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		s = (m as ShaderMaterial).shader.resource_path.get_file()
		for u in (m as ShaderMaterial).shader.get_shader_uniform_list():
			var v: Variant = (m as ShaderMaterial).get_shader_parameter(u["name"])
			if v is float or v is Vector3 or v is Vector4 or v is Vector2 or v is Color:
				s += " %s=%s" % [u["name"], v]
	else:
		s = m.get_class()
	return s.left(500) + ("" if m.next_pass == null else "  >>  " + _sombreador(m.next_pass))


func _que_material(g: GeometryInstance3D) -> void:
	print("CAZA   encima %s | tapa %s | sombra %d" % [_sombreador(g.material_override), _sombreador(g.material_overlay), g.cast_shadow])
	if g.material_overlay:
		var o := g.material_overlay
		g.material_overlay = null
		await _cuadro()
		print("CAZA   sin material_overlay %.3f" % _negro())
		g.material_overlay = o
	if g.material_override and g.material_override.next_pass:
		var o := g.material_override.next_pass
		g.material_override.next_pass = null
		await _cuadro()
		print("CAZA   sin next_pass del override %.3f" % _negro())
		g.material_override.next_pass = o
	if g is MeshInstance3D and (g as MeshInstance3D).mesh:
		var m := g as MeshInstance3D
		var nada := StandardMaterial3D.new()
		nada.albedo_color = Color(0.2, 0.9, 0.3)
		nada.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for i in m.mesh.get_surface_count():
			var suyo := m.get_surface_override_material(i)
			var activo := m.get_active_material(i)
			m.set_surface_override_material(i, nada)
			await _cuadro()
			print("CAZA   superficie %d (%s): sin su material %.3f" % [i, _sombreador(activo), _negro()])
			m.set_surface_override_material(i, suyo)


## Lo que hay en escena con esqueleto, por si la mancha se va antes de dar con ella
func _cuenta_cuerpos() -> void:
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.is_visible_in_tree() and m.skin != null:
			var formas := ""
			for i in m.get_blend_shape_count():
				if absf(m.get_blend_shape_value(i)) > 0.0001:
					formas += " %d=%.3f" % [i, m.get_blend_shape_value(i)]
			print("CAZA   cuerpo %s sombra %d formas %d%s" % [String(m.get_path()).right(70), m.cast_shadow, m.get_blend_shape_count(), formas])


## Que se arregla volviendo a mandar a la tarjeta los mismos datos: los parametros del material, las copias o la malla
func _que_dato(g: MultiMeshInstance3D) -> void:
	var mm := g.multimesh
	print("CAZA   formato %d colores %s datos %s copias %d a la vista %d interpola %s nodo %s calidad %s" % [mm.transform_format, mm.use_colors, mm.use_custom_data, mm.instance_count, mm.visible_instance_count, g.is_physics_interpolated(), g.is_physics_interpolated_and_enabled(), mm.get("physics_interpolation_quality")])
	for i in mini(mm.instance_count, 6):
		print("CAZA   copia %d %s color %s dato %s" % [i, mm.get_instance_transform(i), mm.get_instance_color(i) if mm.use_colors else "-", mm.get_instance_custom_data(i) if mm.use_custom_data else "-"])
	var b := mm.buffer
	print("CAZA   memoria %s" % [Array(b).slice(0, 60).map(func(v: float) -> float: return snappedf(v, 0.001))])
	await _cuadro()
	await _cuadro()
	print("CAZA   antes de tocar nada %.3f" % _negro())
	var primero := int(JavaScriptBridge.eval("+(new URLSearchParams(location.search).get('remedio') || 1)", true))
	var orden := [primero]
	for k in [5, 6, 4, 7, 1, 8]:
		if k != primero:
			orden.append(k)
	for modo: int in orden:
		var antes := _negro()
		JavaScriptBridge.eval("window.modo = %d" % modo, true)
		await _cuadro()
		await _cuadro()
		var quieto := _negro()
		for i in mm.instance_count:
			mm.set_instance_transform(i, mm.get_instance_transform(i))
		await _cuadro()
		await _cuadro()
		var tras := _negro()
		JavaScriptBridge.eval("window.modo = 0", true)
		await _cuadro()
		await _cuadro()
		print("CAZA   REMEDIO %d: antes %.3f, puesto %.3f, mandando las copias %.3f, al quitarlo %.3f" % [modo, antes, quieto, tras, _negro()])
	g.multimesh = null
	await _cuadro()
	g.multimesh = mm
	await _cuadro()
	await _cuadro()
	print("CAZA   quitandoselo y poniendole el mismo %.3f" % _negro())
	g.multimesh = mm.duplicate()
	await _cuadro()
	await _cuadro()
	print("CAZA   con un MultiMesh igual pero nuevo %.3f" % _negro())
	JavaScriptBridge.eval("window.radio = %d" % mm.instance_count, true)
	await _cuadro()
	await _cuadro()
	g.multimesh = mm
