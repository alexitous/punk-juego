shader_type spatial;
// Marca en el suelo de donde va a caer: el hexagono es el alcance del golpe y el centro, el punto de caida.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform float lado = 8.0;        // metros que mide el plano
uniform float radio = 3.0;
uniform float ver = 1.0;         // 0..1: aparece
uniform float aviso = 0.0;       // 0..1: parpadeo naranja
uniform float cae = 0.0;         // 0..1: el hexagono se cierra sobre el punto de caida
uniform vec3 linea : source_color = vec3(0.05, 0.40, 0.38);
uniform vec3 dentro : source_color = vec3(0.34, 0.80, 0.70);
uniform vec3 alerta : source_color = vec3(0.90, 0.36, 0.04);

const float APOTEMA = 0.8660254;

void fragment() {
	vec2 p = (UV - 0.5) * lado;
	vec2 a = abs(p);
	float d = max(a.x, a.x * 0.5 + a.y * APOTEMA) / APOTEMA;     // vale R en todo el borde de un hexagono de radio R
	float w = fwidth(d) * 1.2;
	float r = radio * mix(0.72 + 0.28 * ver, 0.30, cae * cae);
	// el borde es fino en los lados y grueso en las seis puntas
	float punta = min(a.x, abs(a.x * 0.5 - a.y * APOTEMA));
	float grueso = mix(0.075, 0.026, smoothstep(0.40, 0.62, punta));
	float borde = 1.0 - smoothstep(grueso, grueso + w, abs(d - r));
	float hay = 1.0 - smoothstep(r - w, r + w, d);
	float relleno = hay * (0.07 + 0.17 * smoothstep(r - 0.9, r, d));
	// anillos que se cierran hacia el centro
	float f = fract(TIME * 0.9);
	float anillo = (1.0 - smoothstep(0.02, 0.02 + w, abs(d - mix(r, 0.40, f)))) * hay * sin(f * PI) * 0.45;
	// diana
	float diana = 1.0 - smoothstep(0.035, 0.035 + w, abs(d - 0.36));
	diana = max(diana, 1.0 - smoothstep(0.13, 0.13 + w, d));
	vec3 col = mix(dentro, linea, clamp(borde + anillo + diana, 0.0, 1.0));
	float alfa = max(max(relleno, anillo), max(borde * 0.88, diana * 0.92));
	col = mix(col, alerta, aviso * 0.9);
	ALBEDO = col;
	ALPHA = clamp(alfa * ver * (1.0 + aviso * 0.4), 0.0, 0.95);
}
