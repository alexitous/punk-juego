shader_type spatial;
// Lo que la costura dibuja en el suelo, en metros. forma 0: un redondel tenido, con el lado hacia el que tira el hilo mas fuerte (y, con
// `trazos`, puntadas alrededor). forma 1: la raja que deja la tijera,
// que se cierra segun la cosen.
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
uniform float cose = 0.0;         // 0..1: ya la han cosido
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
		float ancho = 0.20 * abre * sqrt(max(0.0, 1.0 - u * u)) * (1.0 + 0.16 * sin(p.x * 17.0) * sin(p.x * 7.0 + 1.0)) * (1.0 - cose * 0.80);
		float raja = (1.0 - smoothstep(ancho, ancho + f, abs(p.y))) * step(abs(u), 1.0);
		float labio = (1.0 - smoothstep(ancho + 0.035, ancho + 0.035 + f, abs(p.y))) * step(abs(u), 1.0);
		c = mix(tinta, fondo, raja);
		a = labio * step(0.02, abre) * (1.0 - smoothstep(0.4, 1.0, borra));
	}
	ALBEDO = c;
	ALPHA = a;
}
