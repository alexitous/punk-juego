// Trazo de pincel al rojo que comparten la estela de los tajos y la del torbellino: por fuera una linea de tinta, luego la brasa y por dentro cerdas secas.
uniform vec3 tinta : source_color = vec3(0.07, 0.04, 0.045);
uniform vec3 rojo : source_color = vec3(0.62, 0.10, 0.04);
uniform vec3 naranja : source_color = vec3(0.96, 0.38, 0.06);
uniform vec3 amarillo : source_color = vec3(1.0, 0.76, 0.24);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

// v: 0 por dentro, 1 por fuera. s: metros a lo largo del trazo. frio: 0 al rojo, 1 ya es tinta. falta: 0 pincel cargado, 1 sin pintura
vec4 pincel(float v, float s, float frio, float falta, float semilla) {
	float cerdas = ruido(vec2(v * 27.0 + semilla, s * 1.3));
	float onda = ruido(vec2(v * 5.0 - semilla, s * 2.6));
	float e = v + (onda - 0.5) * 0.16 + (cerdas - 0.5) * 0.08;
	float w = clamp(fwidth(e), 0.004, 0.1);
	vec3 c = tinta;
	c = mix(c, rojo, smoothstep(-w, w, e - mix(0.30, 0.86, frio)));
	c = mix(c, naranja, smoothstep(-w, w, e - mix(0.50, 0.98, frio)));
	c = mix(c, amarillo, smoothstep(-w, w, e - mix(0.76, 1.12, frio)));
	c = mix(c, tinta, smoothstep(-w, w, v + (cerdas - 0.5) * 0.05 - 0.925));
	float seco = (1.0 - smoothstep(0.0, 0.62, v)) * 0.80 + falta;
	return vec4(c, smoothstep(seco - 0.05, seco + 0.05, cerdas * 0.70 + onda * 0.30 + 0.10));
}
