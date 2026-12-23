shader_type spatial;
// Silueta de donde estuvo: un color a dos tonos con el canto de tinta. Se borra de arriba abajo, como la arena de un reloj.
render_mode unshaded, shadows_disabled;

uniform vec3 color : source_color = vec3(0.62, 0.80, 0.96);
uniform vec3 sombra : source_color = vec3(0.36, 0.53, 0.77);
uniform vec3 borde : source_color = vec3(0.70, 0.53, 0.22);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float borra = 0.0;
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
varying float v_alto;

void vertex() {
	v_alto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
}

void fragment() {
	float azar = fract(sin(dot(floor(FRAGCOORD.xy / 3.0), vec2(12.9898, 78.233))) * 43758.5453);
	float corte = mix(2.25, -0.25, borra) + (azar - 0.5) * 0.34 - v_alto;
	if (corte < 0.0) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	vec3 c = mix(sombra, color, smoothstep(0.03, 0.08, dot(n, normalize(hacia_luz))));
	c = mix(c, tinta, smoothstep(0.36, 0.24, abs(dot(n, VIEW))));
	ALBEDO = mix(c, borde, smoothstep(0.16, 0.10, corte) * step(0.001, borra));
}
