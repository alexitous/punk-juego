shader_type spatial;
// La silueta de la mano, o de la mascara, en el suelo: la misma malla, aplastada contra el. Sirve de sombra mientras cae (una trama de
// puntos que se va cerrando) y de huella despues (lava viva que hace costra). La pieza mira hacia abajo: su -Z es el cielo.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://sombreadores/idolo_mano.gdshaderinc"

uniform float huella = 0.0;         // 0 sombra, 1 huella
uniform float t = 0.0;              // sombra: 0 lejos, 1 encima. huella: 0 recien hecha, 1 fria
uniform float borra = 0.0;          // 0..1: se cierra sobre si misma
uniform float borde = 0.055;
uniform vec3 sombra : source_color = vec3(0.21, 0.15, 0.20);
uniform vec3 tinta : source_color = vec3(0.09, 0.05, 0.065);
uniform vec3 costra : source_color = vec3(0.20, 0.135, 0.165);
uniform vec3 lava : source_color = vec3(1.0, 0.47, 0.10);
uniform vec3 lava_clara : source_color = vec3(1.0, 0.84, 0.32);

varying vec2 v_local;
varying vec2 v_mundo;
varying flat float v_borde;
varying flat float v_materia;

void vertex() {
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	vec3 h = CUSTOM0.xyz;
	float parpado = step(4.5, UV.x) * step(UV.x, 5.5);
	if (UV.x < 4.5) {
		dobla(p, n, h, UV, CUSTOM1, 0.0);
	} else {
		p += CUSTOM1.xyz;   // la mascara, con la boca abierta
	}
	v_local = p.xy;
	v_materia = COLOR.r;
	v_borde = 1.0 - step(0.5, COLOR.a);
	p.xy += normalize(h.xy + vec2(1e-4)) * v_borde * borde * huella;
	p.xy = mix(p.xy, CUSTOM2.xy, borra);
	// casi plana, pero lo que estaba encima sigue encima
	p.z = -0.006 - (1.0 - v_borde) * (0.009 - 0.012 * clamp(p.z, -0.95, 0.60));
	// bastan las caras del dorso; la sombra va sin borde, y la mascara con los ojos abiertos
	p *= step(n.z, -0.05) * step(v_borde, huella + 0.5) * (1.0 - parpado * huella);
	vec4 m = MODEL_MATRIX * vec4(p, 1.0);
	v_mundo = m.xz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * m;
}

void fragment() {
	vec3 c = tinta;
	if (huella < 0.5) {
		vec2 g = fract(vec2(v_mundo.x + v_mundo.y, v_mundo.x - v_mundo.y) * 2.6) - 0.5;
		if (length(g) > mix(0.30, 0.74, t)) {
			discard;
		}
		c = sombra;
	} else if (v_borde < 0.5) {
		// placas de costra que crecen y dejan rajas vivas entre ellas
		vec2 q = v_local * 3.1;
		vec2 i = floor(q);
		vec2 f = q - i;
		float d1 = 9.0;
		float d2 = 9.0;
		for (int k = 0; k < 9; k++) {
			vec2 o = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
			vec2 g = i + o;
			vec2 r = o + fract(sin(vec2(dot(g, vec2(127.1, 311.7)), dot(g, vec2(269.5, 183.3)))) * 43758.5) * 0.86 - f;
			float e = dot(r, r);
			if (e < d1) {
				d2 = d1;
				d1 = e;
			} else if (e < d2) {
				d2 = e;
			}
		}
		float raja = sqrt(d2) - sqrt(d1);
		float ancho = mix(1.1, 0.085, pow(t, 0.38));
		float viva = 1.0 - smoothstep(ancho - 0.03, ancho + 0.03, raja);
		viva = max(viva, step(0.4, v_materia));   // el oro y la lava de la pieza se quedan encendidos
		float b = sin(v_local.y * 7.0 - TIME * 3.0 + sin(v_local.x * 9.0) * 1.5);
		c = mix(costra, mix(lava, lava_clara, smoothstep(0.35 + t * 0.6, 0.45 + t * 0.6, b)), viva);
		c = mix(c, tinta, step(0.1, v_materia) * step(v_materia, 0.4));
	}
	ALBEDO = c;
}
