shader_type spatial;
// Suelo mojado bajo la nube: mancha de borde irregular con ondas de las gotas. Dice donde esta la nube.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float radio = 0.8;
uniform float hay = 1.0;             // 0..1
uniform vec3 agua : source_color = vec3(0.30, 0.38, 0.58);
uniform vec3 tinta : source_color = vec3(0.07, 0.08, 0.14);

float onda(vec2 p, vec2 c, float f, float w) {
	float r = length(p - c);
	return (1.0 - smoothstep(0.016, 0.016 + w, abs(r - f * 0.26))) * (1.0 - f);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * radio * 1.25;
	float a = atan(p.y, p.x);
	float r = length(p);
	float w = fwidth(r) + 0.001;
	float borde = radio * hay * (0.90 + 0.06 * sin(a * 3.0 + 1.0) + 0.05 * sin(a * 5.0 + 2.3 + TIME * 0.6));
	float dentro = 1.0 - smoothstep(borde - w, borde, r);
	float linea = 1.0 - smoothstep(0.018, 0.018 + w, abs(r - borde));
	float t = TIME * 1.9;
	float o = max(onda(p, vec2(0.25, -0.18) * radio, fract(t), w), max(onda(p, vec2(-0.38, 0.12) * radio, fract(t + 0.37), w), onda(p, vec2(0.08, 0.42) * radio, fract(t + 0.71), w)));
	ALBEDO = mix(agua, tinta, max(linea, o));
	ALPHA = max(dentro * 0.42, max(linea * 0.85, o * dentro)) * step(0.02, hay);
}
