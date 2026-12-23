shader_type spatial;
// Charco sin fondo de la fruta Abismo: agua negra de borde vivo, ondas y un filo de luz. Con `bicho`, la sombra de la ballena nadando debajo.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float lado = 8.0;          // metros que mide el plano
uniform float radio = 2.5;
uniform float abre = 1.0;          // 0..1
uniform float borra = 0.0;
uniform float giro = 0.0;
uniform float hondo = 0.92;        // lo que tapa
uniform float bicho = 0.0;         // talla de la sombra, de 0 a 1
uniform float rumbo = 0.0;         // hacia donde nada
uniform float onda = 0.0;          // 0..1: una onda grande que lo recorre
uniform vec3 agua : source_color = vec3(0.028, 0.150, 0.190);
uniform vec3 clara : source_color = vec3(0.075, 0.34, 0.37);
uniform vec3 filo : source_color = vec3(0.50, 0.92, 0.76);
uniform vec3 tinta : source_color = vec3(0.012, 0.045, 0.060);

float ovalo(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

vec2 gira(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

// Silueta de la ballena vista desde arriba, de 9 m, con el morro hacia -y
float silueta(vec2 p) {
	p.x -= 0.34 * sin(p.y * 0.55 - TIME * 4.0) * smoothstep(-2.0, 4.5, p.y);
	float u = clamp((p.y + 4.4) / 8.2, 0.0, 1.0);
	float ancho = 1.32 * pow(max(sin(3.14159 * pow(u, 0.62)), 0.0), 0.72) + 0.12;
	float d = max(abs(p.x) - ancho, abs(p.y + 0.3) - 4.15);
	vec2 q = vec2(abs(p.x), p.y);
	d = min(d, ovalo(gira(q - vec2(2.05, -0.75), -0.72), vec2(1.45, 0.42)));
	d = min(d, ovalo(gira(q - vec2(0.95, 4.15), -0.42), vec2(1.15, 0.48)));
	return d;
}

void fragment() {
	vec2 p = (UV - 0.5) * lado;
	float r = length(p);
	float a = atan(p.y, p.x) + giro;
	float w = fwidth(r) + 0.003;
	float vivo = 1.0 + 0.045 * sin(a * 5.0 + TIME * 1.4) + 0.030 * sin(a * 8.0 - TIME * 2.1) + 0.020 * sin(a * 13.0 + TIME * 1.1);
	float R = radio * abre * vivo;
	float dentro = 1.0 - smoothstep(R - w, R, r);
	float fuera = 1.0 - smoothstep(R + 0.055, R + 0.055 + w, r);
	float cinta = 1.0 - smoothstep(0.045, 0.045 + w, abs(r - (R - 0.12)));
	vec3 c = bicho > 0.001 ? mix(agua, clara, 0.85) * 1.12 : agua;      // con la ballena debajo el agua clarea, para que se recorte
	// ondas que van hacia fuera
	float o = fract(r * 0.62 - TIME * 0.55);
	float ola = smoothstep(0.0, 0.03, o) * (1.0 - smoothstep(0.16, 0.19, o)) * smoothstep(0.10, 0.35, r / max(R, 0.01));
	c = mix(c, clara * (bicho > 0.001 ? 1.45 : 1.0), ola * 0.85);
	if (bicho > 0.001) {
		float d = silueta(gira(p, rumbo) / bicho) * bicho;
		c = mix(c, filo * 0.80, 1.0 - smoothstep(0.10, 0.10 + w, d));
		c = mix(c, tinta, 1.0 - smoothstep(0.0, w, d));
	}
	float golpea = 1.0 - smoothstep(0.10, 0.10 + w, abs(r - R * onda));
	c = mix(c, filo, golpea * step(0.001, onda) * (1.0 - onda));
	c = mix(c, filo, cinta);
	c = mix(tinta, c, dentro);
	ALBEDO = c;
	ALPHA = fuera * mix(1.0, hondo, dentro * (1.0 - cinta)) * (1.0 - borra) * step(0.01, abre);
}
