shader_type spatial;
// Onda que se abre en el suelo: anillo de color con borde de tinta. t: 0 nace, 1 ha terminado.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.9, 0.6, 0.3);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float t = 0.0;
uniform float grosor = 0.22;    // parte del radio

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float fuera = mix(0.16, 0.95, 1.0 - pow(1.0 - t, 2.6));
	float dentro = fuera - grosor * (1.0 - t * 0.85);
	float f = fwidth(r);
	float b = 0.014 + f;
	float todo = smoothstep(fuera + b, fuera + b - f, r) * smoothstep(dentro - b, dentro - b + f, r);
	float banda = smoothstep(fuera, fuera - f, r) * smoothstep(dentro, dentro + f, r);
	ALBEDO = mix(tinta, color, banda);
	ALPHA = todo * (1.0 - smoothstep(0.55, 1.0, t));
}
