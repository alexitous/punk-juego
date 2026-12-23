shader_type spatial;
// Onda de una campanada: falda en el suelo y pared baja que se abren en circulo. UV.x: vuelta; UV.y: 0 dentro, 0.5 al pie de
// la pared, 1 arriba. INSTANCE_CUSTOM.x: avance de 0 a 1; .y: 1 en la ultima, la que empuja
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 clara : source_color = vec3(0.93, 0.88, 0.74);
uniform vec3 laton : source_color = vec3(0.70, 0.53, 0.22);
uniform vec3 fuerte : source_color = vec3(0.25, 0.42, 0.66);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
varying vec2 v_onda;

void vertex() {
	v_onda = INSTANCE_CUSTOM.xy;
}

void fragment() {
	float v = UV.y;
	float f = fwidth(v) + 1e-4;
	float pared = step(0.5, v);
	float y = (v - 0.5) * 2.0;
	// almenas: la pared acaba en dientes de engranaje
	float diente = smoothstep(0.0, 0.10, abs(fract(UV.x * 24.0) - 0.5) - 0.20);
	float techo = mix(0.97, 0.66, diente);
	float linea = smoothstep(techo - 0.17 - f, techo - 0.17, y) + smoothstep(0.07, 0.03, y);
	vec3 color = mix(laton, fuerte, v_onda.y);
	vec3 c = mix(mix(color, clara, clamp(y * 0.9, 0.0, 1.0)), tinta, clamp(linea, 0.0, 1.0));
	float a = 0.92 * step(y, techo);
	// falda: se pierde hacia dentro
	float s = clamp(v * 2.0, 0.0, 1.0);
	c = mix(mix(color, tinta, smoothstep(0.90, 0.95, s)), c, pared);
	a = mix(s * s * 0.75, a, pared);
	ALBEDO = c;
	ALPHA = a * (1.0 - smoothstep(0.72, 1.0, v_onda.x));
}
