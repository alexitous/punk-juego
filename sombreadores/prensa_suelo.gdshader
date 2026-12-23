shader_type spatial;
// Huella de la prensa en el suelo: un aro que se estrecha y deja rozaduras; al aplastar, onda de choque y grietas.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

const float LADO = 8.0;

uniform float inicial = 1.9;
uniform float radio = 1.9;
uniform float edad = 1.0;
uniform float aprieta = 0.0;
uniform float borra = 0.0;      // 0..1: se va sin mas
uniform float golpe = -1.0;     // segundos desde que aplasta; -1: todavia no
uniform vec3 aro : source_color = vec3(0.10, 0.52, 0.47);
uniform vec3 dentro : source_color = vec3(0.45, 0.90, 0.72);
uniform vec3 ambar : source_color = vec3(0.98, 0.66, 0.16);
uniform vec3 brasa : source_color = vec3(0.90, 0.30, 0.06);
uniform vec3 rasca : source_color = vec3(0.24, 0.30, 0.29);
uniform vec3 grieta : source_color = vec3(0.13, 0.08, 0.08);

float azar(float n) {
	return fract(sin(n * 127.1 + 3.7) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * LADO;
	float d = length(p);
	float w = fwidth(d) * 1.2 + 1e-4;
	float ang = atan(p.y, p.x) / TAU + 0.5;
	vec3 c = dentro;
	float a = 0.0;
	if (golpe < 0.0) {
		float r = radio * smoothstep(0.0, 0.18, edad);
		// de turquesa a brasa pasando por el ambar, para que a medio camino no salga un marron
		float tibio = smoothstep(0.0, 0.45, aprieta);
		float vivo = smoothstep(0.40, 1.0, aprieta);
		float ancho = 0.05 + 0.03 * aprieta;
		float linea = smoothstep(ancho + w, ancho, abs(d - r));
		float cae = step(d, r);
		a = cae * (0.10 + 0.40 * smoothstep(r - 0.7, r, d) + 0.25 * aprieta);
		// rozaduras: lo que el borde ha arrastrado desde donde nacio
		float n = 44.0;
		float i = floor(ang * n);
		float x = abs(fract(ang * n) - 0.5 + (azar(i + 9.0) - 0.5) * 0.4) * TAU * d / n;
		float hasta = r + (inicial - r) * (0.30 + 0.70 * azar(i));
		float raya = smoothstep(0.016 + w, 0.010, x) * step(r, d) * smoothstep(hasta, hasta - 0.25, d);
		c = mix(mix(mix(dentro, ambar, tibio), brasa, vivo), rasca, raya * (1.0 - cae));
		a = max(a, raya * 0.55 * (1.0 - cae));
		c = mix(c, mix(mix(aro, ambar, tibio), brasa, vivo), linea);
		a = max(a, linea * 0.9);
	} else {
		// grietas quebradas desde el centro
		float n = 9.0;
		float quiebra = (azar(floor(d * 5.0) + 1.0) - 0.5) * 0.045 + (azar(floor(d * 5.0) + 2.0) - 0.5) * 0.045 * fract(d * 5.0);
		float g = ang + quiebra;
		float i = mod(floor(g * n), n);
		float largo = 0.75 + 1.0 * azar(i + 20.0);
		float x = abs(fract(g * n) - 0.5 + (azar(i + 5.0) - 0.5) * 0.5) * TAU * d / n;
		float grueso = 0.045 * (1.0 - d / largo);
		float raja = smoothstep(grueso + w * 0.8, grueso, x) * step(d, largo) * smoothstep(0.60, 0.25, golpe);
		c = grieta;
		a = raja * 0.80;
		float s = clamp(golpe / 0.38, 0.0, 1.0);
		float frente = 0.4 + 2.7 * (1.0 - pow(1.0 - s, 2.6));
		float onda = smoothstep(0.20 * (1.0 - s) + 0.03 + w, 0.0, abs(d - frente)) * (1.0 - s * s);
		c = mix(c, brasa, onda);
		a = max(a, onda * 0.9);
		// calor que queda dentro de la onda
		c = mix(c, brasa, (1.0 - raja) * (1.0 - onda));
		a = max(a, (1.0 - s) * step(d, frente) * 0.18);
	}
	ALBEDO = c;
	ALPHA = clamp(a * (1.0 - borra), 0.0, 1.0);
}
