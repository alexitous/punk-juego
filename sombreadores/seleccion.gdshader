shader_type spatial;
// Aro del objetivo en el suelo: macizo y con filo de tinta si lo ha elegido el jugador; fino y a trazos si es automatico.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform float lado = 2.4;       // metros del plano
uniform float radio = 0.74;
uniform float firme = 1.0;      // 1: elegido, 0: automatico
uniform float salta = 0.0;      // 1..0: acaba de cambiar de objetivo
uniform vec3 relleno : source_color = vec3(0.76, 0.90, 0.26);
uniform vec3 tinta : source_color = vec3(0.06, 0.05, 0.06);

void fragment() {
	vec2 p = (UV - 0.5) * lado;
	float d = length(p);
	float w = max(fwidth(d), 1e-4);
	float r = radio * (1.0 + 0.45 * salta * salta);
	float lejos = abs(d - r);
	// nunca menos de unos pixeles: de lejos el aro se ve casi de canto
	float ancho = max(0.050, w * 1.25);
	float filo = ancho + max(0.028, w * 1.1);
	// cuatro cortes que giran despacio
	float g = fract((atan(p.y, p.x) / TAU + 0.5) * 4.0 + TIME * 0.22);
	float corte = abs(g - 0.5) * TAU * r / 4.0;
	float hueco = mix(0.24, 0.10, firme);
	float a_lima = smoothstep(ancho + w * 0.5, ancho - w * 0.5, lejos) * smoothstep(hueco, hueco + 0.03, corte);
	float a_tinta = smoothstep(filo + w * 0.5, filo - w * 0.5, lejos) * smoothstep(hueco - 0.03, hueco, corte);
	float fino = smoothstep(ancho * 0.75 + w * 0.5, ancho * 0.75 - w * 0.5, lejos) * smoothstep(hueco, hueco + 0.03, corte);
	vec3 c = mix(tinta, mix(tinta, relleno, a_lima), firme);
	ALBEDO = c;
	ALPHA = mix(fino * 0.62, a_tinta * 0.92, firme) * (1.0 - 0.5 * salta);
}
