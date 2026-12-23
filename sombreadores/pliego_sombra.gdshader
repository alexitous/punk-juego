shader_type spatial;
// Sombra en el suelo de las figuras que quedan lejos, donde ya no llega la del sol: una mancha de borde duro y con esquinas, como recortada.
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform float fuerza = 0.30;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float gajo = 6.28318 / 7.0;
	float a = atan(p.y, p.x) + 6.6;
	float r = length(p) * cos(mod(a, gajo) - gajo * 0.5) / cos(gajo * 0.5) * 1.02;
	float w = fwidth(r) + 0.001;
	ALBEDO = vec3(0.30, 0.24, 0.29);
	ALPHA = fuerza * (1.0 - smoothstep(0.98 - w, 0.98, r));
}
