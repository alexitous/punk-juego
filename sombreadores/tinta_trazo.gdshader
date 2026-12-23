shader_type spatial;
// Pincelada que vuela. UV.x: a lo largo, del principio grueso al final deshilachado; UV.y: a lo ancho.
// CUSTOM0: centro de una gota suelta y su numero al azar (0: es la pincelada).
render_mode unshaded, shadows_disabled;
#include "res://sombreadores/tinta_liquida.gdshaderinc"

uniform float nace = 1.0;        // 0..1: se pinta de punta a punta
uniform float seca = 0.0;        // 0..1: se deshilacha
uniform float edad = 0.0;
uniform float semilla = 0.0;
varying float v_gota;

void vertex() {
	v_gota = CUSTOM0.w;
	if (CUSTOM0.w > 0.0) {
		vec3 c = CUSTOM0.xyz;
		float k = smoothstep(UV.x - 0.1, UV.x + 0.1, nace) * (1.0 - smoothstep(0.1, 1.0, seca));
		k *= 1.0 + 0.2 * sin(edad * 30.0 + CUSTOM0.w * 40.0);
		VERTEX = c - vec3(0.0, 1.6 * edad * edad, edad * CUSTOM0.w * 1.7) + (VERTEX - c) * k;
	}
}

void fragment() {
	float veta = contraste(texture(ruido, vec2(UV.x * 0.40 + semilla, UV.y * 1.9 + semilla * 3.0)).r);
	if (v_gota <= 0.0) {
		float corta = smoothstep(0.52, 1.02, UV.x) * 0.92 + seca * 1.05 - 0.02;
		if (veta < corta || UV.x + veta * 0.16 * (1.0 - nace) > nace) {
			discard;
		}
	}
	ALBEDO = mojada(normalize(NORMAL), VIEW, (veta - 0.5) * (1.0 - step(0.0001, v_gota)));
}
