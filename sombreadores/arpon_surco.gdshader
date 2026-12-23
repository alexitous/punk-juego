shader_type spatial;
// Dos surcos en el suelo, los que dejan los pies del enemigo arrastrado. UV.y: 0 donde empieza el tiron, 1 donde esta ahora.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float largo = 1.0;      // metros
uniform float borra = 0.0;      // 0..1: se deshace desde donde empezo
uniform vec3 tierra : source_color = vec3(0.36, 0.30, 0.27);

float ruido(float x) {
	return 0.5 + 0.25 * sin(x * 7.3) + 0.25 * sin(x * 17.9 + 1.7);
}

void fragment() {
	float m = UV.y * largo;
	float lado = UV.x < 0.5 ? -1.0 : 1.0;
	float x = abs(abs(UV.x - 0.5) * 2.0 - 0.52);              // distancia al centro del surco
	float ancho = 0.13 + 0.11 * ruido(m * 1.6 + lado * 2.3);
	ancho *= smoothstep(0.0, 0.5, m) * (0.55 + 0.45 * smoothstep(0.0, 0.25, largo - m));
	float a = 1.0 - smoothstep(ancho * 0.75, ancho, x);
	// raspones sueltos junto al surco
	float raya = step(0.80, ruido(m * 3.1 + lado * 5.0)) * (1.0 - smoothstep(0.02, 0.035, abs(x - 0.27)));
	a = max(a * 0.78, raya * 0.55);
	a *= smoothstep(borra * 1.5 - 0.5, borra * 1.5, UV.y + 0.12 * ruido(m * 4.0)) * (1.0 - borra);
	ALBEDO = tierra;
	ALPHA = a;
}
