shader_type spatial;
// El cielo del mar: una cupula alrededor del barco. Azul con nubes de trazo, el resplandor del sol y, abajo, el mismo aire que se come lo lejano: asi el horizonte casa con el agua.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

uniform sampler2D fondo : filter_linear, repeat_enable;      // r: nubes
uniform vec3 sol = vec3(-0.326, 0.848, 0.418);
uniform vec3 arriba = vec3(0.24, 0.62, 0.93);
uniform vec3 medio = vec3(0.50, 0.80, 0.97);
uniform vec3 aire = vec3(0.74, 0.90, 0.97);
uniform vec3 nube = vec3(1.0, 1.0, 1.0);
uniform vec3 nube_sombra = vec3(0.80, 0.90, 0.98);
uniform vec3 brillo = vec3(1.0, 0.96, 0.90);
uniform float deriva = 0.0;                                  // lo que han corrido las nubes
uniform float bruma = 0.0;                                   // dentro del banco de La Bisagra, 1: solo se adivina lo de arriba
uniform float arco = 0.0;                                    // despues de un chubasco, el arco iris, enfrente del sol
varying vec3 hacia;

void vertex() {
	hacia = VERTEX;
}

void fragment() {
	vec3 e = normalize(hacia);
	float y = e.y;
	vec3 c = mix(aire, medio, smoothstep(0.0, 0.16, y));
	c = mix(c, arriba, smoothstep(0.12, 0.62, y));
	float r = max(dot(e, sol), 0.0);
	c = mix(c, brillo, 0.55 * smoothstep(0.90, 1.0, r) + 0.45 * smoothstep(0.9965, 0.9972, r));
	float n = texture(fondo, vec2(atan(e.x, -e.z) / TAU * 2.0 + deriva, 0.92 - y * 1.05)).r;
	c = mix(c, mix(nube_sombra, nube, smoothstep(0.58, 0.64, n)), smoothstep(0.50, 0.545, n) * smoothstep(0.015, 0.07, y) * 0.95);
	if (arco > 0.0) {
		float a = acos(clamp(dot(e, normalize(vec3(-sol.x, -0.16, -sol.z))), -1.0, 1.0));
		float f = (a - 0.60) / 0.10;      // de 0, por dentro, a 1, por fuera
		float seis = clamp(f, 0.0, 0.999) * 6.0;
		float tira = min((floor(seis) + smoothstep(0.80, 1.0, fract(seis))) / 5.0, 1.0);
		vec3 tinte = 0.5 + 0.5 * cos(TAU * (vec3(0.97, 0.64, 0.33) + (1.0 - tira) * 0.80));
		c = mix(c, mix(tinte, vec3(1.0), 0.42), arco * 0.78 * smoothstep(0.0, 0.07, f) * (1.0 - smoothstep(0.93, 1.0, f)) * smoothstep(0.0, 0.10, y));
	}
	ALBEDO = mix(c, aire, bruma * (1.0 - 0.45 * smoothstep(0.25, 0.95, y)));
}
