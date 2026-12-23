shader_type spatial;
// Cuerpo de tinta: la piel ondula y resbala, de lo que mira hacia abajo cuelgan hilos y los pies se funden con el charco.
render_mode unshaded, shadows_disabled;
#include "res://sombreadores/tinta_liquida.gdshaderinc"

uniform float forma = 1.0;       // 0..1: brota del suelo
uniform float golpe = 0.0;       // 0..1: tiembla al recibir
uniform float hincha = 0.0;      // 0..1: a punto de reventar
varying vec3 v_p;

void vertex() {
	vec3 p = VERTEX;                 // ya en la pose, en metros desde los pies
	vec3 n = NORMAL;
	v_p = p;
	float onda = sin(p.y * 15.0 + TIME * 5.5 + p.x * 8.0) * 0.5 + sin(p.y * 26.0 + TIME * 8.0 - p.z * 13.0) * 0.5;
	p += n * (0.010 + 0.007 * onda + golpe * 0.035 * sin(TIME * 70.0 + p.y * 22.0) + hincha * (0.10 + 0.06 * sin(p.y * 9.0 - TIME * 26.0)));
	float abajo = smoothstep(0.15, 0.85, -n.y) * smoothstep(0.12, 0.45, p.y);
	float hilo = texture(ruido, p.xz * 1.9).r;
	float cuelga = max(0.0, sin(TIME * (1.5 + hilo) + hilo * 25.0));
	p.y -= abajo * (0.03 + 0.20 * cuelga * cuelga * cuelga);
	p.xz += n.xz * 0.14 * exp(-max(p.y, 0.0) * 9.0);
	p.y = max(p.y, 0.004) * mix(0.03, 1.0, forma);
	p.xz *= mix(1.6, 1.0, forma);
	VERTEX = p;
}

void fragment() {
	float veta = contraste(texture(ruido, vec2((v_p.x + v_p.z) * 1.2, v_p.y * 0.50 + TIME * 0.20)).r);
	vec3 c = mojada(normalize(NORMAL), VIEW, (veta - 0.5) * 0.9);
	ALBEDO = mix(c, lila, max(golpe * 0.6, hincha * (0.35 + 0.35 * sin(TIME * 40.0))));
}
