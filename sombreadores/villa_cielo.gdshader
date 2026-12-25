shader_type sky;
// Cielo azul con nubes de trazo por el lado de la calle; por el de la arboleda, luz verdosa con troncos y copas que se pierden en ella.

uniform sampler2D fondo : filter_linear, repeat_enable;   // r nubes, g troncos, b copas
uniform vec3 arriba : source_color = vec3(0.17, 0.60, 0.92);
uniform vec3 abajo : source_color = vec3(0.56, 0.84, 0.97);
uniform vec3 nube : source_color = vec3(1.0);
uniform vec3 nube_sombra : source_color = vec3(0.80, 0.91, 0.98);
uniform vec3 claro : source_color = vec3(0.95, 1.0, 0.91);
uniform vec3 tronco : source_color = vec3(0.84, 0.95, 0.90);
uniform vec3 copa : source_color = vec3(0.80, 0.95, 0.70);

void sky() {
	vec3 e = EYEDIR;
	float y = e.y;
	float u = atan(e.x, -e.z) / TAU;
	vec2 p = vec2(u * 2.0, 0.92 - y * 1.05);
	vec3 t = texture(fondo, p).rgb;
	vec3 azul = mix(abajo, arriba, smoothstep(0.02, 0.55, y));
	float n = smoothstep(0.50, 0.545, t.r);
	float dentro = smoothstep(0.58, 0.64, t.r);
	azul = mix(azul, mix(nube_sombra, nube, dentro), n * smoothstep(0.0, 0.08, y) * 0.96);
	float bosque = smoothstep(0.0, 0.6, e.z);
	if (bosque > 0.0) {
		vec3 v = mix(claro, vec3(0.90, 0.98, 0.88), smoothstep(0.10, 0.45, y));
		v = mix(v, tronco, t.g * 0.7 * (1.0 - smoothstep(0.35, 0.85, y)));
		v = mix(v, copa, t.b * smoothstep(0.10, 0.5, y) * 0.6);
		azul = mix(azul, v, bosque);
	}
	COLOR = azul;
}
