shader_type spatial;
// Camino del muro lanzado: hasta donde llega, arcos que se llenan con la carga y, cuando ha pasado, los surcos que deja.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform float curva = 5.0;
uniform float medio = 2.3;       // medio ancho
uniform float largo = 14.0;
uniform float carga = 0.0;       // 0..1
uniform float avance = 0.0;      // metros recorridos
uniform float nace = 1.0;
uniform float rompe = 0.0;
uniform vec3 huella : source_color = vec3(0.06, 0.42, 0.39);
uniform vec3 miel : source_color = vec3(0.80, 0.36, 0.03);
varying vec2 punto;

void vertex() {
	punto = VERTEX.xz;
}

void fragment() {
	float x = abs(punto.x);
	// distancia por delante de donde sale el muro, siguiendo su curva
	float z = punto.y - (sqrt(max(0.0, curva * curva - x * x)) - curva);
	float wx = fwidth(x) * 1.2;
	float wz = fwidth(z) * 1.2;
	float orilla = smoothstep(medio - 0.11 - wx, medio - 0.11, x);
	float q = (fract(z / 1.75) - 0.5) * 1.75;
	float ancho = 0.15 * smoothstep(medio, 0.1, x) + 0.05;
	float arco = smoothstep(ancho + wz, ancho, abs(q)) * step(x, medio * 0.74);
	float fin = smoothstep(0.11 + wz, 0.11, abs(z - largo + 0.11));
	float lleno = step(z, carga * largo);
	float a = max(max(orilla * 0.80, arco * mix(0.34, 0.85, lleno)), max(fin * 0.85, 0.08 + 0.12 * lleno));
	vec3 c = mix(huella, miel, lleno);
	// surcos: rayas a lo largo que se borran poco a poco detras del muro
	float detras = step(z, avance) * step(0.001, avance);
	float raya = fract(sin(floor((punto.x + medio) * 11.0) * 78.233) * 43758.5453);
	float surco = step(0.45, raya) * (0.25 + 0.45 * raya) * exp(-(avance - z) * 0.16);
	a = mix(a, max(surco, orilla * 0.7 * exp(-(avance - z) * 0.16)), detras);
	ALBEDO = c;
	ALPHA = clamp(a * step(0.0, z) * step(z, largo) * step(x, medio) * nace * (1.0 - rompe), 0.0, 1.0);
}
