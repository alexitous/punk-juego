shader_type spatial;
// Marcas en el suelo de la fruta Verbena. modo 0: abanico a rayas por donde saldra el confeti; 1: charco de nata con fideos de colores; 2: corro de banderines.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform int modo = 1;
uniform float lado = 6.0;          // metros que mide el plano
uniform float radio = 2.3;
uniform float medio = 0.42;        // radianes a cada lado, en el abanico
uniform float abre = 1.0;
uniform float borra = 0.0;
uniform float semilla = 0.0;
uniform vec3 magenta : source_color = vec3(0.86, 0.15, 0.47);
uniform vec3 amarillo : source_color = vec3(1.0, 0.80, 0.18);
uniform vec3 turquesa : source_color = vec3(0.10, 0.64, 0.66);
uniform vec3 nata : source_color = vec3(1.0, 0.80, 0.85);
uniform vec3 nata_osc : source_color = vec3(0.93, 0.56, 0.69);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * lado;
	float r = length(p);
	float w = fwidth(r) + 0.002;
	vec3 c = tinta;
	float alfa = 0.0;
	if (modo == 0) {
		// el vertice esta en el centro del plano y se abre hacia +Z
		float a = atan(p.x, p.y);
		float llega = radio * abre;
		float lejos = max(r - llega, (abs(a) - medio) * r);
		float dentro = 1.0 - smoothstep(-w, 0.0, lejos);
		float borde = smoothstep(-0.075 - w, -0.075, lejos);
		float raya = step(0.5, fract(r * 1.1 - TIME * 1.6));
		c = mix(mix(amarillo, magenta, raya), tinta, borde);
		alfa = dentro * mix(0.42, 0.95, borde) * smoothstep(0.25, 0.6, r);
	} else if (modo == 1) {
		float a = atan(p.y, p.x);
		// lobulos gordos, como apretada con una manga
		float onda = abs(sin(a * 6.5 + semilla * 6.0)) * 0.13 + abs(sin(a * 2.5 + semilla * 11.0)) * 0.12;
		float borde = radio * abre * (0.80 + onda) * (1.0 - 0.75 * borra);
		float d = r - borde;
		alfa = 1.0 - smoothstep(-w, 0.0, d);
		c = mix(nata, nata_osc, smoothstep(-0.26 - w, -0.26, d));
		// remolino de cuchara
		float vuelta = fract(a / TAU + r * 0.85 + semilla);
		c = mix(c, nata_osc, step(vuelta, 0.13) * step(d, -0.36) * step(0.18, r));
		c = mix(c, vec3(1.0, 0.95, 0.94), step(abs(vuelta - 0.33), 0.055) * step(d, -0.40) * step(0.22, r));
		// fideos de colores
		vec2 g = p * 2.1 + semilla * 7.0;
		vec2 cual = floor(g);
		float h = azar(cual);
		float giro = azar(cual + 3.7) * TAU;
		vec2 q = fract(g) - 0.5 - 0.22 * (vec2(azar(cual + 1.3), azar(cual + 2.1)) - 0.5);
		q = vec2(q.x * cos(giro) + q.y * sin(giro), q.y * cos(giro) - q.x * sin(giro));
		float fideo = length(vec2(max(abs(q.x) - 0.17, 0.0), q.y)) - 0.075;
		vec3 tono = h < 0.33 ? magenta : (h < 0.66 ? amarillo : turquesa);
		float hay = step(0.42, azar(cual + 9.1)) * step(d, -0.30);
		c = mix(c, tinta, hay * (1.0 - smoothstep(0.045, 0.045 + w * 2.1, fideo)));
		c = mix(c, tono, hay * (1.0 - smoothstep(0.0, w * 2.1, fideo)));
		c = mix(c, tinta, smoothstep(-0.062 - w, -0.062, d));
	} else {
		// cuerda en redondo con banderines hacia dentro
		float a = atan(p.y, p.x) / TAU + 0.5;
		float n = 11.0;
		float k = a * n;
		float x = abs(fract(k) - 0.5) * 2.0;
		float R = radio * abre;
		float hondo = (R - r) / (0.46 * radio);
		float d = max(x + hondo - 0.96, -hondo);
		float esc = 0.46 * radio;
		float cuerda = abs(r - R) - 0.016;
		float banda = 1.0 - smoothstep(0.0, w / esc, d);
		float fuera = max(banda, 1.0 - smoothstep(0.0, w * 0.6, cuerda));
		float t = mod(floor(k), 3.0);
		vec3 tono = t < 0.5 ? magenta : (t < 1.5 ? amarillo : turquesa);
		c = mix(tinta, tono, 1.0 - smoothstep(-0.075 - w / esc, -0.075, d));
		alfa = fuera;
		// sombra de lo que cuelga
		float s = 1.0 - smoothstep(radio * 0.42 - w, radio * 0.42, r);
		c = mix(c, tinta, s * (1.0 - fuera));
		alfa = max(alfa, s * 0.26);
	}
	ALBEDO = c;
	ALPHA = alfa * (modo == 1 ? 1.0 - smoothstep(0.7, 1.0, borra) : 1.0 - borra);
}
