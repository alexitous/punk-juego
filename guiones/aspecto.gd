class_name Aspecto
extends RefCounted
## Cambia los materiales importados por el sombreado de dibujo con contorno de tinta.

## material del modelo -> [textura, brillo metalico, grosor del contorno en metros]
const TABLA := {
	"cuerpo": ["cuerpo.png", 0.0, 0.0027],
	"metal": ["paleta.png", 1.0, 0.0014],
	"liso": ["paleta.png", 0.0, 0.0016],
	"cuadros": ["cuadros.png", 0.0, 0.0024],
	"pagina": ["pagina.png", 0.0, 0.0016],
	"parche_manga": ["parche_manga.png", 0.0, 0.0015],
	"parche_pecho": ["parche_pecho.png", 0.0, 0.0015],
}


## Devuelve los materiales creados, para poder hacerlos destellar
static func aplica(raiz: Node) -> Array[ShaderMaterial]:
	var hechos: Array[ShaderMaterial] = []
	var sombra: Shader = load("res://sombreadores/personaje.gdshader")
	var contorno: Shader = load("res://sombreadores/tinta.gdshader")
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var malla := n as MeshInstance3D
		malla.extra_cull_margin = 1.0
		# la sombra la proyecta una copia muy sencilla del cuerpo
		if malla.name.begins_with("Sombra"):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			continue
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in malla.mesh.get_surface_count():
			var nombre := malla.mesh.surface_get_material(i).resource_name
			if not TABLA.has(nombre):
				push_warning("material sin aspecto: " + nombre)
				continue
			var t: Array = TABLA[nombre]
			var tinta := ShaderMaterial.new()
			tinta.shader = contorno
			tinta.set_shader_parameter("grosor", t[2])
			var m := ShaderMaterial.new()
			m.shader = sombra
			m.set_shader_parameter("textura", load("res://personaje/" + t[0]))
			m.set_shader_parameter("metal", t[1])
			m.next_pass = tinta
			malla.set_surface_override_material(i, m)
			hechos.append(m)
	return hechos


## Material de un solo color con el mismo sombreado y contorno
static func liso(color: Color, grosor: float) -> ShaderMaterial:
	var tinta := ShaderMaterial.new()
	tinta.shader = load("res://sombreadores/tinta.gdshader")
	tinta.set_shader_parameter("grosor", grosor)
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/personaje.gdshader")
	m.set_shader_parameter("tinte", color)
	m.next_pass = tinta
	return m


## Metales de la fruta Forja, por nombre de material: [color, brillo, siempre encendido, grosor del contorno]
const FORJA := {
	"acero": [Color(0.42, 0.42, 0.49), 1.0, 0.0, 0.0024],
	"acero_osc": [Color(0.22, 0.21, 0.26), 0.7, 0.0, 0.0024],
	"filo": [Color(0.80, 0.80, 0.84), 1.0, 0.0, 0.0022],
	"laton": [Color(0.76, 0.55, 0.24), 1.0, 0.0, 0.0020],
	"brasa": [Color(0.95, 0.42, 0.10), 0.0, 1.0, 0.0016],
}


static func metal(nombre: String) -> ShaderMaterial:
	var t: Array = FORJA.get(nombre, FORJA["acero"])
	var tinta := ShaderMaterial.new()
	tinta.shader = load("res://sombreadores/forja_tinta.gdshader")
	tinta.set_shader_parameter("grosor", t[3])
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/forja.gdshader")
	m.set_shader_parameter("tinte", t[0])
	m.set_shader_parameter("metal", t[1])
	m.set_shader_parameter("brasa", t[2])
	m.next_pass = tinta
	return m


## Viste un arma segun el nombre de sus materiales. Devuelve los creados, para poder calentarlos
static func forja(raiz: Node) -> Array[ShaderMaterial]:
	var hechos: Array[ShaderMaterial] = []
	var mallas := raiz.find_children("*", "MeshInstance3D", true, false)
	if raiz is MeshInstance3D:
		mallas.append(raiz)
	for n in mallas:
		var malla := n as MeshInstance3D
		malla.extra_cull_margin = 0.5
		for i in malla.mesh.get_surface_count():
			var o := malla.mesh.surface_get_material(i)
			var m := metal(o.resource_name if o else "acero")
			malla.set_surface_override_material(i, m)
			hechos.append(m)
	return hechos


## Viste piezas hechas con Forjado con colores propios y el mismo dibujo que el personaje.
## colores: nombre del material -> Color, o [Color, brillo 0..1, grosor del contorno]. "" vale para los que falten
static func viste(raiz: Node, colores: Dictionary) -> Array[ShaderMaterial]:
	var hechos: Array[ShaderMaterial] = []
	var mallas := raiz.find_children("*", "MeshInstance3D", true, false)
	if raiz is MeshInstance3D:
		mallas.append(raiz)
	for n in mallas:
		var malla := n as MeshInstance3D
		malla.extra_cull_margin = 0.5
		for i in malla.mesh.get_surface_count():
			var o := malla.mesh.surface_get_material(i)
			var c: Variant = colores.get(o.resource_name if o else "", colores.get("", Color(0.6, 0.6, 0.62)))
			var m := liso(c[0] if c is Array else c, 0.0)
			if c is Array:
				m.set_shader_parameter("metal", c[1])
			var borde := ShaderMaterial.new()
			borde.shader = load("res://sombreadores/forja_tinta.gdshader")
			borde.set_shader_parameter("grosor", c[2] if c is Array and c.size() > 2 else 0.0024)
			m.next_pass = borde
			malla.set_surface_override_material(i, m)
			hechos.append(m)
	return hechos
