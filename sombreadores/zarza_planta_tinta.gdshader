shader_type spatial;
// Contorno de tinta de zarza_planta: casco invertido que crece con ella.
render_mode unshaded, cull_front, shadows_disabled;
#include "res://sombreadores/zarza.gdshaderinc"

uniform float grosor = 0.0030;
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

void vertex() {
	float k = brota(CUSTOM0.w);
	coloca(VERTEX, NORMAL, CUSTOM0, k);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += normalize(NORMAL) * grosor * clamp(d / 3.6, 0.55, 2.6) * min(1.0, k * 4.0);
}

void fragment() {
	ALBEDO = tinta;
}
