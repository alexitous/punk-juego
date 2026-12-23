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
