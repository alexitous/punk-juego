shader_type spatial;
// El sitio al que va a caer algo grande: una banda a rayas alrededor, que corre, y un velo dentro. Un cuadro de 1 x 1 m estirado a lo que mida (Derrumbes)
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;

uniform vec2 mide = vec2(4.0);      // metros
uniform vec3 color : source_color = vec3(0.86, 0.12, 0.12);

void fragment() {
	vec2 p = UV * mide;
	vec2 b = min(p, mide - p);
	float borde = min(b.x, b.y);
	float raya = step(fract((p.x + p.y) * 0.9 - TIME * 1.6), 0.58);
	ALBEDO = color;
	ALPHA = mix(0.16, 0.85 * raya, step(borde, 0.24));
}
