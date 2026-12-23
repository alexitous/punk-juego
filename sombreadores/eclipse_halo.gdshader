shader_type spatial;
// Filo de luz alrededor de un luchador en la noche de la Totalidad: su silueta vuelta del reves e hinchada. Se afina con `hay`.
render_mode unshaded, cull_front, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.72, 0.16);
uniform float grueso = 0.03;
uniform float llama = 0.0;           // cuanto se agita
uniform float hay = 1.0;

void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float g = grueso * hay * clamp(d / 3.6, 0.55, 3.0);
	g *= 1.0 + llama * (0.6 * sin(VERTEX.y * 23.0 - TIME * 9.0) + 0.4 * sin(VERTEX.x * 31.0 + VERTEX.y * 11.0 - TIME * 13.0));
	VERTEX += normalize(NORMAL) * g;
}

void fragment() {
	ALBEDO = color;
}
