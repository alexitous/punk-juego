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
	if (UV.x < 4.5) {
		dobla(p, n, h, UV, CUSTOM1, 0.0);
	}
	v_local = p.xy;
	v_materia = COLOR.r;
	v_borde = 1.0 - step(0.5, COLOR.a);
	p.xy += normalize(h.xy + vec2(1e-4)) * v_borde * borde * huella;
	p.xy = mix(p.xy, CUSTOM2.xy, borra);
	p.z = -0.006 + 0.012 * p.z * (1.0 - v_borde);   // casi plana, pero lo que estaba encima sigue encima
	p *= step(n.z, -0.05) * step(v_borde, huella + 0.5);   // bastan las caras del dorso; la sombra va sin borde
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
		vec2 q = v_local * 4.2 + vec2(sin(v_local.y * 5.1), sin(v_local.x * 4.3)) * 0.35;
		vec2 a = abs(fract(q) - 0.5);
		float placa = max(a.x, a.y + 0.10 * sin(q.x * 6.0));
		float viva = smoothstep(0.0, 0.05, placa - mix(0.02, 0.43, sqrt(t)));
		float b = sin(v_local.y * 7.0 - TIME * 3.0 + sin(v_local.x * 9.0) * 1.5);
		viva = max(viva, step(0.8, v_materia));
		c = mix(costra, mix(lava, lava_clara, smoothstep(0.35 + t * 0.6, 0.45 + t * 0.6, b)), viva);
		c = mix(c, tinta, step(0.1, v_materia) * step(v_materia, 0.4));
	}
	ALBEDO = c;
}
