shader_type spatial;
// Golpe del picado en el suelo: onda hexagonal que se abre, celdas que se encienden a su paso y grietas en el centro.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform float lado = 9.0;        // metros que mide el plano
uniform float radio = 3.0;
uniform float edad = 9.0;
uniform float dura = 0.95;
uniform float fuerza = 1.0;      // 0..1: altura desde la que cayo
uniform vec3 vidrio : source_color = vec3(0.20, 0.72, 0.64);
uniform vec3 canto : source_color = vec3(0.80, 1.0, 0.42);
uniform vec3 tinta : source_color = vec3(0.03, 0.25, 0.25);

const float APOTEMA = 0.8660254;
const vec2 PASO = vec2(1.0, 1.7320508);

float hexa(vec2 p) {
	vec2 a = abs(p);
	return max(a.x, a.x * 0.5 + a.y * APOTEMA) / APOTEMA;
}

// sitio dentro de la celda (xy) y centro de la celda (zw) de un panal de celdas de ancho 1
vec4 panal(vec2 p) {
	vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / PASO.xyxy) + 0.5;
	vec4 h = vec4(p - c.xy * PASO, p - (c.zw + 0.5) * PASO);
	return dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, c.xy * PASO) : vec4(h.zw, (c.zw + 0.5) * PASO);
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * lado;
	float d = hexa(p);
	float s = clamp(edad / dura, 0.0, 1.0);
	float llega = radio * 1.1;
	float frente = llega * (1.0 - pow(1.0 - s, 3.2));
	float w = fwidth(d) * 1.2;
	// frente de la onda: banda oscura con el filo lima
	float ancho = 0.05 + 0.34 * (1.0 - s);
	float cola = smoothstep(frente - ancho, frente, d) * (1.0 - smoothstep(frente, frente + w, d));
	float filo = 1.0 - smoothstep(0.045, 0.045 + w, abs(d - frente + 0.045));
	float queda = 1.0 - smoothstep(0.55, 1.0, s);
	// celdas del suelo que se encienden cuando pasa la onda y se apagan a su aire
	vec4 c = panal(p / 0.42);
	float borde = 0.5 - max(abs(c.x), dot(abs(c.xy), vec2(0.5, APOTEMA)));
	float junta = 1.0 - smoothstep(0.035, 0.035 + fwidth(p.x) / 0.42 * 1.2, borde);
	float cd = hexa(c.zw * 0.42);
	float pasada = step(cd, frente) * step(cd, llega * 0.98);
	float suerte = azar(c.zw);
	float viva = pasada * (1.0 - smoothstep(0.18 + 0.45 * suerte, 0.40 + 0.58 * suerte, s));
	float luce = viva * mix(0.50, 0.16, clamp(cd / llega, 0.0, 1.0)) * (0.4 + 0.6 * fuerza);
	vec3 col = mix(vidrio, tinta, junta * 0.75);
	float alfa = max(luce, viva * junta * 0.62);
	// grietas del centro
	float rayo = min(abs(p.x + 0.06 * sin(p.y * 9.0)), abs(abs(p.x) * 0.5 - abs(p.y) * APOTEMA + 0.05 * sin(p.x * 11.0)));
	float grieta = (1.0 - smoothstep(0.012, 0.012 + w, rayo * (1.0 + d * 0.8))) * (1.0 - smoothstep(0.5, 1.25 * fuerza + 0.3, d)) * queda;
	col = mix(col, tinta, grieta);
	alfa = max(alfa, grieta * 0.85);
	col = mix(col, tinta * 1.5, cola);
	alfa = max(alfa, cola * 0.72 * queda);
	col = mix(col, canto, filo * queda);
	alfa = max(alfa, filo * 0.95 * queda);
	ALBEDO = col;
	ALPHA = clamp(alfa, 0.0, 0.95);
}
