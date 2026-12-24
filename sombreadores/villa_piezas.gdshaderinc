// Lo que se rompe salta en sus piezas: vuelan hacia donde iba el golpe, dan la vuelta en el aire, botan una vez y se quedan tumbadas en el suelo.
// Aqui no hay nada guardado de un cuadro a otro: donde esta cada pieza sale de cuanto hace que se rompio su objeto. Los datos los pone Destrozos.
uniform highp sampler2D piezas : filter_nearest, repeat_disable;   // dos puntos por pieza: centro y objeto; su eje mas corto y la mitad de lo que mide en el
uniform highp sampler2D rotos : filter_nearest, repeat_disable;    // dos por objeto: cuando se rompio (0, entero) y el empujon; centro (x, z), de que es, y cuando empezo a recomponerse (0, no)
uniform highp float reloj = 0.0;

const int PIEZAS_ANCHO = 512;
const float REHACE = 0.9;       // segundos que tarda en recomponerse a la vista. El mismo que en Destrozos

highp float pieza_azar(highp float n) {
	return fract(sin(n * 12.9898 + 4.1) * 4375.85453);
}

highp vec3 pieza_gira(highp vec3 v, highp vec3 eje, highp float a) {
	return v * cos(a) + cross(eje, v) * sin(a) + eje * dot(eje, v) * (1.0 - cos(a));
}

// mueve `p`, que es un punto de la pieza `num`, a donde este ahora. false si su objeto sigue entero
bool pieza_suelta(inout highp vec3 p, highp float num) {
	int i = int(num + 0.5) * 2;
	highp vec4 a = texelFetch(piezas, ivec2(i % PIEZAS_ANCHO, i / PIEZAS_ANCHO), 0);
	int o = int(a.w + 0.5) * 2;
	highp vec4 r = texelFetch(rotos, ivec2(o % PIEZAS_ANCHO, o / PIEZAS_ANCHO), 0);
	if (r.x <= 0.0) {
		return false;
	}
	highp vec4 b = texelFetch(piezas, ivec2((i + 1) % PIEZAS_ANCHO, (i + 1) / PIEZAS_ANCHO), 0);
	highp vec4 q = texelFetch(rotos, ivec2((o + 1) % PIEZAS_ANCHO, (o + 1) / PIEZAS_ANCHO), 0);
	bool seco = q.z < 16.0;
	int de = int(q.z + 0.5) % 16;
	if (de == 7) {      // un gato: ya no esta
		p = vec3(a.x, -30.0, a.z);
		return true;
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
	return true;
}
