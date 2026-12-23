shader_type spatial;
// Lo que la costura dibuja en el suelo, en metros. forma 0: un redondel tenido, con el lado hacia el que tira el hilo mas fuerte (y, con
// `trazos`, puntadas alrededor). forma 1: la linea de
// corte de la tijera, que se abre en una raja y se cose despues con cruces rojas.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float forma = 0.0;
uniform float medio = 2.8;        // metros del centro al borde de la malla
uniform float radio = 2.5;        // del corro, o medio largo del corte
uniform float trazos = 0.0;
uniform float lleno = 0.10;       // lo que se tine el redondel
uniform float nace = 1.0;         // 0..1: parte de las puntadas ya dadas
uniform float borra = 0.0;
uniform float tira = 0.0;         // 0..1: el hilo esta tenso...
uniform vec2 hacia = vec2(1.0, 0.0);   // ...hacia ese lado
uniform float abre = 0.0;         // 0..1: raja del corte
uniform float cose = 0.0;         // 0..1: cruces que la cierran
uniform vec3 color : source_color = vec3(0.82, 0.09, 0.15);
uniform vec3 fondo : source_color = vec3(0.16, 0.10, 0.13);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

// distancia a un palito de esa mitad de largo
float palito(vec2 p, float mitad) {
	return length(vec2(max(abs(p.x) - mitad, 0.0), p.y));
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * medio;
	float f = fwidth(p.x) + fwidth(p.y) + 0.001;
	vec3 c = color;
	float a = 0.0;
	if (forma < 0.5) {
		float r = length(p);
		float n = floor(6.2831853 * radio / 0.56 + 0.5);
		float g = (atan(p.y, p.x) / 6.2831853 + 0.5) * n;
		float k = floor(g);
		float largo = 6.2831853 * radio / n;
		float s = (fract(g) - 0.5) * largo;
		float junto = tira * smoothstep(0.80, 1.0, dot(p / max(r, 0.01), hacia));
		float gordo = 0.062 * (1.0 + 0.55 * junto) * (1.0 - borra);
		float d = palito(vec2(s, r - radio), largo * 0.29 * (1.0 - 0.6 * borra));
		float hay = step((k + 0.5) / n, nace) * trazos;
		float dentro = 1.0 - smoothstep(gordo - f, gordo, d);
		float borde = 1.0 - smoothstep(gordo + 0.028, gordo + 0.028 + f, d);
		float cabo = step(0.30, fract(s * 9.0 + (r - radio) * 7.0));
		c = mix(tinta, mix(color, vec3(1.0, 0.20, 0.17), junto) * mix(0.66, 1.0, cabo), dentro);
		float relleno = (1.0 - smoothstep(radio - f, radio, r)) * (lleno + 0.20 * junto) * nace * (1.0 - borra);
		a = max(borde * hay, 0.0);
		c = mix(color, c, step(0.02, a));
		a = max(a, relleno);
	} else {
		float u = p.x / radio;
		float ancho = 0.20 * abre * sqrt(max(0.0, 1.0 - u * u)) * (1.0 + 0.16 * sin(p.x * 17.0) * sin(p.x * 7.0 + 1.0)) * (1.0 - cose * 0.75);
		// antes del corte: rayas de patron, como las de un papel de costura
		float s = (fract(p.x / 0.46 + 0.5) - 0.5) * 0.46;
		float d = palito(vec2(s, p.y), 0.13);
		float raya = (1.0 - smoothstep(0.040, 0.040 + f, d)) * step(abs(u), nace) * (1.0 - step(0.02, abre));
		float raja = (1.0 - smoothstep(ancho, ancho + f, abs(p.y))) * step(abs(u), 1.0) * step(0.02, abre);
		float labio = (1.0 - smoothstep(ancho + 0.035, ancho + 0.035 + f, abs(p.y))) * step(abs(u), 1.0) * step(0.02, abre);
		c = mix(tinta, fondo, raja);
		a = max(max(raya, labio), 0.0);
		// las cruces, de una punta a la otra
		float k = floor(p.x / 0.44 + 0.5);
		vec2 q = vec2(p.x - k * 0.44, p.y);
		float hay = step((k * 0.44 / radio) * 0.5 + 0.5, cose * 1.05) * step(abs(k * 0.44), radio * 0.93) * step(0.001, cose);
		float x1 = palito(vec2(q.x + q.y, q.y - q.x) * 0.70711, 0.19);
		float x2 = palito(vec2(q.x - q.y, q.y + q.x) * 0.70711, 0.19);
		float x = min(x1, x2);
		float g = 0.042 * (1.0 - borra);
		float cruz = (1.0 - smoothstep(g, g + f, x)) * hay;
		float orla = (1.0 - smoothstep(g + 0.024, g + 0.024 + f, x)) * hay;
		c = mix(mix(c, tinta, orla), color, cruz);
		a = max(a, orla);
		a *= 1.0 - smoothstep(0.5, 1.0, borra);
	}
	ALBEDO = c;
	ALPHA = a;
}
