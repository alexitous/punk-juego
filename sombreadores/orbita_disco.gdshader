shader_type spatial;
// Disco plano que gira. Con espiral 0 es el anillo de un planeta, a franjas; con mas, un remolino que cae hacia el agujero del centro.
// UV.x: la vuelta, de 0 a 1; UV.y: 0 en el borde de dentro, 1 en el de fuera.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 clara : source_color = vec3(0.96, 0.89, 0.72);
uniform vec3 media : source_color = vec3(0.96, 0.50, 0.13);
uniform vec3 oscura : source_color = vec3(0.16, 0.28, 0.70);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float espiral = 0.0;
uniform float reloj = 0.0;
uniform float roto = 0.0;         // 0..1: gajos que faltan
uniform float forma = 1.0;        // 0..1: se cierra dando la vuelta
uniform float alfa = 1.0;

float corta(float d, float f) {
	return smoothstep(f, -f, d);
}

void fragment() {
	float v = UV.y;
	float f = fwidth(v) * 0.8 + 0.0005;
	float fuera = 1.0;
	vec3 c;
	float a = 1.0;
	if (espiral > 0.0) {
		float s = fract(UV.x * 4.0 + espiral * v + reloj);
		float t = fract(UV.x * 3.0 + espiral * 0.8 * v + reloj * 1.3);
		fuera = 0.74 + 0.24 * s;          // el borde de fuera acaba en llamas curvas
		c = mix(media, oscura, step(0.55, s) * step(s, 0.86));
		c = mix(c, clara, step(t, 0.34 * (1.0 - v)));
		c = mix(c, clara, 1.0 - smoothstep(0.10, 0.10 + f, v));
	} else {
		float corre = fract(UV.x * 5.0 + reloj);
		float corre2 = fract(UV.x * 7.0 + reloj * 0.8 + 0.4);
		c = mix(clara, media, smoothstep(0.40 - f, 0.40 + f, v));
		c = mix(c, oscura, smoothstep(0.74 - f, 0.74 + f, v));
		// arcos sueltos que dejan ver hacia donde gira
		c = mix(c, c * 0.74, step(corre, 0.42) * corta(abs(v - 0.22) - 0.055, f));
		c = mix(c, clara, step(corre2, 0.38) * corta(abs(v - 0.58) - 0.045, f));
		float hueco = corta(abs(v - 0.40) - 0.022, f) + corta(abs(v - 0.74) - 0.018, f);
		c = mix(c, tinta, clamp(hueco, 0.0, 1.0));
	}
	float linea = 1.0 - corta(0.035 - v, f) * corta(v - fuera + 0.045, f);
	c = mix(c, tinta, linea);
	a *= corta(v - fuera, f) * alfa;
	// lo que se ha llevado cada golpe: gajos enteros
	float gajo = floor(UV.x * 18.0);
	float azar = fract(sin(gajo * 12.9898 + 4.1) * 437.585);
	a *= step(roto, azar + 0.001);
	a *= step(UV.x, forma);
	ALBEDO = c;
	ALPHA = a;
}
