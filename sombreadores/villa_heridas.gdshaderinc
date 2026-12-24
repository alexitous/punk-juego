// Heridas de las paredes: desconchones, grietas y boquetes dibujados en el propio sombreador, sin mallas ni pegatinas.
// Desde cada pixel se sigue el rayo de la camara hacia dentro: si antes de MURO metros da con un ladrillo que sigue en su sitio se ve el canto
// del muro, y si no, una habitacion a oscuras. Lo que sobresale de la pared dentro del boquete se quita.
// Lo incluyen villa_rota.gdshader y quien quiera lo mismo. Antes del #include hace falta `uniform sampler2DArray capas` (la de escenario/capas.png).
//   en el vertice:   nada; basta pasar la posicion del mundo en un varying
//   en el fragmento: if (!hiere(c, bano, sol, sitio, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[0].xyz, INV_VIEW_MATRIX[1].xyz, pixel)) { discard; }

const int HERIDAS_MAX = 14;             // como Heridas.POR_BARRIO
const float MURO = 0.35;                // grueso de la pared
const float RELIEVE = 0.036;            // lo que puede estar delante del plano y seguir siendo pared
const float CAPA_TABLA = 8.0;
const float ANCHO_TABLA = 0.20;
const float GRANDE = 1.4;               // radio del boquete desde el que las grietas se reparten por el borde
const vec3 AL_SOL = vec3(-0.3263, 0.8480, 0.4176);
const float FORJADO = 0.15;             // medio grueso del suelo entre dos pisos
const float TABIQUE = 0.08;
const float LADO = 4.4;                 // ancho de las habitaciones
const vec3 REVOCO = vec3(0.99, 0.95, 0.90);        // el canto del revoque caido, como en los desconchones de las casas
const vec3 TINTA_HERIDA = vec3(0.24, 0.17, 0.27);

uniform int heridas = 0;
uniform vec4 herida_sitio[14];          // xyz: centro, sobre la pared que se ve; w: radio del boquete (0, solo desconchon)
uniform vec4 herida_cara[14];           // xyz: normal hacia la calle; w: radio de la torre (0, pared plana)
uniform vec4 herida_tope[14];           // hasta donde llega esa cara desde el centro: izquierda, derecha, abajo y arriba
uniform vec4 herida_color[14];          // rgb: el de la pared; w: de que es: 0 ladrillo con revoque, 1 sillares, 2 madera
uniform vec4 herida_que[14];            // azar, radio del desconchon, alcance de las grietas y hondura de la habitacion; negativa, la del mordisco en un muro macizo
uniform sampler2D grietas : filter_linear_mipmap, repeat_enable;      // sombreadores/heridas_grietas.png

float dado(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Mancha irregular de radio r alrededor del centro: metros hasta el borde, negativo dentro. margen: lo que se deja sin tocar en los cantos de la fachada
float mancha(vec2 q, float r, float azar, vec4 tope, float margen) {
	vec2 k = q / r;
	k += 0.17 * vec2(sin(k.y * 2.3 + azar), sin(k.x * 2.7 + azar * 1.7)) + 0.075 * vec2(sin(k.y * 6.1 + azar * 2.3), sin(k.x * 5.3 + azar * 3.1));
	float f = (length(k) - 1.0) * r;
	float tiembla = 0.10 * sin(q.y * 2.6 + azar) + 0.05 * sin(q.y * 7.3 + azar * 2.0);
	return max(f, max(max(tope.x + margen + tiembla - q.x, q.x - tope.y + margen + tiembla), q.y - tope.w + margen + tiembla));
}

// De que esta hecho el muro: lo que mide cada pieza (ladrillo, sillar o tabla), su capa y los metros que abarca
struct Obra {
	vec2 pieza;
	float capa;
	float metros;
	float grueso;
	vec3 tinte;
};

Obra obra_de(vec4 color) {
	if (color.w < 0.5) {
		return Obra(vec2(0.32857, 0.14375), 4.0, 4.6, MURO, vec3(1.0));
	}
	if (color.w < 1.5) {
		return Obra(vec2(0.83333, 0.41667), 7.0, 5.0, MURO, color.rgb);
	}
	return Obra(vec2(1.10, 0.20), CAPA_TABLA, 2.4, 0.13, color.rgb);
}

// Pieza entera (o media, en el borde) de esa casilla: positivo si sigue en su sitio. j: hilada; m: media pieza
float ladrillo(float j, float m, vec2 mide, vec2 origen, float r, float azar, vec4 tope) {
	float corre = 0.5 * mod(j, 2.0);
	float k = floor(m * 0.5);
	vec2 c = vec2((k + 0.5 - corre) * mide.x, (j + 0.5) * mide.y) - origen;
	float f = mancha(c, r, azar, tope, 0.32) + (dado(vec2(k, j) + azar) - 0.5) * mide.x * 0.43;
	if (abs(f) < mide.x * 0.23) {      // partida por la mitad
		c.x += (m - 2.0 * k - 0.5) * 0.5 * mide.x;
		f = mancha(c, r, azar, tope, 0.32) + (dado(vec2(m, j) - azar) - 0.5) * mide.x * 0.30;
	}
	return f;
}

float medio(float x, float j, vec2 mide) {
	return floor((x / mide.x + 0.5 * mod(j, 2.0)) * 2.0);
}

vec3 pinta_obra(vec2 b, vec4 grad, Obra o) {
	return textureGrad(capas, vec3(b / o.metros * vec2(1.0, -1.0), o.capa), grad.xy / o.metros, grad.zw / o.metros).rgb * o.tinte;
}

// Lo que se ve por el boquete, pasado el grueso del muro. x: metros desde la izquierda de la fachada; y: altura; ritmo: lo que se corre el rayo por metro hacia dentro
vec3 habitacion(vec2 g, vec2 ritmo, float ancho, float hondo, float muro, float obra, float azar, vec3 rumbo, float sol, vec2 centro, float r, vec4 tope, vec4 grad, float pixel) {
	// habitaciones de LADO metros, con el boquete hacia el medio de la suya; las de los extremos acaban con la casa
	float corre = centro.x - LADO * (0.5 + 0.22 * sin(azar * 3.0));
	float n = floor((g.x - corre) / LADO);
	float x0 = corre + n * LADO;
	float x1 = x0 + LADO;
	float piso = g.y < 3.42 ? 0.0 : 1.0 + floor((g.y - 3.42) / 3.0);
	float y0 = piso < 0.5 ? 0.0 : 3.42 + (piso - 1.0) * 3.0;
	float y1 = 3.42 + piso * 3.0;
	float trazo = max(0.013, pixel * 1.1);
	vec3 madera = vec3(0.60, 0.43, 0.36);
	// el canto del forjado y el de los tabiques, a ras del muro por dentro
	float f = min(piso < 0.5 ? 9.0 : g.y - y0, y1 - g.y);
	float t = min(x0 < 0.9 ? 9.0 : g.x - x0, x1 > ancho - 0.9 ? 9.0 : x1 - g.x);
	if (f < FORJADO) {
		vec3 c = textureGrad(capas, vec3(g.x / 2.4, g.y / 2.4 + 0.31, CAPA_TABLA), grad.xy / 2.4, grad.zw / 2.4).rgb * madera * vec3(0.84, 0.80, 0.92);
		return mix(c, c * TINTA_HERIDA, 1.0 - smoothstep(trazo * 0.5, trazo * 1.5, FORJADO - f));
	}
	if (t < TABIQUE) {
		vec3 c = vec3(0.66, 0.60, 0.70);
		return mix(c, c * TINTA_HERIDA, 1.0 - smoothstep(trazo * 0.5, trazo * 1.5, TABIQUE - t));
	}
	vec2 a = vec2(x0 < 0.9 ? 0.0 : x0 + TABIQUE, y0 + (piso < 0.5 ? 0.0 : FORJADO));
	vec2 b = vec2(x1 > ancho - 0.9 ? ancho : x1 - TABIQUE, y1 - FORJADO);
	vec2 v = abs(ritmo) + 1e-4;
	vec2 falta = mix(g - a, b - g, step(0.0, ritmo)) / v;
	float z = min(hondo, min(falta.x, falta.y));
	vec3 h = vec3(g + ritmo * z, z);
	float cual = dado(vec2(n + 3.0, piso + 7.0) + floor(azar * 9.0));
	bool vestida = obra < 0.5;      // en una torre de piedra o en un granero no hay papel pintado ni cuadros
	vec3 papel = obra > 1.5 ? madera * 1.12 : obra > 0.5 ? vec3(0.72, 0.70, 0.76) : cual < 0.25 ? vec3(0.50, 0.70, 0.72) : (cual < 0.5 ? vec3(0.86, 0.66, 0.48) : (cual < 0.75 ? vec3(0.80, 0.55, 0.60) : vec3(0.62, 0.72, 0.56)));
	vec3 c;
	float claro;
	float linea;
	if (z >= hondo - 1e-4) {      // la pared del fondo: papel a rayas, zocalo de madera y una puerta o un cuadro
		vec2 q = vec2(h.x - a.x, h.y - a.y);
		float w = b.x - a.x;
		c = papel * (1.0 - 0.10 * step(0.5, fract(q.x / 0.44)));
		c = mix(c, madera, step(q.y, 0.92));
		linea = abs(q.y - 0.92);
		vec2 u = q - vec2(vestida ? 0.0 : 50.0, 0.0) - vec2(w * (0.30 + 0.34 * fract(cual * 13.0)), 0.0);
		vec2 puerta = abs(u - vec2(0.0, 1.02)) - vec2(0.44, 1.02);
		float s = max(puerta.x, puerta.y);
		c = s < 0.0 ? madera * 0.72 : c;
		linea = min(linea < 0.05 && s < 0.0 ? 9.0 : linea, abs(s));
		vec2 cuadro = abs(q - vec2(vestida ? 0.0 : 50.0, 0.0) - vec2(w * (0.30 + 0.34 * fract(cual * 13.0)) + (cual > 0.5 ? 1.15 : -1.15), 1.62)) - vec2(0.30, 0.23);
		s = max(cuadro.x, cuadro.y);
		c = s < 0.0 ? (s > -0.055 ? vec3(0.90, 0.74, 0.46) : vec3(0.80, 0.84, 0.86)) : c;
		linea = min(linea, abs(s));
		linea = min(linea, min(min(q.x, w - q.x), min(q.y, b.y - h.y)));
		claro = 0.52;
	} else if (falta.y < falta.x) {
		linea = min(min(h.x - a.x, b.x - h.x), hondo - z);
		if (ritmo.y < 0.0) {      // el suelo, de tablas
			c = textureGrad(capas, vec3(h.x / 2.4, h.z / 2.4, CAPA_TABLA), grad.xy / 2.4, grad.zw / 2.4).rgb * vec3(0.86, 0.62, 0.48);
			claro = 0.66;
		} else {      // el techo, con sus vigas
			float viga = fract((h.x - a.x) / 0.78 + 0.4);
			c = viga < 0.24 ? madera * 0.80 : vec3(0.78, 0.74, 0.78);
			linea = min(linea, min(abs(viga - 0.24), viga) * 0.78);
			claro = 0.40;
		}
	} else {
		c = mix(papel, madera, step(h.y - a.y, 0.92));
		linea = min(abs(h.y - a.y - 0.92), min(min(h.y - a.y, b.y - h.y), hondo - z));
		claro = 0.45;
	}
	// la mancha de luz que entra por el boquete, con su misma forma
	vec2 entra = h.xy + rumbo.xy / max(rumbo.z, 0.30) * (muro + z) - centro;
	float mancha_luz = smoothstep(0.05, -0.05, mancha(entra, r, azar, tope, 0.32)) * (rumbo.z > 0.12 ? sol : 0.0);
	claro *= exp(-0.20 * z) * (0.80 + 0.20 * sol);
	vec3 oscuro = vec3(0.20, 0.17, 0.33);
	c = mix(oscuro, c * mix(vec3(0.62, 0.58, 0.82), vec3(1.0), claro), 0.22 + 0.78 * claro);
	c = mix(c, c * 1.75 + vec3(0.10, 0.08, 0.02), mancha_luz * 0.85);
	float ancho_linea = max(0.012, pixel * (1.0 + 0.4 * z));
	return mix(c, c * 0.42, 1.0 - smoothstep(ancho_linea * 0.5, ancho_linea * 1.4, linea));
}

// Metros que le quedan a la tabla j de una tarima desde donde se ha partido; negativo, ahi ya no hay. q: a lo largo y de traves, desde el centro; corre: donde cae el centro
float tabla_rota(vec2 q, float j, float corre, float r, float azar) {
	float y = (j + 0.5) * ANCHO_TABLA - corre;
	float lado = step(0.0, q.x);
	float largo = sqrt(max(r * r - y * y, 0.0)) * (0.72 + 0.52 * dado(vec2(j + 31.0, lado * 7.0 + azar)));
	return abs(q.x) - largo - 0.10 * abs(fract((q.y + corre) * 11.0 + lado * 0.5) - 0.5) + step(r, abs(y)) * 9.0;
}

// c: color de la pared ya con su luz; bano: esa luz; sol: 1 si le da; p: posicion en el mundo; ojo: la camara, con su derecha y su arriba;
// pixel: metros que mide uno a esa distancia. Devuelve false si ahi ya no hay nada.
// No usa derivadas: dentro de un condicional no valen, y al borde de cada herida salian puntos negros
bool hiere(inout vec3 c, vec3 bano, float sol, vec3 p, vec3 ojo, vec3 ojo_x, vec3 ojo_y, float pixel) {
	for (int i = 0; i < heridas; i++) {
		vec4 donde = herida_sitio[i];
		vec4 que = herida_que[i];
		vec3 d = p - donde.xyz;
		float hasta = max(que.z, que.y * 1.3) + 0.2;
		if (dot(d, d) > hasta * hasta * 1.4 + 1.0) {
			continue;
		}
		vec4 cara = herida_cara[i];
		if (cara.y > 0.9) {      // lo que hay tendido en el suelo encima de un crater, a tres alturas como mucho: se abre, y por el hueco se ve el crater
			float r = donde.w;
			if (r <= 0.0 || min(min(abs(p.y - donde.y), abs(p.y - cara.w)), abs(p.y - herida_tope[i].x)) > 0.004) {
				continue;
			}
			float f;
			if (herida_color[i].w > 1.5) {      // tarima: cada tabla se parte por su sitio
				vec2 q = que.w > 0.5 ? d.zx : d.xz;
				float corre = que.w > 0.5 ? donde.x : donde.z;
				float y = (q.y + corre) / ANCHO_TABLA;
				float j = floor(y);
				y -= j;
				f = tabla_rota(q, j, corre, r, que.x);
				if (tabla_rota(q, j + (y < 0.5 ? -1.0 : 1.0), corre, r, que.x) < 0.0) {
					f = min(f, min(y, 1.0 - y) * ANCHO_TABLA);
				}
			} else {
				f = mancha(d.xz, r, que.x, vec4(-99.0, 99.0, -99.0, 99.0), 0.0);
			}
			if (f < 0.0) {
				return false;
			}
			float fino = clamp(pixel * 1.5, 0.010, 0.05);
			c = mix(TINTA_HERIDA * 0.9, c, smoothstep(fino - pixel * 0.6, fino + pixel * 0.6, f));
			continue;
		}
		vec3 n = cara.xyz;
		vec3 q;
		if (cara.w > 0.0) {      // torre: se desenrolla
			vec2 e = p.xz - donde.xz + normalize(n.xz) * cara.w;
			float l = length(e);
			vec2 m = e / max(l, 0.01);
			float a = atan(m.x * n.z - m.y * n.x, dot(m, n.xz));      // hacia la derecha, vista desde fuera
			float recto = length(n.xz);      // si se estrecha hacia arriba, como los faros, la normal mira algo al cielo
			q = vec3(a * cara.w, d.y, (l - cara.w) * recto + d.y * n.y);
			n = vec3(m.x * recto, n.y, m.y * recto);
		} else {
			q.z = dot(d, n);
		}
		vec3 u = normalize(vec3(n.z, 0.0, -n.x));
		vec3 arriba = cross(n, u);
		if (cara.w <= 0.0) {
			q.x = dot(d, u);
			q.y = dot(d, arriba);
		}
		vec4 tope = herida_tope[i];
		if (q.z < -0.45 || q.x < tope.x - 0.02 || q.x > tope.y + 0.02) {
			continue;
		}
		float azar = que.x;
		float r = donde.w;
		Obra obra = obra_de(herida_color[i]);
		vec2 mide = obra.pieza;
		vec2 origen = vec2(azar * 5.0, donde.y);
		if (q.z > RELIEVE) {
			// marcos, aros y cornisas se van con los ladrillos que tienen detras; de balcones y toldos, lo que caiga dentro del boquete. A ras de calle, solo lo pegado a la pared
			if (r > 0.0 && q.z < (p.y < 1.05 ? 0.16 : 1.75) && length(q.xy) < r * 1.45 + 0.3) {
				float fila = floor((q.y + origen.y) / mide.y);
				if (q.z < 0.30 ? ladrillo(fila, medio(q.x + origen.x, fila, mide), mide, origen, r, azar, tope) <= 0.0 : mancha(q.xy, r, azar, tope, 0.30) < 0.02) {
					return false;
				}
			}
			if (q.z > 0.13) {
				continue;
			}
		}
		vec3 mira = normalize(p - ojo);
		vec3 v = vec3(dot(mira, u), dot(mira, arriba), dot(mira, n));
		if (v.z > -0.02) {
			continue;
		}
		vec2 ritmo = v.xy / -v.z;
		vec2 e = q.xy + ritmo * q.z;      // por donde cruza el rayo el plano de la pared
		vec2 b = e + origen;
		// lo que se mueve ese punto al pasar al pixel de al lado y al de arriba, para elegir el tamano de las texturas
		vec3 px = (ojo_x - mira * dot(ojo_x, n) / v.z) * pixel;
		vec3 py = (ojo_y - mira * dot(ojo_y, n) / v.z) * pixel;
		vec4 grad = vec4(dot(px, u), dot(px, arriba), dot(py, u), dot(py, arriba));
		float trazo = clamp(pixel * 1.5, 0.0065, 0.05);
		vec3 rumbo = vec3(dot(AL_SOL, u), AL_SOL.y, dot(AL_SOL, n));
		float j = floor(b.y / mide.y);
		float m = medio(b.x, j, mide);
		bool cerca = r > 0.0 && length(e) < r * 1.45 + 0.3;
		bool esta = !cerca || ladrillo(j, m, mide, origen, r, azar, tope) > 0.0;
		// linea de tinta donde acaba un ladrillo y empieza el agujero
		float borde = 9.0;
		if (cerca) {
			float y = b.y - j * mide.y;
			float corre = 0.5 * mod(j, 2.0);
			float x = b.x - (m * 0.5 - corre) * mide.x;
			float gordo = trazo * 1.6;
			float s = y < mide.y * 0.5 ? -1.0 : 1.0;
			float a = min(y, mide.y - y);
			if (a < gordo && (ladrillo(j + s, medio(b.x, j + s, mide), mide, origen, r, azar, tope) > 0.0) != esta) {
				borde = a;
			}
			s = x < mide.x * 0.25 ? -1.0 : 1.0;
			a = min(x, mide.x * 0.5 - x);
			if (a < min(gordo, borde) && (ladrillo(j, m + s, mide, origen, r, azar, tope) > 0.0) != esta) {
				borde = a;
			}
		}
		float tinta_borde = 1.0 - smoothstep(trazo - pixel * 0.6, trazo + pixel * 0.6, borde);
		if (!esta) {
			// dentro del muro: de medio en medio ladrillo hasta topar con uno
			float fondo = que.w > 0.0 ? obra.grueso : max(-que.w, 0.12);
			float t = 0.0;
			float lado = 0.0;      // 1: costado; 2: arriba o abajo
			vec2 va = sign(ritmo);
			vec2 paso = 1.0 / max(abs(ritmo), vec2(1e-4));
			for (int k = 0; k < 11; k++) {
				float corre = 0.5 * mod(j, 2.0);
				float tx = ((m + (va.x > 0.0 ? 1.0 : 0.0)) * 0.5 - corre) * mide.x - b.x;
				float ty = (j + (va.y > 0.0 ? 1.0 : 0.0)) * mide.y - b.y;
				tx = max(tx * va.x, 0.0) * paso.x;
				ty = max(ty * va.y, 0.0) * paso.y;
				t = min(tx, ty);
				if (t > fondo) {
					break;
				}
				if (tx < ty) {
					m += va.x;
				} else {
					j += va.y;
					m = medio(b.x + ritmo.x * t, j, mide);
				}
				if (ladrillo(j, m, mide, origen, r, azar, tope) > 0.0 || k == 10) {
					lado = tx < ty ? 1.0 : 2.0;
					break;
				}
			}
			vec3 dentro;
			if (lado > 0.0) {      // el canto, de ladrillo y con el enlucido de dentro
				vec2 h = b + ritmo * t;
				float da = lado < 1.5 ? -va.x * rumbo.x : -va.y;      // le da la luz del cielo o del sol
				dentro = pinta_obra(lado < 1.5 ? vec2(t + m * 0.16, h.y) : vec2(h.x, t * 0.98 + 0.01), grad, obra);
				vec3 tono = da > 0.0 ? mix(vec3(0.86, 0.86, 0.98), vec3(1.10, 1.08, 1.04), sol) : (lado > 1.5 ? vec3(0.50, 0.46, 0.66) : vec3(0.66, 0.62, 0.80));
				dentro = mix(dentro, REVOCO * 0.80, herida_color[i].w < 1.5 && que.w > 0.0 ? smoothstep(fondo - 0.050, fondo - 0.040, t) : 0.0) * tono;
				float corrido = lado < 1.5 ? abs(ritmo.x) : abs(ritmo.y);
				dentro = mix(dentro, dentro * TINTA_HERIDA, 1.0 - smoothstep(trazo * 0.5, trazo * 1.3, (fondo - t) * corrido));
			} else if (que.w > 0.0) {
				vec2 g = e + ritmo * fondo;
				dentro = habitacion(vec2(g.x - tope.x, g.y + donde.y), ritmo, tope.y - tope.x, que.w, fondo, herida_color[i].w, azar, rumbo, sol, vec2(-tope.x, donde.y), r, tope, grad, pixel);
			} else {      // muro macizo: mas obra al fondo del mordisco, con la luz que entra por el
				vec2 h = b + ritmo * fondo;
				float da = smoothstep(0.03, -0.03, mancha(h - origen + rumbo.xy / max(rumbo.z, 0.30) * fondo, r, azar, tope, 0.32)) * (rumbo.z > 0.12 ? sol : 0.0);
				dentro = pinta_obra(h + vec2(0.11, mide.y), grad, obra) * mix(vec3(0.60, 0.56, 0.74), vec3(0.94, 0.92, 0.95), da);
			}
			c = mix(dentro, TINTA_HERIDA * 0.9, tinta_borde);
			return true;
		}
		if (q.z > -0.05) {
			// revoco caido: ladrillo a la vista, con el canto del revoque y su sombra
			float ruido = textureLod(grietas, b * 0.55, 0.0).b - 0.5;
			float f = mancha(e, que.y, azar + 1.3, tope, 0.05) + ruido * (0.10 + 0.16 * que.y);
			if (q.z < RELIEVE && herida_color[i].w < 0.5) {
				vec3 filo = REVOCO * bano;
				float ancho = 0.030 + 0.02 * ruido;
				vec3 enlucido = mix(filo, c, smoothstep(ancho - pixel, ancho + pixel, f));
				enlucido = mix(enlucido, enlucido * vec3(0.62, 0.56, 0.70), (1.0 - smoothstep(trazo * 0.35, trazo * 0.35 + pixel * 1.2, abs(f - ancho))) * 0.75);
				if (f < pixel) {
					float s = mancha(e + rumbo.xy / max(rumbo.z, 0.45) * 0.030, que.y, azar + 1.3, tope, 0.05) + ruido * (0.10 + 0.16 * que.y);
					vec3 l = pinta_obra(b, grad, obra) * bano;
					l *= mix(vec3(1.0), vec3(0.70, 0.66, 0.84), smoothstep(-pixel, pixel, s));
					c = mix(l, enlucido, smoothstep(-pixel, pixel, f));
				} else {
					c = enlucido;
				}
				c = mix(c, c * TINTA_HERIDA * 1.35, 1.0 - smoothstep(trazo * 0.6 - pixel * 0.5, trazo * 0.6 + pixel * 0.5, abs(f)));
				// polvo que ha dejado el golpe alrededor
				c *= mix(vec3(0.90, 0.87, 0.92), vec3(1.0), smoothstep(0.0, 0.10 + 0.35 * que.y, f + ruido * 0.5 * que.y));
			}
			// grietas de tinta que se alejan
			vec2 gira = vec2(cos(azar * 2.4), sin(azar * 2.4));
			vec2 g = vec2(e.x * gira.x - e.y * gira.y, e.x * gira.y + e.y * gira.x) / que.z;
			if ((f > 0.0 || herida_color[i].w > 0.5) && dot(g, g) < 1.0) {
				float mide_g = que.z;      // metros por unidad de la lamina
				if (r > GRANDE) {      // en los grandes, casi todas se quedarian dentro del boquete. Elevada al cuadrado (como un numero complejo) no se deforma, salen el doble y nacen en el borde
					mide_g = que.z / max(2.0 * length(g), 0.1);
					g = vec2(g.x * g.x - g.y * g.y, 2.0 * g.x * g.y);
				}
				vec3 k = textureLod(grietas, g * 0.5 + 0.5, 0.0).rgb;
				float gordo = (0.0065 + (r > GRANDE ? 0.0050 : 0.0030) * que.z) * pow(max(1.0 - k.g, 0.001), 0.7);
				float raya = (1.0 - smoothstep(gordo - pixel * 0.4, gordo + pixel * 0.9, k.r * 0.10 * mide_g)) * step(0.0005, gordo);
				c = mix(c, c * TINTA_HERIDA * 1.25, raya * 0.92);
			}
		}
		c = mix(c, TINTA_HERIDA * 0.9, tinta_borde);
	}
	return true;
}
