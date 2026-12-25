shader_type spatial;
// El agua del mar abierto, la misma para los tres mares: los colores vienen de su zona (CartaDatos). Opaca y sin luces.
// La orilla de las islas y la estela del barco son tiras que se tumban encima con este mismo sombreador: donde no hay espuma pintan justo el color del agua que tapan, y no hace falta nada transparente.
// COLOR.r: lo cerca que queda la orilla (1, en ella). estela: la tira sale de los puntos por los que ha pasado el barco.
// Lleva los colores de dos mares: donde se tocan (raya) se pasa de unos a otros. Y dibuja La Bisagra: las dos corrientes y sus remolinos. Las medidas u, v y las constantes son las de guiones/mar/bisagra.gd.
render_mode unshaded, shadows_disabled, fog_disabled;

const int PUNTOS = 32;
const float RIO = 84.0;
const float DIENTE = 84.0;
const float REMOLINO = 20.0;
const float CORRE = 11.0;
uniform sampler2D ondas : filter_linear_mipmap, repeat_enable;      // r trazos, g vetas, b red de espuma, a manchas
uniform vec3 hondo = vec3(0.35, 0.67, 0.80);
uniform vec3 medio = vec3(0.45, 0.78, 0.83);
uniform vec3 bajo = vec3(0.66, 0.90, 0.87);
uniform vec3 clara = vec3(0.90, 0.98, 0.95);
uniform vec3 veta = vec3(0.97, 0.83, 0.86);
uniform vec3 brillo = vec3(1.0, 0.95, 0.92);
uniform vec3 hondo_b = vec3(0.14, 0.42, 0.46);      // y los del mar que hay al otro lado de la raya
uniform vec3 medio_b = vec3(0.17, 0.48, 0.50);
uniform vec3 bajo_b = vec3(0.31, 0.65, 0.59);
uniform vec3 clara_b = vec3(0.77, 0.92, 0.82);
uniform vec3 veta_b = vec3(0.94, 0.63, 0.40);
uniform float fuerza_b = 0.62;
uniform vec4 raya = vec4(0.0);          // la raya es un arco: su centro (x, z), su radio y 1 si la hay. Dentro del arco, el otro mar
uniform vec4 bisagra = vec4(0.0);       // el paso: x, z, 1 si se ve desde aqui y 1 si se puede cruzar
uniform vec2 a_lo_largo = vec2(0.0278, 0.9996);
uniform vec3 aire = vec3(0.74, 0.90, 0.97);
uniform vec3 sol = vec3(-0.326, 0.848, 0.418);
uniform float fuerza = 0.5;             // de las vetas
uniform float corriente = 1.0;
uniform float espesor = 2600.0;
uniform float claro = 60.0;             // metros a los que el aire aun no se nota
uniform vec3 olas = vec3(0.20, 0.13, 0.07);     // lo que sube cada una de las tres
uniform float t = 0.0;                  // el reloj del mar: el mismo con el que se mece el barco (AguaMar.altura)
uniform float nublado = 0.0;            // con un chubasco encima, 1
uniform float estela = 0.0;
uniform vec4 rastro[PUNTOS];            // x, z, medio ancho y edad (0 recien hecho, 1 borrado)
uniform vec2 barco = vec2(0.0);         // donde flota: debajo, el agua va en sombra
varying vec3 sitio;
varying vec3 dato;                      // orilla; o de lado en la estela y su edad

float ola(vec2 p) {      // si se toca, tambien AguaMar.altura
	return olas.x * sin(dot(p, vec2(0.03927, -0.10472)) + t * 0.95) + olas.y * sin(dot(p, vec2(-0.15708, 0.24871)) + t * 1.45) + olas.z * sin(dot(p, vec2(0.40579, 0.26180)) + t * 2.10);
}

// Lo que falta hasta el centro del remolino mas cercano, en radios suyos; y en z, 1 si alli hay corriente
vec3 al_remolino(vec2 uv) {
	float c = clamp((floor(uv.y / DIENTE) + 0.5) * DIENTE, -2.5 * DIENTE, 2.5 * DIENTE);
	return vec3(uv.x, uv.y - c, REMOLINO) / REMOLINO;
}

vec2 medidas(vec2 p) {
	return vec2(raya.z - distance(p, raya.xy), dot(p - bisagra.xy, a_lo_largo));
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
	if (bisagra.z > 0.5) {      // los remolinos se hunden
		float k = max(0.0, 1.0 - length(al_remolino(medidas(w.xz)).xy) * 0.85);
		w.y -= 3.0 * k * k;
	}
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
	// de que mar es esta agua. En los remolinos se enroscan las dos
	vec2 uv = vec2(-9999.0);
	vec2 q = vec2(9.0);
	float otro = 0.0;
	if (raya.w > 0.5) {
		uv = medidas(p);
		float u = uv.x;
		if (bisagra.z > 0.5) {
			q = al_remolino(uv).xy;
			float gira = 5.0 * pow(max(0.0, 1.25 - length(q)), 1.4);
			u = mix(u, (cos(gira) * q.x + sin(gira) * q.y) * REMOLINO, step(length(q), 1.25));
		}
		float w = max(fwidth(uv.x), 1.2);
		otro = smoothstep(-w, w, u + (m.a - 0.5) * 9.0 * smoothstep(0.9, 1.4, length(q)));
	}
	vec3 hondo_ = mix(hondo, hondo_b, otro);
	vec3 medio_ = mix(medio, medio_b, otro);
	vec3 bajo_ = mix(bajo, bajo_b, otro);
	vec3 clara_ = mix(clara, clara_b, otro);
	vec3 veta_ = mix(veta, veta_b, otro);
	vec3 c = mix(hondo_, medio_, corta(m.a * 0.55 + g.a * 0.45 + lado * 0.24, 0.48));
	c = mix(c, bajo_, 0.38 * corta(m.a * 0.5 + f.a * 0.2 + 0.3 * g.a + lado * 0.32, 0.66));
	// vetas de corriente: una ancha y suave y, dentro, su hilo
	c = mix(c, veta_, mix(fuerza, fuerza_b, otro) * (0.42 * smoothstep(0.84, 0.90, g.g) + 0.75 * corta(g.g, 0.945) + 0.40 * corta(m.g, 0.965) * cerca));
	// trazos claros que pasan de largo: son los que dicen a cuanto se va
	c = mix(c, clara_, 0.80 * corta(f.r, 0.915) * cerca);
	c = mix(c, clara_, 0.55 * corta(m.r, 0.925) * (1.0 - smoothstep(300.0, 1400.0, d)));
	// centelleo bajo el sol
	vec3 h = reflect(v, normalize(vec3(-cuesta.x * 2.2 + (f.a - 0.5) * 0.10, 1.0, -cuesta.y * 2.2 + (f.r - 0.5) * 0.10)));
	float s = max(dot(normalize(vec3(h.x, h.y * 0.35, h.z)), normalize(vec3(sol.x, sol.y * 0.35, sol.z))), 0.0);
	c = mix(c, brillo, 0.85 * smoothstep(0.955, 0.985, s) * corta(f.r * 0.6 + f.b * 0.4, 0.73) * (1.0 - smoothstep(500.0, 2600.0, d)));
	if (bisagra.z > 0.5) {
		const vec3 ESPUMA = vec3(0.97, 1.0, 1.0);
		float a = abs(uv.x);
		float s = uv.x < 0.0 ? -1.0 : 1.0;
		float puntas = 1.0 - smoothstep(170.0, 300.0, abs(uv.y) + (g.a - 0.5) * 60.0);
		// las dos corrientes: trazos largos que corren cada uno hacia su lado
		float corre = uv.y + s * CORRE * t;
		vec4 h = texture(ondas, vec2(corre / 170.0, (uv.x + (m.a - 0.5) * 5.0 + (g.a - 0.5) * 16.0) / 62.0 + s * 0.21));      // sus trazos son largos en x: se tumban a lo largo
		vec4 l = texture(ondas, vec2(corre / 380.0 + 0.37, uv.x / 84.0));
		float rio = puntas * (1.0 - smoothstep(RIO - 14.0, RIO, a + (m.a - 0.5) * 22.0));
		c = mix(c, bajo_, 0.62 * rio);
		c = mix(c, veta_, 0.72 * rio * corta(l.g + (f.a - 0.5) * 0.05, 0.82));
		c = mix(c, clara_, 0.92 * rio * corta(h.r, 0.80));
		// y crestas en punta, una detras de otra, que dicen hacia donde
		float punta = fract((corre - s * abs(a - RIO * 0.52) * 0.85 + (m.a - 0.5) * 9.0) / 36.0);
		punta = s < 0.0 ? 1.0 - punta : punta;
		c = mix(c, ESPUMA, 0.92 * rio * smoothstep(0.80, 0.84, punta) * (1.0 - smoothstep(0.90, 0.99, punta)) * corta(m.b * 0.35 + f.b * 0.65 + 0.35 * smoothstep(8.0, 34.0, abs(a - RIO * 0.52)), 0.46) * step(abs(a - RIO * 0.52), 33.0));
		c = mix(c, ESPUMA, 0.85 * puntas * corta(m.b * 0.45 + f.b * 0.55, 0.52) * smoothstep(RIO - 15.0, RIO - 5.0, a) * (1.0 - smoothstep(RIO - 1.0, RIO + 7.0, a)));
		// la raya: donde se rozan, el agua rompe. Cerrada, rompe entera y sale hacia los dos lados
		float hueco = smoothstep(1.0, 1.5, length(q));
		float roza = 1.0 - smoothstep(1.5, 7.0, a + (f.b - 0.5) * 8.0);
		c = mix(c, ESPUMA, puntas * hueco * roza * corta(m.b * 0.35 + f.b * 0.65, 0.42) * 0.9);
		if (bisagra.w < 0.5) {
			float rompe = fract(a / 13.0 - t * 0.75 + (m.a - 0.5) * 0.9);
			float muro = puntas * (1.0 - smoothstep(20.0, 48.0, a));
			c = mix(c, clara_, 0.55 * muro);
			c = mix(c, ESPUMA, muro * smoothstep(0.35, 0.50, rompe) * (1.0 - smoothstep(0.86, 0.98, rompe)) * corta(f.b * 0.6 + m.b * 0.4, 0.24));
		}
		// los remolinos: embudo oscuro con tres brazos de espuma que se tragan el agua
		float r = length(q);
		float dentro = 1.0 - smoothstep(1.05, 1.30, r + (f.a - 0.5) * 0.22);
		if (dentro > 0.0) {
			float brazo = fract(atan(q.y, q.x) / TAU * 3.0 - log2(max(r, 0.04)) * 0.85 + t * 0.62);
			c = mix(c, mix(medio_, hondo_ * 0.72, 1.0 - smoothstep(0.12, 0.85, r)), dentro * 0.88);
			c = mix(c, bajo_, dentro * 0.6 * smoothstep(0.05, 0.12, brazo) * (1.0 - smoothstep(0.40, 0.48, brazo)));
			c = mix(c, ESPUMA, dentro * smoothstep(0.48, 0.55, brazo) * (1.0 - smoothstep(0.78, 0.90, brazo)) * smoothstep(0.10, 0.22, r) * step(f.b * 0.5, 0.80 - 0.30 * r));
			c = mix(c, ESPUMA, dentro * 0.9 * smoothstep(0.92, 1.0, r) * corta(f.b * 0.55 + m.b * 0.45, 0.36));
		}
	}
	// la orilla: se aclara, con dos rayas de espuma que llegan a ella
	if (dato.x > 0.0) {
		float o = dato.x + (f.a - 0.5) * 0.10;
		c = mix(c, bajo_, smoothstep(0.0, 0.55, dato.x));
		c = mix(c, clara_, 0.65 * smoothstep(0.55, 1.0, dato.x));
		float onda = fract(o * 2.6 - t * 0.10);
		c = mix(c, vec3(0.97, 1.0, 1.0), 0.85 * smoothstep(0.80, 0.84, onda) * (1.0 - smoothstep(0.93, 0.97, onda)) * smoothstep(0.18, 0.5, dato.x));
		c = mix(c, vec3(0.97, 1.0, 1.0), smoothstep(0.86, 0.90, o + 0.05 * sin(t * 0.8 + p.x * 0.10)));
	}
	// la estela: pegada al casco, espuma entera; detras, dos brazos que se abren y se deshacen, y en medio el agua batida
	if (estela > 0.5) {
		float a = abs(dato.y);
		float e = dato.z;
		float roto = f.b * 0.85 + m.b * 0.15;
		float brazo = smoothstep(0.58, 0.82, a) * (1.0 - smoothstep(0.86, 1.0, a)) * (1.15 - 1.05 * e);
		float dentro = (1.0 - smoothstep(0.05, 0.50, a)) * (1.0 - 3.4 * e);
		float deshecho = max(brazo, dentro) - roto * 0.80;
		float hay = 1.0 - smoothstep(0.90, 1.0, max(a, e));
		c = mix(c, bajo_, 0.60 * corta(deshecho, -0.16) * hay);
		c = mix(c, vec3(0.97, 1.0, 1.0), corta(deshecho, 0.06) * hay);
	}
	if (nublado > 0.0) {      // mas oscura y, de cerca, un redondel que se abre por cada goteron
		c *= mix(vec3(1.0), vec3(0.70, 0.77, 0.88), nublado);
		vec2 b = p / 1.6;
		vec2 i = floor(b);
		vec2 azar = fract(sin(vec2(dot(i, vec2(12.71, 31.17)), dot(i, vec2(26.95, 18.33)))) * 4375.85);
		float abre = fract(t * 1.25 + azar.x * 7.0 + azar.y * 3.0);
		float aro = abs(length(b - i - 0.5 - (azar - 0.5) * 0.45) - 0.04 - abre * 0.25);
		c = mix(c, clara_, nublado * 0.85 * (1.0 - smoothstep(0.015, 0.045, aro)) * (1.0 - abre) * (1.0 - smoothstep(16.0, 52.0, d)));
	}
	c *= 1.0 - 0.16 * (1.0 - smoothstep(0.8, 3.6, length(p - barco))) * step(estela, 0.5);
	ALBEDO = mix(c, aire, 1.0 - exp(-max(d - claro, 0.0) / espesor * 1.25));
}
