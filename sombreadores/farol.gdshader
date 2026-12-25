shader_type spatial;
// La luz del farol del sereno en el suelo: un abanico calido con el canto de tinta. Cuanto menos le falta para ver a alguien, mas rojo.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 luz : source_color = vec3(1.0, 0.80, 0.34);
uniform vec3 alarma : source_color = vec3(0.95, 0.22, 0.10);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float largo = 9.5;        // metros
uniform float medio = 0.52;       // radianes a cada lado
uniform float sale = 1.0;         // 0..1: lo que se ha abierto
uniform float sospecha = 0.0;     // 0..1

void fragment() {
	float r = UV.y * largo;                                  // metros desde el farol
	float canto = min((1.0 - abs(UV.x)) * medio * r, largo * sale - r);
	float f = fwidth(r) + 0.001;
	float linea = 1.0 - smoothstep(0.06, 0.06 + f, canto);
	float onda = step(0.5, fract(r * 0.45 - TIME * 0.7)) * 0.08;
	vec3 c = mix(luz, alarma, sospecha);
	ALBEDO = mix(c, mix(c * 0.45, tinta, 0.55), linea);
	ALPHA = step(r, largo * sale) * max(linea * 0.85, 0.46 - 0.24 * UV.y + onda + 0.22 * sospecha);
}
