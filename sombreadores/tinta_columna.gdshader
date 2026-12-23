shader_type spatial;
// Columna de tinta que brota del suelo: ancha abajo, con dedos deshilachados arriba. UV.x: alrededor; UV.y: altura.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://sombreadores/tinta_liquida.gdshaderinc"

uniform float alto = 2.5;        // metros
uniform float radio = 0.55;
uniform float sube = 1.0;        // 0..1: brota
uniform float cae = 0.0;         // 0..1: se abre y se deshace
uniform float semilla = 0.0;
varying float v_punta;

void vertex() {
	float a = UV.x * 6.2831853;
	vec2 d = vec2(cos(a), sin(a));
	float dedo = texture(ruido, d * 0.30 + semilla).r;           // alto de cada dedo
	float onda = texture(ruido, vec2(UV.x * 2.0 + semilla, UV.y * 0.5 - TIME * 0.9)).r - 0.5;
	float h = UV.y * (0.62 + 0.62 * dedo) * sube * (1.0 - 0.45 * cae * cae);
	float ancho = 0.52 + 1.15 * exp(-h * 6.5) + 0.42 * onda + 0.55 * h * h * h * (0.35 + 2.2 * cae) + 0.5 * cae * (1.0 - h);
	VERTEX = vec3(d.x * ancho * radio, h * alto, d.y * ancho * radio);
	NORMAL = normalize(vec3(d.x, 0.35 + 0.9 * onda, d.y));
	v_punta = UV.y;
}

void fragment() {
	float veta = contraste(texture(ruido, vec2(UV.x * 3.0 + semilla, UV.y * 0.42 - TIME * 0.7)).r);
	float corta = smoothstep(0.55, 1.05, v_punta) * 0.85 + cae * (0.75 + 0.45 * v_punta) - 0.03;
	corta = max(corta, (1.0 - smoothstep(0.0, 0.11, v_punta)) * 0.80);   // el pie se deshilacha sobre el charco
	if (veta < corta) {
		discard;
	}
	ALBEDO = FRONT_FACING ? mojada(normalize(NORMAL), VIEW, veta - 0.70) : negro;
}
