shader_type spatial;
// Sombra del Menhir antes de caer: mancha que crece hasta el borde del golpe. t: 0 acaba de soltarse, 1 se clava.
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.17, 0.09, 0.24);
uniform vec3 borde : source_color = vec3(0.90, 0.35, 0.72);
uniform vec3 tinta : source_color = vec3(0.05, 0.03, 0.06);
uniform float t = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// mancha de seis lados, como el cristal que viene
	float a = atan(p.y, p.x);
	float seis = r * cos(mod(a + 0.5236, 1.0472) - 0.5236) / 0.93;
	float f = fwidth(r) + 0.001;
	float dentro = 1.0 - smoothstep(-f, f, seis - mix(0.10, 0.80, t * t));
	float aro = 1.0 - smoothstep(0.022, 0.022 + f, abs(r - 0.95));
	float filo = 1.0 - smoothstep(0.042, 0.042 + f, abs(r - 0.95));
	ALBEDO = mix(mix(color, tinta, filo), borde, aro);
	ALPHA = max(max(dentro * mix(0.45, 0.86, t), filo), 0.16 * step(r, 0.95));
}
