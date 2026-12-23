shader_type spatial;
// Aro de punteria en el suelo: cinta de color con borde de tinta, trazos que giran y un punto en el centro.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.9, 0.6, 0.3);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float radio = 3.0;

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * radio * 1.1;   // metros
	float r = length(p);
	float f = fwidth(r) + 0.001;
	float lejos = abs(r - radio);
	float cinta = 1.0 - smoothstep(0.055, 0.055 + f, lejos);
	float borde = 1.0 - smoothstep(0.095, 0.095 + f, lejos);
	// trazos por dentro
	float g = fract((atan(p.y, p.x) / 6.2831853) * 16.0 + TIME * 0.7);
	float tr = step(g, 0.55) * (1.0 - smoothstep(0.035, 0.035 + f, abs(r - radio + 0.26)));
	float centro = 1.0 - smoothstep(0.09, 0.09 + f, r);
	float halo = 1.0 - smoothstep(0.14, 0.14 + f, r);
	float fondo = (1.0 - smoothstep(radio - f, radio, r)) * 0.20;
	float solido = max(max(borde, tr), halo);
	ALBEDO = mix(color * 0.55, mix(tinta, color, max(cinta, centro)), solido);
	ALPHA = max(solido * 0.96, fondo);
}
