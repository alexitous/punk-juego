shader_type spatial;
// Marca en el suelo de las plantas de la fruta Zarza: tierra removida de borde irregular, grietas de tinta y, si se pide, un aro.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float lado = 4.0;          // metros que mide el plano
uniform float radio = 1.5;         // hasta donde llegan las grietas
uniform float tierra = 0.6;        // radio de la tierra removida
uniform float hueco = 0.0;         // radio del agujero oscuro
uniform float aro = 0.0;           // radio del aro que marca hasta donde alcanza
uniform float ramas = 9.0;         // cuantas grietas
uniform float gordo = 0.10;        // ancho de las grietas en el centro
uniform float abre = 1.0;          // 0 cerrado, 1 abierto del todo
uniform float borra = 0.0;
uniform float giro = 0.0;
uniform vec3 color : source_color = vec3(0.47, 0.36, 0.25);
uniform vec3 color_aro : source_color = vec3(0.88, 0.26, 0.50);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

float azar(float x) {
	return fract(sin(x * 12.9898 + giro) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * lado;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5 + giro;
	float w = fwidth(r) + 0.002;
	// tierra removida
	float borde = 1.0 + 0.10 * sin(a * 31.4159) + 0.07 * sin(a * 69.115 + 1.0) + 0.05 * sin(a * 119.38);
	float t = tierra * abre * borde;
	float suelo = (1.0 - smoothstep(t - w, t, r)) * step(0.001, tierra);
	float filo = (1.0 - smoothstep(t + 0.028, t + 0.028 + w, r)) * step(0.001, tierra);
	vec3 c = mix(tinta, mix(color, color * 0.74, step(r, t * 0.66)), suelo);
	float alfa = filo;
	// grietas: rayos quebrados que se afilan
	float g = fract(a) * ramas + 0.22 * sin(r * 5.3 + 2.0) + 0.13 * sin(r * 12.7);
	float cual = floor(g);
	float llega = radio * abre * (0.55 + 0.45 * azar(mod(cual, ramas)));
	float ancho = gordo * abre * clamp(1.0 - r / max(llega, 0.01), 0.0, 1.0);
	float lejos = abs(fract(g) - 0.5) / ramas * 6.2831853 * r;
	float raja = (1.0 - smoothstep(ancho * 0.5 - w * 0.5, ancho * 0.5 + w * 0.5, lejos)) * step(r, llega);
	c = mix(c, tinta, raja);
	alfa = max(alfa, raja);
	// agujero por donde sale la planta
	float h = hueco * abre * (1.0 + 0.09 * sin(a * 43.98) + 0.06 * sin(a * 81.68));
	float negro = (1.0 - smoothstep(h - w, h, r)) * step(0.001, hueco);
	c = mix(c, vec3(0.10, 0.07, 0.07), negro);
	alfa = max(alfa, negro);
	// aro de puas
	float dientes = aro * abre + 0.10 * abs(fract(a * 28.0) - 0.5);
	float anillo = 1.0 - smoothstep(0.045, 0.045 + w, abs(r - dientes));
	float halo = 1.0 - smoothstep(0.085, 0.085 + w, abs(r - dientes));
	float hay = step(0.001, aro);
	c = mix(c, mix(tinta, color_aro, anillo), halo * hay);
	alfa = max(alfa, halo * hay);
	ALBEDO = c;
	ALPHA = alfa * (1.0 - borra);
}
