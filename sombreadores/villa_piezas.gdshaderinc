// Lo que se rompe salta en sus piezas: vuelan hacia donde iba el golpe, dan la vuelta en el aire, botan una vez y se quedan tumbadas en el suelo.
// Aqui no hay nada guardado de un cuadro a otro: donde esta cada pieza sale de cuanto hace que se rompio su objeto. Los datos los pone Destrozos.
uniform highp sampler2D piezas : filter_nearest, repeat_disable;   // dos puntos por pieza: centro y objeto; su eje mas corto y la mitad de lo que mide en el
uniform highp sampler2D rotos : filter_nearest, repeat_disable;    // dos por objeto: cuando se rompio (0, entero) y el empujon; centro (x, z), de que es, y cuando empezo a recomponerse (0, no)
uniform highp float reloj = 0.0;

const int PIEZAS_ANCHO = 512;
const float REHACE = 0.9;       // segundos que tarda en recomponerse a la vista. El mismo que en Destrozos

// Casas que se caen enteras (de que es: 8). Tiemblan inclinandose, cede la planta baja y lo de arriba baja casi a plomo, cada pieza a su sitio del monton. Las mismas
// cuentas que `pose` en /root/punk-escenario/derrumbe.py, y los mismos segundos que en Derrumbes. Cada pieza tiene dos fichas, `cuantas` puestos aparte:
// centro, objeto, cuantas, lo que tarda en salir, su sol y su oclusion en la ruina; y donde acaba, en que parte de la caida empieza a volcar y su giro
const int CASA = 8;
const float CASA_TIEMBLA = 0.85;
const float CASA_FIN = 2.35;
const float CASA_LLEGA = 0.98;       // segundos tras ceder que siguen con sus boquetes: luego los tapa el polvo
const float CASA_REHACE = 1.8;
const float CASA_PESO = 11.0;
const float CASA_INCLINA = 0.60;     // metros a CASA_ALTO de alto
const float CASA_ALTO = 9.0;
const float CASA_ESCONDE = 16.0;     // lo que no se ve con la casa en pie va encogido estas veces...
const float CASA_HUNDE = 1.5;        // ...y a estos metros bajo el suelo
const vec3 CASA_SOL = vec3(-0.3263, 0.8480, 0.4176);

highp float pieza_azar(highp float n) {
	return fract(sin(n * 12.9898 + 4.1) * 4375.85453);
}

highp vec3 pieza_gira(highp vec3 v, highp vec3 eje, highp float a) {
	return v * cos(a) + cross(eje, v) * sin(a) + eje * dot(eje, v) * (1.0 - cos(a));
}

highp vec4 pieza_ficha(int i) {
	return texelFetch(piezas, ivec2(i % PIEZAS_ANCHO, i / PIEZAS_ANCHO), 0);
}

// Un punto `p` con su normal, de la pieza `i` de una casa que se cae. suya: su sol y su oclusion ahora, y cuanto valen frente a las horneadas
void casa_cae(inout highp vec3 p, vec3 normal, int i, highp vec4 a, highp vec4 b, highp vec4 r, highp vec4 q, out vec3 suya) {
	int j = i + int(b.x + 0.5) * 2;
	highp vec4 f = pieza_ficha(j);
	highp vec4 g = pieza_ficha(j + 1);
	bool dentro = p.y < -0.5;
	if (dentro) {
		p = vec3(q.x, 0.0, q.y) + (p - vec3(q.x, -CASA_HUNDE, q.y)) * CASA_ESCONDE;
	}
	highp float t = min(reloj - r.x, CASA_FIN);
	if (q.w > 0.0) {      // vuelve por donde se fue
		highp float u = clamp((reloj - q.w) / CASA_REHACE, 0.0, 1.0);
		t = CASA_FIN * (1.0 - u * u * (3.0 - 2.0 * u));
	}
	highp float tc = clamp(t, 0.0, CASA_TIEMBLA + b.y);
	highp float k = clamp(tc / CASA_TIEMBLA, 0.0, 1.0);
	highp float alto = pow(clamp(p.y, 0.0, 20.0) / CASA_ALTO, 1.2);
	highp vec2 corre = r.yw * (CASA_INCLINA * k * k * alto) + vec2(-r.w, r.y) * (0.05 * k * sin(tc * 62.0) * alto);
	highp float dura = max(sqrt(2.0 * max(a.y - f.y, 0.0) / CASA_PESO), 0.3);
	highp float u = clamp((t - CASA_TIEMBLA - b.y) / dura, 0.0, 1.0);
	highp float v = smoothstep(f.w, 1.0, u);
	highp float seno = sqrt(max(1.0 - g.w * g.w, 0.0));
	highp vec3 eje = seno > 0.002 ? g.xyz / seno : vec3(0.0, 1.0, 0.0);
	highp float angulo = 2.0 * acos(clamp(g.w, -1.0, 1.0)) * v;
	highp vec3 c = vec3(mix(a.x, f.x, v), mix(a.y, f.y, u * u), mix(a.z, f.z, v));
	p = c + pieza_gira(p - a.xyz, eje, angulo);
	p.xz += corre * (1.0 - v);
	float cara = dot(pieza_gira(normal, eje, angulo), CASA_SOL);
	suya = vec3((0.5 + 0.5 * clamp(0.42 + 2.6 * cara, 0.0, 1.0)) * mix(1.0, b.z, v), mix(dentro ? 0.62 : 1.0, b.w, v), dentro ? 1.0 : smoothstep(0.0, 0.5, v));
}

// Las que se parten solas (de que es: 9): tiemblan igual, y cada pieza cae a plomo volcandose, se queda un momento tumbada y se hunde entre los escombros comunes (Montones).
// Las mismas cuentas que `pose` en /root/punk-escenario/edificios.py. Las dos fichas de una pieza: centro y objeto; hacia donde mira (x, z), lo que tarda en salir y a que
// altura para. Al acabar no queda nada suyo: todos sus puntos van al mismo sitio, bajo tierra
const int SOLA = 9;
const float SOLA_FIN = 3.6;
const float SOLA_QUIETA = 0.10;
const float SOLA_TARDA = 0.50;
const float SOLA_HUNDE = 1.9;

void sola_cae(inout highp vec3 p, vec3 normal, highp vec4 a, highp vec4 b, highp vec4 r, highp vec4 q, highp float num, out vec3 suya) {
	highp float t = clamp(reloj - r.x, 0.0, SOLA_FIN);
	if (q.w > 0.0) {      // vuelve por donde se fue
		highp float w = clamp((reloj - q.w) / CASA_REHACE, 0.0, 1.0);
		t = SOLA_FIN * (1.0 - w * w * (3.0 - 2.0 * w));
	}
	suya = vec3(1.0);
	if (t > SOLA_FIN - 0.01) {
		p = vec3(a.x, -30.0, a.z);
		return;
	}
	highp float tc = min(t, CASA_TIEMBLA + b.z);
	highp float k = clamp(tc / CASA_TIEMBLA, 0.0, 1.0);
	highp float alto = pow(clamp(p.y, 0.0, 20.0) / CASA_ALTO, 1.2);
	highp vec2 corre = r.yw * (CASA_INCLINA * k * k * alto) + vec2(-r.w, r.y) * (0.05 * k * sin(tc * 62.0) * alto);
	highp float n1 = pieza_azar(num);
	highp float n2 = pieza_azar(num + 17.3);
	highp float n3 = pieza_azar(num + 51.7);
	highp float cae = max(a.y - b.w, 0.0);
	highp float dura = clamp(sqrt(2.0 * cae / CASA_PESO), 0.3, 1.7);
	highp float u = clamp((t - CASA_TIEMBLA - b.z) / dura, 0.0, 1.0);
	highp float v = smoothstep(0.15, 1.0, u);
	bool de_lado = length(b.xy) > 0.1;
	highp vec2 f = normalize(de_lado ? b.xy : vec2(n1 - 0.5, n2 - 0.49));
	float g = n1 < 0.6 ? 1.0 : -1.0;
	highp float angulo = (de_lado ? g * (1.25 + 0.40 * n2) : (n3 - 0.5) * 1.1) * v;
	highp float vuelta = (n3 - 0.5) * 1.5 * v;
	highp vec3 eje = vec3(f.y, 0.0, -f.x);
	highp float s = smoothstep(0.0, 1.0, (t - CASA_TIEMBLA - b.z - dura - SOLA_QUIETA) / SOLA_TARDA);
	highp float abre = de_lado ? (g > 0.0 ? 0.16 : -0.26) * min(cae, 7.0) + g * 0.2 : 0.0;
	highp vec3 c = vec3(a.x + (f.x * abre + (n2 - 0.5) * 1.1) * v, a.y - cae * u * u - SOLA_HUNDE * s, a.z + (f.y * abre + (n3 - 0.5) * 1.1) * v);
	p = c + pieza_gira(pieza_gira(p - a.xyz, eje, angulo), vec3(0.0, 1.0, 0.0), vuelta) * (1.0 - 0.45 * s);
	p.xz += corre * (1.0 - v);
	float cara = dot(pieza_gira(pieza_gira(normal, eje, angulo), vec3(0.0, 1.0, 0.0), vuelta), CASA_SOL);
	suya = vec3(0.5 + 0.5 * clamp(0.42 + 2.6 * cara, 0.0, 1.0), mix(1.0, 0.85, v), smoothstep(0.0, 0.5, v));
}

// mueve `p`, que es un punto de la pieza `num`, a donde este ahora. 0, su objeto sigue entero; 1, esta suelta; 2, es de una casa en pie; 3, de una que tiembla o que cae,
// aun con sus heridas; 4, de una caida
int pieza_suelta(inout highp vec3 p, vec3 normal, highp float num, out vec3 suya) {
	suya = vec3(0.0);
	int i = int(num + 0.5) * 2;
	highp vec4 a = pieza_ficha(i);
	int o = int(a.w + 0.5) * 2;
	highp vec4 r = texelFetch(rotos, ivec2(o % PIEZAS_ANCHO, o / PIEZAS_ANCHO), 0);
	if (r.x <= 0.0) {
		return r.w > 0.5 ? 2 : 0;
	}
	highp vec4 b = pieza_ficha(i + 1);
	highp vec4 q = texelFetch(rotos, ivec2((o + 1) % PIEZAS_ANCHO, (o + 1) / PIEZAS_ANCHO), 0);
	bool seco = q.z < 16.0;
	int de = int(q.z + 0.5) % 16;
	if (de == CASA) {
		int como = p.y > -0.5 && reloj - r.x < CASA_TIEMBLA + CASA_LLEGA ? 3 : 4;
		casa_cae(p, normal, i, a, b, r, q, suya);
		return como;
	}
	if (de == SOLA) {
		int como = reloj - r.x < CASA_TIEMBLA + CASA_LLEGA ? 3 : 4;
		sola_cae(p, normal, a, b, r, q, num, suya);
		return como;
	}
	if (de == 7) {      // un gato: ya no esta
		p = vec3(a.x, -30.0, a.z);
		return 1;
	}
	highp float n1 = pieza_azar(num);
	highp float n2 = pieza_azar(num + 17.3);
	highp float n3 = pieza_azar(num + 51.7);
	bool ligera = (de == 2 || de == 5) && b.w < 0.06;      // tela y hojas: caen despacio
	highp float peso = ligera ? 5.5 : 16.0;
	highp float fuerte = length(r.yzw);
	highp vec3 v = r.yzw * mix(0.45, 1.2, n1);
	highp vec2 fuera = a.xz - q.xy;
	fuera = length(fuera) > 0.02 ? normalize(fuera) : vec2(cos(n1 * 6.28), sin(n1 * 6.28));
	v.xz += (fuera + (vec2(n2, n3) - 0.5) * 0.9) * (0.5 + 0.34 * fuerte * n2);
	v.y += 1.2 + (1.4 + 0.45 * fuerte) * n3;
	highp float suelo = b.w + 0.012 + 0.02 * n1;
	highp float cae = max(a.y - suelo, 0.0);
	highp float choca = sqrt(v.y * v.y + 2.0 * peso * cae);      // rapidez con que llega al suelo
	highp float t1 = (v.y + choca) / peso;
	highp float bota = choca * (ligera ? 0.0 : 0.30);
	highp float t2 = 2.0 * bota / peso;
	highp float fin = t1 + t2;
	highp float t = clamp(reloj - r.x, 0.0, fin);
	if (q.w > 0.0) {      // vuelve por donde se fue
		highp float u = clamp((reloj - q.w) / REHACE - 0.25 * n2, 0.0, 0.75) / 0.75;
		t = fin * (1.0 - u) * (1.0 - u);
	}
	highp vec3 c = a.xyz;
	c.xz += v.xz * min(t, t1) + v.xz * 0.45 * max(t - t1, 0.0);
	highp float u2 = t - t1;
	c.y = t < t1 ? a.y + v.y * t - 0.5 * peso * t * t : suelo + bota * u2 - 0.5 * peso * u2 * u2;
	// acaba con su lado mas corto hacia arriba, tras las vueltas que le de tiempo a dar
	highp float s = t / max(fin, 0.001);
	s = 1.0 - (1.0 - s) * (1.0 - s);
	highp vec3 lado = vec3(b.z, 0.0, -b.x);
	lado = length(lado) > 0.03 ? -normalize(lado) : vec3(cos(n2 * 6.28), 0.0, sin(n2 * 6.28));
	highp float gira = acos(clamp(b.y, -1.0, 1.0)) + 6.2831853 * floor(min(fin * 1.3, 1.4) + n1);
	highp vec3 d = pieza_gira(p - a.xyz, lado, gira * s);
	d = pieza_gira(d, vec3(0.0, 1.0, 0.0), (n3 - 0.5) * 5.0 * s);
	if (de == 5) {      // plantas: lo grande se encoge al caer, y lo pequeno casi nada. Si no, una copa deja en el suelo placas verdes de un metro
		highp float mengua = 1.7 * s;
		d /= 1.0 + mengua * length(d);
		c.y -= b.w * (1.0 - 1.0 / (1.0 + mengua * (b.w + 0.25)));
	}
	if (!seco) {      // al borde del agua: al llegar abajo, se hunde
		d *= 1.0 - smoothstep(t1 * 0.8, t1, t);
	}
	p = c + d;
	return 1;
}
