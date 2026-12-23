shader_type spatial;
// Contorno de tinta: casco invertido, con grosor casi constante en pantalla.
render_mode unshaded, cull_front, shadows_disabled;

uniform float grosor = 0.0026;
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += normalize(NORMAL) * grosor * clamp(d / 3.6, 0.55, 2.6);
}

void fragment() {
	ALBEDO = tinta;
}
