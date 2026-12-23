shader_type spatial;
// Piezas de la fruta Verbena (VerbenaPiezas): tonos planos con el color en cada punto y el contorno de tinta dentro de la misma malla.
// COLOR.a = 0: cara del reves que hace de contorno. UV.x = 1: goma brillante de globo.
render_mode unshaded, shadows_disabled;

uniform float grosor = 0.0036;
uniform float destello = 0.0;
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 color_sombra : source_color = vec3(0.74, 0.60, 0.78);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);

void vertex() {
	if (COLOR.a < 0.5) {
		float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		VERTEX += NORMAL * grosor * clamp(d / 3.6, 0.55, 2.8);
	}
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(hacia_luz);
	float d = dot(n, l);
	vec3 c = mix(COLOR.rgb * color_sombra, COLOR.rgb, smoothstep(0.02, 0.08, d));
	c = mix(c, min(c * 1.12 + 0.06, vec3(1.0)), smoothstep(0.66, 0.71, d));
	c = mix(c, vec3(1.0), UV.x * smoothstep(0.952, 0.962, dot(n, normalize(l + VIEW))));
	c = mix(c, vec3(1.0, 0.95, 0.82), destello * 0.75);
	ALBEDO = COLOR.a < 0.5 ? tinta : c;
}
