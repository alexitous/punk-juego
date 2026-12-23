shader_type spatial;
// Contorno de las armas: como tinta, pero empuja por la direccion media de la esquina (CUSTOM0) y no se abre en los cantos vivos.
render_mode unshaded, cull_front, shadows_disabled;

uniform float grosor = 0.0024;
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 n = dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.01 ? CUSTOM0.xyz : NORMAL;
	VERTEX += normalize(n) * grosor * clamp(d / 3.6, 0.55, 2.6);
}

void fragment() {
	ALBEDO = tinta;
}
