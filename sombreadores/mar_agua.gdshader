shader_type spatial;
// El agua del mar abierto, la misma para los tres mares: los colores vienen de su zona (CartaDatos). Opaca y sin luces.
// La orilla de las islas y la estela del barco son tiras que se tumban encima con este mismo sombreador: donde no hay espuma pintan justo el color del agua que tapan, y no hace falta nada transparente.
// COLOR.r: lo cerca que queda la orilla (1, en ella). estela: la tira sale de los puntos por los que ha pasado el barco.
render_mode unshaded, shadows_disabled, fog_disabled;

const int PUNTOS = 32;
uniform sampler2D ondas : filter_linear_mipmap, repeat_enable;      // r trazos, g vetas, b red de espuma, a manchas
uniform vec3 hondo = vec3(0.35, 0.67, 0.80);
uniform vec3 medio = vec3(0.45, 0.78, 0.83);
uniform vec3 bajo = vec3(0.66, 0.90, 0.87);
uniform vec3 clara = vec3(0.90, 0.98, 0.95);
uniform vec3 veta = vec3(0.97, 0.83, 0.86);
uniform vec3 brillo = vec3(1.0, 0.95, 0.92);
uniform vec3 aire = vec3(0.74, 0.90, 0.97);
uniform vec3 sol = vec3(-0.326, 0.848, 0.418);
uniform float fuerza = 0.5;             // de las vetas
uniform float corriente = 1.0;
uniform float espesor = 2600.0;
uniform vec3 olas = vec3(0.20, 0.13, 0.07);     // lo que sube cada una de las tres
uniform float t = 0.0;                  // el reloj del mar: el mismo con el que se mece el barco (AguaMar.altura)
uniform float estela = 0.0;
uniform vec4 rastro[PUNTOS];            // x, z, medio ancho y edad (0 recien hecho, 1 borrado)
uniform vec2 barco = vec2(0.0);         // donde flota: debajo, el agua va en sombra
varying vec3 sitio;
varying vec3 dato;                      // orilla; o de lado en la estela y su edad

float ola(vec2 p) {      // si se toca, tambien AguaMar.altura
	return olas.x * sin(dot(p, vec2(0.03927, -0.10472)) + t * 0.95) + olas.y * sin(dot(p, vec2(-0.15708, 0.24871)) + t * 1.45) + olas.z * sin(dot(p, vec2(0.40579, 0.26180)) + t * 2.10);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dato = vec3(COLOR.r, 0.0, 0.0);
	float encima = COLOR.g;
	if (estela > 0.5) {
		int i = int(UV.y + 0.5);
		vec4 r = rastro[i];
		vec2 va = rastro[max(i - 1, 0)].xy - rastro[min(i + 1, PUNTOS - 1)].xy;
		va = normalize(va + vec2(1e-4, 0.0));
		w = vec3(r.x - va.y * UV.x * r.z, 0.0, r.y + va.x * UV.x * r.z);
		dato = vec3(0.0, UV.x, r.w);
		encima = 1.0;
	}
	float d = distance(w.xz, CAMERA_POSITION_WORLD.xz);
	w.y += ola(w.xz) * (1.0 - smoothstep(120.0, 420.0, d));
	sitio = w;
	// las tiras, un poco mas cerca del ojo por su misma linea: no cambian de sitio en la pantalla y no parpadean con el agua de debajo
	w = mix(w, CAMERA_POSITION_WORLD, encima * 0.004);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

// Corta el dibujo por ahi, con el borde limpio se mire de cerca o de lejos
float corta(float x, float por) {
	float w = max(fwidth(x) * 0.8, 0.016);
	return smoothstep(por - w, por + w, x);
}

void fragment() {
	vec2 p = sitio.xz;
	vec3 v = sitio - CAMERA_POSITION_WORLD;
	float d = length(v);
	v /= d;
	float cerca = 1.0 - smoothstep(70.0, 420.0, d);
	vec4 g = texture(ondas, p / 240.0 + vec2(0.0011, 0.0007) * t * corriente);
	vec4 m = texture(ondas, p / 48.0 + (g.ar - 0.5) * 0.16 + vec2(-0.006, 0.010) * t);
	vec4 f = texture(ondas, p / 16.0 + (m.ar - 0.5) * 0.07 + vec2(0.016, -0.010) * t);
	// la cuesta de las olas: la cara que mira al sol, mas clara
	vec3 k = olas * vec3(cos(dot(p, vec2(0.03927, -0.10472)) + t * 0.95), cos(dot(p, vec2(-0.15708, 0.24871)) + t * 1.45), cos(dot(p, vec2(0.40579, 0.26180)) + t * 2.10));
	vec2 cuesta = k.x * vec2(0.03927, -0.10472) + k.y * vec2(-0.15708, 0.24871) + k.z * vec2(0.40579, 0.26180);
	float lado = dot(cuesta, vec2(0.615, -0.789)) * 14.0 * cerca;
	vec3 c = mix(hondo, medio, corta(m.a * 0.55 + g.a * 0.45 + lado * 0.24, 0.48));
	c = mix(c, bajo, 0.38 * corta(m.a * 0.5 + f.a * 0.2 + 0.3 * g.a + lado * 0.32, 0.66));
	// vetas de corriente: una ancha y suave y, dentro, su hilo
	c = mix(c, veta, fuerza * (0.42 * smoothstep(0.84, 0.90, g.g) + 0.75 * corta(g.g, 0.945) + 0.40 * corta(m.g, 0.965) * cerca));
	// trazos claros que pasan de largo: son los que dicen a cuanto se va
	c = mix(c, clara, 0.80 * corta(f.r, 0.915) * cerca);
	c = mix(c, clara, 0.55 * corta(m.r, 0.925) * (1.0 - smoothstep(300.0, 1400.0, d)));
	// centelleo bajo el sol
	vec3 h = reflect(v, normalize(vec3(-cuesta.x * 2.2 + (f.a - 0.5) * 0.10, 1.0, -cuesta.y * 2.2 + (f.r - 0.5) * 0.10)));
	float s = max(dot(normalize(vec3(h.x, h.y * 0.35, h.z)), normalize(vec3(sol.x, sol.y * 0.35, sol.z))), 0.0);
	c = mix(c, brillo, 0.85 * smoothstep(0.955, 0.985, s) * corta(f.r * 0.6 + f.b * 0.4, 0.73) * (1.0 - smoothstep(500.0, 2600.0, d)));
	// la orilla: se aclara, con dos rayas de espuma que llegan a ella
	if (dato.x > 0.0) {
		float o = dato.x + (f.a - 0.5) * 0.10;
		c = mix(c, bajo, smoothstep(0.0, 0.55, dato.x));
		c = mix(c, clara, 0.65 * smoothstep(0.55, 1.0, dato.x));
		float onda = fract(o * 2.6 - t * 0.10);
		c = mix(c, vec3(0.97, 1.0, 1.0), 0.85 * smoothstep(0.80, 0.84, onda) * (1.0 - smoothstep(0.93, 0.97, onda)) * smoothstep(0.18, 0.5, dato.x));
		c = mix(c, vec3(0.97, 1.0, 1.0), smoothstep(0.86, 0.90, o + 0.05 * sin(t * 0.8 + p.x * 0.10)));
	}
	// la estela: pegada al casco, espuma entera; detras, dos brazos que se abren y se deshacen, y en medio el agua batida
	if (estela > 0.5) {
		float a = abs(dato.y);
		float e = dato.z;
		float roto = f.b * 0.65 + m.b * 0.35;
		float brazo = smoothstep(0.58, 0.82, a) * (1.0 - smoothstep(0.86, 1.0, a)) * (1.15 - 1.05 * e);
		float dentro = (1.0 - smoothstep(0.05, 0.50, a)) * (1.0 - 3.4 * e);
		float q = max(brazo, dentro) - roto * 0.80;
		float hay = 1.0 - smoothstep(0.90, 1.0, max(a, e));
		c = mix(c, bajo, 0.60 * corta(q, -0.16) * hay);
		c = mix(c, vec3(0.97, 1.0, 1.0), corta(q, 0.06) * hay);
	}
	c *= 1.0 - 0.16 * (1.0 - smoothstep(0.8, 3.6, length(p - barco))) * step(estela, 0.5);
	ALBEDO = mix(c, aire, 1.0 - exp(-max(d - 60.0, 0.0) / espesor * 1.25));
}
