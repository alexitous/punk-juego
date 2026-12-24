// Crateres dibujados en un suelo que sigue plano y en y = 0: el rayo de la camara baja por una lamina de alturas (sombreadores/heridas_crater.png)
// y lo que encuentra, tierra o losas levantadas, se pinta en ese pixel. Lo incluye villa_suelo_roto.gdshader, que solo lleva el suelo de un barrio con crateres.
//   Crater k = busca_crater(mundo, ojo, pixel);  k.sitio: donde hay que mirar el suelo de verdad; despues, pinta_crater(c, k, ...)

const int CRATERES_MAX = 8;            // como Heridas.CRATERES
const float ABARCA = 1.75;             // medio lado de cada lamina, en radios: ANCHO en pruebas/pinta_heridas.py
const float TINTA_LEJOS = 0.10;        // LEJOS en pruebas/pinta_heridas.py
const vec3 AL_SOL = vec3(-0.3263, 0.8480, 0.4176);

uniform int crateres = 0;
uniform vec4 crater[8];                // x, z, radio y lamina si el suelo es de piedra (0 rajada, 1 mediana, 2 grande)
uniform vec4 crater_que[8];            // hondura, lo que se levanta el borde, y coseno y seno de su giro
uniform sampler2D laminas : filter_linear_mipmap, repeat_disable;
uniform sampler2D tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

struct Crater {
	vec2 sitio;        // en el mundo, corrido por el relieve
	vec2 q;            // en radios desde el centro, sin girar
	vec4 que;          // altura (-1 a 1), distancia a la tinta en metros, de que es, fuerza de la tinta
	float radio;       // 0, aqui no hay ninguno
	float luz;         // 1 al sol, 0 en sombra
	float corte;       // 1 en el costado de una losa o de un terron
};

vec4 lee_lamina(vec2 q, float cual, float nivel) {
	vec2 uv = clamp(q / (2.0 * ABARCA) + 0.5, 0.004, 0.996);
	return textureLod(laminas, (uv + vec2(mod(cual, 2.0), floor(cual * 0.5))) * 0.5, nivel);
}

Crater busca_crater(vec2 p, vec3 ojo, float pixel, float piedra) {
	Crater k;
	k.sitio = p;
	k.q = vec2(9.0);
	k.que = vec4(0.0, 9.0, 0.75, 0.0);
	k.radio = 0.0;
	k.luz = 1.0;
	k.corte = 0.0;
	vec3 d = vec3(p.x, 0.0, p.y) - ojo;
	vec2 ritmo = d.xz / max(-d.y, 0.05);      // lo que avanza el rayo por metro que baja
	float largo = length(ritmo);
	ritmo *= min(1.0, 4.5 / max(largo, 1e-3));
	float mejor = 1.0;
	for (int i = 0; i < crateres; i++) {
		vec4 s = crater[i];
		vec2 e = p - s.xy;
		float r = s.z;
		float dentro = dot(e, e) / (r * r * ABARCA * ABARCA);
		if (dentro > 1.15 || dentro > mejor * 1.15) {
			continue;
		}
		vec4 que = crater_que[i];
		mat2 g = mat2(vec2(que.z, -que.w), vec2(que.w, que.z));
		float cual = piedra > 0.5 ? s.w : 3.0;
		float nivel = clamp(log2(pixel * 512.0 / (r * 2.0 * ABARCA) + 1e-4), 0.0, 5.0);
		// de lo mas alto del borde hasta el fondo
		vec2 q0 = g * (e / r);
		vec2 paso = g * (ritmo / r);
		float arriba = que.y;
		float abajo = -que.x;
		// a pasos iguales hasta quedar por debajo de lo dibujado, y despues partiendo por la mitad
		float alto = arriba;
		float bajo = abajo;
		for (int n = 1; n <= 10; n++) {
			float h = mix(arriba, abajo, float(n) / 10.0);
			float m = lee_lamina(q0 - paso * h, cual, nivel).r * 2.0 - 1.0;
			if ((m < 0.0 ? m * que.x : m * que.y) >= h) {
				bajo = h;
				break;
			}
			alto = h;
		}
		for (int n = 0; n < 5; n++) {
			float h = 0.5 * (alto + bajo);
			float m = lee_lamina(q0 - paso * h, cual, nivel).r * 2.0 - 1.0;
			if ((m < 0.0 ? m * que.x : m * que.y) >= h) {
				bajo = h;
			} else {
				alto = h;
			}
		}
		float fin = bajo;
		vec2 q = q0 - paso * fin;
		vec4 l = lee_lamina(q, cual, nivel);
		if (dot(q, q) > ABARCA * ABARCA) {
			continue;
		}
		mejor = dentro;
		k.q = q;
		k.radio = r;
		k.sitio = p - ritmo * fin;
		k.que = vec4(l.r * 2.0 - 1.0, l.g * TINTA_LEJOS * r, l.b, l.a);
		// si un poco mas adelante sigue subiendo, esto es el costado de lo que hay detras: ahi la tinta solo va en el canto de arriba
		vec4 tras = lee_lamina(q + normalize(paso + vec2(1e-5)) * 0.017, cual, nivel);
		float sube = tras.r * 2.0 - 1.0;
		sube = (sube < 0.0 ? sube * que.x : sube * que.y) - fin;
		k.corte = smoothstep(0.012, 0.022, sube - pixel * 0.5);
		if (k.corte > 0.0) {
			k.que.y = mix(k.que.y, max(sube - 0.012, 0.0) * 0.8, k.corte);
			k.que.z = tras.b;
			k.que.w = mix(k.que.w, 0.8, k.corte);
		}
		// dos tonos: si hacia el sol el terreno sube, esta cara le da la espalda
		vec2 rumbo = g * normalize(AL_SOL.xz);
		float a = lee_lamina(q + rumbo * 0.05, cual, nivel).r - l.r;
		float b = lee_lamina(q + rumbo * 0.15, cual, nivel).r - l.r;
		k.luz = 1.0 - max(smoothstep(0.030, 0.055, a), smoothstep(0.16, 0.22, b));
		k.luz += 0.35 * smoothstep(0.03, 0.06, -a);
	}
	return k;
}

// c: color del suelo sano en k.sitio, sin la luz horneada. Devuelve el del crater
vec3 pinta_crater(vec3 c, Crater k, vec2 dx, vec2 dy, float pixel, float piedra) {
	if (k.radio <= 0.0) {
		return c;
	}
	float rho = length(k.q);
	// tierra removida: la del camino, mas oscura y con la humedad en manchas
	vec3 t = textureGrad(tierra, k.sitio / 5.0, dx / 5.0, dy / 5.0).rgb;
	float hondo = clamp(-k.que.x, 0.0, 1.0);
	t *= mix(vec3(0.80, 0.68, 0.62), vec3(0.62, 0.50, 0.50), smoothstep(0.55, 0.62, hondo + 0.25 * (t.g - 0.75)));
	float es_tierra = 1.0 - smoothstep(0.20, 0.40, k.que.z);
	vec3 r = mix(c * mix(vec3(1.0), vec3(0.94, 0.92, 0.95), step(k.que.z, 0.74) + step(0.76, k.que.z)), t, es_tierra);
	r = mix(r, mix(vec3(0.80, 0.79, 0.86), t, es_tierra), k.corte);
	r *= mix(vec3(0.60, 0.56, 0.74), vec3(1.0), min(k.luz, 1.0) * (1.0 - 0.72 * k.corte)) * (1.0 + 0.10 * max(k.luz - 1.0, 0.0));
	// polvo alrededor, a manchas
	float sucio = 1.0 - smoothstep(1.05, 1.60, rho + 0.9 * (t.g - 0.78));
	r *= mix(vec3(1.0), vec3(0.90, 0.865, 0.88), sucio * (1.0 - es_tierra));
	// tinta
	float gordo = (0.010 + 0.0032 * k.radio) * k.que.w;
	float raya = (1.0 - smoothstep(gordo - pixel * 0.5, gordo + pixel * 0.9, k.que.y)) * smoothstep(0.02, 0.10, k.que.w);
	return mix(r, r * vec3(0.30, 0.25, 0.38), raya * 0.92);
}
