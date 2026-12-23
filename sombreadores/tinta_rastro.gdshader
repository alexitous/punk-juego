shader_type spatial;
// Brochazo en el suelo, a lo largo de +Z: principio grueso, vetas de cerdas y final deshilachado. Se seca por donde empezo.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://sombreadores/tinta_liquida.gdshaderinc"

uniform float ancho = 7.0;       // metros
uniform float largo = 16.0;
uniform float avance = 0.0;      // metros pintados
uniform float seco = 0.0;        // metros ya secos desde el principio
uniform float cerdas = 1.0;      // vetas por metro
uniform float cubre = 1.0;       // 1: tapa mucho; 0: brocha seca
uniform float semilla = 0.0;
uniform float comba = 0.0;       // metros que se retrasa el frente en los lados
uniform float topes[8];          // metros a los que se corto cada carril

void fragment() {
	vec2 m = vec2((UV.x - 0.5) * ancho, UV.y * largo);
	float veta = contraste(texture(ruido, vec2(m.x * 0.33 * cerdas + semilla, m.y * 0.028 * cerdas + semilla)).r);
	float fina = contraste(texture(ruido, vec2(m.x * 0.95 * cerdas - semilla, m.y * 0.050 * cerdas)).r);
	float hebra = veta * 0.62 + fina * 0.38;
	float c = clamp(UV.x * 8.0 - 0.5, 0.0, 7.0);
	int i = int(c);
	float tope = mix(topes[i], topes[min(i + 1, 7)], smoothstep(0.4, 0.6, fract(c)));
	float lado = UV.x * 2.0 - 1.0;
	float punta = min(avance - comba * lado * lado, tope) - m.y;
	float corta = 0.52 - 0.44 * cubre;
	corta += smoothstep(0.70, 1.0, abs(lado)) * 0.75;
	corta += smoothstep(0.45, 1.0, UV.y) * 0.42;
	corta += 1.0 - smoothstep(0.0, 0.14 * largo, m.y - seco + 0.02 * largo * step(seco, 0.0) + (hebra - 0.5) * 0.10 * largo);
	corta += 1.0 - smoothstep(0.0, 0.05 * largo, punta);
	// principio redondeado
	corta += smoothstep(0.75, 1.05, length(vec2((UV.x - 0.5) * 2.0, 1.0 - m.y / (0.35 * ancho)))) * step(m.y, 0.35 * ancho);
	float f = fwidth(hebra) + 0.02;
	float hay = smoothstep(corta - f, corta + f, hebra);
	vec3 col = mix(negro, indigo, smoothstep(0.66, 0.70, fina));
	col = mix(col, lila, smoothstep(0.92, 0.94, fina * 0.75 + veta * 0.25));
	ALBEDO = col;
	ALPHA = hay;
}
