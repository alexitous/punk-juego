// Domo que aplasta: las celdas brotan del suelo, se cierran y pasan de lima a brasa segun aprietan, y al final salen volando.
// UV.x: 0 centro de la celda, 1 borde. CUSTOM0: centro de la celda y numero al azar.
uniform float forma = 1.0;     // 0..1: brota del suelo hacia arriba y se cierra en lo alto
uniform float aprieta = 0.0;   // 0..1: los cantos se calientan
uniform float cierra = 0.0;    // 0..1: cada celda se tapa desde el borde; hasta el final se ve al preso
uniform float rompe = 0.0;     // 0..1: se deshace en trozos
uniform float vuelo = 0.42;    // hasta donde llegan los trozos, en radios
uniform float caida = 0.25;    // lo que caen, en radios
uniform float trozo = 1.0;     // talla de los trozos mientras vuelan
uniform vec4 golpes[4];        // direccion del impacto y segundos desde entonces
uniform float fuerzas[4];
uniform vec3 vidrio : source_color = vec3(0.33, 0.83, 0.74);
uniform vec3 canto : source_color = vec3(0.86, 1.0, 0.52);
uniform vec3 ambar : source_color = vec3(1.0, 0.69, 0.14);
uniform vec3 brasa : source_color = vec3(0.93, 0.32, 0.07);
uniform vec3 tinta : source_color = vec3(0.03, 0.25, 0.25);
uniform vec3 quemado : source_color = vec3(0.27, 0.06, 0.04);
uniform vec3 aviso : source_color = vec3(0.05, 0.62, 0.56);
uniform vec3 fogonazo : source_color = vec3(1.0, 0.93, 0.45);

varying float v_luz;
varying float v_onda;
varying float v_hay;
varying vec3 v_dir;

vec3 gira(vec3 p, vec3 eje, float a) {
	return p * cos(a) + cross(eje, p) * sin(a) + eje * dot(eje, p) * (1.0 - cos(a));
}

void vertex() {
	vec3 c = normalize(CUSTOM0.xyz);
	float azar = CUSTOM0.w;
	float sube = clamp((c.y + 0.25) / 1.25, 0.0, 1.0);
	float t = clamp((forma * 1.42 - sube - azar * 0.12) / 0.30, 0.0, 1.0);
	float talla = 1.0 - pow(1.0 - t, 3.0) + 0.22 * sin(t * PI);
	float luz = 0.0;
	float aro = 0.0;
	float hunde = 0.0;
	for (int i = 0; i < 4; i++) {
		float s = golpes[i].w;
		if (s < 0.8) {
			float ang = acos(clamp(dot(c, golpes[i].xyz), -1.0, 1.0));
			// cuadrados a mano: pow() con base negativa no esta definido y en algunos moviles da basura
			float q = (ang - s * 3.2) / 0.20;
			float onda = exp(-q * q) * (1.0 - s / 0.8);
			float foco = exp(-ang * ang / 0.09) * exp(-s * 4.5);
			luz += foco * 1.5 * fuerzas[i];
			aro += onda * fuerzas[i];
			hunde += (onda * 0.035 + foco * 0.06) * fuerzas[i];
		}
	}
	v_luz = luz + (1.0 - smoothstep(0.55, 1.0, t)) * 0.9;
	v_onda = aro;
	v_dir = c;
	// trozos: cada celda sale en su direccion, dando vueltas, y cae
	float sale = 1.0 - pow(1.0 - rompe, 2.2);
	float queda = 1.0 - smoothstep(0.45, 1.0, rompe + (azar - 0.5) * 0.35);
	v_hay = step(0.001, t) * step(0.01, queda);
	vec3 plano = (VERTEX - c) * talla * 0.985 * mix(1.0, trozo, sale) * mix(1.0, queda, step(0.001, rompe));
	if (rompe > 0.0) {
		plano = gira(plano, normalize(vec3(azar - 0.5, 0.35, fract(azar * 7.3) - 0.5)), rompe * (5.0 + 9.0 * azar));
	}
	VERTEX = c * (1.0 - hunde + sale * vuelo * (0.55 + 0.75 * azar)) + plano;
	VERTEX.y -= rompe * rompe * caida;
}

vec4 pinta(vec3 n, vec3 v, float borde_uv, float azar, float cara) {
	float canto_f = abs(dot(n, v));
	float fres = pow(clamp(1.0 - canto_f, 0.0, 1.0), 2.4);
	float w = fwidth(borde_uv);
	// cada celda se calienta a su ritmo
	float calor = smoothstep(azar * 0.40, azar * 0.40 + 0.60, aprieta);
	float umbral = mix(0.885 - 0.05 * calor, 0.30, cierra);
	float borde = smoothstep(umbral - w, umbral + w, borde_uv);
	vec3 vivo = mix(mix(canto, ambar, smoothstep(0.0, 0.42, calor)), brasa, smoothstep(0.38, 0.95, calor));
	vec3 col = mix(mix(vidrio, ambar, calor * 0.80), vec3(0.92, 1.0, 0.97), 0.35 * fres * (1.0 - calor));
	float a = 0.14 + 0.30 * fres + (azar - 0.5) * 0.05 + 0.06 * calor + 0.45 * cierra;
	// reflejo de cristal, que se apaga al calentarse
	float f = fract(dot(v_dir, vec3(0.52, 0.50, 0.42)) * 1.15 + dot(v, vec3(0.30, 0.45, 0.0)) - TIME * 0.05);
	float brillo = (step(0.80, f) * step(f, 0.88) + step(0.905, f) * step(f, 0.925)) * (1.0 - calor);
	col = mix(col, vec3(1.0), brillo * 0.75);
	a = max(a, brillo * 0.42);
	col = mix(col, vivo, borde);
	a = mix(a, 0.68 + 0.25 * fres + 0.16 * calor, borde);
	// junta oscura: al cerrarse, los hexagonos se siguen leyendo
	float junta = smoothstep(0.945 - w, 0.945 + w, borde_uv) * smoothstep(0.12, 0.60, calor);
	col = mix(col, quemado, junta * 0.85);
	a = max(a, junta * 0.85);
	// contorno de tinta en la silueta
	float silueta = smoothstep(0.17, 0.10, canto_f);
	col = mix(col, mix(tinta, quemado, calor), silueta);
	a = max(a, silueta * 0.82);
	// lo que choca desde fuera: onda oscura y celdas encendidas
	float onda = clamp(v_onda, 0.0, 1.0);
	col = mix(col, aviso, onda * 0.70 * (1.0 - calor));
	a = max(a, onda * 0.62);
	float luz = clamp(v_luz, 0.0, 1.0);
	col = mix(col, mix(fogonazo, vec3(1.0, 1.0, 0.86), borde), luz);
	a = clamp(max(a, luz * 0.92), 0.0, 0.97);
	return vec4(col, a * max(cara, max(luz, onda * 0.8)));
}
